param(
    [ValidateRange(0.1, 1440)]
    [double]$Minutes = 30,
    [switch]$Restore,
    [string]$WatchSession,
    [guid]$TraySignal
)

$ErrorActionPreference = 'Stop'
$powercfg = Join-Path $env:SystemRoot 'System32\powercfg.exe'
$stateFile = Join-Path $env:LOCALAPPDATA 'Keep-Lid-Awake-state.json'
$mutex = [Threading.Mutex]::new($false, 'Local\Keep-Lid-Awake')
$ownsMutex = $false

function Invoke-PowerCfg {
    $output = & $powercfg @args 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "powercfg $($args -join ' ') failed: $($output -join ' ')"
    }
    $output
}

function Get-ActiveScheme {
    $output = (Invoke-PowerCfg /getactivescheme) -join ' '
    $match = [regex]::Match($output, '[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}')
    if (!$match.Success) { throw 'Cannot identify the active power plan.' }
    $match.Value
}

function Get-PlanValues($scheme, $group, $setting) {
    # Only the last two nonblank lines are current values. Numeric settings list bounds above.
    $output = (Invoke-PowerCfg /qh $scheme $group $setting | Where-Object { $_.Trim() } | Select-Object -Last 2) -join [Environment]::NewLine
    $values = [regex]::Matches($output, '(?m)0x([0-9a-fA-F]+)[ \t\r]*$')
    if ($values.Count -ne 2) { throw "Cannot read AC/DC settings for $setting." }
    foreach ($value in $values) { [Convert]::ToUInt32($value.Groups[1].Value, 16) }
}

function Set-PlanValues($scheme, $group, $setting, $ac, $dc) {
    Invoke-PowerCfg /setacvalueindex $scheme $group $setting $ac | Out-Null
    Invoke-PowerCfg /setdcvalueindex $scheme $group $setting $dc | Out-Null
}

function Update-Plan($scheme) {
    if ((Get-ActiveScheme) -eq $scheme) {
        Invoke-PowerCfg /setactive $scheme | Out-Null
    }
}

function Restore-Plan {
    $saved = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    if ($WatchSession -and $saved.Session -ne $WatchSession) { return }
    $scheme = ([guid]$saved.Scheme).ToString()
    Set-PlanValues $scheme SUB_BUTTONS LIDACTION $saved.Ac $saved.Dc
    # Legacy snapshots only contain lid settings.
    if ($null -ne $saved.IdleAc -and $null -ne $saved.IdleDc) {
        Set-PlanValues $scheme SUB_SLEEP STANDBYIDLE $saved.IdleAc $saved.IdleDc
    }
    Update-Plan $scheme
    Remove-Item -LiteralPath $stateFile
    Write-Host 'Original power settings restored.'
}

try {
    # A separate hidden process takes over if the console closes during the timer.
    $wait = if ($WatchSession) { -1 } else { 0 }
    try { $ownsMutex = $mutex.WaitOne($wait) }
    catch [Threading.AbandonedMutexException] { $ownsMutex = $true }
    if (!$ownsMutex) {
        Write-Host 'Already running. Press Enter in the original window to stop it.'
        return
    }
    if (Test-Path -LiteralPath $stateFile) {
        Restore-Plan
    } elseif ($Restore) {
        Write-Host 'No saved power settings to restore.'
    }
    if ($Restore -or $WatchSession) { return }

    if ($PSBoundParameters.Count -eq 0) {
        $duration = Read-Host 'Minutes [30]'
        if ($duration -ne '') {
            if (![double]::TryParse($duration, [ref]$Minutes) -or [double]::IsNaN($Minutes) -or $Minutes -lt 0.1 -or $Minutes -gt 1440) {
                throw 'Enter a duration between 0.1 and 1440 minutes.'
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
    }
    $temp = "$stateFile.$session.tmp"
    $saved | ConvertTo-Json | Set-Content -LiteralPath $temp -Encoding UTF8
    [IO.File]::Move($temp, $stateFile)
    $previous = 0
    try {
        $watchArgs = '-NoLogo -NoProfile -ExecutionPolicy Bypass -File "{0}" -WatchSession {1}' -f $PSCommandPath, $session
        Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -WindowStyle Hidden -ArgumentList $watchArgs
        # ES_CONTINUOUS | ES_SYSTEM_REQUIRED. Do not request ES_DISPLAY_REQUIRED.
        $previous = [LidAwakeRequest]::SetThreadExecutionState([uint32]2147483649)
        if (!$previous) { throw 'Windows rejected the system wake request.' }
        # Disable the idle timeout even on Modern Standby battery power. Leave VIDEOIDLE alone.
        Set-PlanValues $scheme SUB_SLEEP STANDBYIDLE 0 0
        Set-PlanValues $scheme SUB_BUTTONS LIDACTION 0 0
        Update-Plan $scheme
        $deadline = [DateTime]::UtcNow.AddMinutes($Minutes)
        Write-Host ("Awake with lid open or closed until {0:HH:mm:ss}. Display timeout unchanged." -f $deadline.ToLocalTime())
        Write-Host 'Keep this window open. Press Enter here to restore early.'
        while ([DateTime]::UtcNow -lt $deadline) {
            if ($signal -and $signal.WaitOne(0)) { break }
            if (!$signal -and ![Console]::IsInputRedirected -and [Console]::KeyAvailable) {
                if ([Console]::ReadKey($true).Key -eq [ConsoleKey]::Enter) { break }
            }
            Start-Sleep -Milliseconds 250
        }
    }
    finally {
        try { Restore-Plan }
        finally {
            if ($previous) {
                [void][LidAwakeRequest]::SetThreadExecutionState($previous)
            }
        }
    }
}
finally {
    if ($ownsMutex) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
    if ($signal) { $signal.Dispose() }
}
