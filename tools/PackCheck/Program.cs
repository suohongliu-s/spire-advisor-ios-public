using STS2Mobile.Platform;

if (args.Length == 0)
{
    Console.Error.WriteLine("Pass .pck files, or --archive and one mod zip.");
    return 2;
}

var temp = Directory.CreateTempSubdirectory("spire-pack-check-");
try
{
    if (args[0] == "--archive")
    {
        if (args.Length != 2) return 2;
        var preview = ModPackageImport.Install(args[1], temp.FullName, false, false);
        Console.WriteLine($"Importer preview: {preview.Status}");
        if (preview.Status != ModImportStatus.NeedsCodeConfirmation) return 1;
        var result = ModPackageImport.Install(args[1], temp.FullName, false, true);
        Console.WriteLine($"Scratch import: {result.Status}; {string.Join(", ", result.Ids)}");
        return result.Status == ModImportStatus.Installed &&
            result.Ids.ToHashSet().SetEquals(new[] { "BaseLib", "BaseLibCompatibilityHelper", "QuickRestart" }) ? 0 : 1;
    }

    foreach (string source in args)
    {
        var output = Path.Combine(temp.FullName, "prepared.pck");
        var result = ModPackPreparation.Prepare(source, output);
        Console.WriteLine($"{Path.GetFileName(source)}: accepted, {result.Omitted.Count} export leftovers removed, {result.Scripts.Count} resource files flagged as code");
    }
    return 0;
}
finally
{
    temp.Delete(recursive: true);
}
