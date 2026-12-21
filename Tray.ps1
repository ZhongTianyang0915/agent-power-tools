param([switch]$SelfTest)

$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Language.ps1')
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$owned=$false
if (!$SelfTest) {
    $mutex=New-Object Threading.Mutex($true,'Local\PowerToolsTimerTray',[ref]$owned)
    if (!$owned) { $mutex.Dispose(); return }
}
$powerToolsLanguage=if ($SelfTest) { 'en' } else { Get-PowerToolsLanguage }
$active=@{}
$base=$PSScriptRoot
$icon=New-Object Windows.Forms.NotifyIcon
$icon.Icon=[Drawing.SystemIcons]::Information
$menu=New-Object Windows.Forms.ContextMenuStrip
$icon.ContextMenuStrip=$menu
$items=@{}
$languageItems=@{}

function Notice($text) {
    if ($SelfTest) { Write-Output $text; return }
    $icon.ShowBalloonTip(3500,'Agent Power Tools',$text,[Windows.Forms.ToolTipIcon]::Info)
}

function Check-Timers {
    foreach ($key in @($active.Keys)) {
        $job=$active[$key]
        if ($job.P.HasExited) {
            $code=$job.P.ExitCode
            $job.Signal.Dispose()
            $job.P.Dispose()
            $active.Remove($key)
            $items[$key].Text=Get-PowerToolsText $key
            if ($code) { Notice ((Get-PowerToolsText TimerFailed) -f $items[$key].Text,$code) }
            elseif (!$job.Stopping -and $job.Until -gt (Get-Date).AddSeconds(4)) {
                Notice ((Get-PowerToolsText TimerEarly) -f $items[$key].Text)
            }
            continue
        }
        $items[$key].Text=(Get-PowerToolsText $key)+' · '+$job.Until.ToString('HH:mm:ss')
    }
    $icon.Text=(Get-PowerToolsText ActiveCount) -f $active.Count
}

function Update-TrayLanguage {
    foreach ($key in 'Lid','Screen') {
        $group=$items[$key]
        $group.Text=Get-PowerToolsText $key
        foreach ($item in $group.DropDownItems) {
            $item.Text=if ($item.Tag.Minutes) {
                (Get-PowerToolsText Minutes) -f $item.Tag.Minutes
            } else {
                Get-PowerToolsText Stop
            }
        }
    }
    $languageMenu.Text=Get-PowerToolsText Language
    foreach ($key in $languageItems.Keys) {
        $languageItems[$key].Checked=($key -eq $powerToolsLanguage)
    }
    $stopAllItem.Text=Get-PowerToolsText StopAll
    $exitItem.Text=Get-PowerToolsText Exit
    Check-Timers
}

function Start-TimerJob($key,[int]$minutes) {
    Check-Timers
    if ($active.ContainsKey($key)) {
        Notice ((Get-PowerToolsText TimerActive) -f (Get-PowerToolsText $key))
        return
    }
    $file=if ($key -eq 'Lid') {'Keep-Lid-Awake.ps1'} else {'Keep-Screen-On.ps1'}
    $id=[guid]::NewGuid()
    $signal=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::ManualReset,"Local\AgentPower-$id")
    try {
        $argsText='-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+(Join-Path $base $file)+'" -Minutes '+$minutes+' -TraySignal '+$id
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName="$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $start.WorkingDirectory=$base
        $start.Arguments=$argsText
        $start.UseShellExecute=$false
        $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $proc=[Diagnostics.Process]::Start($start)
        $active[$key]=@{P=$proc;Signal=$signal;Until=(Get-Date).AddMinutes($minutes);Stopping=$false}
        Check-Timers
    } catch {
        $signal.Dispose()
        throw
    }
}

function Stop-TimerJob($key) {
    if ($active.ContainsKey($key)) {
        $active[$key].Stopping=$true
        [void]$active[$key].Signal.Set()
    }
}

function Stop-AllTimers {
    foreach ($key in @($active.Keys)) { Stop-TimerJob $key }
    foreach ($job in @($active.Values)) { [void]$job.P.WaitForExit(8000) }
    Check-Timers
}

foreach ($key in 'Lid','Screen') {
    $group=$menu.Items.Add('')
    $items[$key]=$group
    foreach ($n in 15,30,60,120,240) {
        $item=$group.DropDownItems.Add('')
        $item.Tag=@{Key=$key;Minutes=$n}
        $item.Add_Click({param($sender,$eventArgs)
            try { Start-TimerJob $sender.Tag.Key $sender.Tag.Minutes }
            catch { Notice ((Get-PowerToolsText TimerStartFailed) -f (Get-PowerToolsText $sender.Tag.Key),$_.Exception.Message) }
        })
    }
    $stop=$group.DropDownItems.Add('')
    $stop.Tag=@{Key=$key}
    $stop.Add_Click({param($sender,$eventArgs) Stop-TimerJob $sender.Tag.Key})
}

$stopAllItem=$menu.Items.Add('',$null,{Stop-AllTimers})
$exitItem=$menu.Items.Add('',$null,{[Windows.Forms.Application]::ExitThread()})
$languageMenu=$menu.Items.Add('')
foreach ($key in $powerToolsLanguages.Keys) {
    $choice=$languageMenu.DropDownItems.Add($powerToolsLanguages[$key])
    $choice.Tag=$key
    $languageItems[$key]=$choice
    $choice.Add_Click({param($sender,$eventArgs)
        try { Save-PowerToolsLanguage $sender.Tag }
        catch {
            Notice ((Get-PowerToolsText SaveLanguageFailed) -f $_.Exception.Message)
            return
        }
        $script:powerToolsLanguage=$sender.Tag
        Update-TrayLanguage
    })
}

$timer=New-Object Windows.Forms.Timer
$timer.Interval=1000
$timer.Add_Tick({Check-Timers})
try {
    Update-TrayLanguage
    if ($SelfTest) {
        . (Join-Path $PSScriptRoot 'Test-Language.ps1')
    } else {
        $icon.Visible=$true
        $timer.Start()
        [Windows.Forms.Application]::Run()
    }
} finally {
    $timer.Stop()
    if (!$SelfTest) { Stop-AllTimers }
    $icon.Visible=$false
    $icon.Dispose()
    $menu.Dispose()
    $timer.Dispose()
    if ($owned) {
        $mutex.ReleaseMutex()
        $mutex.Dispose()
    }
}
