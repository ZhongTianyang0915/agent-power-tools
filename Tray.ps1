param([switch]$SelfTest)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$owned=$false
$mutex=New-Object Threading.Mutex($true,'Local\PowerToolsTimerTray',[ref]$owned)
if(!$owned){$mutex.Dispose();return}
$active=@{}
$base=$PSScriptRoot
$icon=New-Object Windows.Forms.NotifyIcon
$icon.Icon=[Drawing.SystemIcons]::Information
$icon.Text='Agent Power Tools'
$menu=New-Object Windows.Forms.ContextMenuStrip
$icon.ContextMenuStrip=$menu
$labels=@{Lid='Keep Lid Awake  合盖防睡眠';Screen='Keep Screen On  保持亮屏'}
$items=@{}
function Notice($text){
    if($SelfTest){Write-Output $text;return}
    $icon.ShowBalloonTip(3500,'Agent Power Tools',$text,[Windows.Forms.ToolTipIcon]::Info)
}
function Check-Timers{
    foreach($key in @($active.Keys)){
        $job=$active[$key]
        if($job.P.HasExited){
            $code=$job.P.ExitCode
            $job.Signal.Dispose();$job.P.Dispose();$active.Remove($key)
            $items[$key].Text=$labels[$key]
            if($code){Notice "Check $key timer. Exit $code. 请检查电源设置。"}
            elseif(!$job.Stopping -and $job.Until -gt (Get-Date).AddSeconds(4)){Notice 'Timer ended early. Check other timers. 请检查是否已有计时。'}
            continue
        }
        $items[$key].Text=$labels[$key]+' · '+$job.Until.ToString('HH:mm:ss')
    }
    $icon.Text="Agent Power Tools  ·  $($active.Count) active"
}
function Start-TimerJob($key,[int]$minutes){
    Check-Timers
    if($active.ContainsKey($key)){Notice 'Already active. Stop this timer first. 请先停止当前计时。';return}
    $file=if($key -eq 'Lid'){'Keep-Lid-Awake.ps1'}else{'Keep-Screen-On.ps1'}
    $id=[guid]::NewGuid()
    $signal=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::ManualReset,"Local\AgentPower-$id")
    try{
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
    }catch{$signal.Dispose();throw}
}
function Stop-TimerJob($key){
    if($active.ContainsKey($key)){
        $active[$key].Stopping=$true
        [void]$active[$key].Signal.Set()
    }
}
function Stop-AllTimers{
    foreach($key in @($active.Keys)){Stop-TimerJob $key}
    foreach($job in @($active.Values)){[void]$job.P.WaitForExit(8000)}
    Check-Timers
}
foreach($key in 'Lid','Screen'){
    $group=$menu.Items.Add($labels[$key]);$items[$key]=$group
    foreach($n in 15,30,60,120,240){
        $item=$group.DropDownItems.Add("$n min  分钟");$item.Tag=@{Key=$key;Minutes=$n}
        $item.Add_Click({param($sender,$eventArgs)
            try{Start-TimerJob $sender.Tag.Key $sender.Tag.Minutes}catch{Notice $_.Exception.Message}
        })
    }
    $stop=$group.DropDownItems.Add('Stop  停止');$stop.Tag=$key
    $stop.Add_Click({param($sender,$eventArgs) Stop-TimerJob $sender.Tag})
}
[void]$menu.Items.Add('Stop all  全部停止',$null,{Stop-AllTimers})
[void]$menu.Items.Add('Exit and stop  停止并退出',$null,{[Windows.Forms.Application]::ExitThread()})
$timer=New-Object Windows.Forms.Timer
$timer.Interval=1000
$timer.Add_Tick({Check-Timers})
try{
    if($SelfTest){
        $items.Lid.DropDownItems[0].PerformClick()
        $items.Screen.DropDownItems[0].PerformClick()
        Start-Sleep -Seconds 4
        Check-Timers
        if($active.Count -ne 2){throw 'Timer startup failed'}
        'PASS two active timers'
        $items.Screen.DropDownItems[5].PerformClick()
        if(!$active.Screen.P.WaitForExit(4000)){throw 'Screen stop timed out'}
        Check-Timers
        if($active.Count -ne 1 -or !$active.Lid){throw 'Timer isolation failed'}
        Stop-AllTimers
        if($active.Count -ne 0){throw 'Stop all failed'}
        'PASS isolated screen stop and stop all'
    }else{
        $icon.Visible=$true;$timer.Start()
        [Windows.Forms.Application]::Run()
    }
}finally{
    $timer.Stop();Stop-AllTimers
    $icon.Visible=$false;$icon.Dispose();$menu.Dispose();$timer.Dispose()
    $mutex.ReleaseMutex();$mutex.Dispose()
}
