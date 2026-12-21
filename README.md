# Agent Power Tools for Windows

Use **Keep Lid Awake** to keep a task or voice call going when you briefly close your laptop. Use **Keep Screen On** to check progress without moving the mouse. The two standalone timers default to 30 minutes and require no installation or Windows service.

[〔↓ Latest release〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ 简体中文〕](#windows-智能体电源工具) · [〔→ 繁體中文（臺灣）〕](#windows-代理程式電源工具)

### Start from the notification area

1. Download **agent-power-tools-v1.2.0.zip** from the latest release. Extract all files to one folder.
2. On 64-bit Windows, double-click **AgentPowerTools.exe**. A tray icon appears. Timers start only when selected.
3. Right-click the icon in the taskbar notification area. If the icon is hidden, open the tray overflow. Choose a timer and select 15, 30, 60, 120 or 240 minutes. The menu shows the end time for each active timer.

Select **Stop** for one timer, **Stop all** for both, or **Exit and stop** to end the tray's timers and close it. The tray controls timers started from its menu and allows one instance per Windows session.

### Change the language

Choose **Language** in the tray menu, then select **English**, **简体中文** or **繁體中文（臺灣）**. Labels and statuses change immediately. The choice is saved for your Windows user and applies the next time you open a standalone timer or launch the tray. The first launch uses the Windows display language for Chinese and English for other languages.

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

[〔↓ 最新发行版〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ English〕](#agent-power-tools-for-windows) · [〔→ 繁體中文（臺灣）〕](#windows-代理程式電源工具)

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

---

## Windows 代理程式電源工具

**闔蓋時防止睡眠**可讓筆電在短暫闔蓋時繼續執行任務或進行語音通話。**保持螢幕開啟**讓你無須移動滑鼠就能查看任務進度。兩個獨立計時器預設皆為 30 分鐘，無須安裝軟體或註冊 Windows 服務。

[〔↓ 最新發行版〕](https://github.com/ZhongTianyang0915/agent-power-tools/releases/latest) · [〔→ English〕](#agent-power-tools-for-windows) · [〔→ 简体中文〕](#windows-智能体电源工具)

### 從通知區域啟動

1. 下載最新發行版的 **agent-power-tools-v1.2.0.zip**，將所有檔案解壓縮到同一個資料夾。
2. 在 64 位元 Windows 上按兩下 **AgentPowerTools.exe**。通知區域會顯示圖示，選擇計時前不會開始計時。
3. 用滑鼠右鍵點選工作列通知區域的圖示。若圖示隱藏，請展開通知區域的隱藏圖示。選擇功能及 15、30、60、120 或 240 分鐘，選單會顯示各項計時的結束時間。

「停止」結束對應計時，「全部停止」結束兩項計時，「停止並結束」會結束從該選單啟動的計時並關閉工具。通知區域的工具可管理從它的選單啟動的計時。每個 Windows 工作階段只會執行一個執行個體。

### 切換語言

在通知區域的選單選取「語言」，再選擇 **English**、**简体中文**或**繁體中文（臺灣）**。選單與狀態會立即更新。設定會儲存在目前的 Windows 使用者帳戶，下次啟動工具或獨立計時器時會沿用。首次執行時，Windows 顯示語言為中文就會選擇對應的中文介面，其他語言使用英文。

升級前，請選擇「停止並結束」並關閉獨立計時視窗，接著將新版完整解壓縮到資料夾。請將 `Language.ps1` 和其他指令碼放在一起。

### 獨立計時器

如需自訂時間，請使用下列獨立啟動檔。兩個啟動檔皆透過 Windows PowerShell 執行。計時期間請保持對應的視窗開啟。

| 啟動檔 | 時間 | 提早停止 |
| --- | --- | --- |
| [〔▤ Keep-Lid-Awake.cmd〕](Keep-Lid-Awake.cmd) | 0.1–1440 分鐘 | 在原本的視窗按 Enter。 |
| [〔▤ Keep-Screen-On.cmd〕](Keep-Screen-On.cmd) | 1–1440 的整數分鐘數 | 關閉對應的視窗。 |

#### 闔蓋時防止睡眠

計時期間，使用中的電源計畫會暫時停用接上電源及使用電池時的闔蓋睡眠與閒置睡眠。螢幕仍可關閉。計時到期或提早停止時，工具會逐一檢查設定。仍為暫時值（零）的項目才會還原。如果在計時期間改成其他值，工具會保留該設定。手動改成相同的零值則無法辨識。讀取設定失敗時，工具會保留原設定的快照供日後重試。

計時處理程序結束後，可由背景輔助處理程序還原設定。若遇到斷電，請重新啟動工具或執行 `Keep-Lid-Awake.cmd -Restore` 還原已儲存的設定。

這項功能適合短暫移動時使用。**放入封閉的背包前，請先讓筆電進入睡眠或關機。** 使用時將筆電放在堅固、通風的表面，保持散熱孔暢通。手動睡眠、電量過低、麥克風設定及網路中斷仍可能影響任務或通話。

#### 保持螢幕開啟

計時器透過 `SetThreadExecutionState` 要求系統與螢幕保持喚醒。處理程序結束後會回復平常的閒置行為。鎖定螢幕原則、手動睡眠及闔蓋動作仍會生效。在公共場所請留意螢幕上的敏感資訊。

### PowerShell 範例

```powershell
.\Keep-Lid-Awake.cmd -Minutes 45
.\Keep-Lid-Awake.cmd -Restore
.\Keep-Screen-On.ps1 -Minutes 20
```

### 從原始碼執行

GitHub 自動產生的原始碼壓縮檔沒有執行檔。可在解壓縮的資料夾中執行 **Build.cmd**，以 64 位元 .NET Framework C# 編譯器編譯啟動程式。也可執行 **Tray.cmd** 從通知區域啟動。開啟批次檔時可能會短暫顯示命令提示字元視窗。[〔▤ 啟動程式原始碼〕](AgentPowerTools.cs)

在原始碼資料夾執行 `powershell.exe -NoProfile -STA -File .\Tray.ps1 -SelfTest` 即可離線檢查語言功能。檢查會使用暫存語言設定及模擬的計時狀態。
