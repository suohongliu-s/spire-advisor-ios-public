using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Text.Json.Nodes;
using Godot;
using SpireAdvisor.Decisions;

namespace SpireAdvisor.Ui;

public struct HudRow {
    public string Text;
    public double Prob, DeltaLogit;
    public bool Banned, Best, Pending;
}

public sealed class Hud {
    // Shared by the upstream game highlighter and advanced settings panel.
    public static readonly Color Gold = new(0.86f, 0.70f, 0.38f), GoldDim = new(0.62f, 0.50f, 0.30f),
        Cream = new(0.95f, 0.91f, 0.82f), Muted = new(0.66f, 0.64f, 0.60f),
        Good = new(0.47f, 0.84f, 0.52f), Mid = new(0.96f, 0.77f, 0.33f), Bad = new(0.92f, 0.43f, 0.35f);
    public static Color ThemeAccent => Gold;
    public static Color ThemeAccentDim => GoldDim;
    public static Font? BodyFont, BoldFont;
    public static Color WinColor(double p) => p >= 0.6 ? Good : p >= 0.3 ? Mid : Bad;

    private const string Bridge = "@executable_path/Frameworks/AdvisorBridge.framework/AdvisorBridge";
    [DllImport(Bridge)] private static extern void advisor_hud_update([MarshalAs(UnmanagedType.LPUTF8Str)] string state);
    [DllImport(Bridge)] internal static extern int advisor_hud_command();
    private readonly JsonObject state = new();
    private bool dirty = true;
    public bool Detailed { get; private set; }
    public bool Collapsed => !visible;
    public void SetWarning(string? message, bool active) => Set("warning", active ? message : null);
    private bool visible;

    public Hud(bool show, bool details) {
        visible = show;
        Detailed = details;
        state["zh"] = Labels.Chinese;
    }
    public void Toggle() { visible = !visible; dirty = true; }
    public void ToggleDetail() { Detailed = !Detailed; dirty = true; }
    private void Set(string key, string? text) {
        if ((string?)state[key] == text) return;
        state[key] = text;
        dirty = true;
    }
    public void SetModel(string text) => Set("model", text);
    public void SetStatus(string? text) => Set("status", text);
    public void SetContext(string text) => Set("context", text);
    public void SetMetrics(double? pwin, double? value, double? hp, double? floors, double? ms) {
        string percent = pwin.HasValue ? pwin.Value.ToString("0.0%", CultureInfo.InvariantCulture) : "";
        Set("win", percent);
        var parts = new List<string>();
        if (value.HasValue) parts.Add($"{(Labels.Chinese ? "局面评分" : "Value")} {value:0.000}");
        if (hp.HasValue) parts.Add($"HP {hp:0%}");
        if (floors.HasValue) parts.Add((Labels.Chinese ? "层数 " : "Floors ") + $"{floors:0.0}");
        if (ms.HasValue) parts.Add((Labels.Chinese ? "用时 " : "Time ") + $"{ms:0} ms");
        Set("metrics", string.Join("  ·  ", parts));
    }
    public void SetRows(IReadOnlyList<HudRow> ranked, IReadOnlyList<HudRow> extra, string extraTitle, string footer) {
        var result = new JsonArray();
        void Add(IReadOnlyList<HudRow> list) {
            foreach (var row in list) {
                result.Add(new JsonObject { ["label"] = row.Text, ["prob"] = row.Banned || row.Pending ? "—" :
                    row.Prob is > 0 and < 0.0005 ? "<0.1%" : row.Prob.ToString("0.#%", CultureInfo.InvariantCulture),
                    ["banned"] = row.Banned, ["pending"] = row.Pending, ["weight"] = row.Prob,
                    ["best"] = row.Best, ["delta"] = row.Banned ? "—" : row.DeltaLogit.ToString("0.00", CultureInfo.InvariantCulture) });
            }
        }
        Add(ranked); Add(extra);
        state["ranked"] = ranked.Count;
        state["extraTitle"] = extraTitle;
        state["rows"] = result;
        Set("footer", footer);
        dirty = true;
    }
    public void ClearRows() {
        if (state["rows"] is JsonArray a && a.Count == 0) return;
        state["rows"] = new JsonArray();
        Set("footer", "");
        dirty = true;
    }
    public void Flush(bool settings, bool highlighted, bool assist, bool autoplay) {
        if (!dirty && (bool?)state["settings"] == settings && (bool?)state["highlight"] == highlighted
            && (bool?)state["assist"] == assist && (bool?)state["auto"] == autoplay) return;
        state["show"] = visible; state["details"] = Detailed;
        state["settings"] = settings; state["highlight"] = highlighted; state["assist"] = assist; state["auto"] = autoplay;
        advisor_hud_update(state.ToJsonString());
        dirty = false;
    }
}
