# Agent Power Tools for Windows

Choose **Keep Lid Awake** to close your laptop briefly during a task or voice call. Choose **Keep Screen On** to glance at an AI agent’s progress without moving the mouse. Both Windows tools default to 30 minutes and run without installation or a background service.

**[Download the ZIP](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest)** · **[简体中文](#windows-智能体电源工具)**

Open **Tray.cmd**, then right-click the tray icon. Both timers have independent 15, 30, 60, 120 and 240 minute presets. The menus show end times. Stop one, stop all or exit to stop both. Only timers started by this tray are managed. For custom times, use the separate launchers below.

Extract the ZIP and keep each `.cmd` file beside its matching `.ps1` file. Both tools use Windows PowerShell.

| Launcher | Use | Stop early |
| --- | --- | --- |
| **[Keep-Lid-Awake.cmd](Keep-Lid-Awake.cmd)** | Close a laptop while a task or voice call continues. The display can switch off. | Press Enter in its original window. |
| **[Keep-Screen-On.cmd](Keep-Screen-On.cmd)** | Leave the screen visible so you can glance at agent progress without touching the mouse. | Close its console window. |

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

---

## Windows 智能体电源工具

打开 **Tray.cmd**，右击托盘图标即可分别启用两种计时。支持 15、30、60、120、240 分钟，菜单显示结束时间。可单独停止、全部停止或退出。托盘仅管理从该入口启动的计时。自定义时长可继续用原入口。

任务或语音通话还在进行，想短暂合上笔记本？选 **Keep Lid Awake**。想随时抬头查看 AI 的工作进度，又不想反复移动鼠标唤醒屏幕？选 **Keep Screen On**。两个工具都默认运行 30 分钟，无需安装或常驻服务。

**[下载并解压 ZIP](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest)**，将每个 `.cmd` 文件和同名 `.ps1` 文件放在一起。两个工具都使用 Windows PowerShell。

### Keep Lid Awake · 临时合盖不休眠

计时到期、提前停止或异常恢复时，工具会分别检查接电和电池下的合盖动作、空闲睡眠时间。只有仍等于临时值（零）的项目才会还原，计时期间改成其他值的项目会保留。手动设为同样的零值无法区分。若读取失败，会保留原始快照以便重试。

双击 **[Keep-Lid-Awake.cmd](Keep-Lid-Awake.cmd)**，输入 0.1–1440 分钟或按回车。确认生效后可合盖，允许息屏。当前电源方案在接电和使用电池时均临时关闭合盖与空闲睡眠。按回车、到期或进程意外退出后还原。断电后重新运行工具或使用 `Keep-Lid-Awake.cmd -Restore` 恢复。

携带笔记本时请注意散热。**不要让笔记本在封闭背包里持续运行。** 使用时放在坚硬、通风的表面，避免遮挡风口，装包前请睡眠或关机。手动睡眠、低电量、麦克风设置和网络中断仍可能影响任务或通话。

### Keep Screen On · 临时保持亮屏

双击 **[Keep-Screen-On.cmd](Keep-Screen-On.cmd)**，输入 1–1440 的整数分钟数或按回车。适合不操作电脑时随时看一眼智能体的工作进度。程序通过 SetThreadExecutionState 请求保持亮屏和系统唤醒，到期或关闭窗口后恢复正常空闲策略。此功能不会绕过锁屏策略、手动睡眠或合盖动作。公共场所请注意聊天内容的隐私。
