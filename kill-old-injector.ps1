# Stop leftover inject.js instances so only one injector patches the page.
$ErrorActionPreference = 'SilentlyContinue'
Get-CimInstance Win32_Process -Filter "Name='node.exe'" |
    Where-Object { $_.CommandLine -like '*GitHub Copilot*inject.js*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
exit 0
