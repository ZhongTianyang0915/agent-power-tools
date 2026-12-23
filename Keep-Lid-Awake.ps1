param(
    [ValidateRange(0.1, 1440)]
    [double]$Minutes = 30,
    [switch]$Restore,
    [string]$WatchSession,
    [guid]$TraySignal
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Language.ps1')
$powerToolsLanguage = Get-PowerToolsLanguage
. (Join-Path $PSScriptRoot 'Lid-Recovery.ps1')
if ($WatchSession) {
    Invoke-LidRecovery ([guid]$WatchSession) -Wait
    return
}
# A just-finished timer's watcher can briefly hold the lock while disarming.
$locks=@(Enter-LidLock 1500)
if (!$locks.Count) {
    Write-Host (Get-PowerToolsText LidAlreadyRunning)
    return
}
$signal=$null
try {
    if ([IO.File]::Exists($stateFile)) {
        try {
            $stale=Read-LidSnapshot
            Restore-LidSnapshot ([guid]$stale.Session)
            Write-Host (Get-PowerToolsText Restored)
        } catch { throw (Get-PowerToolsText LidRestoreFailed) }
    } elseif ($Restore) {
        Write-Host (Get-PowerToolsText NoBackup)
    }
    if ($Restore) { return }
    if ($PSBoundParameters.Count -eq 0) {
        $duration = Read-Host (Get-PowerToolsText LidPrompt)
        if ($duration -ne '') {
            if (![double]::TryParse($duration, [ref]$Minutes) -or [double]::IsNaN($Minutes) -or $Minutes -lt 0.1 -or $Minutes -gt 1440) {
                throw (Get-PowerToolsText LidInvalidDuration)
            }
        }
    }
    if (!('LidAwakeRequest' -as [type])) {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public static class LidAwakeRequest {
    [DllImport("kernel32.dll")]
    public static extern uint SetThreadExecutionState(uint flags);
}
'@
    }
    $signal = if ($TraySignal) { [Threading.EventWaitHandle]::OpenExisting("Local\AgentPower-$TraySignal") }
    $scheme = Get-ActiveScheme
    $lid = Get-PlanValues $scheme SUB_BUTTONS LIDACTION
    $idle = Get-PlanValues $scheme SUB_SLEEP STANDBYIDLE
    $session = [guid]::NewGuid().ToString()
    $saved = @{
        Session = $session
        Scheme = $scheme
        Ac = $lid[0]
        Dc = $lid[1]
        IdleAc = $idle[0]
        IdleDc = $idle[1]
        Pending = @()
        NeedsApply = $false
    }
    $temp = "$stateFile.$session.tmp"
    $previous = 0
    $armed = $false
    try {
        # No plan change until the standalone recovery copy, sign-in shortcut,
        # snapshot and crash watcher are ready. The helper also reads legacy snapshots.
        try {
            $worker = Enable-LidRecovery $session
            $saved | ConvertTo-Json | Set-Content -LiteralPath $temp -Encoding UTF8
            [IO.File]::Move($temp, $stateFile)
            $armed = $true
            if ((Read-LidSnapshot).Session -ne $session) { throw 'Snapshot mismatch' }
            $watch=[Diagnostics.ProcessStartInfo]::new()
            $watch.FileName=$recoveryHost
            $watch.WorkingDirectory=$recoveryRoot
            $watch.Arguments=(Get-LidArguments $session)+' -WaitForOwner'
            $watch.UseShellExecute=$false
            $watch.CreateNoWindow=$true
            $watch.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
            $ready=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::ManualReset,"Local\LidWatchReady-$session")
            $helper=$null
            try {
                $helper=[Diagnostics.Process]::Start($watch)
                if (!$helper -or !$ready.WaitOne(12000) -or $helper.HasExited) { throw 'Watchdog unavailable.' }
            } finally {
                $ready.Dispose()
                if ($helper) { $helper.Dispose() }
            }
        } catch { throw (Get-PowerToolsText LidArmFailed) }
        finally { [IO.File]::Delete($temp) }
        $previous = [LidAwakeRequest]::SetThreadExecutionState([uint32]2147483649)
        if (!$previous) { throw (Get-PowerToolsText LidRequestRejected) }
        # Leave display timeouts and all other power settings untouched.
        foreach ($item in @(
            @('SUB_SLEEP','STANDBYIDLE',0,'IdleAc'),@('SUB_SLEEP','STANDBYIDLE',1,'IdleDc'),
            @('SUB_BUTTONS','LIDACTION',0,'Ac'),@('SUB_BUTTONS','LIDACTION',1,'Dc')
        )) {
            $group,$setting,$index,$field=$item
            if ($saved[$field] -eq 0) { continue }
            $verb=if ($index -eq 0) {'/setacvalueindex'} else {'/setdcvalueindex'}
            if ((Get-ActiveScheme) -ne $scheme -or (Get-PlanValues $scheme $group $setting)[$index] -ne $saved[$field]) {
                throw (Get-PowerToolsText LidPlanChanged)
            }
            # Journal just this field before its write. Later untouched fields are not ours.
            $saved.Pending+=$field
            $saved.NeedsApply=$true
            Save-LidProgress $saved
            Invoke-PowerCfg $verb $scheme $group $setting 0 | Out-Null
            if ((Get-PlanValues $scheme $group $setting)[$index] -ne 0) { throw (Get-PowerToolsText LidPlanChanged) }
        }
        if ((Get-ActiveScheme) -ne $scheme) { throw (Get-PowerToolsText LidPlanChanged) }
        if ($saved.NeedsApply) { Update-Plan $scheme }
        if ((Get-ActiveScheme) -ne $scheme) { throw (Get-PowerToolsText LidPlanChanged) }
        $deadline = [DateTime]::UtcNow.AddMinutes($Minutes)
        Write-Host ((Get-PowerToolsText LidUntil) -f $deadline.ToLocalTime())
        Write-Host (Get-PowerToolsText LidStopHelp)
        while ([DateTime]::UtcNow -lt $deadline) {
            if ($signal -and $signal.WaitOne(0)) { break }
            if (!$signal -and ![Console]::IsInputRedirected -and [Console]::KeyAvailable) {
                if ([Console]::ReadKey($true).Key -eq [ConsoleKey]::Enter) { break }
            }
            Start-Sleep -Milliseconds 250
        }
    }
    finally {
        try {
            if ($armed) {
                Restore-LidSnapshot $session
                Write-Host (Get-PowerToolsText Restored)
            } else {
                Remove-LidRecovery $session
            }
        } catch { throw (Get-PowerToolsText LidRestoreFailed) }
        finally {
            if ($previous) { [void][LidAwakeRequest]::SetThreadExecutionState($previous) }
        }
    }
}
finally {
    Exit-LidLock $locks
    if ($signal) { $signal.Dispose() }
}
