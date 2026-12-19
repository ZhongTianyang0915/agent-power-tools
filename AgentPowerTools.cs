using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

// Build as a Windows app (csc /target:winexe). The tray owns its mutex,
// timers and stop controls. This launcher never owns any power request.
internal static class AgentPowerTools
{
    [STAThread]
    private static int Main()
    {
        try
        {
            string folder = AppDomain.CurrentDomain.BaseDirectory;
            string tray = Path.Combine(folder, "Tray.ps1");
            if (!File.Exists(tray)) throw new FileNotFoundException("找不到 Tray.ps1。");
            var start = new ProcessStartInfo
            {
                FileName = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
                Arguments = "-NoLogo -NoProfile -NonInteractive -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File \"" + tray + "\"",
                WorkingDirectory = folder,
                CreateNoWindow = true,
                UseShellExecute = false,
                WindowStyle = ProcessWindowStyle.Hidden
            };
            using (var child = Process.Start(start))
            {
                if (child == null) throw new InvalidOperationException("托盘启动失败。");
                if (child.WaitForExit(2200) && child.ExitCode != 0)
                    throw new InvalidOperationException("托盘未能启动，退出代码为 " + child.ExitCode + "。");
            }
            return 0;
        }
        catch (Exception e)
        {
            MessageBox.Show(e.Message, "Agent Power Tools", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }
    }
}
