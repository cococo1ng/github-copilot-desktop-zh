# GitHub Copilot 桌面版 · 简体中文补丁

**简体中文** · [English](README.en.md)

[![validate](https://github.com/cococo1ng/github-copilot-desktop-zh/actions/workflows/validate.yml/badge.svg)](https://github.com/cococo1ng/github-copilot-desktop-zh/actions/workflows/validate.yml)

给 **GitHub Copilot 桌面版（Windows）** 用的界面汉化补丁。**不改 `github.exe` 一个字节**，
运行时把中文贴到 WebView2 页面上，卸载即恢复纯官方英文版。

- 适配版本：Copilot App **1.7.0**（1.4.2 ~ 1.7.x 均可用，新版本可能缺少量新词条）
- 词条规模：`texts` 5042 条 + 句子模式 337 条 + 属性规则 353 条
- 依赖：Windows 10/11 x64、[Node.js](https://nodejs.org/zh-cn)（注入器是 Node 脚本）

> 官方没有提供界面语言设置（应用里无 i18n 框架、无语言包、界面文案硬编码在二进制里），
> 所以唯一的办法是运行时注入。这个项目就是这么做的。

---

## 快速开始

```text
1. 下载本仓库（Code → Download ZIP）并解压
2. 双击「安装.cmd」
3. 以后用桌面上的「GitHub Copilot 中文版」打开
```

安装器会自动找 Copilot 的安装目录（注册表 + 各盘 Program Files + 用户目录），
建桌面快捷方式，然后启动中文版。

装在 `Program Files` 下没权限时：右键「安装.cmd」→ 以管理员身份运行。

命令行：

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
powershell -ExecutionPolicy Bypass -File install.ps1 -TargetPath "D:\Apps\GitHub Copilot" -NoLaunch
```

| 参数 | 作用 |
| --- | --- |
| `-TargetPath <目录>` | 手动指定 `github.exe` 所在文件夹 |
| `-NoLaunch` | 装完不自动启动 |
| `-NoShortcut` | 不建桌面快捷方式 |
| `-Quiet` | 只输出错误 |

## 卸载

双击「卸载.cmd」：退出 Copilot 与注入器 → 删补丁目录 → 删桌面快捷方式。
`github.exe` 全程未被修改，删完就是纯官方英文版。

## 汉化了什么

![界面效果](screenshots/customize.png)

- 左侧栏、顶部工具条、底部状态
- 设置全部 9 个分区：常规 / 账户 / 会话 / 主题 / 无障碍 / 语音听写 / 计算机操作 / 模型提供方 / 实验性功能 / 环境
- 命令面板（Ctrl+K）、更多菜单、确认框与各类提示
- 自动化页、自定义页的按钮与分类
- 终端外观 / 字体 / WebGL 渲染、模型来源、市场目录等深层设置

**有意保留英文**：

- AI 回复正文、代码块、命令、日志（翻了会污染可复制内容）
- 文件路径、用户名、仓库名、版本号
- 快捷键键名（`Ctrl` / `Shift` / `F3`）
- 主题名（Fox、Monochrome…）与「自定义」里第三方集成市场的服务名、官方英文简介
- **任务栏右键菜单头部那一行「GitHub Copilot」**：Windows 外壳从 `github.exe` 的版本信息
  `FileDescription` 读应用名，页面注入碰不到它；下面两项「固定到任务栏 / 关闭窗口」本来就是中文。
  窗口标题（任务栏悬停、Alt+Tab）已由 `zh-window-title.ps1` 改成「GitHub Copilot 中文版」。

## 原理

```
启动器（cmd/vbs）
  ├─ WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = --remote-debugging-port=9222 --lang=zh-CN
  ├─ 启动 ..\github.exe             ← 官方程序，原封不动
  └─ node inject.js                 ← 通过 CDP 注入 DOM 翻译器并保活
```

注入器连 `127.0.0.1:9222`，对主界面和画布页执行：

1. 文本节点整串匹配替换
2. 属性（`title` / `placeholder` / `aria-label` / `alt`）替换
3. `textPatterns` / `attrPatterns` 正则处理拼装句（`$1` 捕获组）
4. `MutationObserver` + 3 秒轮询补上异步渲染的文字
5. 翻译过的节点打标记，幂等不重复翻
6. 页面内自带 1.2 秒 `setInterval`，外层每 3 秒重新下发，实现**词典热更新**

端口只监听本机回环，外网不可达；`github.exe` 的字节与签名均无变化。

## 自己加词

编辑安装目录下的 `dictionary.json`，**保存后 3 秒热生效**，不用重启：

```jsonc
{
  "texts":        { "Settings": "设置" },               // 文本节点整串匹配
  "textPatterns": [[ "^Open (.+)$", "打开 $1", "" ]],   // 带变量的句子
  "attrs":        { "New project": "新建项目" },         // 属性值
  "attrPatterns": [[ "^Add server: (.+)$", "添加服务器：$1", "" ]],
  "wholeElements": { },                                 // 整块元素替换
  "contextualTexts": { }                                // 同词不同义的上下文规则
}
```

## 排错

| 现象 | 处理 |
| --- | --- |
| 点官方原图标还是英文 | 正常。中文只在通过启动器启动时注入 |
| 双击无反应、界面英文 | 多半没装 Node.js。手动双击补丁目录里的 `启动 GitHub Copilot 中文版.cmd` 看报错 |
| 日志 `ECONNREFUSED 9222` | 注入器比页面起得早，3 秒后重试；持续失败重开启动器 |
| 个别新文案没翻 | 往 `texts` 补整串词条，保存 3 秒生效 |
| App 升级后失效 | 升级会替换程序目录，重开启动器即可 |
| 多个注入器抢着改 | 启动器已内置单实例清理（`kill-old-injector.ps1`） |

日志：`<安装目录>\GitHub Copilot 中文运行版\cache\injector.log`，正常会看到 `apply: app:replaced:N`。

## 许可与致谢

MIT。词典与注入器思路来自社区几个项目，详见 [NOTICE.md](NOTICE.md)。
本项目非 GitHub 官方产物，与 GitHub / Microsoft 无关。

## 免责

补丁通过 WebView2 的调试端口注入，端口仅本机回环；不改动、不替换、不重新签名任何官方文件。
企业环境如启用了 WebView2 策略限制，请遵循所在组织的规范。
