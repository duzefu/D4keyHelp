; ========== GUI创建（现代卡片风格） ==========
/**
 * 创建主GUI界面
 */
CreateMainGUI() {
    global myGui, statusText, statusBar, presetTab, presetNames, currentPreset
    global startStopHotkeyCtrl, startStopMouseCtrl, startStopButton
    global MUI_FontName, MUI_T, MUI_Theme, MUI_CardBg

    MUI_SetTheme(MUI_LoadThemeSetting(A_ScriptDir "\settings.ini"))
    MUI_Startup()

    title := "c" MUI_Hex(MUI_T.title)
    text := "c" MUI_Hex(MUI_T.text)
    muted := "c" MUI_Hex(MUI_T.muted)
    faint := "c" MUI_Hex(MUI_T.faint)

    ; 创建主窗口
    myGui := Gui("", L("app.title"))
    myGui.BackColor := MUI_Hex(MUI_T.window)
    myGui.SetFont("s10 " text, MUI_FontName)
    myGui.MarginX := 16
    myGui.MarginY := 12

    ; 顶栏：应用标识、预设与外观
    MUI_Icon(myGui, 16, 16, 34, "mark", MUI_T.window)
    myGui.SetFont("s13 bold " title, MUI_FontName)
    myGui.AddText("x60 y17 w150 h32 +0x200", L("main.brand"))
    presetTab := ModernSegmented(myGui, 216, 13, 96, 40, presetNames)
    presetTab.OnEvent("Change", OnPresetTabChange)
    presetTab.OnEvent("ContextMenu", OnPresetTabRightClick)

    myGui.SetFont("s9 norm " faint, MUI_FontName)
    myGui.AddText("x632 y21 w144 h24 +0x200", L("main.renameHint"))
    themeButton := ModernButton(myGui, 782, 17, 92, 32
        , MUI_Theme = "dark" ? L("main.theme.toLight") : L("main.theme.toDark")
        , "secondary", {bg: MUI_T.window, fontSize: 9})
    themeButton.OnEvent("Click", ToggleTheme)
    themeButton.ctrl.ToolTip := L("main.theme.tip")
    langButton := ModernButton(myGui, 882, 17, 70, 32, Lang_SwitchButtonText()
        , "secondary", {bg: MUI_T.window, fontSize: 9})
    langButton.OnEvent("Click", ToggleLanguage)
    langButton.ctrl.ToolTip := L("main.lang.tip")

    ; 上方两栏共用表头，下方为自动喝药和工具留出独立操作区。
    MUI_AddCard(myGui, 16, 66, 596, 328)
    MUI_AddCard(myGui, 624, 66, 328, 328)
    MUI_AddCard(myGui, 16, 406, 596, 146)
    MUI_AddCard(myGui, 624, 406, 328, 146)
    MUI_Heading(myGui, 34, 80, "skills")
    MUI_Heading(myGui, 642, 80, "extra")
    MUI_Heading(myGui, 34, 416, "health")
    MUI_Heading(myGui, 642, 416, "tools")
    MUI_HeaderStrip(myGui, 28, 572)
    MUI_HeaderStrip(myGui, 636, 304)
    myGui.AddText("x36 y115 w80 h26 +0x200" MUI_HeaderBg, L("main.col.skill"))
    for name, pos in skillColumns.OwnProps()
        myGui.AddText(pos " y115 h26 Center +0x200" MUI_HeaderBg, L("main.col." name))
    myGui.AddText("x644 y115 w126 h26 +0x200" MUI_HeaderBg, L("main.col.action"))
    myGui.AddText("x774 y115 w66 h26 Center +0x200" MUI_HeaderBg, L("main.col.hotkey"))
    myGui.AddText("x842 y115 w98 h26 Center +0x200" MUI_HeaderBg, L("main.col.interval"))
    myGui.SetFont("s10 norm " text, MUI_FontName)
    CreateSkillRows()
    CreateExtraSettings()

    ; 底部操作栏
    MUI_AddCard(myGui, 16, 564, 936, 64)
    myGui.SetFont("s11 bold " muted, MUI_FontName)
    statusText := myGui.AddText("x36 y580 w220 h32 +0x200" MUI_CardBg, L("main.status.prefix") L("state.idle"))
    myGui.SetFont("s10 norm " text, MUI_FontName)
    myGui.AddText("x244 y582 w79 h28 +0x200 Right" MUI_CardBg, L("main.toggle.label"))
    startStopHotkeyCtrl := myGui.AddHotkey("x334 y583 w134", "F1")
    startStopMouseCtrl := myGui.AddDropDownList("x478 y583 w114 Choose1"
        , [L("main.toggle.keyboard"), L("main.toggle.middle"), L("main.toggle.side1"), L("main.toggle.side2")])
    ModernButton(myGui, 642, 577, 108, 38, L("main.save"), "secondary").OnEvent("Click", SaveSettings)
    startStopButton := ModernButton(myGui, 762, 577, 172, 38, L("main.start") "  (F1)", "primary", {fontSize: 11})
    startStopButton.OnEvent("Click", ToggleMacro)
    startStopHotkeyCtrl.OnEvent("Change", OnStartStopKeyboardChanged)
    startStopMouseCtrl.OnEvent("Change", OnStartStopMouseChanged)

    myGui.SetFont("s9 norm " faint, MUI_FontName)
    myGui.AddText("x582 y630 w366 h28 Right +0x200", L("main.shortcuts"))
}

/**
 * 初始化GUI
 */
InitializeGUI() {
    global myGui, statusBar, MUI_T, MUI_FontName

    ; 日志开关与轮转要在最早的日志写入之前初始化
    InitLogging()

    ; 全局异常兜底：记录并抑制错误弹窗，避免定时器线程因异常弹出对话框
    OnError(GlobalErrorHandler)

    ; 创建主GUI
    CreateMainGUI()

    ; 确认框归属主窗口，避免弹到窗口后面（按键修改确认、重命名等）
    myGui.Opt("+OwnDialogs")

    ; 底部状态条（用 Text 代替 StatusBar，以便跟随主题配色）
    myGui.SetFont("s9 norm c" MUI_Hex(MUI_T.muted), MUI_FontName)
    statusBar := myGui.AddText("x20 y630 w556 h28 +0x4300", L("main.ready"))
    MUI_ApplyNativeTheme(myGui)

    ; 先加载设置（在Show之前，避免Tab2内的DropDownList渲染不刷新）
    LoadSettings()
    RegisterStartStopHotkey()

    ; 显示GUI（此时下拉框值已正确设置，首次渲染即为正确状态）
    ShowMainWindow(myGui)

    ; 初始焦点放在只读状态栏，避免按键或方向键误改技能配置
    statusBar.Focus()

    ; 强制重绘窗口，确保所有控件（尤其是Tab2内的DropDownList）正确显示
    WinRedraw(myGui.Hwnd)

    ; 设置窗口事件处理 - 退出时自动保存
    myGui.OnEvent("Close", OnGuiClose)
    myGui.OnEvent("Escape", OnGuiClose)

    ; 退出兜底：停止定时器并释放所有被按住的按键，避免退出后游戏里按键卡住
    OnExit(CleanupOnExit)
}

; 高缩放或小屏时给超出工作区的方向加滚动条，避免启停栏落在任务栏下。
ShowMainWindow(gui) {
    MonitorGetWorkArea(MonitorGetPrimary(), &left, &top, &right, &bottom)
    scale := A_ScreenDPI / 96
    w := Round(968 * scale), h := Round(660 * scale)
    frame := Buffer(16, 0)
    style := DllCall("GetWindowLongW", "Ptr", gui.Hwnd, "Int", -16, "UInt")
    exStyle := DllCall("GetWindowLongW", "Ptr", gui.Hwnd, "Int", -20, "UInt")
    DllCall("AdjustWindowRectEx", "Ptr", frame, "UInt", style, "Int", false, "UInt", exStyle)
    maxW := right - left - NumGet(frame, 8, "Int") + NumGet(frame, 0, "Int")
    maxH := bottom - top - NumGet(frame, 12, "Int") + NumGet(frame, 4, "Int")
    if (w <= maxW && h <= maxH) {
        gui.Show("w968 h660")
        return
    }
    vertical := h > maxH || (w > maxW && h > maxH - SysGet(3))
    horizontal := w > maxW - (vertical ? SysGet(2) : 0)
    if vertical
        gui.Opt("+0x200000")
    if horizontal
        gui.Opt("+0x100000")
    pageW := horizontal ? Floor((maxW - (vertical ? SysGet(2) : 0)) / scale) : 968
    pageH := vertical ? Floor((maxH - (horizontal ? SysGet(3) : 0)) / scale) : 660
    gui.Show("Hide w" pageW " h" pageH)
    MUI_GetClientSize(gui.Hwnd, &cw, &ch)
    for axis, extent in [w, h] {
        page := axis = 1 ? cw : ch
        if (page >= extent)
            continue
        info := Buffer(28, 0) ; SCROLLINFO：范围和可见页大小使用物理像素
        NumPut("UInt", 28, "UInt", 3, "Int", 0, "Int", extent - 1, "UInt", page, info)
        DllCall("SetScrollInfo", "Ptr", gui.Hwnd, "Int", axis - 1, "Ptr", info, "Int", true)
        OnMessage(0x114 + axis - 1, ScrollMainWindow.Bind(page, extent - page))
    }
    gui.Show()
    ; Hotkey 不支持 Focus 事件，键盘导航完成后再读取实际焦点。
    OnMessage(0x100, ScrollAfterTab)
}

ScrollAfterTab(wParam, lParam, msg, hwnd) {
    if (wParam = 9 && WinActive(myGui.Hwnd))
        SetTimer(RevealFocusedControl, -1)
}

; Tab 切换焦点时只滚动遮住控件的部分。初始焦点在只读状态栏，保留顶部视图。
RevealFocusedControl() {
    ctrl := myGui.FocusedCtrl
    if (!ctrl || ctrl = statusBar)
        return
    rc := Buffer(16, 0)
    DllCall("GetWindowRect", "Ptr", ctrl.Hwnd, "Ptr", rc)
    DllCall("MapWindowPoints", "Ptr", 0, "Ptr", myGui.Hwnd, "Ptr", rc, "UInt", 2)
    MUI_GetClientSize(myGui.Hwnd, &cw, &ch)
    for i, page in [cw, ch] {
        axis := i - 1
        start := NumGet(rc, axis * 4, "Int")
        end := NumGet(rc, axis * 4 + 8, "Int")
        distance := start < 0 ? start : Max(0, end - page)
        if distance {
            pos := DllCall("GetScrollPos", "Ptr", myGui.Hwnd, "Int", axis)
            PostMessage(0x114 + axis, (Max(0, pos + distance) << 16) | 4, 0, , myGui.Hwnd)
        }
    }
}

ScrollMainWindow(page, limit, wParam, lParam, msg, hwnd) {
    if (hwnd != myGui.Hwnd || lParam) ; 忽略数字框等子控件的滚动通知
        return
    axis := msg - 0x114
    pos := DllCall("GetScrollPos", "Ptr", hwnd, "Int", axis)
    step := Round(36 * A_ScreenDPI / 96)
    targets := [pos - step, pos + step, pos - page, pos + page, wParam >> 16, wParam >> 16, 0, limit]
    command := wParam & 0xFFFF
    if (command >= targets.Length)
        return
    target := Max(0, Min(limit, targets[command + 1]))
    DllCall("SetScrollPos", "Ptr", hwnd, "Int", axis, "Int", target, "Int", true)
    delta := pos - target
    DllCall("ScrollWindow", "Ptr", hwnd, "Int", axis ? 0 : delta, "Int", axis ? delta : 0, "Ptr", 0, "Ptr", 0)
    WinRedraw(hwnd)
    return 0
}

/**
 * 全局异常处理：写日志并抑制错误弹窗
 * 定时器/热键线程里未捕获的异常如果冒泡到默认处理器，会弹窗打断宏的运行
 * @param {Object} err - Error 对象
 * @param {String} mode - 出错时的执行模式
 * @returns {Boolean} - true 表示已处理，不再弹窗
 */
GlobalErrorHandler(err, mode) {
    global isRunning

    try {
        LogError("未处理异常 [" mode "] " err.Message
            . " | 位置: " (err.File = "" ? "?" : err.File) ":" err.Line
            . " | 宏运行中: " (isRunning ? "是" : "否"))
    } catch {
        ; 记录异常时再次出错，忽略（避免死循环）
    }

    return true
}

/**
 * 根据运行状态更新开始/停止按钮（运行中显示红色“停止”）
 */
UpdateStartStopButton() {
    global startStopButton, isRunning
    if (startStopButton = "")
        return
    key := GetStartStopHotkeyDisplay()
    action := isRunning ? L("main.stop") : L("main.start")
    startStopButton.ctrl.ToolTip := action "  (" key ")"
    startStopButton.Text := StrLen(key) > 10 ? action : startStopButton.ctrl.ToolTip
    startStopButton.SetStyle(isRunning ? "danger" : "primary")
}

/**
 * 切换浅色/深色主题（保存后重新加载脚本生效）
 */
ToggleTheme(*) {
    global isRunning, statusBar, MUI_Theme
    if (isRunning) {
        statusBar.Text := L("status.themeStopFirst")
        return
    }
    try {
        SaveSettings()
        IniWrite(MUI_Theme = "dark" ? "light" : "dark", A_ScriptDir "\settings.ini", "UI", "Theme")
    } catch as err {
        statusBar.Text := L("status.themeFailed", err.Message)
        DebugLog("切换主题失败: " . err.Message)
        return
    }
    Reload()
}

/**
 * 切换界面语言（保存后重新加载脚本生效）
 * 与切换主题同一套路：宏运行中不允许，避免运行中被重载打断
 */
ToggleLanguage(*) {
    global isRunning, statusBar, appLang
    if (isRunning) {
        statusBar.Text := L("status.langStopFirst")
        return
    }
    try {
        appLang := (appLang = "zh") ? "en" : "zh"
        SaveSettings()   ; SaveGeneralSettings 会把 [UI] Language 一起写入
    } catch as err {
        statusBar.Text := L("status.langFailed", err.Message)
        DebugLog("切换语言失败: " . err.Message)
        return
    }
    Reload()
}

/**
 * GUI关闭事件处理 - 退出前自动保存设置
 */
OnGuiClose(*) {
    try {
        SaveSettings()
        DebugLog("退出前已自动保存设置")
    } catch as err {
        DebugLog("退出前保存设置失败: " err.Message)
    }
    ExitApp()
}
