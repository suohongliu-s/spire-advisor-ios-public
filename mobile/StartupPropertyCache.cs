// STS2 v0.115.0 inspects the same inherited property on many model types at startup.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Reflection.Emit;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;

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
