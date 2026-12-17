# Agent Power Tools for Windows

Choose **Keep Lid Awake** to close your laptop briefly during a task or voice call. Choose **Keep Screen On** to glance at an AI agent’s progress without moving the mouse. Both Windows tools default to 30 minutes and run without installation or a background service.

**[Download the ZIP](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest)** · **[简体中文](#windows-智能体电源工具)**

Extract the ZIP and keep each `.cmd` file beside its matching `.ps1` file. Both tools use Windows PowerShell.

| Launcher | Use | Stop early |
| --- | --- | --- |
| **[Keep-Lid-Awake.cmd](Keep-Lid-Awake.cmd)** | Close a laptop while a task or voice call continues. The display can switch off. | Press Enter in its original window. |
| **[Keep-Screen-On.cmd](Keep-Screen-On.cmd)** | Leave the screen visible so you can glance at agent progress without touching the mouse. | Close its console window. |

### Keep Lid Awake

Double-click, enter 0.1–1440 minutes or press Enter. Wait for the confirmation before closing the lid. This changes the current power plan's plugged-in and battery lid actions to Do nothing. Keep the console open. On expiry it restores both values. After a crash or forced close, run the tool again to recover the saved values from %LOCALAPPDATA%\Keep-Lid-Awake-state.json. A second run may be needed to start a fresh timer.

Designed for short transitions such as carrying a laptop between workspaces. **Do not run a laptop inside a closed backpack.** Keep vents clear on a firm, ventilated surface. Sleep or shut down before packing. Idle sleep, low battery, microphone settings and connectivity can still interrupt work or calls.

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

任务或语音通话还在进行，想短暂合上笔记本？选 **Keep Lid Awake**。想随时抬头查看 AI 的工作进度，又不想反复移动鼠标唤醒屏幕？选 **Keep Screen On**。两个工具都默认运行 30 分钟，无需安装或常驻服务。

**[下载并解压 ZIP](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest)**，将每个 `.cmd` 文件和同名 `.ps1` 文件放在一起。两个工具都使用 Windows PowerShell。

### Keep Lid Awake · 临时合盖不休眠

在工位之间移动、暂时合上笔记本时，让智能体继续工作或保持语音通话，允许屏幕关闭。双击 **[Keep-Lid-Awake.cmd](Keep-Lid-Awake.cmd)**，输入 0.1–1440 分钟或按回车。看到确认信息后再合盖，保持命令行窗口打开。程序会暂时把当前电源计划的接电和电池合盖动作设为“不采取任何操作”，到期自动恢复。提前结束请在原窗口按回车。若强制关闭或意外中断，重新运行可从 %LOCALAPPDATA%\Keep-Lid-Awake-state.json 恢复原设置，再运行一次即可重新计时。

携带笔记本时请注意散热。**不要让笔记本在封闭背包里持续运行。** 使用时放在坚硬、通风的表面，避免遮挡风口，装包前请睡眠或关机。空闲睡眠、低电量、麦克风设置和网络中断仍可能影响任务或通话。

### Keep Screen On · 临时保持亮屏

双击 **[Keep-Screen-On.cmd](Keep-Screen-On.cmd)**，输入 1–1440 的整数分钟数或按回车。适合不操作电脑时随时看一眼智能体的工作进度。程序通过 SetThreadExecutionState 请求保持亮屏和系统唤醒，到期或关闭窗口后恢复正常空闲策略。此功能不会绕过锁屏策略、手动睡眠或合盖动作。公共场所请注意聊天内容的隐私。
