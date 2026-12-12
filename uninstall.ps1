# GitHub Copilot 中文补丁 · 卸载器
# 用法：双击 卸载.cmd，或 powershell -ExecutionPolicy Bypass -File uninstall.ps1
[CmdletBinding()]
param(
    [string]$TargetPath,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$FolderName = 'GitHub Copilot 中文运行版'

function Say([string]$Message, [string]$Color = 'Gray') {
    if (-not $Quiet) { Write-Host $Message -ForegroundColor $Color }
}

function Normalize-Path([string]$Value) {
    if (-not $Value) { return $null }
    $v = $Value.Trim()
    $v = $v -replace ',\s*-?\d+\s*$', ''
    return $v.Trim('"', "'", ' ')
}

function Find-CopilotDir {
    $cands = New-Object System.Collections.Generic.List[string]
    $regRoots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($root in $regRoots) {
        try {
            Get-ItemProperty $root -ErrorAction Stop |
                Where-Object { $_.DisplayName -like '*GitHub Copilot*' } |
                ForEach-Object {
                    if ($_.InstallLocation) { $cands.Add((Normalize-Path $_.InstallLocation)) }
                    if ($_.DisplayIcon) {
                        $ico = Normalize-Path $_.DisplayIcon
                        $parent = Split-Path -Parent $ico
                        if ($parent) { $cands.Add($parent) }
                    }
                    if ($_.UninstallString) {
                        $us = Normalize-Path $_.UninstallString
                        if ($us -match '^(?<exe>[A-Za-z]:\\[^"]+?\.exe)') {
                            $parent = Split-Path -Parent $Matches['exe']
                            if ($parent) { $cands.Add($parent) }
                        }
                    }
                }
        } catch { }
    }
    $cands.Add((Join-Path $env:LOCALAPPDATA 'Programs\GitHub Copilot'))
    $cands.Add((Join-Path $env:ProgramFiles 'GitHub Copilot'))
    if (${env:ProgramFiles(x86)}) { $cands.Add((Join-Path ${env:ProgramFiles(x86)} 'GitHub Copilot')) }
    foreach ($drive in (Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Root)) {
        foreach ($sub in @('Program Files\GitHub Copilot', 'Program Files (x86)\GitHub Copilot', 'Apps\GitHub Copilot', 'GitHub Copilot')) {
            $cands.Add((Join-Path $drive $sub))
        }
    }

    foreach ($c in $cands) {
        if (-not $c) { continue }
        if (Test-Path -LiteralPath (Join-Path $c 'github.exe')) { return (Resolve-Path -LiteralPath $c).Path }
    }
    return $null
}

Say ''
Say '  GitHub Copilot 中文补丁 · 卸载' 'Cyan'
Say '  ------------------------------------' 'DarkGray'

if ($TargetPath) {
    $resolved = $null
    try { $resolved = (Resolve-Path -LiteralPath $TargetPath -ErrorAction Stop).Path } catch { }
    if (-not $resolved) {
        Say ("[失败] 指定的目录不存在：{0}" -f $TargetPath) 'Red'
        exit 2
    }
    $dir = $resolved
} else {
    $dir = Find-CopilotDir
}
if (-not $dir) {
    Say '[失败] 没找到 GitHub Copilot 安装目录。' 'Red'
    Say '       可用参数指定：uninstall.ps1 -TargetPath "D:\path\to\GitHub Copilot"' 'Yellow'
    exit 2
}

$dst = Join-Path $dir $FolderName

# 1. 先退干净：主程序、伴生进程、注入器
Say '  正在退出 Copilot 与注入器…'
Get-Process github, copilot-runtime, copilotapp, copilotapphost -ErrorAction SilentlyContinue | Stop-Process -Force
Get-CimInstance Win32_Process -Filter "Name='node.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*GitHub Copilot*inject.js*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2

# 2. 删目录
if (Test-Path -LiteralPath $dst) {
    try {
        Remove-Item -LiteralPath $dst -Recurse -Force
        Say ("  已删除：{0}" -f $dst) 'Green'
    } catch {
        Say ("[失败] 删除 {0} 时出错：{1}" -f $dst, $_.Exception.Message) 'Red'
        Say '       请确认 Copilot 已完全退出（含托盘），或改用管理员身份运行。' 'Yellow'
        exit 4
    }
} else {
    Say '  目录不存在，跳过。' 'DarkGray'
}

# 3. 删桌面快捷方式
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'GitHub Copilot 中文版.lnk'
if (Test-Path -LiteralPath $lnk) {
    Remove-Item -LiteralPath $lnk -Force
    Say ("  已删除快捷方式：{0}" -f $lnk) 'Green'
}

Say ''
Say '  卸载完成。github.exe 从未被修改，现在就是纯官方英文版。' 'Green'
Say ''
exit 0
