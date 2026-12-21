using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Windows.Forms;

// Build as a Windows app (csc /target:winexe). The tray owns its mutex,
// timers and stop controls. This launcher never owns any power request.
internal static class AgentPowerTools
{
    [STAThread]
    private static int Main()
    {
        string locale = GetLanguage();
        try
        {
            string folder = AppDomain.CurrentDomain.BaseDirectory;
            string tray = Path.Combine(folder, "Tray.ps1");
            if (!File.Exists(tray))
                throw new FileNotFoundException(Text(locale, "Tray.ps1 was not found.", "找不到 Tray.ps1。", "找不到 Tray.ps1。"));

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
                if (child == null)
                    throw new InvalidOperationException(Text(locale, "No tray process was created.", "未能创建托盘进程。", "無法建立通知區域處理程序。"));
                if (child.WaitForExit(2200) && child.ExitCode != 0)
                    throw new InvalidOperationException(string.Format(
                        Text(locale, "Exit code {0}.", "退出代码为 {0}。", "結束代碼為 {0}。"), child.ExitCode));
            }
            return 0;
        }
        catch (Exception e)
        {
            string message = Text(locale, "Could not start the tray.", "无法启动托盘。", "無法啟動通知區域工具。");
            MessageBox.Show(message + Environment.NewLine + e.Message, "Agent Power Tools", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return 1;
        }
    }

    private static string GetLanguage()
    {
        // Match the preference and Windows UI language fallback in Language.ps1.
        try
        {
            string localData = Environment.GetEnvironmentVariable("LOCALAPPDATA");
            if (string.IsNullOrEmpty(localData))
                localData = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            string saved = File.ReadAllText(Path.Combine(localData, @"AgentPowerTools\language.txt")).Trim();
            if (string.Equals(saved, "en", StringComparison.OrdinalIgnoreCase)) return "en";
            if (string.Equals(saved, "zh-CN", StringComparison.OrdinalIgnoreCase)) return "zh-CN";
            if (string.Equals(saved, "zh-TW", StringComparison.OrdinalIgnoreCase)) return "zh-TW";
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }

        string culture = CultureInfo.CurrentUICulture.Name;
        string[] parts = culture.Split('-');
        if (parts[0] != "zh") return "en";
        if (parts.Length > 1 && (parts[1] == "TW" || parts[1] == "HK" || parts[1] == "MO" || parts[1] == "Hant"))
            return "zh-TW";
        return "zh-CN";
    }

    private static string Text(string locale, string english, string simplified, string traditional)
    {
        if (locale == "zh-CN") return simplified;
        if (locale == "zh-TW") return traditional;
        return english;
    }
}
