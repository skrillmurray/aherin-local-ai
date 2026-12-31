# Aherin Systems - downloads the installer and runs it in a PowerShell of its own.
#   iwr -useb https://raw.githubusercontent.com/skrillmurray/aherin-local-ai/main/install.ps1 | iex
# With options:
#   & ([scriptblock]::Create((iwr -useb https://raw.githubusercontent.com/skrillmurray/aherin-local-ai/main/install.ps1))) -CheckOnly
& {
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $file = Join-Path ([IO.Path]::GetTempPath()) "Install-AherinLocalAI-$PID.ps1"
    try {
        Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/skrillmurray/aherin-local-ai/main/Install-AherinLocalAI.ps1' -OutFile $file
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $file @args
    } finally { if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force } }
} @args
