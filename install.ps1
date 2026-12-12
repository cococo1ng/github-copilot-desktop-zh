# GitHub Copilot 中文补丁 · 安装器
# 用法：双击 安装.cmd，或 powershell -ExecutionPolicy Bypass -File install.ps1
[CmdletBinding()]
param(
    [string]$TargetPath,
    [switch]$NoShortcut,
    [switch]$NoLaunch,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Definition
$FolderName = 'GitHub Copilot 中文运行版'
$PatchVersion = '1.0'
$Files = @('inject.js', 'dictionary.json', 'kill-old-injector.ps1',
           '启动 GitHub Copilot 中文版.cmd', '启动 GitHub Copilot 中文版.vbs')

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
        $exe = Join-Path $c 'github.exe'
        if (Test-Path -LiteralPath $exe) { return (Resolve-Path -LiteralPath $c).Path }
    }
    return $null
}

function Find-NodeExe {
    $cands = New-Object System.Collections.Generic.List[string]
    $cands.Add((Join-Path $env:ProgramFiles 'nodejs\node.exe'))
    if (${env:ProgramFiles(x86)}) { $cands.Add((Join-Path ${env:ProgramFiles(x86)} 'nodejs\node.exe')) }
    $cands.Add((Join-Path $env:LOCALAPPDATA 'Programs\nodejs\node.exe'))
    foreach ($c in $cands) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    $cmd = Get-Command node.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

Say ''
Say '  GitHub Copilot 中文补丁 · 安装' 'Cyan'
Say '  ------------------------------------' 'DarkGray'

# 1. 目标目录
if ($TargetPath) {
    $resolved = $null
    try { $resolved = (Resolve-Path -LiteralPath $TargetPath -ErrorAction Stop).Path } catch { }
    if (-not $resolved) {
        Say ("[失败] 指定的目录不存在：{0}" -f $TargetPath) 'Red'
        Say '       请填 github.exe 所在的文件夹，例如 "C:\Program Files\GitHub Copilot"' 'Yellow'
        exit 2
    }
    $dir = $resolved
} else {
    $dir = Find-CopilotDir
}
if (-not $dir -or -not (Test-Path -LiteralPath (Join-Path $dir 'github.exe'))) {
    Say '[失败] 没找到 GitHub Copilot 的安装目录（github.exe）。' 'Red'
    Say '       请用参数指定：install.ps1 -TargetPath "D:\path\to\GitHub Copilot"' 'Yellow'
    exit 2
}
Say ("  目标程序：{0}" -f (Join-Path $dir 'github.exe'))

# 2. Node 运行时（注入器需要）
$node = Find-NodeExe
if (-not $node) {
    Say '[失败] 没找到 Node.js，注入器跑不起来。' 'Red'
    Say '       装一个 Node LTS（https://nodejs.org/zh-cn）后重新运行本安装器。' 'Yellow'
    exit 3
}
Say ("  Node.js  ：{0}" -f $node)

# 3. 复制文件
$dst = Join-Path $dir $FolderName
try {
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    foreach ($f in $Files) {
        $from = Join-Path $Here $f
        if (-not (Test-Path -LiteralPath $from)) { throw "补丁包缺少文件：$f" }
        $to = Join-Path $dst $f
        if ($f -eq 'dictionary.json' -and (Test-Path -LiteralPath $to)) {
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            Copy-Item -LiteralPath $to -Destination ("$to.bak-$stamp") -Force
        }
        Copy-Item -LiteralPath $from -Destination $to -Force
    }
} catch {
    Say ("[失败] 写入 {0} 时出错：{1}" -f $dst, $_.Exception.Message) 'Red'
    Say '       如果提示拒绝访问，请右键「安装.cmd」→ 以管理员身份运行。' 'Yellow'
    exit 4
}
Say ("  已安装到：{0}" -f $dst) 'Green'

# 4. 桌面快捷方式
$desk = [Environment]::GetFolderPath('Desktop')
if (-not $desk) { $desk = Join-Path $env:USERPROFILE 'Desktop' }
if (-not $NoShortcut) {
    $lnkPath = Join-Path $desk 'GitHub Copilot 中文版.lnk'
    $ws = New-Object -ComObject WScript.Shell
    $s = $ws.CreateShortcut($lnkPath)
    $s.TargetPath = 'wscript.exe'
    $s.Arguments = '"' + (Join-Path $dst '启动 GitHub Copilot 中文版.vbs') + '"'
    $s.WorkingDirectory = $dst
    $ico = Join-Path $dir 'icons\icon.ico'
    if (Test-Path -LiteralPath $ico) { $s.IconLocation = "$ico,0" } else { $s.IconLocation = (Join-Path $dir 'github.exe') + ',0' }
    $s.Description = 'GitHub Copilot 中文界面版'
    $s.Save()
    Say ("  桌面快捷方式：{0}" -f $lnkPath) 'Green'
}

# 5. 安装记录
$info = @(
    "patch_version=$PatchVersion",
    "installed_at=$(Get-Date -Format o)",
    "target_dir=$dir",
    "package_dir=$dst",
    "node=$node"
) -join "`r`n"
Set-Content -LiteralPath (Join-Path $dst 'patch-info.txt') -Value $info -Encoding UTF8

Say ''
Say '  装好了。' 'Green'
Say '  以后请用桌面「GitHub Copilot 中文版」打开（原图标启动的是官方英文版）。' 'Gray'
Say '  想回到英文：退出 Copilot 后双击原来的 GitHub Copilot 图标即可。' 'DarkGray'
Say ''

if (-not $NoLaunch) {
    $lnk = Join-Path $desk 'GitHub Copilot 中文版.lnk'
    if (Test-Path -LiteralPath $lnk) { Start-Process $lnk }
}
exit 0
