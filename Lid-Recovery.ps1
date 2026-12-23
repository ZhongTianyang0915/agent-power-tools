# Standalone recovery only. Dot-source for the timer; a sign-in launch never starts a timer.
param([string]$ForSession, [switch]$WaitForOwner)
$ErrorActionPreference='Stop'
$stateFile=Join-Path $env:LOCALAPPDATA 'Keep-Lid-Awake-state.json'
$recoveryRoot=Join-Path $env:LOCALAPPDATA 'AgentPowerTools\LidRecovery'
$recoverySource=$PSCommandPath
$startupLink=Join-Path ([Environment]::GetFolderPath('Startup')) 'Agent Power Tools - Lid Recovery.lnk'
$recoveryHost=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$powercfg=Join-Path $env:SystemRoot 'System32\powercfg.exe'
$ownerName='Global\AgentPowerTools-Lid-'+[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$compatName='Local\Keep-Lid-Awake'

function Enter-LidLock([int]$timeout) {
    $locks=@()
    $ok=$false
    try {
        foreach($name in $ownerName,$compatName){
            $m=[Threading.Mutex]::new($false,$name)
            try { $acquired=$m.WaitOne($timeout) }
            catch [Threading.AbandonedMutexException] { $acquired=$true }
            catch { $m.Dispose(); throw }
            if(!$acquired){$m.Dispose();return}
            $locks+=$m
        }
        $ok=$true
        $locks
    } finally { if(!$ok){Exit-LidLock $locks} }
}
function Exit-LidLock($locks) {
    foreach($m in $locks){$m.ReleaseMutex();$m.Dispose()}
}
function Invoke-PowerCfg {
    $output=& $powercfg @args 2>&1
    if($LASTEXITCODE -ne 0){throw "powercfg $($args[0]) failed ($LASTEXITCODE)."}
    $output
}
function Get-ActiveScheme {
    $m=[regex]::Match(((Invoke-PowerCfg /getactivescheme) -join ' '),'[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}')
    if(!$m.Success){throw 'No active scheme.'}
    $m.Value
}
function Get-PlanValues($scheme,$group,$setting) {
    $lines=(Invoke-PowerCfg /qh $scheme $group $setting | Where-Object {$_.Trim()} | Select-Object -Last 2) -join [Environment]::NewLine
    $values=[regex]::Matches($lines,'(?m)0x([0-9a-fA-F]+)[ \t\r]*$')
    if($values.Count -ne 2){throw "Cannot read $setting."}
    foreach($v in $values){[Convert]::ToUInt32($v.Groups[1].Value,16)}
}
function Update-Plan($scheme) {
    # Do not reselect the old GUID if the user switches plans during this call.
    if((Get-ActiveScheme) -eq $scheme){Invoke-PowerCfg /setactive SCHEME_CURRENT | Out-Null}
}
function Get-LidArguments([guid]$id) {
    $path=Join-Path $recoveryRoot 'Lid-Recovery.ps1'
    '-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File "{0}" -ForSession {1}' -f $path,$id.ToString()
}
function Test-LidLink([guid]$id) {
    if(![IO.File]::Exists($startupLink)){return $false}
    $ln=(New-Object -ComObject WScript.Shell).CreateShortcut($startupLink)
    return $ln.TargetPath -eq $recoveryHost -and $ln.Arguments -ceq (Get-LidArguments $id)
}
function Remove-LidRecovery([guid]$id) {
    if(Test-LidLink $id){[IO.File]::Delete($startupLink)}
}
function Get-LidDigest([string]$path) {
    $hash=[Security.Cryptography.SHA256]::Create()
    try{return [BitConverter]::ToString($hash.ComputeHash([IO.File]::ReadAllBytes($path)))}
    finally{$hash.Dispose()}
}
function Enable-LidRecovery([guid]$id) {
    if($id -eq [guid]::Empty){throw 'Missing recovery session.'}
    $shell=New-Object -ComObject WScript.Shell
    if([IO.File]::Exists($startupLink)){
        $prior=$shell.CreateShortcut($startupLink)
        $other=[guid]::Empty
        if(![guid]::TryParse(($prior.Arguments -split ' ')[-1],[ref]$other) -or !(Test-LidLink $other)){
            throw 'The recovery shortcut name is already in use.'
        }
    }
    [void][IO.Directory]::CreateDirectory($recoveryRoot)
    $worker=Join-Path $recoveryRoot 'Lid-Recovery.ps1'
    $temp=Join-Path $recoveryRoot ($id.ToString()+'.tmp')
    try{
        [IO.File]::Copy($recoverySource,$temp,$false)
        if([IO.File]::Exists($worker)){[IO.File]::Replace($temp,$worker,[NullString]::Value)}
        else{[IO.File]::Move($temp,$worker)}
    }finally{[IO.File]::Delete($temp)}
    if((Get-LidDigest $worker) -ne (Get-LidDigest $recoverySource)){throw 'Recovery copy failed.'}
    $ln=$shell.CreateShortcut($startupLink)
    $ln.TargetPath=$recoveryHost
    $ln.Arguments=Get-LidArguments $id
    $ln.WorkingDirectory=$recoveryRoot
    $ln.Description='Restore a pending Keep Lid Awake session on sign-in.'
    $ln.WindowStyle=7
    $ln.Save()
    if(!(Test-LidLink $id)){throw 'Recovery shortcut verification failed.'}
    return $worker
}
function Read-LidSnapshot {
    $data=[IO.File]::ReadAllText($stateFile) | ConvertFrom-Json
    if(!$data -or $data -is [array] -or !($data.Session -is [string]) -or !($data.Scheme -is [string]) -or
        [guid]$data.Session -eq [guid]::Empty -or [guid]$data.Scheme -eq [guid]::Empty){throw 'Invalid recovery snapshot.'}
    foreach($key in 'Ac','Dc','IdleAc','IdleDc'){
        $n=$data.$key
        if(($n -isnot [int] -and $n -isnot [long]) -or $n -lt 0 -or $n -gt [uint32]::MaxValue -or
           ($key -notlike 'Idle*' -and $n -gt 3)){throw 'Incomplete recovery snapshot.'}
    }
    if(!$data.PSObject.Properties['Pending']){
        # Versions through 1.2 saved all four originals without progress markers.
        $data|Add-Member -NotePropertyName Pending -NotePropertyValue @('Ac','Dc','IdleAc','IdleDc')
    }
    if(!$data.PSObject.Properties['NeedsApply']){
        $data|Add-Member -NotePropertyName NeedsApply -NotePropertyValue $true
    }
    if($data.Pending -isnot [array] -or $data.NeedsApply -isnot [bool] -or $data.Pending.Count -gt 4){
        throw 'Invalid recovery progress.'
    }
    foreach($field in $data.Pending){
        if($field -isnot [string] -or $field -cnotin 'Ac','Dc','IdleAc','IdleDc'){throw 'Invalid recovery field.'}
    }
    $data
}
function Save-LidProgress($record) {
    $temp=$stateFile+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        if([guid](Read-LidSnapshot).Session -ne [guid]$record.Session){throw 'Session changed.'}
        [IO.File]::WriteAllText($temp,($record|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
        [IO.File]::Replace($temp,$stateFile,[NullString]::Value)
    }finally{[IO.File]::Delete($temp)}
}
function Restore-LidSnapshot([guid]$id) {
    # Caller holds both locks until cleanup. A stale watcher must never touch a newer session.
    if(![IO.File]::Exists($stateFile)){Remove-LidRecovery $id;return}
    $saved=Read-LidSnapshot
    if([guid]$saved.Session -ne $id){return}
    $scheme=([guid]$saved.Scheme).ToString()
    $failures=@()
    foreach($item in @(
        @('SUB_BUTTONS','LIDACTION',0,'Ac'),@('SUB_BUTTONS','LIDACTION',1,'Dc'),
        @('SUB_SLEEP','STANDBYIDLE',0,'IdleAc'),@('SUB_SLEEP','STANDBYIDLE',1,'IdleDc')
    )){
        $group,$setting,$i,$field=$item
        if($field -notin $saved.Pending){continue}
        try{
            $original=[uint32]$saved.$field
            $values=Get-PlanValues $scheme $group $setting
            if($values[$i] -eq 0 -and $original -ne 0){
                $verb=if($i -eq 0){'/setacvalueindex'}else{'/setdcvalueindex'}
                Invoke-PowerCfg $verb $scheme $group $setting $original | Out-Null
                if((Get-PlanValues $scheme $group $setting)[$i] -ne $original){throw 'Power setting readback failed.'}
                $saved.NeedsApply=$true
            }
            # Commit progress before another field can fail. A retry may apply
            # the plan again but must never revert a later edit to this field.
            $saved.Pending=@($saved.Pending | Where-Object {$_ -ne $field})
            Save-LidProgress $saved
        }catch{$failures+=$field}
    }
    if($saved.NeedsApply){Update-Plan $scheme}
    if($failures.Count){throw ('Restore pending: '+($failures -join ', '))}
    $final=Read-LidSnapshot
    if([guid]$final.Session -ne $id -or $final.Pending.Count){throw 'Recovery incomplete.'}
    [IO.File]::Delete($stateFile)
    Remove-LidRecovery $id
}
function Invoke-LidRecovery([guid]$id,[switch]$Wait) {
    if($id -eq [guid]::Empty){throw 'Missing recovery session.'}
    foreach($seconds in 0,3,12,60,300){
        if($seconds){Start-Sleep -Seconds $seconds}
        $timeout=if($Wait -and !$seconds){-1}else{0}
        $locks=@(Enter-LidLock $timeout)
        if(!$locks.Count){return}
        try{
            Restore-LidSnapshot $id
            return
        }catch{
            if($seconds -eq 300){throw}
        }finally{Exit-LidLock $locks}
    }
}
if($MyInvocation.InvocationName -ne '.'){
    if(!$ForSession){throw 'The recovery helper requires a session.'}
    if($WaitForOwner){
        $event=[Threading.EventWaitHandle]::OpenExisting("Local\LidWatchReady-$ForSession")
        try{[void]$event.Set()}finally{$event.Dispose()}
    }
    Invoke-LidRecovery ([guid]$ForSession) -Wait:$WaitForOwner
}
