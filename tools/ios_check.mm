#import <Foundation/Foundation.h>
#include <onnxruntime/onnxruntime_cxx_api.h>
#include <cmath>
#include <cstdio>
#include <string>
#include <vector>

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc != 3) return 2;
        try {
            Ort::Env env(ORT_LOGGING_LEVEL_WARNING, "SpireAdvisor");
            Ort::SessionOptions options;
            options.SetIntraOpNumThreads(2);
            Ort::Session session(env, argv[1], options);
            NSString *dir = [NSString stringWithUTF8String:argv[2]];
            NSData *json = [NSData dataWithContentsOfFile:[dir stringByAppendingPathComponent:@"case.json"]];
            if (!json) return 3;
            NSDictionary *fixture = [NSJSONSerialization JSONObjectWithData:json options:0 error:nil];
            Ort::MemoryInfo memory = Ort::MemoryInfo::CreateCpu(OrtArenaAllocator, OrtMemTypeDefault);
            std::vector<const char *> names;
            std::vector<Ort::Value> tensors;
            NSMutableArray *storage = [NSMutableArray new];
            NSUInteger index = 0;
            for (NSDictionary *input in fixture[@"inputs"]) {
                NSString *name = input[@"name"];
                names.push_back(name.UTF8String);
                std::vector<int64_t> shape;
                for (NSNumber *n in input[@"shape"]) shape.push_back(n.longLongValue);
                auto type = session.GetInputTypeInfo(index++).GetTensorTypeAndShapeInfo().GetElementType();
                NSString *path = [dir stringByAppendingPathComponent:[name stringByAppendingString:@".bin"]];
                NSMutableData *data = [NSMutableData dataWithContentsOfFile:path];
                if (!data) return 4;
                [storage addObject:data];
                // Some fitted inputs legitimately contain zero rows.
                if (!data.length) [data setLength:1];
                tensors.push_back(Ort::Value::CreateTensor(memory, data.mutableBytes, data.length,
                                                          shape.data(), shape.size(), type));
            }
            const char *outputs[] = {"logits", "pwin_logit", "value"};
            auto y = session.Run(Ort::RunOptions{nullptr}, names.data(), tensors.data(),
                                 tensors.size(), outputs, 3);
            NSArray *expected = fixture[@"logits"];
            float maxError = 0;
            auto check = [&](float actual, float reference) {
                if (!std::isfinite(actual)) throw std::runtime_error("non-finite prediction");
                maxError = std::max(maxError, std::abs(actual - reference));
            };
            for (NSUInteger i = 0; i < expected.count; i++)
                check(y[0].GetTensorData<float>()[i], [expected[i] floatValue]);
            check(y[1].GetTensorData<float>()[0], [fixture[@"win_logit"] floatValue]);
            check(y[2].GetTensorData<float>()[0], [fixture[@"value"] floatValue]);
            printf("actions=%lu max_abs_error=%.8g ort=%s\n", (unsigned long)expected.count,
                   maxError, OrtGetApiBase()->GetVersionString());
            return maxError < 1e-4f ? 0 : 5;
        } catch (const std::exception &err) {
            fprintf(stderr, "%s\n", err.what());
            return 1;
        }
    }
}
