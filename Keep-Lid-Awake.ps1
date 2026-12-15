param(
    [ValidateRange(0.1, 1440)]
    [double]$Minutes = 30,
    [switch]$Restore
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

function Set-LidAction($scheme, $ac, $dc) {
    Invoke-PowerCfg /setacvalueindex $scheme SUB_BUTTONS LIDACTION $ac | Out-Null
    Invoke-PowerCfg /setdcvalueindex $scheme SUB_BUTTONS LIDACTION $dc | Out-Null
    if ((Get-ActiveScheme) -eq $scheme) {
        Invoke-PowerCfg /setactive $scheme | Out-Null
    }
}

function Restore-LidAction {
    $saved = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    Set-LidAction $saved.Scheme $saved.Ac $saved.Dc
    Remove-Item -LiteralPath $stateFile
    Write-Host 'Original lid settings restored.'
}

try {
    try { $ownsMutex = $mutex.WaitOne(0) }
    catch [Threading.AbandonedMutexException] { $ownsMutex = $true }

    if (!$ownsMutex) {
        Write-Host 'Already running. Press Enter in the original window to stop it.'
        return
    }

    if (Test-Path -LiteralPath $stateFile) {
        Restore-LidAction
        Write-Host 'Open the tool again to start a new session.'
        return
    }
    if ($Restore) {
        Write-Host 'No saved lid settings to restore.'
        return
    }

    if ($PSBoundParameters.Count -eq 0) {
        $duration = Read-Host 'Minutes [30]'
        if ($duration -ne '') {
            if (![double]::TryParse($duration, [ref]$Minutes) -or $Minutes -lt 0.1 -or $Minutes -gt 1440) {
                throw 'Enter a duration between 0.1 and 1440 minutes.'
            }
        }
    }

    $scheme = Get-ActiveScheme
    $output = (Invoke-PowerCfg /qh $scheme SUB_BUTTONS LIDACTION) -join "`n"
    $values = [regex]::Matches($output, '(?m)0x([0-9a-fA-F]+)[ \t\r]*$')
    if ($values.Count -ne 2) { throw 'Cannot read the original AC/DC lid settings.' }
    $saved = @{
        Scheme = $scheme
        Ac = [Convert]::ToInt32($values[0].Groups[1].Value, 16)
        Dc = [Convert]::ToInt32($values[1].Groups[1].Value, 16)
    }

    $saved | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
    try {
        Set-LidAction $scheme 0 0
        $deadline = (Get-Date).AddMinutes($Minutes)
        Write-Host ("Lid close action disabled until {0:HH:mm:ss}." -f $deadline)
        Write-Host 'Keep this window open. Press Enter here to restore early.'
        while ((Get-Date) -lt $deadline) {
            if (![Console]::IsInputRedirected -and [Console]::KeyAvailable) {
                if ([Console]::ReadKey($true).Key -eq [ConsoleKey]::Enter) { break }
            }
            Start-Sleep -Milliseconds 250
        }
    }
    finally { Restore-LidAction }
}
finally {
    if ($ownsMutex) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
