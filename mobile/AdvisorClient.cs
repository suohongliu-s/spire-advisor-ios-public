using System;
using System.Runtime.InteropServices;
using System.Text.Json.Nodes;
using System.Threading;

namespace SpireAdvisor.Net;

public sealed class Request
{
    public JsonObject Header = new();
    public byte[] Frame = Array.Empty<byte>();
    public long Serial;
}

public sealed class AdvisorClient : IDisposable
{
    private const string Library = "@executable_path/Frameworks/AdvisorBridge.framework/AdvisorBridge";
    [DllImport(Library)] private static extern IntPtr advisor_resources();
    [DllImport(Library)] private static extern IntPtr advisor_request([MarshalAs(UnmanagedType.LPUTF8Str)] string header, byte[] frame, int length);
    [DllImport(Library)] private static extern void advisor_release(IntPtr p);
    private static string Read(IntPtr p) {
        if (p == IntPtr.Zero) throw new InvalidOperationException("Empty native reply");
        try { return Marshal.PtrToStringUTF8(p) ?? throw new InvalidOperationException("Invalid UTF-8"); }
        finally { advisor_release(p); }
    }
    public static string Resources => Read(advisor_resources());
    private static JsonObject Call(JsonObject header, byte[] frame) =>
        (JsonObject)(JsonNode.Parse(Read(advisor_request(header.ToJsonString(), frame, frame.Length))) ??
            throw new InvalidOperationException("Invalid advisor response"));

    public volatile bool Connected;
    public volatile int ConnectGeneration;
    public volatile string Status = "正在载入本地模型";
    public JsonObject? Hello { get; private set; }
    private readonly object gate = new();
    private readonly AutoResetEvent wake = new(false);
    private volatile bool stop;
    private Request? pending;
    private JsonObject? reply;
    private long replySerial;
    public AdvisorClient(string host, int port) {
        new Thread(Run) { IsBackground = true, Name = "SpireAdvisor.local" }.Start();
    }
    public void Post(Request request) {
        lock (gate) { if (stop) return; pending = request; wake.Set(); }
    }
    public JsonObject? TakeReply(out long serial) {
        lock (gate) { var result = reply; serial = replySerial; reply = null; return result; }
    }
    private void Run() {
        try {
            Hello = Call(new JsonObject { ["op"] = "hello" }, Array.Empty<byte>());
            if (Hello["ok"]?.GetValue<bool>() != true || Hello["roles"]?.AsArray().Count != 6)
                throw new InvalidOperationException(Hello["error"]?.ToString() ?? "Incomplete model bundle");
            if (Environment.GetEnvironmentVariable("SPIRE_ADVISOR_VALIDATE_ALL") == "1") {
                var check = Call(new JsonObject { ["op"] = "selftest" }, Array.Empty<byte>());
                if (check["ok"]?.GetValue<bool>() != true) throw new InvalidOperationException(check["error"]?.ToString());
                Godot.GD.Print("SpireAdvisor: six on-device reference decisions passed.");
            }
            Connected = true; ConnectGeneration++; Status = "";
            while (!stop) {
                Request? r;
                lock (gate) { r = pending; pending = null; }
                if (r == null) { wake.WaitOne(); continue; }
                var result = Call(r.Header, r.Frame);
                if (result["ok"]?.GetValue<bool>() == true)
                    Godot.GD.Print("SpireAdvisor: local decision returned. ", result["role"]?.ToString());
                else Godot.GD.Print("SpireAdvisor: ",result["error"]?.ToString());
                lock (gate) { reply = result; replySerial = r.Serial; }
            }
        } catch (Exception e) {
            Connected = false; Status = e.Message;
            Godot.GD.PushError("SpireAdvisor local inference: "+e.Message);
        } finally { lock(gate) { stop = true; wake.Dispose(); } }
    }
    public void Dispose() { lock (gate) { if (!stop) { stop = true; wake.Set(); } } }
}
