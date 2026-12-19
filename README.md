# Agent Power Tools for Windows

Choose **Keep Lid Awake** to close your laptop briefly during a task or voice call. Choose **Keep Screen On** to glance at an AI agent’s progress without moving the mouse. The standalone timers default to 30 minutes. No installation or Windows service is needed.

[〔↓ Download the latest release〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ 简体中文〕](#windows-智能体电源工具)

### Start in the system tray

1. Download the attached **agent-power-tools-v1.1.2.zip** from Releases and extract all files to one folder.
2. On 64-bit Windows, double-click **AgentPowerTools.exe**. The tray icon appears without a console window. No timer starts until you choose one.
3. Right-click the icon in the notification area. If it is hidden, open the tray overflow. Choose a timer and select 15, 30, 60, 120 or 240 minutes. The menu shows each end time.

Use **Stop** for one timer, **Stop all** to end both, or **Exit and stop** to quit the tray and end its timers. The tray controls only timers started from its menu. Starting the tray twice leaves one instance running.

### Standalone timers

For a custom duration, use one of the interactive launchers below and keep its console open during the timer. Keep all files together. Both modes use Windows PowerShell.

| Launcher | Use | Stop early |
| --- | --- | --- |
| [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd) | Close a laptop while a task or voice call continues. The display can switch off. | Press Enter in its original window. |
| [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd) | Leave the screen visible so you can glance at agent progress without touching the mouse. | Close its console window. |

### Keep Lid Awake

On timeout, early stop or recovery, the tool checks lid action and idle sleep separately for plugged-in and battery power. It restores only values that still match the temporary setting (zero). If you set a different value during the timer, it stays in place. An intentional change to the same zero value cannot be detected. If a setting cannot be read, the tool keeps the snapshot for a later retry.

Enter 0.1–1440 minutes or press Enter. Keep the console open. When active, the tool temporarily disables lid sleep and idle sleep for both power sources on the current power plan. A hidden helper restores settings on process exit. After a power loss, launch again to recover the saved settings or use `Keep-Lid-Awake.cmd -Restore`.

Designed for short transitions such as carrying a laptop between workspaces. **Do not run a laptop inside a closed backpack.** Keep vents clear on a firm, ventilated surface. Sleep or shut down before packing. Manual sleep, low battery, microphone settings and connectivity can still interrupt work or calls.

### Keep Screen On

Double-click and enter 1–1440 whole minutes or press Enter. It requests display and system availability through SetThreadExecutionState. Normal idle behavior resumes when the process exits. It does not bypass a lock policy, manual sleep or lid closure. Avoid leaving sensitive conversations visible in public.

### Examples in PowerShell

```powershell
.\Keep-Lid-Awake.cmd -Minutes 45
.\Keep-Lid-Awake.cmd -Restore
.\Keep-Screen-On.ps1 -Minutes 20
```

### Running from source

GitHub's automatic source archives omit the executable. Run **Build.cmd** in the extracted folder to compile the [〔▤ launcher source〕](AgentPowerTools.cs) with the 64-bit .NET Framework C# compiler. Alternatively, **Tray.cmd** launches the tray directly. A command prompt may briefly appear when opening a batch file.

---

## Windows 智能体电源工具

**Keep Lid Awake** 适合在任务或语音通话期间短暂合盖，允许屏幕关闭。**Keep Screen On** 适合持续查看任务进度。无需安装或注册 Windows 服务。

### 从系统托盘启动

1. 打开[〔↓ 最新发行版〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest)，下载附件 **agent-power-tools-v1.1.2.zip**，将全部文件解压到同一个文件夹。
2. 在 64 位 Windows 上双击 **AgentPowerTools.exe**。托盘图标出现时不会打开终端，也不会自动开始计时。
3. 右键点击任务栏通知区域的图标，若图标隐藏，请展开托盘。选择计时功能及 15、30、60、120 或 240 分钟，菜单会显示结束时间。

「停止」只结束对应计时，「全部停止」结束两项计时，「停止并退出」同时退出托盘。托盘只管理从其菜单启动的计时，重复打开只保留一个实例。

### 独立计时入口

如需自定义时长，可用下方命令行入口。默认时长为 30 分钟，计时期间请保持对应窗口打开。两种模式均使用 Windows PowerShell。

### Keep Lid Awake · 临时合盖不休眠

计时到期、提前停止或异常恢复时，工具会分别检查接电和电池下的合盖动作、空闲睡眠时间。只有仍等于临时值（零）的项目才会还原，计时期间改成其他值的项目会保留。手动设为同样的零值无法区分。若读取失败，会保留原始快照以便重试。

双击 [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd)，输入 0.1–1440 分钟或按回车。确认生效后可合盖，允许息屏。当前电源方案在接电和使用电池时均临时关闭合盖与空闲睡眠。按回车、到期或进程意外退出后还原。断电后重新运行工具或使用 `Keep-Lid-Awake.cmd -Restore` 恢复。

携带笔记本时请注意散热。**不要让笔记本在封闭背包里持续运行。** 使用时放在坚硬、通风的表面，避免遮挡风口，装包前请睡眠或关机。手动睡眠、低电量、麦克风设置和网络中断仍可能影响任务或通话。

### Keep Screen On · 临时保持亮屏

双击 [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd)，输入 1–1440 的整数分钟数或按回车。适合不操作电脑时随时看一眼智能体的工作进度。程序通过 SetThreadExecutionState 请求保持亮屏和系统唤醒，到期或关闭窗口后恢复正常空闲策略。此功能不会绕过锁屏策略、手动睡眠或合盖动作。公共场所请注意聊天内容的隐私。

### 从源码运行

GitHub 自动生成的源码包不包含可执行文件。在解压目录中运行 **Build.cmd**，即可调用 64 位 .NET Framework C# 编译器编译[〔▤ 启动器源码〕](AgentPowerTools.cs)。也可以直接使用 **Tray.cmd** 启动托盘，打开批处理时可能短暂显示命令行窗口。
