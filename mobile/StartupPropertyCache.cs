// STS2 v0.115.0 inspects the same inherited property on many model types at startup.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Reflection.Emit;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes;

namespace SpireAdvisor;

internal static class StartupPropertyCache
{
    private static readonly Type CacheType = typeof(ModelDb).Assembly.GetType(
        "MegaCrit.Sts2.Core.Multiplayer.Serialization.ModelIdSerializationCache")!;
    private static readonly Guid SupportedGame = new("28a8de2d-31d6-4d10-8f3c-1ca84787b1b3");

    [ThreadStatic]
    private static Dictionary<(Type Owner, int Token), bool>? answers;

    internal static void Install(Harmony harmony)
    {
        if (typeof(ModelDb).Module.ModuleVersionId != SupportedGame || CacheType == null) return;
        harmony.Patch(AccessTools.Method(CacheType, "CachePropertiesForType"),
            transpiler: new HarmonyMethod(typeof(StartupPropertyCache), nameof(RewriteFilter)));
        harmony.Patch(AccessTools.Method(CacheType, "Init"),
            prefix: new HarmonyMethod(typeof(StartupPropertyCache), nameof(Enter)),
            finalizer: new HarmonyMethod(typeof(StartupPropertyCache), nameof(Leave)));
        var menu = AccessTools.Method(typeof(NGame), "LaunchMainMenu", new[] { typeof(bool) });
        if (menu != null)
            harmony.Patch(menu, prefix: new HarmonyMethod(typeof(StartupPropertyCache), nameof(UseFastMenu)));
        harmony.Patch(AccessTools.PropertyGetter(typeof(ModelDb), "AllAbstractModelSubtypes"),
            transpiler: new HarmonyMethod(typeof(StartupPropertyCache), nameof(ReadTypeList)));
    }

    // The generated initializer writes 1,868 static Type fields and then copies
    // them into an array in the same order. Mono on iOS spends seconds doing
    // those stores. Read the same type references from the installed game once.
    // The assembly ID and full initializer digest pin the layout and ordering.
    private static Type[]? baseTypes;
    private static IReadOnlyList<Type> BaseTypes()
    {
        var types = baseTypes!;
        try { PrimeVanillaEntries(types); }
        catch (Exception e) { Log.Warn("Optional BaseLib cache not available: " + e.GetType().Name); }
        return types;
    }

    // BaseLib 3.4.10 inspects the class hierarchy of each game type for mod-only attributes.
    // This exact game build has no reference to BaseLib. Its own generated types
    // cannot carry CustomIDAttribute or implement ICustomModel. Only supply missing
    // entries and only when BaseLib is the sole hook; leave every mod type alone.
    private static void PrimeVanillaEntries(Type[] types)
    {
        var method = AccessTools.Method(typeof(ModelDb), "GetEntry", new[] { typeof(Type) });
        if (method == null) return;
        var hooks = Harmony.GetPatchInfo(method);
        if (hooks == null || hooks.Postfixes.Count != 1 || hooks.Prefixes.Count != 0 ||
            hooks.Transpilers.Count != 0 || hooks.Finalizers.Count != 0) return;
        var patch = hooks.Postfixes[0].PatchMethod;
        var owner = patch.DeclaringType;
        if (owner?.FullName != "BaseLib.Patches.Content.PrefixIdPatch" || patch.Name != "AdjustID" ||
            owner.Module.ModuleVersionId != new Guid("76a40ac8-824b-4a60-bd09-5fb47f655b27")) return;
        if (owner.GetField("IdCache", BindingFlags.Static | BindingFlags.NonPublic)?.GetValue(null)
            is not System.Collections.Concurrent.ConcurrentDictionary<Type, string> ids) return;
        foreach (var type in types)
            if (type.Module == typeof(ModelDb).Module)
                ids.TryAdd(type, MegaCrit.Sts2.Core.Helpers.StringHelper.Slugify(type.Name));
    }

    private static IEnumerable<CodeInstruction> ReadTypeList(IEnumerable<CodeInstruction> instructions)
    {
        var code = instructions.ToList();
        var source = typeof(ModelDb).Assembly.GetType("MegaCrit.Sts2.Core.Models.AbstractModelSubtypes");
        if (source == null) return code;
        var calls = code.Where(i => i.opcode == OpCodes.Call && i.operand is MethodInfo method &&
            method.DeclaringType == source && method.Name == "get_All" &&
            method.ReturnType == typeof(IReadOnlyList<Type>) && method.GetParameters().Length == 0).ToList();
        if (calls.Count != 1 || calls[0].operand is not MethodInfo getter || Harmony.GetPatchInfo(getter) != null)
            return code;
        var list = ReadGeneratedTypes(source);
        if (list == null) return code;
        baseTypes = list;
        // Leave the original merge with mod-defined types and all model constructors intact.
        calls[0].operand = AccessTools.Method(typeof(StartupPropertyCache), nameof(BaseTypes));
        return code;
    }

    private static Type[]? ReadGeneratedTypes(Type source)
    {
        const string expected = "B218F261CE50B562D6B37FFD51F7A988765049779ED41829820BED107760AEDF";
        try
        {
            var il = source.TypeInitializer?.GetMethodBody()?.GetILAsByteArray();
            if (il == null || !BitConverter.IsLittleEndian ||
                Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(il)) != expected) return null;
            var module = source.Module;
            var result = new Type[1868];
            // Repeated ldtoken <type>, call Type.GetTypeFromHandle, stsfld <field>.
            for (int i = 0; i < result.Length; i++)
                result[i] = module.ResolveType(BitConverter.ToInt32(il, 15 * i + 1));
            return result;
        }
        catch (Exception) { return null; } // Unavailable metadata: keep the game's getter.
    }

    // Use the same path as the game's SkipIntroLogo setting without changing the save.
    // Leave an existing skip request intact and let the game load its own menu assets.
    private static void UseFastMenu(ref bool __0)
    {
        if (Entry.Config.SkipIntroOnStartup) __0 = true;
    }

    private static void Enter(out Dictionary<(Type, int), bool>? __state)
    {
        __state = answers;
        answers = new();
    }

    private static void Leave(Dictionary<(Type, int), bool>? __state) => answers = __state;

    private static IEnumerable<CodeInstruction> RewriteFilter(IEnumerable<CodeInstruction> instructions)
    {
        var code = instructions.ToList();
        var matches = code.Where(i => i.opcode == OpCodes.Call && i.operand is MethodInfo method &&
            method.DeclaringType == typeof(Enumerable) && method.Name == nameof(Enumerable.Where) &&
            method.ReturnType == typeof(IEnumerable<PropertyInfo>) &&
            method.GetParameters()[1].ParameterType == typeof(Func<PropertyInfo, bool>)).ToList();
        if (matches.Count == 1)
            matches[0].operand = AccessTools.Method(typeof(StartupPropertyCache), nameof(Filter));
        return code;
    }

    private static IEnumerable<PropertyInfo> Filter(IEnumerable<PropertyInfo> properties, Func<PropertyInfo, bool> predicate)
    {
        var cache = answers;
        if (cache == null || predicate.Method.DeclaringType?.DeclaringType != CacheType ||
            predicate.Method.Name != "<CachePropertiesForType>b__40_0")
            return properties.Where(predicate);

        // Preserve the game's property enumeration and its original attribute test, including inherited attributes.
        // Only declarations in the pinned game assembly are shared across reflected model types.
        return properties.Where(property =>
        {
            var owner = property.DeclaringType;
            if (owner?.Assembly != typeof(ModelDb).Assembly) return predicate(property);
            var key = (owner, property.MetadataToken);
            if (!cache.TryGetValue(key, out bool saved)) cache[key] = saved = predicate(property);
            return saved;
        });
    }
}
