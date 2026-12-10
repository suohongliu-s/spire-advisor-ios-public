#import <Foundation/Foundation.h>
#include <Python/Python.h>
#include <onnxruntime/onnxruntime_cxx_api.h>
#include <cmath>
#include <mutex>
#include <memory>
#include <set>
#include <vector>

// The advisor client owns one worker. Keep the interpreter and ONNX session alive across rooms.
namespace {
struct View {
    Py_buffer buffer{};
    ~View() { if (buffer.obj) PyBuffer_Release(&buffer); }
};
Ort::Session& session(const std::string& role) {
    static const std::set<std::string> roles = {"IRONCLAD","SILENT","DEFECT","REGENT","NECROBINDER","FOOL"};
    if (!roles.count(role)) throw std::runtime_error("Unknown character");
    static Ort::Env env(ORT_LOGGING_LEVEL_ERROR, "SpireAdvisor");
    static std::unique_ptr<Ort::Session> model;
    static std::string active;
    if (!model || active != role) {
        model.reset();
        Ort::SessionOptions options;
        options.SetIntraOpNumThreads(2);
        options.SetInterOpNumThreads(1);
        NSString *file = [NSString stringWithFormat:@"Advisor/%s.onnx", role.c_str()];
        NSString *path = [NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:file];
        model = std::make_unique<Ort::Session>(env, path.fileSystemRepresentation, options);
        active = role;
    }
    return *model;
}
PyObject *score(PyObject *, PyObject *args) {
    const char *role;
    PyObject *batch;
    if (!PyArg_ParseTuple(args,"sO!",&role,&PyDict_Type,&batch)) return nullptr;
    try {
        auto& model = session(role);
        auto memory = Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
        auto count = model.GetInputCount();
        std::vector<View> views(count);
        std::vector<Ort::Value> tensors;
        std::vector<Ort::AllocatedStringPtr> owners;
        std::vector<const char *> names;
        for (size_t i=0; i<count; ++i) {
            owners.push_back(model.GetInputNameAllocated(i, Ort::AllocatorWithDefaultOptions{}));
            names.push_back(owners.back().get());
            PyObject *array = PyDict_GetItemString(batch, names.back());
            if (!array) throw std::runtime_error("Missing model input");
            auto& b = views[i].buffer;
            if (PyObject_GetBuffer(array, &b, PyBUF_C_CONTIGUOUS | PyBUF_FORMAT) < 0) return nullptr;
            std::vector<int64_t> shape(b.shape,b.shape+b.ndim);
            auto type = model.GetInputTypeInfo(i).GetTensorTypeAndShapeInfo().GetElementType();
            bool ok = (type == ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64 && b.itemsize == 8 && strchr("lq",b.format[0]))
                   || (type == ONNX_TENSOR_ELEMENT_DATA_TYPE_INT16 && !strcmp(b.format,"h"))
                   || (type == ONNX_TENSOR_ELEMENT_DATA_TYPE_BOOL && !strcmp(b.format,"?"));
            if (!ok) throw std::runtime_error("Unexpected input dtype");
            tensors.emplace_back(Ort::Value::CreateTensor(memory, b.buf, b.len, shape.data(), shape.size(), type));
        }
        const char *outputs[] = {"logits","pwin_logit","value"};
        auto out = model.Run(Ort::RunOptions{nullptr},names.data(),tensors.data(),count,outputs,3);
        auto n = out[0].GetTensorTypeAndShapeInfo().GetElementCount();
        auto logits = out[0].GetTensorData<float>();
        PyObject *list = PyList_New(n);
        if (!list) return nullptr;
        for (size_t i=0; i<n; ++i) PyList_SET_ITEM(list,i,PyFloat_FromDouble(logits[i]));
        return Py_BuildValue("Ndd", list, double(*out[1].GetTensorData<float>()), double(*out[2].GetTensorData<float>()));
    } catch (const std::exception& e) { PyErr_SetString(PyExc_RuntimeError,e.what()); return nullptr; }
}
PyMethodDef methods[] = {{"score",score,METH_VARARGS,nullptr},{nullptr,nullptr,0,nullptr}};
PyModuleDef module = {PyModuleDef_HEAD_INIT, "_spire_ort", nullptr, -1, methods};
PyObject *createModule() { return PyModule_Create(&module); }
std::string pythonError() {
    PyObject *exc=PyErr_GetRaisedException();
    PyObject *s=exc ? PyObject_Str(exc) : nullptr;
    const char *text=s ? PyUnicode_AsUTF8(s) : nullptr;
    std::string message=text ? text : "Python runtime error";
    Py_XDECREF(s); Py_XDECREF(exc);
    return message;
}
void initialize() {
    if (PyImport_AppendInittab("_spire_ort", createModule)<0) throw std::runtime_error("Cannot register ONNX");
    NSString *root=NSBundle.mainBundle.resourcePath;
    PyConfig cfg;
    PyConfig_InitIsolatedConfig(&cfg);
    cfg.write_bytecode=0; cfg.site_import=0; cfg.install_signal_handlers=0; cfg.module_search_paths_set=1;
    auto home=[root stringByAppendingPathComponent:@"python"];
    auto status=PyConfig_SetBytesString(&cfg,&cfg.home,home.fileSystemRepresentation);
    if (!PyStatus_Exception(status)) status=PyConfig_SetBytesString(&cfg,&cfg.executable,NSBundle.mainBundle.executablePath.fileSystemRepresentation);
    for (NSString *dir in @[@"python/lib/python3.13",@"python/lib/python3.13/lib-dynload",@"app_packages",@"Advisor"]) {
        if (PyStatus_Exception(status)) break;
        wchar_t *path=Py_DecodeLocale([[root stringByAppendingPathComponent:dir] fileSystemRepresentation],nullptr);
        if (!path) { PyConfig_Clear(&cfg); throw std::runtime_error("Invalid module path"); }
        status=PyWideStringList_Append(&cfg.module_search_paths,path);
        PyMem_RawFree(path);
    }
    if (!PyStatus_Exception(status)) status=Py_InitializeFromConfig(&cfg);
    std::string error=PyStatus_Exception(status) ? (status.err_msg ? status.err_msg : "Python init failed") : "";
    PyConfig_Clear(&cfg);
    if (!error.empty()) throw std::runtime_error(error);
    PyEval_SaveThread();
}
}
extern "C" __attribute__((visibility("default"))) char *advisor_request(const char *header, const unsigned char *bytes, int length) {
    @autoreleasepool {
        try {
            static std::once_flag once;
            std::call_once(once,initialize);
            auto gil=PyGILState_Ensure();
            PyObject *runtime=PyImport_ImportModule("advisor_runtime");
            PyObject *response=runtime ? PyObject_CallMethod(runtime,"request","sy#",header,(const char *)(bytes ? bytes : (const unsigned char *)""),(Py_ssize_t)length) : nullptr;
            const char *msg=response ? PyUnicode_AsUTF8(response) : nullptr;
            std::string result=msg ? msg : "";
            std::string error=msg ? "" : pythonError();
            Py_XDECREF(response); Py_XDECREF(runtime);
            PyGILState_Release(gil);
            if (!error.empty()) throw std::runtime_error(error);
            return strdup(result.c_str());
        } catch (const std::exception& e) {
            NSString *why=[NSString stringWithUTF8String:e.what()] ?: @"Inference failed";
            NSData *json=[NSJSONSerialization dataWithJSONObject:@{@"ok":@NO,@"error":why} options:0 error:nil];
            return strdup([[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding].UTF8String);
        }
    }
}
extern "C" __attribute__((visibility("default"))) void advisor_release(void *ptr) { free(ptr); }
extern "C" __attribute__((visibility("default"))) char *advisor_resources() {
    @autoreleasepool { return strdup([NSBundle.mainBundle.resourcePath stringByAppendingPathComponent:@"Advisor"].fileSystemRepresentation); }
}
