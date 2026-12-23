# Exercise real child processes and mutexes using a temporary plan and startup folder.
# No real powercfg invocation, execution-state request or Startup entry.
$ErrorActionPreference='Stop'
$unique=[guid]::NewGuid().ToString('N')
$box=Join-Path ([IO.Path]::GetTempPath()) ('Lid timer test '+$unique)
[void][IO.Directory]::CreateDirectory($box)
$hostPath=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$link=Join-Path $box 'fixture.lnk'
$backup=Join-Path $box 'Keep-Lid-Awake-state.json'
$planFile=Join-Path $box 'test-plan.txt'
$timer=Join-Path $box 'Keep-Lid-Awake.ps1'
$helper=Join-Path $box 'Lid-Recovery.ps1'
$mock=@'
function Invoke-PowerCfg {
    $file=Join-Path $env:LOCALAPPDATA 'test-plan.txt'
    if(!(Test-Path -LiteralPath $file)){throw 'No fixture'}
    $verb,$scheme,$group,$setting,$value=$args
    if($verb -eq '/getactivescheme'){return 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'}
    if($verb -eq '/setactive' -and $scheme -eq 'SCHEME_CURRENT'){return}
    if($scheme -ne 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee'){throw 'Not a fixture'}
    $pair=if($setting -eq 'LIDACTION'){0}elseif($setting -eq 'STANDBYIDLE'){2}else{throw 'Unexpected change'}
    $vals=[int[]]([IO.File]::ReadAllText($file).Split(','))
    if($verb -eq '/qh'){
        'AC 0x{0:x8}' -f $vals[$pair]
        'DC 0x{0:x8}' -f $vals[$pair+1]
    } else {
        if($verb -eq '/setdcvalueindex'){$pair++}elseif($verb -ne '/setacvalueindex'){throw 'Unexpected change'}
        $vals[$pair]=$value
        [IO.File]::WriteAllText($file,($vals -join ','))
    }
}
'@
function Start-Fixture([string]$options){
    $psi=[Diagnostics.ProcessStartInfo]::new($hostPath,$options)
    $psi.UseShellExecute=$false
    $psi.CreateNoWindow=$true
    $psi.RedirectStandardOutput=$true
    $psi.RedirectStandardError=$true
    $psi.WorkingDirectory=$box
    $psi.EnvironmentVariables['LOCALAPPDATA']=$box
    [Diagnostics.Process]::Start($psi)
}
function Wait-Condition([scriptblock]$predicate,[string]$label){
    $clock=[Diagnostics.Stopwatch]::StartNew()
    do{
        if(&$predicate){return}
        Start-Sleep -Milliseconds 120
    }while($clock.ElapsedMilliseconds -lt 18000)
    throw "Timeout $label"
}
function Plan-Is([string]$expected){
    try{return [IO.File]::ReadAllText($planFile) -eq $expected}catch{return $false}
}
function Start-Session([string]$duration){
    [IO.File]::WriteAllText($planFile,'1,1,600,360')
    $p=Start-Fixture ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$timer+'" -Minutes '+$duration)
    try { Wait-Condition {
        if($p.HasExited){
            $details=$p.StandardError.ReadToEnd()
            $message=$p.StandardOutput.ReadToEnd()
            throw "Test timer exited before arming. Exit code $($p.ExitCode). $message $details"
        }
        (Plan-Is '0,0,0,0') -and [IO.File]::Exists($link) -and [IO.File]::Exists($backup)
    } 'arming' }
    catch { if(!$p.HasExited){$p.Kill();[void]$p.WaitForExit(6000)};throw }
    $p
}
function Wait-Recovered([string]$name){
    Wait-Condition { (Plan-Is '1,1,600,360') -and ![IO.File]::Exists($backup) -and ![IO.File]::Exists($link) } $name
    # Do not reuse this mock profile until the previous recovery process is gone.
    $watchId=[int][IO.File]::ReadAllText("$box\watcher.id")
    $worker=Get-Process -Id $watchId -ErrorAction SilentlyContinue
    if($worker -and !$worker.WaitForExit(6000)){throw "Old fixture watchdog still running after $name"}
    "PASS $name"
}
try{
    $source=[IO.File]::ReadAllText("$PSScriptRoot\Lid-Recovery.ps1")
    $body=[IO.File]::ReadAllText("$PSScriptRoot\Keep-Lid-Awake.ps1")
    $srcStart=$source.IndexOf('function Invoke-PowerCfg {')
    $srcEnd=$source.IndexOf('function Get-ActiveScheme {')
    if($srcStart -lt 0 -or $srcEnd -le $srcStart){throw 'No isolated power boundary'}
    $source=$source.Substring(0,$srcStart)+$mock+[Environment]::NewLine+$source.Substring($srcEnd)
    $source=$source.Replace("Join-Path ([Environment]::GetFolderPath('Startup')) 'Agent Power Tools - Lid Recovery.lnk'",'Join-Path $env:LOCALAPPDATA ''fixture.lnk''')
    $source=$source.Replace('Global\AgentPowerTools-Lid-',('Global\Fixture-'+$unique+'-')).Replace('Local\Keep-Lid-Awake',('Local\Fixture-'+$unique))
    $source=$source.Replace('System32\powercfg.exe','System32\NonexistentMockPowerProgram.exe')
    $body=$body.Replace('[LidAwakeRequest]::SetThreadExecutionState([uint32]2147483649)','1').Replace('[LidAwakeRequest]::SetThreadExecutionState($previous)','1')
    $body=$body.Replace('$helper=[Diagnostics.Process]::Start($watch)',('$helper=[Diagnostics.Process]::Start($watch)'+[Environment]::NewLine+'            [IO.File]::WriteAllText((Join-Path $env:LOCALAPPDATA ''watcher.id''),[string]$helper.Id)'))
    if($source -match 'powercfg\.exe|GetFolderPath|Local\\Keep-Lid-Awake|Global\\AgentPowerTools-Lid-' -or
       $body -match '::SetThreadExecutionState|powercfg\.exe' -or !$source.Contains('fixture.lnk') -or !$body.Contains('watcher.id')){throw 'Isolation check failed'}
    $utf8=[Text.UTF8Encoding]::new($true)
    [IO.File]::WriteAllText($helper,$source,$utf8)
    [IO.File]::WriteAllText($timer,$body,$utf8)
    Copy-Item -LiteralPath "$PSScriptRoot\Language.ps1" -Destination $box
    $p=Start-Session '0.1'
    $saved=[IO.File]::ReadAllText($backup)
    $command=(New-Object -ComObject WScript.Shell).CreateShortcut($link).Arguments
    $competing=Start-Fixture $command
    if(!$competing.WaitForExit(4500) -or $competing.ExitCode -ne 0 -or $p.HasExited -or
       !(Plan-Is '0,0,0,0') -or [IO.File]::ReadAllText($backup) -cne $saved){throw 'Active owner was disturbed'}
    'PASS sign-in recovery leaves a live timer alone'
    if(!$p.WaitForExit(15000) -or $p.ExitCode -ne 0){throw 'Timer did not exit normally'}
    Wait-Recovered 'normal expiry and cleanup'
    $p=Start-Session '2'
    $p.Kill()
    if(!$p.WaitForExit(6000)){throw 'Test owner did not exit'}
    Wait-Recovered 'abnormal process exit and watchdog'
    $p=Start-Session '2'
    $launched=(New-Object -ComObject WScript.Shell).CreateShortcut($link)
    $command=$launched.Arguments
    $copy=Join-Path $box 'AgentPowerTools\LidRecovery\Lid-Recovery.ps1'
    if($launched.TargetPath -ne $hostPath -or !$command.Contains($copy)){throw 'Wrong sign-in recovery target'}
    $watchId=[int][IO.File]::ReadAllText("$box\watcher.id")
    $watcher=Get-CimInstance Win32_Process -Filter "ProcessId=$watchId"
    if($watcher.ParentProcessId -ne $p.Id -or $watcher.Name -ne 'powershell.exe' -or
       !$watcher.CommandLine.Contains($copy) -or !$watcher.CommandLine.Contains('-WaitForOwner')){throw 'Not our sandbox helper'}
    $child=Get-Process -Id $watchId
    if($child.StartTime -lt $p.StartTime){throw 'Wrong helper lifetime'}
    $child.Kill()
    if(!$child.WaitForExit(6000)){throw 'Test watchdog did not exit'}
    $p.Kill()
    if(!$p.WaitForExit(6000) -or !(Plan-Is '0,0,0,0') -or ![IO.File]::Exists($backup)){throw 'Interrupted timer fixture failed'}
    [IO.File]::Delete($timer)
    [IO.File]::Delete($helper)
    $login=Start-Fixture $command
    if(!$login.WaitForExit(16000) -or $login.ExitCode -ne 0){throw 'Login recovery failed'}
    Wait-Recovered 'simulated reboot or sign-out with original scripts removed'
    # An unavailable watchdog must fail before the first override. Only the
    # sandbox helper is changed here, and no real startup path is involved.
    $broken=$source.Replace('if($WaitForOwner){','if($WaitForOwner){ exit 87;')
    if($broken -ceq $source){throw 'Missing readiness fixture'}
    [IO.File]::WriteAllText($helper,$broken,$utf8)
    [IO.File]::WriteAllText($timer,$body.Replace('$ready.WaitOne(12000)','$ready.WaitOne(2200)'),$utf8)
    $p=Start-Fixture ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$timer+'" -Minutes 0.1')
    if(!$p.WaitForExit(9000) -or !$p.ExitCode -or !(Plan-Is '1,1,600,360') -or
       [IO.File]::Exists($backup) -or [IO.File]::Exists($link)){throw 'Watchdog startup failure left a timer or backup'}
    'PASS a failed helper cannot arm a live timer'
}finally{
    if($p -and !$p.HasExited){$p.Kill();[void]$p.WaitForExit(6000)}
    if([IO.Path]::GetFileName($box) -eq ('Lid timer test '+$unique) -and [IO.Path]::GetDirectoryName($box) -eq [IO.Path]::GetTempPath().TrimEnd('\')){
        Remove-Item -LiteralPath $box -Recurse -Force
    }
}
