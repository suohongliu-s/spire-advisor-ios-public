using Mono.Cecil;
var resolver = new DefaultAssemblyResolver();
resolver.AddSearchDirectory(Path.GetDirectoryName(Path.GetFullPath(args[0])));
using var assembly = AssemblyDefinition.ReadAssembly(args[0], new ReaderParameters { AssemblyResolver = resolver });
void Expose(TypeDefinition type) {
    if (type.Name == "<Module>") return;
    if (type.IsNested) type.IsNestedPublic = true;
    else type.IsPublic = true;
    var events = type.Events.Select(e => e.Name).ToHashSet();
    foreach (var field in type.Fields.Where(f => !events.Contains(f.Name))) field.IsPublic = true;
    foreach (var method in type.Methods) method.IsPublic = true;
    foreach (var child in type.NestedTypes) Expose(child);
}
foreach (var type in assembly.MainModule.Types) Expose(type);
using var output = new FileStream(args[1], FileMode.CreateNew);
assembly.Write(output);
