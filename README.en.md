# GitHub Copilot Desktop — Simplified Chinese Patch

[简体中文](README.md) · **English**

[![validate](https://github.com/cococo1ng/github-copilot-desktop-zh/actions/workflows/validate.yml/badge.svg)](https://github.com/cococo1ng/github-copilot-desktop-zh/actions/workflows/validate.yml)

A Chinese (zh-CN) UI patch for the **GitHub Copilot desktop app on Windows**.
It patches nothing on disk: the original `github.exe` is left byte-for-byte intact, and the
Chinese strings are injected into the WebView2 page at runtime. Uninstall and you are back
to the stock English app.

- Target: Copilot App **1.7.0** (works on 1.4.2 – 1.7.x)
- Dictionary: `texts` 5042 · sentence patterns 337 · attribute rules 353
- Requires: Windows 10/11 x64 + [Node.js](https://nodejs.org/en) (the injector is a Node script)

> The app ships no language setting: no i18n framework, no locale files, UI strings are
> hardcoded in the binary. Runtime injection is the only route, so that is what this does.

---

## Install

```text
1. Download this repo (Code → Download ZIP) and extract it
2. Double-click 安装.cmd  (install.cmd)
3. From now on, open Copilot via the "GitHub Copilot 中文版" shortcut on your desktop
```

The installer locates the app automatically (uninstall registry keys → every drive's
`Program Files` → user programs folder), creates the desktop shortcut, and launches the
Chinese build. If `Program Files` needs elevation, right-click `安装.cmd` → Run as administrator.

Command line:

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
powershell -ExecutionPolicy Bypass -File install.ps1 -TargetPath "D:\Apps\GitHub Copilot" -NoLaunch
```

| Flag | Effect |
| --- | --- |
| `-TargetPath <dir>` | Point at a non-standard install folder |
| `-NoLaunch` | Do not start the app after installing |
| `-NoShortcut` | Skip the desktop shortcut |
| `-Quiet` | Errors only |

## Uninstall

Double-click `卸载.cmd` (uninstall.cmd): quits Copilot and the injector, removes the patch
folder and the shortcut. Nothing else was ever touched.

## What is translated

- Sidebar, top bar, status bar
- All 9 settings sections (General, Account, Sessions, Themes, Accessibility, Voice,
  Computer use, Model providers, Experiments, Environments)
- Command palette (Ctrl+K), the "More" menu, dialogs and toasts
- Automations and Customize pages
- Terminal appearance / font / WebGL, model providers, marketplace listings

**Deliberately left in English**: AI responses, code blocks, commands and logs; file paths,
user names, repo names, version numbers; keyboard key names (`Ctrl`, `Shift`, `F3`); theme
names; third-party integration names and their official descriptions.

## How it works

```
launcher (cmd/vbs)
  ├─ WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = --remote-debugging-port=9222 --lang=zh-CN
  ├─ start ..\github.exe            ← the official binary, untouched
  └─ node inject.js                 ← CDP injector, keeps the translation alive
```

The injector connects to `127.0.0.1:9222` and, for the main page and canvas pages:

1. replaces whole text nodes that match a dictionary key
2. rewrites `title` / `placeholder` / `aria-label` / `alt`
3. applies `textPatterns` / `attrPatterns` regexes for composed sentences (`$1` captures)
4. re-runs on `MutationObserver` events plus a 3 s poll, so async-rendered text still gets caught
5. marks translated nodes, so it is idempotent
6. the page self-repeats every 1.2 s; the outer loop re-sends the payload every 3 s,
   which is what makes **dictionary edits hot-reload**

The port binds to loopback only. `github.exe` bytes and its signature are unchanged.

## Add your own words

Edit `dictionary.json` in the install folder — **changes apply within 3 seconds**, no restart:

```jsonc
{
  "texts":        { "Settings": "设置" },
  "textPatterns": [[ "^Open (.+)$", "打开 $1", "" ]],
  "attrs":        { "New project": "新建项目" },
  "attrPatterns": [[ "^Add server: (.+)$", "添加服务器：$1", "" ]],
  "wholeElements": { },
  "contextualTexts": { }
}
```

Run `python scripts/validate.py` to check your edit before opening a PR.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Launched the original icon, still English | Expected. Chinese only applies when started through the launcher |
| Nothing happens, UI stays English | Node.js is probably missing. Run `启动 GitHub Copilot 中文版.cmd` manually to see the error |
| Log says `ECONNREFUSED 9222` | The injector started before the page; it retries every 3 s. Re-open the launcher if it persists |
| A few strings remain English | Add the whole string to `texts`, save, wait 3 s |
| Broken after an app update | Updates replace the program folder — just relaunch the launcher |

Log: `<install dir>\GitHub Copilot 中文运行版\cache\injector.log` — a healthy run prints
`apply: app:replaced:N`.

## License & credits

MIT. The dictionary and the injector idea come from several community projects — see
[NOTICE.md](NOTICE.md). Not affiliated with GitHub or Microsoft.

## Disclaimer

The patch talks to WebView2 over a loopback debugging port and never modifies, replaces or
re-signs any official file. In managed corporate environments, follow your organization's
policy on WebView2 flags.
