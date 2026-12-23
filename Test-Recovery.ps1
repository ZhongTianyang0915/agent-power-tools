# Offline tests. All power operations are replaced with an in-memory plan.
$ErrorActionPreference='Stop'
$folder=Join-Path ([IO.Path]::GetTempPath()) ('LidTest-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($folder)
function Assert-Check($ok,$name){
    if(!$ok){throw "FAIL $name"}
    $script:checks++
}
$checks=0
$helper=Join-Path $PSScriptRoot 'Lid-Recovery.ps1'
$synthetic=[guid]::NewGuid().ToString()
$wrong=[guid]::NewGuid().ToString()
$scheme=[guid]::NewGuid().ToString()
try{
    if(!(Test-Path -LiteralPath $helper)){throw 'FAIL no independent sign-in recovery entry'}
    . $helper
    $stateFile=Join-Path $folder 'test.json'
    $recoveryRoot=Join-Path $folder 'copy'
    $startupLink=Join-Path $folder 'fixture.lnk'
    $ownerName='Local\LidTest-'+[guid]::NewGuid()
    $compatName='Local\LidTestCompat-'+[guid]::NewGuid()
    function Get-ActiveScheme {return $script:plan.Active}
    function Invoke-PowerCfg {
        $verb,$target,$group,$setting,$value=$args
        if($verb -eq '/setactive'){
            if($target -ne 'SCHEME_CURRENT'){throw 'Attempted to force the saved plan'}
            if($plan.ThrowApply){throw 'Simulated apply failure'}
            $plan.Applied++
            return
        }
        if($target -ne $scheme){throw 'Wrong scheme'}
        $i=if($group -eq 'SUB_BUTTONS' -and $setting -eq 'LIDACTION'){0}
           elseif($group -eq 'SUB_SLEEP' -and $setting -eq 'STANDBYIDLE'){2}
           else{throw 'Unexpected setting'}
        if($verb -eq '/qh'){
            if($plan.FailRead -eq $i){throw 'Simulated read failure'}
            'bounds 0x0000ffff'
            'AC 0x{0:x8}' -f $plan.Values[$i]
            'DC 0x{0:x8}' -f $plan.Values[$i+1]
            return
        }
        if($verb -eq '/setdcvalueindex'){$i++}
        elseif($verb -ne '/setacvalueindex'){throw 'Unexpected verb'}
        if($i -eq $plan.FailWrite){throw 'Simulated write failure'}
        if($i -eq $plan.IgnoreWrite){return}
        $plan.Values[$i]=[int]$value
        $plan.Writes++
    }
    function Reset-Fixture {
        $script:plan=@{Active=$scheme;Values=@(0,0,0,0);Applied=0;Writes=0;FailWrite=-1;FailRead=-1;IgnoreWrite=-1;ThrowApply=$false}
        $record=@{Session=$synthetic;Scheme=$scheme;Ac=1;Dc=2;IdleAc=480;IdleDc=240}
        [IO.File]::WriteAllText($stateFile,($record|ConvertTo-Json))
    }
    function Must-Fail([string]$reason){
        $failed=$false
        try{[void](Restore-LidSnapshot $synthetic)}catch{$failed=$true}
        Assert-Check ($failed -and [IO.File]::Exists($stateFile)) $reason
    }
    $old=@(1,2,480,240)
    $user=@(3,1,900,120)
    for($mask=0;$mask -lt 16;$mask++){
        Reset-Fixture
        $desired=$old.Clone()
        for($j=0;$j -lt 4;$j++){if($mask -band (1 -shl $j)){$plan.Values[$j]=$user[$j];$desired[$j]=$user[$j]}}
        [void](Restore-LidSnapshot $synthetic)
        Assert-Check (($plan.Values -join ',') -eq ($desired -join ',') -and ![IO.File]::Exists($stateFile)) "keep newer settings $mask"
    }
    foreach($n in 0..4){
        Reset-Fixture
        for($j=$n;$j -lt 4;$j++){$plan.Values[$j]=$old[$j]}
        [void](Restore-LidSnapshot $synthetic)
        Assert-Check (($plan.Values -join ',') -eq ($old -join ',') -and $plan.Writes -eq $n) "crash after $n changes"
    }
    Reset-Fixture
    [void](Restore-LidSnapshot $wrong)
    Assert-Check ($plan.Writes -eq 0 -and [IO.File]::Exists($stateFile)) 'different session left alone'
    $plan.Active=$wrong
    [void](Restore-LidSnapshot $synthetic)
    Assert-Check ($plan.Applied -eq 0 -and $plan.Writes -eq 4) 'leave the newly selected scheme active'
    Reset-Fixture
    $plan.IgnoreWrite=2
    Must-Fail 'false-success write keeps backup'
    Assert-Check ($plan.Values[3] -eq 240) 'independent settings still recovered'
    $plan.Values[3]=0
    $plan.IgnoreWrite=-1
    [void](Restore-LidSnapshot $synthetic)
    Assert-Check ($plan.Values[2] -eq 480 -and ![IO.File]::Exists($stateFile)) 'retry succeeds'
    Assert-Check ($plan.Values[3] -eq 0) 'retry leaves completed fields alone'
    Reset-Fixture
    $partial=Read-LidSnapshot
    $partial.Pending=@('IdleAc')
    [IO.File]::WriteAllText($stateFile,($partial|ConvertTo-Json))
    [void](Restore-LidSnapshot $synthetic)
    Assert-Check (($plan.Values -join ',') -eq '0,0,480,0') 'do not undo user zero on a field the timer never touched'
    Reset-Fixture
    $plan.ThrowApply=$true
    Must-Fail 'apply failure retains backup'
    $plan.ThrowApply=$false
    $plan.Values[0]=0
    [void](Restore-LidSnapshot $synthetic)
    Assert-Check ($plan.Applied -eq 1 -and $plan.Values[0] -eq 0) 'reapply without rewriting completed fields'
    Reset-Fixture
    $plan.FailWrite=0
    Must-Fail 'write error'
    Assert-Check (($plan.Values -join ',') -eq '0,2,480,240') 'write failure isolated'
    Assert-Check (((Read-LidSnapshot).Pending -join ',') -eq 'Ac') 'only the failed item remains pending'
    $plan.FailWrite=-1
    $plan.Values[0]=3
    [void](Restore-LidSnapshot $synthetic)
    Assert-Check ($plan.Values[0] -eq 3 -and ![IO.File]::Exists($stateFile)) 'newer nonzero value during retry wins'
    Reset-Fixture
    $plan.FailRead=0
    Must-Fail 'read error'
    Assert-Check (($plan.Values -join ',') -eq '0,0,480,240') 'unreadable lid pair does not block idle restoration'
    Reset-Fixture
    [IO.File]::WriteAllText($stateFile,'{}')
    Must-Fail 'refuse invalid snapshot'
    Assert-Check ($plan.Writes -eq 0) 'corrupt file does not cause writes'
    Reset-Fixture
    $command=Enable-LidRecovery $synthetic
    Assert-Check ([IO.File]::Exists($startupLink) -and [IO.File]::Exists($command)) 'sign-in shortcut with stable copy in sandbox'
    $ws=New-Object -ComObject WScript.Shell
    $sc=$ws.CreateShortcut($startupLink)
    Assert-Check ($sc.Arguments.Contains($synthetic) -and $sc.Arguments.Contains($command) -and $sc.Arguments -notlike '*-Minutes*') 'sign-in is recovery only'
    Remove-LidRecovery $wrong
    Assert-Check ([IO.File]::Exists($startupLink)) 'old worker cannot remove new shortcut'
    Invoke-LidRecovery $synthetic
    Assert-Check ($plan.Writes -eq 4 -and ![IO.File]::Exists($startupLink) -and ![IO.File]::Exists($stateFile)) 'login recovery and disarm'
    Invoke-LidRecovery $synthetic
    Assert-Check ($plan.Writes -eq 4) 'idempotent replay'
    Reset-Fixture
    [void](Enable-LidRecovery $synthetic)
    $plan.FailWrite=1
    Must-Fail 'failed restore remains armed'
    Assert-Check ((Test-LidLink $synthetic) -and ((Read-LidSnapshot).Pending -join ',') -eq 'Dc') 'correct retry entry survived'
    $plan.FailWrite=-1
    Invoke-LidRecovery $synthetic
    Assert-Check (!(Test-Path -LiteralPath $startupLink) -and !(Test-Path -LiteralPath $stateFile)) 'successful retry disarmed'
    $otherLink=$ws.CreateShortcut($startupLink)
    $otherLink.TargetPath=$recoveryHost
    $otherLink.Arguments='-NoProfile -File "Unrelated.ps1"'
    $otherLink.Save()
    $unchanged=Get-LidDigest $startupLink
    $blocked=$false
    try{[void](Enable-LidRecovery $synthetic)}catch{$blocked=$true}
    Remove-LidRecovery $synthetic
    Assert-Check ($blocked -and (Get-LidDigest $startupLink) -eq $unchanged) 'an unrelated link is never replaced or removed'
    "PASS $checks offline lid recovery checks"
}finally{
    if([IO.Path]::GetFileName($folder) -match '^LidTest-[a-f0-9]{32}$' -and [IO.Path]::GetDirectoryName($folder) -eq [IO.Path]::GetTempPath().TrimEnd('\')){
        Remove-Item -LiteralPath $folder -Recurse -Force
    }
}
