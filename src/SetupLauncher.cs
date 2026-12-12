using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Text;
using System.Threading;

namespace AntigravityChinesePackSetup
{
    internal static class Program
    {
        private static readonly string[] ResourceNames = new[]
        {
            "install.ps1",
            "asar-unpack.js",
            "menu.js",
            "zh-CN.js"
        };

        private static int Main(string[] args)
        {
            try
            {
                Console.OutputEncoding = Encoding.UTF8;
                Console.InputEncoding = Encoding.UTF8;
            }
            catch { }

            bool restore = false;
            bool restart = true;
            bool noPause = false;
            string extractOnlyDir = null;

            for (int i = 0; i < args.Length; i++)
            {
                string a = (args[i] ?? string.Empty).Trim();
                if (a.Equals("--help", StringComparison.OrdinalIgnoreCase) ||
                    a.Equals("-h", StringComparison.OrdinalIgnoreCase) ||
                    a.Equals("/?", StringComparison.OrdinalIgnoreCase))
                {
                    Console.WriteLine("Antigravity Chinese Localization Pack Installer (v3.11 / 2.40.0+)");
                    Console.WriteLine("Usage: Antigravity-Chinese-Pack-Setup.exe [options]");
                    Console.WriteLine("  (default)            Install localization and restart Antigravity");
                    Console.WriteLine("  --no-restart         Install without restarting Antigravity");
                    Console.WriteLine("  --restore            Restore original English files and restart");
                    Console.WriteLine("  --no-pause           Exit immediately without pausing on completion/error");
                    Console.WriteLine("  --extract-only <dir> Extract embedded payload files to <dir> and exit");
                    return 0;
                }
                if (a.Equals("--restore", StringComparison.OrdinalIgnoreCase) ||
                    a.Equals("-restore", StringComparison.OrdinalIgnoreCase))
                {
                    restore = true;
                }
                else if (a.Equals("--no-restart", StringComparison.OrdinalIgnoreCase))
                {
                    restart = false;
                }
                else if (a.Equals("--no-pause", StringComparison.OrdinalIgnoreCase))
                {
                    noPause = true;
                }
                else if (a.Equals("--extract-only", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length)
                {
                    extractOnlyDir = args[++i];
                }
            }

            if (!string.IsNullOrEmpty(extractOnlyDir))
            {
                ExtractPayload(extractOnlyDir);
                Console.WriteLine("Extracted payload to: " + extractOnlyDir);
                return 0;
            }

            string workDir = Path.Combine(
                Path.GetTempPath(),
                "antigravity-chinese-pack-" + Process.GetCurrentProcess().Id);

            try
            {
                ExtractPayload(workDir);
                string ps1 = Path.Combine(workDir, "install.ps1");
                string psArgs = "-NoProfile -ExecutionPolicy Bypass -File \"" + ps1 + "\"";
                if (restore) psArgs += " -Action Restore";
                if (restart) psArgs += " -Restart";

                var psi = new ProcessStartInfo
                {
                    FileName = Path.Combine(
                        Environment.GetFolderPath(Environment.SpecialFolder.System),
                        "WindowsPowerShell", "v1.0", "powershell.exe"),
                    Arguments = psArgs,
                    WorkingDirectory = workDir,
                    UseShellExecute = false
                };

                using (var proc = Process.Start(psi))
                {
                    if (proc == null)
                    {
                        Console.Error.WriteLine("[!] 无法启动 PowerShell 安装脚本。");
                        if (!noPause) WaitKey();
                        return 1;
                    }
                    proc.WaitForExit();
                    if (proc.ExitCode != 0)
                    {
                        Console.Error.WriteLine("[!] 安装过程返回错误码: " + proc.ExitCode);
                        if (!noPause) WaitKey();
                        return proc.ExitCode;
                    }
                }

                if (!noPause)
                {
                    Thread.Sleep(1800);
                }
                return 0;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine("[!] 安装程序异常: " + ex.Message);
                if (!noPause) WaitKey();
                return 1;
            }
            finally
            {
                try
                {
                    if (Directory.Exists(workDir))
                    {
                        Directory.Delete(workDir, true);
                    }
                }
                catch { }
            }
        }

        private static void ExtractPayload(string destDir)
        {
            Directory.CreateDirectory(destDir);
            Assembly asm = Assembly.GetExecutingAssembly();
            foreach (string name in ResourceNames)
            {
                using (Stream s = asm.GetManifestResourceStream(name))
                {
                    if (s == null)
                    {
                        throw new InvalidOperationException("Missing embedded resource: " + name);
                    }
                    string target = Path.Combine(destDir, name);
                    using (FileStream fs = File.Create(target))
                    {
                        s.CopyTo(fs);
                    }
                }
            }
        }

        private static void WaitKey()
        {
            try
            {
                if (!Console.IsInputRedirected)
                {
                    Console.WriteLine("按任意键退出...");
                    Console.ReadKey(true);
                }
            }
            catch { }
        }
    }
}
