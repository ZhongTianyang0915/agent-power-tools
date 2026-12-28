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
            $item.Text=if ($item.Tag.Custom) {
                Get-PowerToolsText CustomDuration
            } elseif ($item.Tag.Minutes) {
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

function Update-DurationSummary($window) {
    $fields=$window.Tag
    $hours=$fields.HourBox.Text.Trim()
    $minutes=$fields.MinuteBox.Text.Trim()
    $total=0
    if ($hours -match '^[0-9]{0,2}$' -and $minutes -match '^[0-9]{0,4}$') {
        $total=60*[int]$hours+[int]$minutes
    }
    if ($total -lt 1 -or $total -gt 1440) { $total=0 }
    $fields.Total=$total
    $window.AcceptButton.Enabled=($total -gt 0)
    if ($total) {
        $end=(Get-Date).AddMinutes($total)
        $fields.Summary.ForeColor=[Drawing.SystemColors]::HotTrack
        $fields.Summary.Text=(Get-PowerToolsText DurationPreview) -f $total,$end.ToString('MM/dd HH:mm')
    } else {
        $fields.Summary.ForeColor=[Drawing.SystemColors]::WindowText
        $fields.Summary.Text=Get-PowerToolsText DurationRange
    }
}

function New-DurationDialog($key) {
    $window=[Windows.Forms.Form]::new()
    $window.Text=Get-PowerToolsText $key
    $window.Font=[Drawing.SystemFonts]::MessageBoxFont
    $window.FormBorderStyle='FixedDialog'
    $window.MaximizeBox=$false
    $window.MinimizeBox=$false
    $window.StartPosition='CenterScreen'
    $window.ShowIcon=$false
    $window.AutoScaleDimensions=[Drawing.SizeF]::new(96,96)
    $window.AutoScaleMode='Dpi'
    $window.ClientSize=[Drawing.Size]::new(364,204)
    $window.SuspendLayout()
    $fields=@{Total=0}
    $window.Tag=$fields
    foreach ($unit in 'HourBox','MinuteBox') {
        $left=if ($unit -eq 'HourBox') {20} else {190}
        $label=[Windows.Forms.Label]::new()
        $label.Text=Get-PowerToolsText $unit
        $label.SetBounds($left,18,154,22)
        $window.Controls.Add($label)
        $box=[Windows.Forms.TextBox]::new()
        $box.Name=$unit
        $box.AccessibleName=$label.Text
        $box.Text='0'
        $box.TextAlign='Center'
        $box.Font=[Drawing.Font]::new($window.Font.FontFamily,15)
        $box.SetBounds($left,42,154,34)
        $box.Add_Enter({param($sender,$eventArgs) $sender.SelectAll()})
        $box.Add_TextChanged({param($sender,$eventArgs) Update-DurationSummary ($sender.FindForm())})
        $fields[$unit]=$box
        $window.Controls.Add($box)
    }
    $summary=[Windows.Forms.Label]::new()
    $summary.SetBounds(20,87,324,48)
    $fields.Summary=$summary
    $window.Controls.Add($summary)
    $start=[Windows.Forms.Button]::new()
    $start.Text=Get-PowerToolsText StartTimer
    $start.DialogResult='OK'
    $start.SetBounds(142,150,96,33)
    $window.Controls.Add($start)
    $window.AcceptButton=$start
    $cancel=[Windows.Forms.Button]::new()
    $cancel.Text=Get-PowerToolsText Cancel
    $cancel.DialogResult='Cancel'
    $cancel.SetBounds(248,150,96,33)
    $window.Controls.Add($cancel)
    $window.CancelButton=$cancel
    $window.ActiveControl=$fields.MinuteBox
    $window.Add_Shown({param($sender,$eventArgs) $sender.Tag.MinuteBox.SelectAll()})
    $window.ResumeLayout($true)
    Update-DurationSummary $window
    return $window
}

function Read-CustomDuration($key) {
    $dialog=New-DurationDialog $key
    $clock=[Windows.Forms.Timer]::new()
    try {
        $clock.Interval=1000
        $clock.Tag=$dialog
        $clock.Add_Tick({param($sender,$eventArgs) Update-DurationSummary $sender.Tag})
        $clock.Start()
        if ($dialog.ShowDialog() -eq [Windows.Forms.DialogResult]::OK) {
            return $dialog.Tag.Total
        }
    } finally {
        $clock.Dispose()
        $dialog.Dispose()
    }
}

function Start-CustomTimer($key) {
    Check-Timers
    if ($active.ContainsKey($key)) {
        Notice ((Get-PowerToolsText TimerActive) -f (Get-PowerToolsText $key))
        return
    }
    $duration=Read-CustomDuration $key
    if ($duration) { Start-TimerJob $key $duration }
}

function Start-TimerJob($key,[ValidateRange(1,1440)][int]$minutes) {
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
    $custom=$group.DropDownItems.Add('')
    $custom.Tag=@{Key=$key;Custom=$true}
    $custom.Add_Click({param($sender,$eventArgs)
        try { Start-CustomTimer $sender.Tag.Key }
        catch { Notice ((Get-PowerToolsText TimerStartFailed) -f (Get-PowerToolsText $sender.Tag.Key),$_.Exception.Message) }
    })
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
