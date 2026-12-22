using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text.Json.Nodes;
using SpireAdvisor.Decisions;

namespace SpireAdvisor.Ui;

public sealed partial class SettingsPanel
{
    private const string NativeBridge = "@executable_path/Frameworks/AdvisorBridge.framework/AdvisorBridge";
    [DllImport(NativeBridge)] private static extern void advisor_form_update([MarshalAs(UnmanagedType.LPUTF8Str)] string text);
    [DllImport(NativeBridge)] private static extern int advisor_form_next(out int value);
    private readonly List<Func<JsonObject>> descriptions = new();
    private readonly List<Action<int>?> edits = new();
    private bool formDirty = true;
    private bool formVisible;
    private int nativeTab;

    private void BindNativePresets()
    {
        bool zh = Labels.Chinese;
        NativeField("button", zh ? "另存当前速度" : "Save current speed", edit: _ =>
        {
            _presetNameInput.Text = "";
            SaveCurrentAsCustomPreset();
        });
        NativeField("presets", "", () =>
        {
            var names = new JsonArray();
            foreach (var p in _cfg.CustomSpeedPresets) names.Add(p.Name);
            return new JsonObject { ["names"] = names };
        }, command =>
        {
            int index = command >= 0 ? command : ~command;
            if (index >= _cfg.CustomSpeedPresets.Count) return;
            var preset = _cfg.CustomSpeedPresets[index];
            if (command < 0)
            {
                _cfg.DeleteCustomSpeedPreset(preset.Name);
                RebuildCustomPresetsUi();
            }
            else
            {
                _cfg.ApplyCustomSpeedPreset(preset);
                RefreshFromConfig();
            }
            NotifyChanged(immediateSave: true);
            ShowToast((command < 0 ? (zh ? "已删除 " : "Deleted ") : (zh ? "已应用 " : "Applied ")) + preset.Name, Hud.Good);
        });
    }

    private void NativeField(string type, string label, Func<JsonObject>? values = null, Action<int>? edit = null)
    {
        int id = edits.Count;
        int tab = nativeTab;
        edits.Add(edit);
        descriptions.Add(() =>
        {
            var item = values?.Invoke() ?? new JsonObject();
            item["id"] = id;
            item["tab"] = tab;
            item["type"] = type;
            item["label"] = label;
            return item;
        });
    }

    private void SyncNativeForm()
    {
        int id = advisor_form_next(out int value);
        if (Visible && id >= 0 && id < edits.Count)
        {
            edits[id]?.Invoke(value);
            formDirty = true;
        }
        if (!Visible || !formDirty) return;
        var items = new JsonArray();
        foreach (var describe in descriptions) items.Add(describe());
        advisor_form_update(new JsonObject { ["zh"] = Labels.Chinese, ["items"] = items,
            ["status"] = _statusLabel.Text }.ToJsonString());
        formDirty = false;
    }
}
