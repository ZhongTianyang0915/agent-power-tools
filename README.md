# Agent Power Tools for Windows

Use **Keep Lid Awake** to keep a task or voice call going when you briefly close your laptop. Use **Keep Screen On** to check progress without moving the mouse. The two standalone timers default to 30 minutes and require no installation or Windows service.

[〔↓ Latest release〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ 简体中文〕](#windows-智能体电源工具)

### Start from the notification area

1. Download **agent-power-tools-v1.2.0.zip** from the latest release. Extract all files to one folder.
2. On 64-bit Windows, double-click **AgentPowerTools.exe**. A tray icon appears. Timers start only when selected.
3. Right-click the icon in the taskbar notification area. If the icon is hidden, open the tray overflow. Choose a timer and select 15, 30, 60, 120 or 240 minutes. The menu shows the end time for each active timer.

Select **Stop** for one timer, **Stop all** for both, or **Exit and stop** to end the tray's timers and close it. The tray controls timers started from its menu and allows one instance per Windows session.

### Change the language

Choose **Language** in the tray menu, then select **English**, **简体中文** or **繁體中文（臺灣）** (Traditional Chinese). Labels and statuses change immediately. The choice is saved for your Windows user and applies the next time you open a standalone timer or launch the tray. The first launch uses the Windows display language for Chinese and English for other languages.

To upgrade, use **Exit and stop** and close any standalone timer, then extract the complete new release into a folder. Keep `Language.ps1` alongside the other scripts.

### Standalone timers

Use a standalone launcher for a custom duration. Both launchers use Windows PowerShell. Keep its console window open during the timer.

| Launcher | Duration | Stop early |
| --- | --- | --- |
| [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd) | 0.1–1440 minutes | Press Enter in the original console. |
| [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd) | 1–1440 whole minutes | Close the console window. |

#### Keep Lid Awake

This timer temporarily disables lid sleep and idle sleep on the active power plan for both plugged-in and battery power. The screen may still turn off. On timeout or early stop, it checks each setting and restores values that still match its temporary setting (zero). It keeps settings you changed to other values during the timer. Changes to the same zero value are indistinguishable. If it cannot read a setting, it keeps the saved snapshot for a later retry.

A hidden helper can restore the saved settings if the timer process exits. After power loss, launch the timer again or run `Keep-Lid-Awake.cmd -Restore` to recover the snapshot.

Use the timer for brief moves between workspaces. **Put the laptop to sleep or shut it down before packing it in a closed backpack.** Keep the vents clear on a firm, ventilated surface. Manual sleep, low battery, microphone settings and connectivity can still interrupt a task or call.

#### Keep Screen On

The timer requests that the system and display stay awake through `SetThreadExecutionState`. Normal idle behavior resumes when the process exits. Lock policies, manual sleep and lid actions still apply. Keep sensitive information out of view in public places.

### PowerShell examples

```powershell
.\Keep-Lid-Awake.cmd -Minutes 45
.\Keep-Lid-Awake.cmd -Restore
.\Keep-Screen-On.ps1 -Minutes 20
```

### Run from source

GitHub's automatic source archives omit the executable. Run **Build.cmd** in the extracted folder to compile the launcher with the 64-bit .NET Framework C# compiler, or use **Tray.cmd** to launch the tray. A console may briefly appear when opening a batch file. [〔▤ Launcher source〕](AgentPowerTools.cs)

Run the offline language checks from the source folder with `powershell.exe -NoProfile -STA -File .\Tray.ps1 -SelfTest`. The checks use a temporary language preference and a simulated timer status.

---

## Windows 智能体电源工具

**合盖防睡眠**可在短暂合上笔记本电脑时继续执行任务或进行语音通话。**保持亮屏**可让你无需移动鼠标就能查看任务进度。两种独立计时默认均为 30 分钟，无需安装软件或注册 Windows 服务。

[〔↓ 最新发行版〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ English〕](#agent-power-tools-for-windows)

### 从通知区域启动

1. 下载最新发行版的 **agent-power-tools-v1.2.0.zip**，将所有文件解压到同一个文件夹。
2. 在 64 位 Windows 上双击 **AgentPowerTools.exe**。托盘图标随即出现，选择计时前不会启动计时。
3. 右键点击任务栏通知区域中的图标。若图标隐藏，请展开托盘。选择功能及 15、30、60、120 或 240 分钟，菜单会显示各项计时的结束时间。

「停止」结束对应的计时，「全部停止」结束两项计时，「停止并退出」结束托盘启动的计时并退出。托盘管理从其菜单启动的计时，每个 Windows 会话只运行一个实例。

### 切换语言

在托盘菜单中选择「语言」，然后选择 **English**、**简体中文**或**繁體中文（臺灣）**。菜单和状态立即更新。语言设置保存在当前 Windows 用户下，下次启动托盘或独立计时时会沿用。首次运行时，Windows 显示语言为中文时会选择对应中文界面，其他语言使用英文。

升级前，请选择「停止并退出」并关闭独立计时窗口，再将新版完整解压到文件夹。请将 `Language.ps1` 与其他脚本放在一起。

### 独立计时

需要自定义时长时，可以使用独立入口。两个入口都使用 Windows PowerShell，计时期间请保持对应窗口打开。

| 入口 | 时长 | 提前停止 |
| --- | --- | --- |
| [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd) | 0.1–1440 分钟 | 在原窗口按回车。 |
| [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd) | 1–1440 的整数分钟数 | 关闭对应窗口。 |

#### 合盖防睡眠

计时期间，当前电源计划会暂时停用接通电源和使用电池时的合盖睡眠与空闲睡眠，屏幕仍可关闭。到期或提前停止时，工具会分别检查各项设置。仍等于临时值（零）的设置才会还原，改成其他值的设置会保留。手动改成同样的零值无法区分。若读取设置失败，工具会保留原始快照以便重试。

计时进程退出后，可由后台辅助进程还原。断电后可再次启动计时工具，或运行 `Keep-Lid-Awake.cmd -Restore` 恢复保存的设置。

此功能适用于短距离移动。**放进封闭的背包前，请先让电脑进入睡眠或关机。** 把电脑放在坚硬、通风的表面，保持散热口畅通。手动睡眠、低电量、麦克风设置和网络中断仍可能影响任务或通话。

#### 保持亮屏

计时期间通过 `SetThreadExecutionState` 请求保持系统和屏幕唤醒。进程退出后恢复正常的空闲行为。锁屏策略、手动睡眠和合盖动作仍然有效。在公共场所请留意屏幕内容的隐私。

### PowerShell 示例

```powershell
.\Keep-Lid-Awake.cmd -Minutes 45
.\Keep-Lid-Awake.cmd -Restore
.\Keep-Screen-On.ps1 -Minutes 20
```

### 从源码运行

GitHub 自动生成的源码包没有可执行文件。在解压后的文件夹中运行 **Build.cmd**，可用 64 位 .NET Framework C# 编译器编译启动器。也可用 **Tray.cmd** 启动托盘。运行批处理时可能短暂出现命令窗口。[〔▤ 启动器源码〕](AgentPowerTools.cs)

在源码文件夹中运行 `powershell.exe -NoProfile -STA -File .\Tray.ps1 -SelfTest` 可离线检查语言功能。检查使用临时语言设置和模拟计时状态。
