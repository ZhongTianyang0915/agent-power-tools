# Some Windows PowerShell hosts report the shell language rather than the display language.
function Get-UserInterfaceLanguage {
    try {
        if(!('LocaleProbe.WindowsUI' -as [type])){
            Add-Type -Namespace LocaleProbe -Name WindowsUI -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern ushort GetUserDefaultUILanguage();'
        }
        [Globalization.CultureInfo]::GetCultureInfo([LocaleProbe.WindowsUI]::GetUserDefaultUILanguage()).Name
    } catch { [Globalization.CultureInfo]::CurrentUICulture.Name }
}
$powerToolsLanguages = [ordered]@{
    en = 'English'
    'zh-CN' = '简体中文'
    'zh-TW' = '繁體中文（臺灣）'
}
$powerToolsMessages = @{
    en = @{
        Language = 'Language'
        Lid = 'Keep Lid Awake'
        Screen = 'Keep Screen On'
        Minutes = '{0} min'
        CustomDuration = 'Custom duration…'
        HourBox = 'Hours'
        MinuteBox = 'Minutes'
        StartTimer = 'Start'
        Cancel = 'Cancel'
        DurationRange = 'Enter 1 to 1440 minutes in total. You can leave either field empty.'
        DurationPreview = '{0} min total  ·  Ends {1}'
        Stop = 'Stop'
        StopAll = 'Stop all'
        Exit = 'Exit and stop'
        ActiveCount = 'Agent Power Tools · {0} active'
        TimerFailed = '{0} ended with exit code {1}. Check the power settings.'
        TimerEarly = '{0} ended early. Check whether a timer is already running.'
        TimerActive = '{0} is already running. Stop it before starting again.'
        TimerStartFailed = 'Could not start {0}. {1}'
        SaveLanguageFailed = 'Could not save the language preference. {0}'
        PowerCfgFailed = 'powercfg {0} failed. {1}'
        ActiveSchemeMissing = 'Cannot identify the active power plan.'
        PlanValuesMissing = 'Cannot read plugged-in and battery settings for {0}.'
        NewerValue = 'Kept the newer {0} setting for {1}.'
        Restored = 'Timer overrides removed. Newer settings kept.'
        LidAlreadyRunning = 'Already running. Press Enter in the original console to stop it, or use the tray if it was started there.'
        NoBackup = 'No saved power settings to restore.'
        LidArmFailed = 'The sign-in recovery helper could not be prepared. The timer did not start.'
        LidRestoreFailed = 'Recovery could not be verified. Check the saved plan and retry with Keep-Lid-Awake.cmd -Restore.'
        LidPlanChanged = 'The power plan changed during setup. The timer was cancelled.'
        LidPrompt = 'How many minutes should the laptop stay awake? [30]'
        LidInvalidDuration = 'Enter a duration between 0.1 and 1440 minutes.'
        LidRequestRejected = 'Windows rejected the system wake request.'
        LidUntil = 'Awake with lid open or closed until {0:HH:mm:ss}. Display timeout unchanged.'
        LidStopHelp = 'Keep this window open. Press Enter here to restore settings early.'
        ScreenPrompt = 'Keep the screen on for how many minutes? [{0}]'
        ScreenInvalidDuration = 'Enter a whole number from 1 to 1440.'
        ScreenRequestRejected = 'Windows rejected the request to keep the screen on.'
        ScreenUntil = 'Screen will stay on until {0:yyyy-MM-dd HH:mm:ss} (local time).'
        ScreenStopHelp = 'Close this window to stop early.'
    }
    'zh-CN' = @{
        Language = '语言'
        Lid = '合盖防睡眠'
        Screen = '保持亮屏'
        Minutes = '{0} 分钟'
        CustomDuration = '自定义时长…'
        HourBox = '小时'
        MinuteBox = '分钟'
        StartTimer = '开始'
        Cancel = '取消'
        DurationRange = '合计 1 至 1440 分钟，可只填写其中一项。'
        DurationPreview = '共 {0} 分钟  ·  预计 {1} 结束'
        Stop = '停止'
        StopAll = '全部停止'
        Exit = '停止并退出'
        ActiveCount = 'Agent Power Tools · {0} 项计时运行中'
        TimerFailed = '「{0}」已结束，退出代码为 {1}。请检查电源设置。'
        TimerEarly = '「{0}」提前结束。请检查是否已有计时在运行。'
        TimerActive = '「{0}」正在运行。请先停止，再重新启动。'
        TimerStartFailed = '无法启动「{0}」。{1}'
        SaveLanguageFailed = '无法保存语言设置。{0}'
        PowerCfgFailed = 'powercfg {0} 执行失败。{1}'
        ActiveSchemeMissing = '无法识别当前电源计划。'
        PlanValuesMissing = '无法读取 {0} 的接通电源和使用电池时的设置。'
        NewerValue = '已保留 {1} 较新的 {0} 设置。'
        Restored = '已撤销计时期间的临时设置，保留较新的设置。'
        LidAlreadyRunning = '计时已在运行。可在原窗口按回车停止。若从托盘启动，请使用托盘菜单。'
        NoBackup = '没有可还原的电源设置。'
        LidArmFailed = '无法准备登录恢复程序，计时未启动。'
        LidRestoreFailed = '未能确认电源设置已经恢复。请检查原电源计划，并运行 Keep-Lid-Awake.cmd -Restore 重试。'
        LidPlanChanged = '启动时电源计划发生变化，已取消计时。'
        LidPrompt = '笔记本电脑需要保持唤醒多少分钟？[30]'
        LidInvalidDuration = '请输入 0.1 到 1440 之间的分钟数。'
        LidRequestRejected = 'Windows 拒绝了保持系统唤醒的请求。'
        LidUntil = '笔记本电脑在开盖或合盖时均保持唤醒，直到 {0:HH:mm:ss}。屏幕关闭时间不变。'
        LidStopHelp = '请保持此窗口打开。按回车可提前还原设置。'
        ScreenPrompt = '屏幕需要保持亮屏多少分钟？[{0}]'
        ScreenInvalidDuration = '请输入 1 到 1440 之间的整数。'
        ScreenRequestRejected = 'Windows 拒绝了保持亮屏的请求。'
        ScreenUntil = '屏幕将保持开启至 {0:yyyy-MM-dd HH:mm:ss}（本地时间）。'
        ScreenStopHelp = '关闭此窗口可提前停止计时。'
    }
    'zh-TW' = @{
        Language = '語言'
        Lid = '闔蓋時防止睡眠'
        Screen = '保持螢幕開啟'
        Minutes = '{0} 分鐘'
        CustomDuration = '自訂時長…'
        HourBox = '小時'
        MinuteBox = '分鐘'
        StartTimer = '開始'
        Cancel = '取消'
        DurationRange = '合計 1 至 1440 分鐘，可只填其中一項。'
        DurationPreview = '共 {0} 分鐘  ·  預計 {1} 結束'
        Stop = '停止'
        StopAll = '全部停止'
        Exit = '停止並結束'
        ActiveCount = 'Agent Power Tools · {0} 項計時進行中'
        TimerFailed = '「{0}」已結束，結束代碼為 {1}。請檢查電源設定。'
        TimerEarly = '「{0}」提前結束。請確認是否已有計時在執行。'
        TimerActive = '「{0}」的計時仍在進行中。請先停止再重新啟動。'
        TimerStartFailed = '無法啟動「{0}」。{1}'
        SaveLanguageFailed = '無法儲存語言設定。{0}'
        PowerCfgFailed = 'powercfg {0} 執行失敗。{1}'
        ActiveSchemeMissing = '無法辨識使用中的電源計畫。'
        PlanValuesMissing = '無法讀取 {0} 在接上電源及使用電池時的設定。'
        NewerValue = '已保留 {1} 較新的 {0} 設定。'
        Restored = '已移除計時期間的暫時設定，保留較新的設定。'
        LidAlreadyRunning = '計時已在進行中。可在原視窗按 Enter 停止。若從通知區域啟動，請使用該處的選單。'
        NoBackup = '沒有已儲存的電源設定可供還原。'
        LidArmFailed = '無法準備登入還原程式，計時未啟動。'
        LidRestoreFailed = '無法確認電源設定已還原。請檢查原電源計畫，並執行 Keep-Lid-Awake.cmd -Restore 重試。'
        LidPlanChanged = '啟動時電源計畫有變更，已取消計時。'
        LidPrompt = '筆電要保持喚醒幾分鐘？[30]'
        LidInvalidDuration = '請輸入 0.1 至 1440 之間的分鐘數。'
        LidRequestRejected = 'Windows 拒絕了保持系統喚醒的要求。'
        LidUntil = '筆電開蓋或闔蓋時皆會保持喚醒至 {0:HH:mm:ss}。關閉螢幕的等待時間維持原設定。'
        LidStopHelp = '請保持此視窗開啟。按 Enter 可提早還原設定。'
        ScreenPrompt = '螢幕要保持開啟幾分鐘？[{0}]'
        ScreenInvalidDuration = '請輸入 1 至 1440 之間的整數。'
        ScreenRequestRejected = 'Windows 拒絕了保持螢幕開啟的要求。'
        ScreenUntil = '螢幕將保持開啟至 {0:yyyy-MM-dd HH:mm:ss}（本機時間）。'
        ScreenStopHelp = '關閉此視窗可提早停止計時。'
    }
}

$powerToolsLanguageFile = Join-Path $env:LOCALAPPDATA 'AgentPowerTools\language.txt'

function Get-PowerToolsLanguage {
    param(
        [string]$Path = $powerToolsLanguageFile,
        [string]$Culture = (Get-UserInterfaceLanguage)
    )

    try {
        $saved = [IO.File]::ReadAllText($Path).Trim()
        if ($powerToolsLanguages.Contains($saved)) { return $saved }
    } catch [IO.IOException] {
    } catch [UnauthorizedAccessException] {
    }

    if ($Culture -match '^zh-(TW|HK|MO|Hant)(-|$)') { return 'zh-TW' }
    if ($Culture -match '^zh($|-)') { return 'zh-CN' }
    'en'
}

function Save-PowerToolsLanguage {
    param(
        [ValidateSet('en','zh-CN','zh-TW')]
        [string]$Language,
        [string]$Path = $powerToolsLanguageFile
    )

    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    $temp = "$Path.$([Guid]::NewGuid()).tmp"
    try {
        [IO.File]::WriteAllText($temp, $Language)
        if ([IO.File]::Exists($Path)) {
            [IO.File]::Replace($temp, $Path, [NullString]::Value)
        } else {
            [IO.File]::Move($temp, $Path)
        }
    } finally {
        [IO.File]::Delete($temp)
    }
}

function Get-PowerToolsText {
    param([string]$Key)
    $powerToolsMessages[$powerToolsLanguage][$Key]
}
