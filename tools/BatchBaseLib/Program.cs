using System.Security.Cryptography;
using Mono.Cecil;
using Mono.Cecil.Cil;

if (args.Length != 3 || File.Exists(args[1]))
    throw new ArgumentException("Pass an original BaseLib.dll a new output path and the game assembly directory.");
const string v349 = "fbc867299d10c1d754bd04891dda02841bb6c4e17386c51ed9404de07da19a80";
const string v3410 = "584832b77ca07ddd103dddae0030faec793df8504c4c0e43932ead6210c91487";
var digest = Convert.ToHexStringLower(SHA256.HashData(File.ReadAllBytes(args[0])));
if (digest != v349 && digest != v3410)
    throw new InvalidDataException("Expected the original BaseLib 3.4.9 or 3.4.10 Workshop assembly.");

using var resolver = new DefaultAssemblyResolver();
resolver.AddSearchDirectory(args[2]);
using var module = ModuleDefinition.ReadModule(args[0], new ReaderParameters { AssemblyResolver = resolver });
var owner = module.GetType("BaseLib.Extensions.HarmonyExtensions");
var original = owner.Methods.Single(m => m.Name == "TryPatchAll" && m.Parameters.Count == 3);
var caller = module.GetType("BaseLib.BaseLibMain").Methods.SelectMany(m =>
    m.HasBody ? m.Body.Instructions.AsEnumerable() : []).Single(i =>
    i.OpCode == OpCodes.Call && i.Operand is MethodReference target && target.FullName == original.FullName);

var host = new TypeReference("HarmonyLib", "HostDetour", module,
    module.AssemblyReferences.Single(a => a.Name == "0Harmony"));
var action = new TypeReference("System", "Action`1", module, module.TypeSystem.CoreLibrary);
action.GenericParameters.Add(new GenericParameter(action));
var actionBool = new GenericInstanceType(action);
actionBool.GenericArguments.Add(module.TypeSystem.Boolean);
var hook = new FieldReference("Batch", actionBool, host);
var signal = new MethodReference("Invoke", module.TypeSystem.Void, actionBool) { HasThis = true };
signal.Parameters.Add(new ParameterDefinition(action.GenericParameters[0]));

var wrapper = new MethodDefinition("ApplyBatchedOnIos", MethodAttributes.Assembly | MethodAttributes.Static,
    module.TypeSystem.Boolean);
owner.Methods.Add(wrapper);
foreach (var parameter in original.Parameters)
    wrapper.Parameters.Add(new ParameterDefinition(parameter.Name, ParameterAttributes.None, parameter.ParameterType));
var body = wrapper.Body;
body.InitLocals = true;
body.Variables.Add(new VariableDefinition(module.TypeSystem.Boolean));
var il = body.GetILProcessor();
il.Emit(OpCodes.Ldsfld, hook);
il.Emit(OpCodes.Ldc_I4_1);
il.Emit(OpCodes.Callvirt, signal);
var start = il.Create(OpCodes.Ldarg_0);
il.Append(start);
il.Emit(OpCodes.Ldarg_1);
il.Emit(OpCodes.Ldarg_2);
il.Emit(OpCodes.Call, original);
il.Emit(OpCodes.Stloc_0);
var done = il.Create(OpCodes.Ldloc_0);
il.Emit(OpCodes.Leave, done);
var cleanup = il.Create(OpCodes.Ldsfld, hook);
il.Append(cleanup);
il.Emit(OpCodes.Ldc_I4_0);
il.Emit(OpCodes.Callvirt, signal);
il.Emit(OpCodes.Endfinally);
il.Append(done);
il.Emit(OpCodes.Ret);
body.ExceptionHandlers.Add(new ExceptionHandler(ExceptionHandlerType.Finally) {
    TryStart = start, TryEnd = cleanup, HandlerStart = cleanup, HandlerEnd = done
});
caller.Operand = wrapper;
using var result = new MemoryStream();
module.Write(result);
using var output = new FileStream(args[1], FileMode.CreateNew, FileAccess.Write);
result.Position = 0;
result.CopyTo(output);
