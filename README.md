# Agent Power Tools for Windows

Use **Keep Lid Awake** to keep a task or voice call going when you briefly close your laptop. Use **Keep Screen On** to check progress without moving the mouse. Both timers default to 30 minutes. Keep Lid Awake uses a temporary per-user Startup shortcut. No Windows service is needed.

[〔↓ Latest release〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ 简体中文〕](#windows-智能体电源工具)

### Start from the notification area

1. Download **agent-power-tools-v1.4.0.zip** from the latest release. Extract all files to one folder.
2. On 64-bit Windows, double-click **AgentPowerTools.exe**. A tray icon appears. Timers start only when selected.
3. Right-click the icon in the taskbar notification area. If the icon is hidden, open the tray overflow. Choose a timer, then select 15, 30, 60, 120 or 240 minutes, or choose **Custom duration…**. Enter hours and minutes or just the total minutes (1–1,440 whole minutes). Check the estimated end time and choose **Start**. For example, 1 hour and 30 minutes works the same as 90 minutes. Cancel leaves the timer off. Stop an active timer before changing its duration.

Select **Stop** for one timer, **Stop all** for both, or **Exit and stop** to end the tray's timers and close it. The tray controls timers started from its menu and allows one instance per Windows session.

### Change the language

Choose **Language** in the tray menu, then select **English**, **简体中文** or **繁體中文（臺灣）** (Traditional Chinese). Labels and statuses change immediately. The choice is saved for your Windows user and applies the next time you open a standalone timer or launch the tray. The first launch uses the Windows display language for Chinese and English for other languages.

To upgrade, use **Exit and stop** and close any standalone timer, then extract the complete new release into a folder. Keep `Language.ps1` alongside the other scripts.

### Standalone timers

You can also set a duration from a standalone launcher. Both launchers use Windows PowerShell. Keep its console window open during the timer.

| Launcher | Duration | Stop early |
| --- | --- | --- |
| [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd) | 0.1–1440 minutes | Press Enter in the original console. |
| [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd) | 1–1440 whole minutes | Close the console window. |

#### Keep Lid Awake

This timer temporarily disables lid sleep and idle sleep on the active power plan for both plugged-in and battery power. The screen may still turn off. On timeout or early stop, it checks each setting and restores values that still match its temporary setting (zero). It keeps settings you changed to other values during the timer. Changes to the same zero value are indistinguishable. If it cannot read a setting, it keeps the saved snapshot for a later retry.

**Interrupted timers.** Before writing any override, the timer saves a copy of [〔▤ Lid-Recovery.ps1〕](Lid-Recovery.ps1) under `%LOCALAPPDATA%\AgentPowerTools\LidRecovery`, verifies the **Agent Power Tools - Lid Recovery** shortcut in the current user's Startup folder and waits for its watchdog to be ready. It records each pending change in `%LOCALAPPDATA%\Keep-Lid-Awake-state.json`. A second launch cannot take over an active timer.

If the timer process exits unexpectedly, the watchdog handles recovery. If both processes stop during logout, a restart or a power loss, Windows runs the recovery helper at the next sign-in to the same account. The helper never starts a timer. It rechecks the saved session and each pending setting, restores only temporary overrides and reads the values back. An interrupted recovery can resume without revisiting completed settings. The original plan is never selected in place of a newly chosen plan.

Recovery removes its snapshot and temporary shortcut after success. A failed restore retains the snapshot and retries after 3, 12, 60 and 300 seconds. If Windows blocks Startup apps, or you need to retry earlier, open the lid and run `Keep-Lid-Awake.cmd -Restore` from a complete copy. Do not delete the backup while recovery is pending. This mechanism runs after sign-in and cannot restore settings while the computer is off or waiting at the sign-in screen. Upgrade only when timers have ended.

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

Run the offline language checks from the source folder with `powershell.exe -NoProfile -STA -File .\Tray.ps1 -SelfTest`. Run `Test-Recovery.ps1` and `Test-LidTimer.ps1` with Windows PowerShell 5.1 for offline recovery checks. They use temporary directories, a simulated plan and isolated timer processes.

---

## Windows 智能体电源工具

**合盖防睡眠**可在短暂合上笔记本电脑时继续执行任务或进行语音通话。**保持亮屏**可让你无需移动鼠标就能查看任务进度。两项计时默认均为 30 分钟。合盖防睡眠会使用当前用户的临时启动快捷方式，无需注册 Windows 服务。

[〔↓ 最新发行版〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ English〕](#agent-power-tools-for-windows)

### 从通知区域启动

1. 下载最新发行版的 **agent-power-tools-v1.4.0.zip**，将所有文件解压到同一个文件夹。
2. 在 64 位 Windows 上双击 **AgentPowerTools.exe**。托盘图标随即出现，选择计时前不会启动计时。
3. 右键点击任务栏通知区域中的图标。若图标隐藏，请展开托盘。选择功能后，可选 15、30、60、120 或 240 分钟，也可选 **自定义时长…**。可分别填写小时和分钟，或只填总分钟数，合计 1 至 1440 个整分钟。确认预计结束时间后，点击 **开始**。例如，1 小时 30 分钟与直接输入 90 分钟相同。取消不会启动计时。要改动正在运行的计时，请先停止该项。

「停止」结束对应的计时，「全部停止」结束两项计时，「停止并退出」结束托盘启动的计时并退出。托盘管理从其菜单启动的计时，每个 Windows 会话只运行一个实例。

### 切换语言

在托盘菜单中选择「语言」，然后选择 **English**、**简体中文**或**繁體中文（臺灣）**。菜单和状态立即更新。语言设置保存在当前 Windows 用户下，下次启动托盘或独立计时时会沿用。首次运行时，Windows 显示语言为中文时会选择对应中文界面，其他语言使用英文。

升级前，请选择「停止并退出」并关闭独立计时窗口，再将新版完整解压到文件夹。请将 `Language.ps1` 与其他脚本放在一起。

### 独立计时

也可以从独立入口设置时长。两个入口都使用 Windows PowerShell，计时期间请保持对应窗口打开。

| 入口 | 时长 | 提前停止 |
| --- | --- | --- |
| [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd) | 0.1–1440 分钟 | 在原窗口按回车。 |
| [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd) | 1–1440 的整数分钟数 | 关闭对应窗口。 |

#### 合盖防睡眠

计时期间，当前电源计划会暂时停用接通电源和使用电池时的合盖睡眠与空闲睡眠，屏幕仍可关闭。到期或提前停止时，工具会分别检查各项设置。仍等于临时值（零）的设置才会还原，改成其他值的设置会保留。手动改成同样的零值无法区分。若读取设置失败，工具会保留原始快照以便重试。

**计时中断后的恢复。** 工具在修改设置前，会将[〔▤ 恢复脚本〕](Lid-Recovery.ps1)复制到 `%LOCALAPPDATA%\AgentPowerTools\LidRecovery`，核对当前用户启动文件夹中的 **Agent Power Tools - Lid Recovery** 临时快捷方式，并等待守护进程就绪。每项待恢复的改动都会记入 `%LOCALAPPDATA%\Keep-Lid-Awake-state.json`。再次启动工具不会接管有效计时。

计时进程意外退出时，守护进程会尝试还原。如果注销、重启或断电同时结束了两个进程，下次登录同一 Windows 账户时会自动运行恢复程序。恢复程序不会开启计时。它会核对计时标识和待恢复项，逐项恢复并回读，重试时跳过已完成的设置。若已选择其他电源计划，工具会保留当前选择。

成功后自动移除备份和临时启动项。恢复失败会保留备份，并分别等待 3、12、60、300 秒后重试。如果 Windows 禁用了该启动项，或需要提前重试，请先打开笔记本盖子，在完整的工具目录中运行 `Keep-Lid-Awake.cmd -Restore`。恢复完成前请不要删除备份。电脑关机或尚未登录时，恢复程序无法运行。请等待已有计时结束后再升级。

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

在源码文件夹中运行 `powershell.exe -NoProfile -STA -File .\Tray.ps1 -SelfTest` 可离线检查语言功能。使用 Windows PowerShell 5.1 运行 `Test-Recovery.ps1` 和 `Test-LidTimer.ps1` 可离线检查恢复流程。测试使用临时文件夹、模拟电源计划和独立测试进程。
