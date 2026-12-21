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
        if ($languageMenu.Text -cne $expected[0] -or
            $items.Lid.Text -cne ($expected[1] + ' · 12:34:56') -or
            $items.Screen.Text -cne $expected[2] -or
            $items.Screen.DropDownItems[0].Text -cne $expected[3] -or
            $items.Screen.DropDownItems[5].Text -cne $expected[4] -or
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
