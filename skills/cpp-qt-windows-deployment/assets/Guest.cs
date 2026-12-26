// Compile on the host with .NET Framework csc. No guest installation needed.
using System;
using System.IO;
using System.Linq;
using System.Diagnostics;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

class Guest {
    public class Item { public string Name {get;set;} public string SHA256 {get;set;} }
    public class Manifest { public Item[] Files {get;set;} public string[] Programs {get;set;} }

    static string Hash(string path) {
        using (var stream = File.OpenRead(path))
        using (var sha = SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(stream)).Replace("-", "");
    }
    static int Main() {
        var root = AppDomain.CurrentDomain.BaseDirectory;
        var json = new JavaScriptSerializer();
        var dir = Path.Combine(Path.GetTempPath(), "qt-test-" + Guid.NewGuid().ToString("N"));
        var checks = new List<object>();
        bool failed = false;
        string error = null;
        try {
            var spec = json.Deserialize<Manifest>(File.ReadAllText(Path.Combine(root, "manifest.json")));
            Directory.CreateDirectory(dir);
            var names = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            foreach (var file in spec.Files) {
                if (Path.IsPathRooted(file.Name) || file.Name.Contains(":") ||
                    file.Name.Split('\\','/').Any(p => p=="." || p==".." || p=="") ||
                    !names.Add(file.Name)) throw new Exception("Invalid relative path");
                var dst = Path.GetFullPath(Path.Combine(dir, file.Name));
                if (!dst.StartsWith(dir+"\\",StringComparison.OrdinalIgnoreCase)) throw new Exception("Unexpected path");
                Directory.CreateDirectory(Path.GetDirectoryName(dst));
                File.Copy(Path.Combine(root, "payload", file.Name), dst);
                if (Hash(dst) != file.SHA256) throw new Exception("Hash mismatch " + file.Name);
            }
            var programs = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            if (spec.Programs.Length == 0) throw new Exception("No smoke programs");
            foreach (var app in spec.Programs) {
                if (!Regex.IsMatch(app, @"^[a-zA-Z0-9_-]+\.exe$") || !names.Contains(app) || !programs.Add(app))
                    throw new Exception("Unknown program");
                var start = new ProcessStartInfo(Path.Combine(dir, app), "--smoke");
                start.WorkingDirectory = dir;
                start.UseShellExecute = false;
                start.EnvironmentVariables["PATH"] = Environment.SystemDirectory;
                foreach (var key in new[]{"QTDIR","QT_PLUGIN_PATH","QT_QPA_PLATFORM","QT_QPA_PLATFORM_PLUGIN_PATH","QML_IMPORT_PATH","QML2_IMPORT_PATH"})
                    start.EnvironmentVariables.Remove(key);
                try {
                    var timer = Stopwatch.StartNew();
                    using (var proc = Process.Start(start)) {
                        if (!proc.WaitForExit(30000)) { proc.Kill(); throw new Exception("Timeout"); }
                        if (proc.ExitCode != 0) failed = true;
                        checks.Add(new {Program=app,Exit=proc.ExitCode,DurationMs=timer.ElapsedMilliseconds,SHA256=Hash(start.FileName)});
                    }
                } catch(Exception exc) { failed = true; checks.Add(new {Program=app,Error=exc.Message}); }
            }
        } catch(Exception exc) { error=exc.Message; }
        var build = Microsoft.Win32.Registry.GetValue(@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion","CurrentBuildNumber",null);
        var arch = Environment.GetEnvironmentVariable("PROCESSOR_ARCHITEW6432") ?? Environment.GetEnvironmentVariable("PROCESSOR_ARCHITECTURE");
        File.WriteAllText(Path.Combine(root,"result.json"),json.Serialize(new {
            Build=build, Arch=arch.ToLowerInvariant().Replace("amd64","x64"), Folder=dir, Checks=checks,Error=error
        }));
        return error == null && !failed ? 0 : 1;
    }
}
