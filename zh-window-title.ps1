# Rename the Copilot main window title to Chinese (taskbar tooltip / Alt+Tab).
# Doesn't touch the exe metadata, so the taskbar right-click menu's first line stays official.
$ErrorActionPreference = 'SilentlyContinue'

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class ZhTitle {
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowTextW(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool SetWindowTextW(IntPtr h, string s);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);

    public static IntPtr FindMain(uint pid) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((h, l) => {
            uint p; GetWindowThreadProcessId(h, out p);
            if (p == pid && IsWindowVisible(h)) {
                var sb = new StringBuilder(512); GetWindowTextW(h, sb, 512);
                if (sb.Length > 0 && !sb.ToString().Contains("IME") && !sb.ToString().Contains("Hint")) { found = h; return false; }
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }
    public static string Title(IntPtr h) { var sb = new StringBuilder(512); GetWindowTextW(h, sb, 512); return sb.ToString(); }
    public static bool Set(IntPtr h, string t) { return SetWindowTextW(h, t); }
}
"@

$target = 'GitHub Copilot 中文版'
$tries = 0
while ($tries -lt 40) {
    $proc = Get-Process github -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($proc) {
        $h = [ZhTitle]::FindMain([uint32]$proc.Id)
        if ($h -ne [IntPtr]::Zero) {
            $cur = [ZhTitle]::Title($h)
            if ($cur -eq $target) { break }
            if ([ZhTitle]::Set($h, $target)) { Write-Host "[zh-title] $cur -> $target" }
        }
    }
    Start-Sleep -Milliseconds 700
    $tries++
}
