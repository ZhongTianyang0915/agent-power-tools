param(
    [ValidateRange(1, 1440)]
    [int]$Minutes = 30,
    [switch]$Prompt,
    [guid]$TraySignal
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Language.ps1')
$powerToolsLanguage = Get-PowerToolsLanguage
if ($Prompt) {
    $enteredMinutes = Read-Host ((Get-PowerToolsText ScreenPrompt) -f $Minutes)
    if (-not [string]::IsNullOrWhiteSpace($enteredMinutes)) {
        if (-not [int]::TryParse($enteredMinutes, [ref]$Minutes) -or $Minutes -lt 1 -or $Minutes -gt 1440) {
            throw (Get-PowerToolsText ScreenInvalidDuration)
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
    throw (Get-PowerToolsText ScreenRequestRejected)
}
try {
    Write-Host ((Get-PowerToolsText ScreenUntil) -f (Get-Date).AddMinutes($Minutes))
    Write-Host (Get-PowerToolsText ScreenStopHelp)
    if ($TraySignal) {
        $signal = [Threading.EventWaitHandle]::OpenExisting("Local\AgentPower-$TraySignal")
        try { [void]$signal.WaitOne([int]($Minutes * 60000)) }
        finally { $signal.Dispose() }
    } else { [Threading.Thread]::Sleep($Minutes * 60 * 1000) }
}
finally {
    [void][DisplayWakeRequest]::SetThreadExecutionState($continuous)
}
