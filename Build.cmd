@echo off
setlocal
set "compiler=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%compiler%" (
    echo The 64-bit .NET Framework C# compiler was not found. 1>&2
    exit /b 1
)
"%compiler%" /nologo /codepage:65001 /target:winexe /platform:x64 /optimize+ /r:System.Windows.Forms.dll /out:"%~dp0AgentPowerTools.exe" "%~dp0AgentPowerTools.cs"
exit /b %errorlevel%
