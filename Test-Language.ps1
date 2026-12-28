# Called by Tray.ps1 -SelfTest. The tray icon, real timers and tray mutex stay inactive.
$testFolder = Join-Path ([IO.Path]::GetTempPath()) "AgentPowerTools-test-$([Guid]::NewGuid())"
$originalLanguageFile = $powerToolsLanguageFile
$powerToolsLanguageFile = Join-Path $testFolder 'language.txt'
try {
    if ((Get-PowerToolsLanguage -Culture 'en-US') -cne 'en' -or
        (Get-PowerToolsLanguage -Culture 'zh-CN') -cne 'zh-CN' -or
        (Get-PowerToolsLanguage -Culture 'zh-Hant-HK') -cne 'zh-TW' -or
        (Get-PowerToolsLanguage -Culture 'zh-TW') -cne 'zh-TW') {
        throw 'System language fallback failed.'
    }

    $names = @{
        en = @('Language','Keep Lid Awake','Keep Screen On','15 min','Stop','Stop all','Exit and stop')
        'zh-CN' = @('语言','合盖防睡眠','保持亮屏','15 分钟','停止','全部停止','停止并退出')
        'zh-TW' = @('語言','闔蓋時防止睡眠','保持螢幕開啟','15 分鐘','停止','全部停止','停止並結束')
    }
    $active.Lid = @{P=@{HasExited=$false};Until=[DateTime]'2026-01-01T12:34:56'}
    foreach ($language in 'zh-CN','zh-TW','en') {
        $languageItems[$language].PerformClick()
        if ((Get-PowerToolsLanguage -Culture 'ja-JP') -cne $language) {
            throw "Language preference did not persist for $language."
        }
        $expected = $names[$language]
        $customLabel=@{en='Custom duration…';'zh-CN'='自定义时长…';'zh-TW'='自訂時長…'}
        foreach ($mode in 'Lid','Screen') {
            $list=$items[$mode].DropDownItems
            if ($list.Count -ne 7 -or $list[5].Text -cne $customLabel[$language] -or
                !$list[5].Tag.Custom -or $list[6].Text -cne $expected[4] -or
                (@($list[0..4] | ForEach-Object {$_.Tag.Minutes}) -join ',') -ne '15,30,60,120,240') {
                throw "Missing custom duration or changed presets in $mode/$language"
            }
            $dialog=New-DurationDialog $mode
            try {
                $fields=$dialog.Tag
                if ($dialog.Text -cne (Get-PowerToolsText $mode) -or
                    $dialog.AcceptButton.Text -cne (Get-PowerToolsText StartTimer) -or
                    $dialog.CancelButton.DialogResult -ne 'Cancel' -or $dialog.AcceptButton.Enabled) {
                    throw "Invalid initial dialog for $mode/$language"
                }
                foreach($case in @(
                    @('1','30',90),@('','90',90),@('0','1',1),@('2','',120),
                    @('24','0',1440),@('0','1440',1440),@('23','59',1439),@('1','60',120),
                    @('24','1',0),@('0','1441',0),@('25','',0),@('0','0',0),
                    @('','',0),@('','-1',0),@('','0.5',0),@('x','3',0),@('1','1e2',0)
                )) {
                    $fields.HourBox.Text=$case[0]
                    $fields.MinuteBox.Text=$case[1]
                    if ($fields.Total -ne $case[2] -or $dialog.AcceptButton.Enabled -ne [bool]$case[2] -or
                        !$fields.Summary.Text -or ($case[2] -and !$fields.Summary.Text.Contains([string]$case[2]))) {
                        throw "Unexpected duration result for $mode/$language $case"
                    }
                }
            } finally { $dialog.Dispose() }
        }
        if ($languageMenu.Text -cne $expected[0] -or
            $items.Lid.Text -cne ($expected[1] + ' · 12:34:56') -or
            $items.Screen.Text -cne $expected[2] -or
            $items.Screen.DropDownItems[0].Text -cne $expected[3] -or
            $items.Screen.DropDownItems[6].Text -cne $expected[4] -or
            $stopAllItem.Text -cne $expected[5] -or
            $exitItem.Text -cne $expected[6] -or
            $icon.Text -cne ($powerToolsMessages[$language].ActiveCount -f 1)) {
            throw "Tray labels did not update for $language."
        }
        foreach ($key in $languageItems.Keys) {
            if ($languageItems[$key].Checked -ne ($key -eq $language)) {
                throw "Incorrect selected language when testing $language."
            }
        }

        foreach ($scriptName in 'Tray.ps1','Keep-Lid-Awake.ps1','Keep-Screen-On.ps1') {
            $tokens = $null
            $errors = $null
            $ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot $scriptName),[ref]$tokens,[ref]$errors)
            if ($errors) { throw ($errors -join [Environment]::NewLine) }
            $messages = $ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.CommandAst] -and
                $node.GetCommandName() -eq 'Get-PowerToolsText' -and
                $node.CommandElements[1] -is [Management.Automation.Language.StringConstantExpressionAst]
            },$true)
            foreach ($message in $messages) {
                $key = $message.CommandElements[1].Value
                if (!(Get-PowerToolsText $key)) { throw "Missing $key text for $language." }
            }
        }
        if (((Get-PowerToolsText ScreenPrompt) -f 23) -notmatch '23') {
            throw "Standalone prompt did not display its duration for $language."
        }
    }
    # Exercise the real menu dispatch without starting either power helper.
    $active.Clear()
    $probe=@{Calls=0; Starts=0; Value=0; Mode=''; Duration=0}
    function Read-CustomDuration($key) {
        $probe.Calls++
        if ($probe.Value) { return $probe.Value }
    }
    function Start-TimerJob($key,$minutes) {
        $probe.Starts++
        $probe.Mode=$key
        $probe.Duration=$minutes
    }
    function Notice($text) { $probe.Message=$text }
    foreach ($mode in 'Lid','Screen') {
        $probe.Value=0
        $probe.Starts=0
        $items[$mode].DropDownItems[5].PerformClick()
        if ($probe.Starts) { throw "Cancel started a timer for $mode" }
        $probe.Value=97
        $items[$mode].DropDownItems[5].PerformClick()
        if ($probe.Starts -ne 1 -or $probe.Mode -ne $mode -or $probe.Duration -ne 97) {
            throw "Custom duration not forwarded to $mode"
        }
        $items[$mode].DropDownItems[0].PerformClick()
        if ($probe.Starts -ne 2 -or $probe.Mode -ne $mode -or $probe.Duration -ne 15) {
            throw "Preset changed for $mode"
        }
        $active[$mode]=@{P=@{HasExited=$false};Until=(Get-Date).AddMinutes(15)}
        $before=$probe.Calls
        $items[$mode].DropDownItems[5].PerformClick()
        if ($probe.Calls -ne $before -or $probe.Starts -ne 2 -or !$probe.Message) {
            throw "Active $mode timer was replaced"
        }
        $active.Clear()
    }
    'PASS custom durations, validation, cancellation, active timer protection and presets for both timer menus'
    [IO.File]::WriteAllText($powerToolsLanguageFile,'unsupported')
    if ((Get-PowerToolsLanguage -Culture 'zh-TW') -cne 'zh-TW') {
        throw 'Invalid saved language did not fall back to Windows language.'
    }
    'PASS language persistence, immediate tray update, active status and standalone message coverage for all three languages'
} finally {
    $active.Clear()
    $powerToolsLanguageFile = $originalLanguageFile
    [IO.File]::Delete((Join-Path $testFolder 'language.txt'))
    if ([IO.Directory]::Exists($testFolder)) { [IO.Directory]::Delete($testFolder) }
}
