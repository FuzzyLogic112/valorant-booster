# Valorant Booster · 无畏契约本地系统加速器

[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011-0078D6?logo=windows)](#系统要求)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell)](#快速开始)
[![Safe Mode](https://img.shields.io/badge/Vanguard-Zero%20Injection%20%C2%B7%20Safe-2EA043)](#安全边界)
[![License: MIT](https://img.shields.io/badge/License-MIT-F59E0B)](LICENSE)

面向 Windows 玩家的轻量级《无畏契约（VALORANT）》本地系统与网络协议栈优化脚本，附带一套零依赖单文件交互式 UI 概念原型。

> **定位说明**
> - **本工具是什么**：基于 Windows 原生命令（`powercfg`、`netsh`、`ipconfig`、`NetQosPolicy`、系统注册表与进程优先级）的开源本地性能与延迟优化脚本，在游戏期间减少后台抢占资源与本机协议栈延迟，并在游戏退出后自动恢复电源与后台下载服务。
> - **本工具不是什么**：不是商业 VPN、代理节点或跨境专线加速器，无法改变运营商国际/跨网路由；如果你玩外服存在跨境高延迟，仍需配合合规网络线路使用。

---

## 视觉预览（UI 概念原型）

仓库内附带单文件桌面端 UI 视觉与交互原型 [`booster-ui-concept.html`](booster-ui-concept.html)（纯原生 HTML / CSS / JS，零外部依赖，直接用浏览器双击即可体验启动动画、加速队列、延迟雷达与实时日志模拟）：

![Valorant Booster UI Concept - Boosted](docs/ui-preview-boosted.png)

<details>
<summary>展开查看待命状态与代理冲突提醒界面</summary>

![Valorant Booster UI Concept - Standby](docs/ui-preview-ready.png)

</details>

> 注：`booster-ui-concept.html` 目前为独立的前端交互概念稿，用于展示桌面端形态与交互流程，**尚未与 `ValorantBooster.ps1` 实机绑定**；实际系统优化由 [`启动加速器.bat`](启动加速器.bat) 调用 [`ValorantBooster.ps1`](ValorantBooster.ps1) 执行。

---

## 核心优化项

| 步骤 | 优化模块 | 具体操作 | 游戏退出后是否自动恢复 |
| --- | --- | --- | --- |
| 1 | **高性能电源计划** | 启用并切换至 Windows 高性能电源方案 | 自动恢复「平衡」电源计划 |
| 2 | **后台干扰清理** | 结束常见弹窗、同步与高占用进程，统计释放内存（MB） | —（可在 `$KillList` 自定义） |
| 3 | **游戏模式与录制** | 关闭 Xbox Game DVR 后台录制，开启 Windows 自动游戏模式 | 持久配置（可用还原脚本一键恢复） |
| 4 | **本机网络协议栈** | 刷新 DNS、关闭 Nagle 算法（`TcpAckFrequency=1` / `TCPNoDelay=1`）、取消多媒体网络限流（`NetworkThrottlingIndex` / `SystemResponsiveness`）、开启 TCP `autotuninglevel=normal` 与 `rss`、为 `VALORANT-Win64-Shipping.exe` 创建 QoS DSCP 46 优先策略 | 持久配置（可用还原脚本一键恢复） |
| 5 | **暂停抢带宽服务** | 临时停止 `wuauserv`（Windows 更新）、`DoSvc`（传递优化）、`BITS` | 自动重新启动上述服务 |
| 6 | **代理检测与延迟体检** | 检测 `v2rayN` 是否运行（提醒系统代理 / TUN 绕路风险），对 `223.5.5.5` 执行 4 次延迟测试 | 只读检查 |
| 7 | **游戏接管与弹窗压制** | 监听 `VALORANT-Win64-Shipping`，启动 20 秒后提升至 `High` 优先级；对局期间每 30 秒压制易复活的弹窗进程 | 游戏退出后自动执行恢复流程 |

---

## 安全边界

- **零注入、零内存修改**：不读取/写入游戏进程内存，不注入 DLL，不修改任何游戏客户端文件。
- **绝不触碰反作弊**：不终止、不干扰 Riot Vanguard 相关进程与服务（`vgc`、`vgtray`、`RiotClient*`）；修改 `$KillList` 时也**请勿**添加任何 Riot / Vanguard 进程。
- **完全透明可审计**：核心脚本不足 90 行纯文本 PowerShell，无任何二进制闭源组件，无联网上报或遥测代码。

---

## 快速开始

### 1. 获取代码

```powershell
git clone https://github.com/FuzzyLogic112/valorant-booster.git
cd valorant-booster
```

### 2. 运行前按需调整清理名单（重要）

打开 [`ValorantBooster.ps1`](ValorantBooster.ps1) 第 6–13 行，检查 `$KillList` 中默认会被关闭的后台进程：

```powershell
$KillList = @(
  'LeASWpTip','LeAppOM','LenovoTray',              # 联想弹窗/推送
  'QQLiveService','QQLiveLCService',               # QQ直播后台
  'SOGOUSmartAssistant','SogouCloud','SGTool',     # 搜狗助手（输入法本体保留）
  'OneDrive','OneDrive.Sync.Service',              # 云盘同步占磁盘/网络
  'msedge','AdsPower','Marvis','MSPCManager',
  'WeChatAppEx'                                    # 微信小程序/内置浏览器（微信本体保留）
)
```

> **提示**：默认列表会直接关闭 `msedge`（Edge 浏览器）和 `OneDrive` 等进程；如果你打游戏时需要保留浏览器或某些工具，请先从 `$KillList` 中移除对应名称，**并保存为 UTF-8 with BOM 编码**（防止 Windows PowerShell 5.1 中文乱码）。

### 3. 一键启动加速

1. 双击 [`启动加速器.bat`](启动加速器.bat)（会自动通过 UAC 请求管理员权限）。
2. 等待终端输出 `请启动无畏契约...` 后，**保持该黑色终端窗口开启**。
3. 正常启动《无畏契约》，脚本会自动识别进程并设为高优先级。
4. 退出游戏后，脚本会自动恢复「平衡」电源计划并重启之前暂停的系统服务。

### 4. 体验前端 UI 概念原型

直接用任意现代浏览器（Edge / Chrome / Firefox）双击打开 [`booster-ui-concept.html`](booster-ui-concept.html)，点击「启动加速」即可查看完整的视觉动效与模拟状态流转。

---

## 还原持久系统设置

游戏退出时脚本会自动恢复电源计划与后台下载服务；如果你还想彻底撤销脚本写入的注册表（Nagle / 多媒体限流 / Game DVR）和 QoS 策略，仓库附带了一键还原脚本 [`RestoreDefaults.ps1`](RestoreDefaults.ps1)。

以**管理员身份**打开 PowerShell，在仓库根目录运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\RestoreDefaults.ps1
```

---

## 目录结构

```text
valorant-booster/
├── 启动加速器.bat            # 一键 UAC 提权启动入口
├── ValorantBooster.ps1      # 核心 PowerShell 本地系统与网络优化脚本
├── RestoreDefaults.ps1      # 一键还原注册表 / QoS / 电源 / 服务默认配置
├── booster-ui-concept.html  # 单文件桌面端交互 UI 概念原型（纯 HTML/CSS/JS）
├── docs/
│   ├── ui-preview-boosted.png  # UI 原型加速生效界面截图
│   └── ui-preview-ready.png    # UI 原型待命与代理提醒界面截图
├── .gitignore
├── LICENSE                  # MIT License
└── README.md
```

---

## 系统要求

- Windows 10 / Windows 11（64 位）
- Windows PowerShell 5.1+（系统内置）
- 管理员权限（用于切换电源方案、修改 TCP/多媒体注册表、配置 QoS 策略与临时暂停更新服务）

---

## 免责声明

本项目为个人学习与桌面优化用途的非官方开源工具，与 Riot Games 或《无畏契约（VALORANT）》官方无任何关联。相关商标归其各自所有者所有。脚本会修改部分 Windows 电源、注册表与网络 QoS 参数，使用前请阅读源码并按需备份配置。

## License

[MIT](LICENSE)
