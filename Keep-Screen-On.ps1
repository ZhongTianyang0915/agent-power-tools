param(
    [ValidateRange(1, 1440)]
    [int]$Minutes = 30,
    [switch]$Prompt,
    [guid]$TraySignal
)

$ErrorActionPreference = 'Stop'
if ($Prompt) {
    $enteredMinutes = Read-Host "Keep the screen on for how many minutes? [$Minutes]"
    if (-not [string]::IsNullOrWhiteSpace($enteredMinutes)) {
        if (-not [int]::TryParse($enteredMinutes, [ref]$Minutes) -or $Minutes -lt 1 -or $Minutes -gt 1440) {
            throw 'Enter a whole number from 1 to 1440.'
        }
    }
}

Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;

public static class DisplayWakeRequest
{
    [DllImport("kernel32.dll")]
    public static extern uint SetThreadExecutionState(uint flags);
}
'@

$continuous = [uint32]2147483648
$displayAndSystemRequired = [uint32]3
if ([DisplayWakeRequest]::SetThreadExecutionState($continuous -bor $displayAndSystemRequired) -eq 0) {
    throw 'Windows rejected the request to keep the screen on.'
}
try {
    Write-Host ('Screen will stay on until {0:yyyy-MM-dd HH:mm:ss} (local time).' -f (Get-Date).AddMinutes($Minutes))
    Write-Host 'Close this window to stop early.'
    if ($TraySignal) {
        $signal = [Threading.EventWaitHandle]::OpenExisting("Local\AgentPower-$TraySignal")
        try { [void]$signal.WaitOne([int]($Minutes * 60000)) }
        finally { $signal.Dispose() }
    } else { [Threading.Thread]::Sleep($Minutes * 60 * 1000) }
}
finally {
    [void][DisplayWakeRequest]::SetThreadExecutionState($continuous)
}
