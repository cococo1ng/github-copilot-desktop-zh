# 来源与致谢

本项目不是从零发明的。界面文案的中文译法与注入思路来自以下开源项目，均以 MIT 许可发布，
本仓库在它们的基础上做版本适配、词条并集与工程化（安装器 / 单实例保护 / 热更新）。

## 词典与注入器来源

| 项目 | 贡献 |
| --- | --- |
| [zhao818/copilot-desktop-zh](https://github.com/zhao818/copilot-desktop-zh) | 注入器（`inject.js`）的原始实现与基础词典 |
| [chengran123456/GitHub-ZH-CN-Patch](https://github.com/chengran123456/GitHub-ZH-CN-Patch) | `github-copilot/` 下的完整词典（2299 texts / 334 patterns / 213 attrs）与安装文档 |
| [xuan9178/copilot-desktop-zh-cn](https://github.com/xuan9178/copilot-desktop-zh-cn) | 分片词典，本项目从中吸收了终端外观/字体/WebGL、模型来源、市场目录等条目 |
| [Shimizu233/copilot-zh](https://github.com/Shimizu233/copilot-zh) | 1.7.0 新增文案的对照参考 |
| [1005261878/GitHubCopilot-Chinese-Patch](https://github.com/1005261878/GitHubCopilot-Chinese-Patch) | 词条对照参考 |

## 本项目新增

- 适配 Copilot 1.7.0 的新设置项（智能体评估、始终允许的插件扩展、无需确认的关闭/编辑/重试开关等）147 条
- 5 份社区词典取并集、剔除品牌名/代码样式/超长第三方描述后并入 2643 条，`texts` 达 5042 条
- `install.ps1` / `uninstall.ps1`：跨盘符自动定位安装目录、Node 探测、桌面快捷方式、安装记录、一键卸载
- 单实例保护（`kill-old-injector.ps1`），避免多个注入器同时改同一页面
- 启动器修正：`cmd` 保持 ASCII 以避开代码页乱码；`ps1` 使用 UTF-8 BOM 以正确解析中文

## 许可

上述上游均为 MIT。本项目同样以 MIT 发布，保留其版权声明。若原作者认为不合适，请开 issue，
我会调整或移除相应部分。
