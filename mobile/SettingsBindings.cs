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

    private void NativeField(string type, string label, Func<JsonObject>? values = null, Action<int>? edit = null)
    {
        int id = edits.Count;
        edits.Add(edit);
        descriptions.Add(() =>
        {
            var item = values?.Invoke() ?? new JsonObject();
            item["id"] = id;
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
