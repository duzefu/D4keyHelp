; 冒烟测试：加载全部模块 + 创建界面，1.5 秒后自动退出
; 用来确认改动后「脚本能正常加载、界面能正常创建、设置能正常保存」
; 运行：AutoHotkey64.exe tests\SmokeTest.ahk，结果写在 tests\smoke_result.txt
#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon

; 与应用完全一致的模块加载顺序
#Include "..\utils\Lang.ahk"
#Include "..\core\GlobalVars.ahk"
#Include "..\utils\Logger.ahk"
#Include "..\utils\Settings.ahk"
#Include "..\core\WindowManager.ahk"
#Include "..\core\TimerManager.ahk"
#Include "..\core\MacroControl.ahk"
#Include "..\core\HotkeyManager.ahk"
#Include "..\core\Interaction.ahk"
#Include "..\gui\ModernUI.ahk"
#Include "..\gui\MainGUI.ahk"
#Include "..\gui\SkillControls.ahk"
#Include "..\gui\MouseControls.ahk"
#Include "..\functions\SkillSystem.ahk"
#Include "..\functions\MouseActions.ahk"
#Include "..\functions\UtilityActions.ahk"
#Include "..\functions\HealthGlobe.ahk"
#Include "..\functions\ConditionSystem.ahk"
#Include "..\hotkeys\GameHotkeys.ahk"

report := A_ScriptDir "\smoke_result.txt"
if FileExist(report)
    FileDelete report
Append(text) {
    global report
    FileAppend text "`n", report, "UTF-8"
}

try {
    InitializeGUI()
    Append "GUI 创建成功"
} catch as err {
    Append "GUI 创建失败: " err.Message " @" err.File ":" err.Line
}

try {
    if (GetStartStopHotkeyDisplay("^F10") != "Ctrl+F10" || GetStartStopHotkeyDisplay("^+F10") != "Ctrl+Shift+F10")
        throw Error("启停组合键显示错误")
    if (myGui.FocusedCtrl != statusBar)
        throw Error("启动焦点未落在只读状态栏")
    strategy := skillControls[1].strategy.Value
    ControlSend("{Down}{Right}", statusBar)
    Sleep 50
    if (skillControls[1].strategy.Value != strategy)
        throw Error("方向键改变了技能一策略")
    Append "启动焦点正常"
} catch as err {
    Append "启动焦点检查失败: " err.Message
}

; 让已排队的自动保存在确认框内执行，再检查取消和确认两条路径。
TestHotkeySave(ctrl, section, name, accept) {
    global autoSaveTimer
    file := A_ScriptDir "\settings.ini"
    section := GetPresetPrefix() section
    original := ctrl.lastKey
    candidate := original = "F8" ? "F9" : "F8"
    keyDuringDialog := unset
    started := A_TickCount
    ReplyToDialog() {
        if (A_TickCount - started > 5000) {
            Append "改键自动保存失败: 等待确认框超时"
            ExitApp(1)
        }
        if (autoSaveTimer != 0)
            return
        dialog := WinExist(L("confirm.title") " ahk_class #32770 ahk_pid " DllCall("GetCurrentProcessId"))
        if dialog {
            ; WM_COMMAND，IDYES / IDNO，只操作测试进程自己的确认框
            keyDuringDialog := ctrl.Value
            PostMessage(0x111, accept ? 6 : 7, 0, , dialog)
        }
    }
    try {
        ; 模拟按键框已更新、Change 回调尚未执行时的保存。
        ctrl.Value := candidate
        SaveSettings()
        if (IniRead(file, section, name) != original)
            throw Error(name " 回调前误存了临时按键")

        IniWrite("pending", file, section, name)
        ScheduleAutoSave()
        SetTimer(ReplyToDialog, 50)
        OnGuardedHotkeyChange(ctrl)
        SetTimer(ReplyToDialog, 0)
        if (!IsSet(keyDuringDialog) || keyDuringDialog != original || IniRead(file, section, name) != original)
            throw Error(name " 确认期间控件或配置的按键不正确")
        expected := accept ? candidate : original
        if (ctrl.Value != expected || ctrl.lastKey != expected)
            throw Error(name " 确认后按键不正确")
        if accept {
            while (autoSaveTimer != 0 && A_TickCount - started < 5000)
                Sleep 25
            if (IniRead(file, section, name) != expected)
                throw Error(name " 确认后未保存新按键")
        }
    } finally {
        SetTimer(ReplyToDialog, 0)
        ctrl.lastKey := original
        ctrl.Value := original
        SaveSettings()
    }
}
try {
    TestHotkeySave(skillControls[1].key, "Skills", "Skill1Key", false)
    TestHotkeySave(utilityControls.potion.key, "Utility", "PotionKey", false)
    TestHotkeySave(utilityControls.forceMove.key, "Utility", "ForceMoveKey", true)
    Append "改键确认期间自动保存正常"
} catch as err {
    Append "改键自动保存失败: " err.Message " @" err.Line
}

; 两个按钮的回调直接调用一遍（不依赖点击）
try {
    TestHealthDetect()
    DetectHealthGlobeDelayed()
    Append "检测血球回调正常: " statusBar.Text
} catch as err {
    Append "检测血球按钮回调异常: " err.Message " @" err.File ":" err.Line
}
TestPotionControls() {
    global healthLastState, healthLastPct
    potion := utilityControls.potion, health := utilityControls.healthCheck
    file := A_ScriptDir "\potion-" A_TickCount ".ini"
    oldState := healthLastState, oldPct := healthLastPct
    SaveUtilitySettings(file, "Original_")
    try {
        ; 旧版可独立保存两个开关，包括勾选检测但关闭喝药的组合。
        Loop 4 {
            prefix := "Preset" A_Index "_", section := prefix "Utility"
            enabled := Mod(A_Index, 2), byHp := A_Index > 2
            IniWrite(enabled, file, section, "PotionEnable")
            IniWrite(byHp, file, section, "HealthCheckEnable")
            IniWrite(12000 + A_Index, file, section, "PotionInterval")
            IniWrite(40 + A_Index, file, section, "HealthThreshold")
            IniWrite(0, file, section, "HealthShieldSafe")
            LoadUtilitySettings(file, prefix)
            if (potion.mode.Value != (byHp ? POTION_BY_HP : POTION_TIMED) || healthCheckEnabled != byHp)
                throw Error("旧预设策略未恢复 " prefix)
            for ctrl in [potion.key, potion.mode, potion.interval, potion.spinner]
                if (ctrl.Enabled != enabled)
                    throw Error("喝药控件状态错误 " prefix ctrl.Type)
            for ctrl in [health.threshold, health.spinner, health.shieldSafe]
                if (ctrl.Enabled != (enabled && byHp))
                    throw Error("血量控件状态错误 " prefix ctrl.Type)
            if !health.testButton.ctrl.Enabled
                throw Error("检测血球按钮不应置灰")
            SaveUtilitySettings(file, "Copy_")
            for field in ["PotionEnable", "HealthCheckEnable", "PotionInterval", "HealthThreshold", "HealthShieldSafe"]
                if (IniRead(file, "Copy_Utility", field) != IniRead(file, section, field))
                    throw Error("喝药预设回写错误 " field)
        }
        LoadUtilitySettings(file, "Preset3_")
        potion.enable.Value := 1
        UpdatePotionControls()
        if (!health.threshold.Enabled || potion.interval.Value != 12003 || health.threshold.Value != 43)
            throw Error("重新启用时配置丢失")
        potion.mode.Choose(POTION_TIMED)
        OnPotionModeChanged()
        if (healthCheckEnabled || health.threshold.Enabled || potion.interval.Value != 12003)
            throw Error("定时喝药未正确禁用阈值")
        potion.mode.Choose(POTION_BY_HP)
        OnPotionModeChanged()
        if (!healthCheckEnabled || potion.interval.Value != 1500 || !health.shieldSafe.Enabled)
            throw Error("按血量喝药未调整过长间隔")
        healthLastState := "ok", healthLastPct := 43
        UpdateHealthStatusText(true)
        if (healthStatusText.Text != L("health.ui.safe", 43, 43))
            throw Error("血量等于阈值时不应喝药")
        healthLastPct := 42.98
        UpdateHealthStatusText(true)
        if (healthStatusText.Text != L("health.ui.low", "42.9", 43))
            throw Error("低血量提示错误")
        potion.enable.Value := 0
        UpdatePotionControls()
        if (healthStatusText.Text != L("health.ui.reading", "42.9"))
            throw Error("未启用喝药时只能显示血量读数")
    } finally {
        healthLastState := oldState, healthLastPct := oldPct
        LoadUtilitySettings(file, "Original_")
        FileDelete(file)
    }
}
try {
    TestPotionControls()
    Append "自动喝药策略、控件状态、读数和旧预设兼容正常"
} catch as err {
    Append "自动喝药检查失败: " err.Message " @" err.File ":" err.Line
}
try {
    ; 左右键技能行的按键框：下拉项 / 键盘键 / 鼠标侧键 / 无效输入
    ctrl := mouseControls.left.key
    got := []
    for key in ["5", "RButton", "xbutton1", "LButton"] {
        SetMouseSlotKey(ctrl, key)
        got.Push(ResolveMouseSlotKey(ctrl))
    }
    ctrl.Text := "不存在的键"
    got.Push(ResolveMouseSlotKey(ctrl))
    ; 输入任意字符串后：运行/存盘仍用最后一次有效按键，失去焦点时恢复显示
    SetMouseSlotKey(ctrl, "5")
    ctrl.Text := "abc"
    OnMouseSlotKeyChange(ctrl)
    got.Push(GetMouseSlotKey(ctrl))
    OnMouseSlotKeyBlur(ctrl)
    got.Push(ctrl.Text)
    SetMouseSlotKey(ctrl, "LButton")
    joined := ""
    for k in got
        joined .= k "|"
    if (joined = "5|RButton|XButton1|LButton||5|5|")
        Append "左右键按键解析正常"
    else
        Append "左右键按键解析失败: " joined
} catch as err {
    Append "左右键按键解析异常: " err.Message " @" err.File ":" err.Line
}
try {
    SaveSettings()
    Append "保存设置正常"
} catch as err {
    Append "保存设置异常: " err.Message " @" err.File ":" err.Line
}
try {
    ; 热键防抖：首次生效 / 连发或间隔内忽略 / 超过间隔再次生效 / 不同键互不影响
    ; 用虚构键名，GetKeyState 读不到按下 → 下一轮检查即解锁，只剩"最小间隔"这一层
    got := ""
    got .= HotkeyDebounceAccept("SmokeKeyA", 200)
    got .= HotkeyDebounceAccept("SmokeKeyA", 200)
    Sleep 80
    got .= HotkeyDebounceAccept("SmokeKeyA", 200)
    Sleep 200
    got .= HotkeyDebounceAccept("SmokeKeyA", 200)
    got .= HotkeyDebounceAccept("SmokeKeyB", 200)
    if (got = "10011")
        Append "热键防抖正常"
    else
        Append "热键防抖失败: " got
} catch as err {
    Append "热键防抖异常: " err.Message " @" err.File ":" err.Line
}

; 用原生控件的实际字体测量单行文字，防止英文标签换行后被固定高度裁掉。
CheckLabelFits(ctrl, text) {
    dc := DllCall("GetDC", "Ptr", ctrl.Hwnd, "Ptr")
    font := SendMessage(0x31, 0, 0, ctrl)  ; WM_GETFONT
    oldFont := DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font, "Ptr")
    try {
        rect := Buffer(16, 0)
        DllCall("DrawTextW", "Ptr", dc, "Str", text, "Int", -1, "Ptr", rect, "UInt", 0xC20)
        MUI_GetClientSize(ctrl.Hwnd, &width, &height)
        if (ctrl.Type = "CheckBox")
            width -= Round(13 * A_ScreenDPI / 96) + Round(6 * A_ScreenDPI / 96)  ; 勾选框及文字间距
        else if (ctrl.Type = "DropDownList" || ctrl.Type = "DDL")
            width -= 4 * Round(6 * A_ScreenDPI / 96)  ; 与 MUI_PaintField 的左右留白一致
        else if (ctrl.Type = "ComboBox")
            width -= Round(22 * A_ScreenDPI / 96)  ; 原生下拉箭头及内边距
        if (NumGet(rect, 8, "Int") > width || NumGet(rect, 12, "Int") > height)
            throw Error("单行文字超出控件 " text " (" width "x" height ")")
    } finally {
        DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldFont)
        DllCall("ReleaseDC", "Ptr", ctrl.Hwnd, "Ptr", dc)
    }
}

CheckSplitLayout() {
    ; 检查整行边界，避免随机框掉进动作栏或交互行压到血量区。
    utilityControls.dodge.enable.GetPos(&actionX)
    utilityControls.potion.enable.GetPos(, &healthY)
    previousBottom := 0
    for row in [skillControls[1], skillControls[2], skillControls[3], skillControls[4], mouseControls.left, mouseControls.right, splitControls] {
        row.key.GetPos(, &y, , &h)
        row.label.GetPos(, &labelY)
        if (y < previousBottom || y + h > healthY || Abs(labelY - y) > 1)
            throw Error("技能或交互行垂直位置异常 " row.label.Text)
        if row.HasProp("random") {
            row.random.GetPos(&x, &checkY, &width)
            if (x + width > actionX || Abs(checkY - y) > 1)
                throw Error("随机框位置异常 " row.label.Text)
        }
        previousBottom := y + h
    }
    for name in ["key", "mode", "delay"] {
        reference := name = "mode" ? "strategy" : name
        mouseControls.left.%reference%.GetPos(&left, , &width)
        splitControls.%name%.GetPos(&x, , &w)
        if (x != left || w != width)
            throw Error("交互行与技能列未对齐 " name)
    }
    ; 两种语言共用控件和字体，一次冒烟同时检查中英文长度。
    translations := Map()
    for name, item in LANG_TABLE {
        translations[item.%appLang%] := item
        if (SubStr(name, 1, 6) = "state.") {
            for lang in ["zh", "en"]
                CheckLabelFits(statusText, Lang_Get("main.status.prefix", lang) item.%lang%)
        }
    }
    for ctrl in myGui {
        if (!ctrl.Visible || (ctrl.Type != "Text" && ctrl.Type != "CheckBox") || ctrl.Text = "" || ctrl = statusBar)
            continue
        CheckLabelFits(ctrl, ctrl.Text)
        if translations.Has(ctrl.Text) {
            item := translations[ctrl.Text]
            CheckLabelFits(ctrl, appLang = "zh" ? item.en : item.zh)
        }
    }
    for lang in ["zh", "en"] {
        for name in ["potion.timed", "potion.byHp"]
            CheckLabelFits(utilityControls.potion.mode, Lang_Get(name, lang))
        for name in ["split.manual", "split.pause", "split.repeat"]
            CheckLabelFits(splitControls.mode, Lang_Get(name, lang))
        for name in ["mouseKey.lbutton", "mouseKey.rbutton"]
            CheckLabelFits(splitControls.key, Lang_Get(name, lang))
    }
}

TestSplitInteraction() {
    global isRunning, isPaused, tabPaused, interacting, temporaryPaused
    file := A_ScriptDir "\split-" A_TickCount ".ini"
    original := A_ScriptDir "\settings.ini"
    prefix := GetPresetPrefix()
    SaveSettings()
    try {
        IniWrite("XButton1", file, "Preset2_Mouse", "LeftClickKey")
        LoadMouseSettings(file, "Preset2_")
        if (splitControls.enable.Value || splitControls.key.Visible || GetMouseSlotKey(mouseControls.left.key) != "XButton1")
            throw Error("旧配置的左键绑定未保留")
        splitControls.enable.Value := 1
        ToggleSplit()
        if (GetMouseSlotKey(mouseControls.left.key) != "XButton1" || !splitControls.key.Visible || splitControls.delay.Visible)
            throw Error("首次拆分改写了自定义键，或交互行显示不正确")
        SetMouseSlotKey(mouseControls.left.key, "5")
        splitControls.mode.Choose(2)
        splitControls.delay.Value := 725
        UpdateSplitTiming()
        CheckSplitLayout()
        Append "交互列对齐与单行文字宽高正常 (" appLang ")"
        SaveMouseSettings(file, "Preset1_")
        LoadMouseSettings(file, "Preset2_")
        if (splitControls.mode.Value != 1 || splitControls.delay.Value != 500 || splitControls.enable.Value)
            throw Error("拆分设置串到了旧预设")
        LoadMouseSettings(file, "Preset1_")
        if (!splitControls.delay.Visible || splitControls.delay.Value != 725 || splitControls.mode.Value != 2)
            throw Error("暂停策略或延迟未恢复")
        splitControls.mode.Choose(INTERACT_REPEAT)
        UpdateSplitTiming()
        if (!splitControls.interval.Visible || splitControls.delay.Visible || splitControls.delayLabel.Visible
            || splitControls.interval.Value != 300)
            throw Error("自动连点未正确显示独立间隔")
        splitControls.interval.GetPos(&x, , &w)
        mouseControls.left.interval.GetPos(&left, , &width)
        if (x != left || w != width)
            throw Error("交互连点间隔与技能列未对齐")
        if (InteractionInterval(0) != 20 || InteractionInterval(70000) != 60000 || InteractionInterval("") != 300)
            throw Error("交互连点间隔边界处理不正确")
        splitControls.interval.Value := 175
        SetMouseSlotKey(splitControls.key, "F")
        SaveMouseSettings(file, "Preset3_")
        LoadMouseSettings(file, "Preset2_")
        if (splitControls.interval.Value != 300 || splitControls.interval.Visible || splitControls.mode.Value != INTERACT_MANUAL)
            throw Error("旧预设误启用连点或沿用其他预设间隔")
        LoadMouseSettings(file, "Preset3_")
        if (splitControls.mode.Value != INTERACT_REPEAT || !splitControls.interval.Visible
            || splitControls.interval.Value != 175 || splitControls.delay.Value != 725 || GetMouseSlotKey(splitControls.key) != "F")
            throw Error("自动连点与暂停延迟未分别保存")
        splitControls.key.Text := "invalid-key"
        if (SplitBindingError() = "")
            throw Error("无效输入可以直接启动连点")
        SaveMouseSettings(file, "Preset4_")
        if (IniRead(file, "Preset4_Mouse", "InteractMode") != INTERACT_MANUAL)
            throw Error("无效输入被保存为自动连点")
        CommitInteractionKey(splitControls.key)
        if (splitControls.mode.Value != INTERACT_MANUAL || splitControls.interval.Visible)
            throw Error("无效交互键回退后没有取消连点")
        IniWrite("invalid-key", file, "Preset3_Mouse", "InteractKey")
        LoadMouseSettings(file, "Preset3_")
        if (splitControls.mode.Value != INTERACT_MANUAL)
            throw Error("交互键损坏时仍启动了自动连点")
        LoadMouseSettings(file, "Preset1_")
        Append "交互自动连点、间隔与预设隔离正常"
        splitControls.enable.Value := 0
        ToggleSplit()
        if (GetMouseSlotKey(mouseControls.left.key) != "XButton1")
            throw Error("关闭拆分未恢复原键")
        splitControls.enable.Value := 1
        ToggleSplit()
        if (GetMouseSlotKey(mouseControls.left.key) != "5")
            throw Error("重新拆分未恢复基础技能键")
        for key in ["5", "Tab", "F3", startStopHotkey, "1", "RButton", "Shift", "WheelUp"] {
            SetMouseSlotKey(splitControls.key, key)
            if (SplitBindingError() = "")
                throw Error("未拦截冲突键 " key)
        }
        for key in ["LButton", "F", "XButton2"] {
            SetMouseSlotKey(splitControls.key, key)
            if (!PrepareInteraction() || interactKey != key)
                throw Error(key " 注册不正确 " statusBar.Text)
            DisableInteraction()
        }
        SetMouseSlotKey(splitControls.key, "LButton")
        splitControls.mode.Choose(1)
        if WinActive("ahk_class Diablo IV Main Window Class")
            throw Error("测试时请勿激活游戏窗口")
        ToggleMacro()
        if (!isRunning || splitControls.key.Enabled || interactKey != "LButton")
            throw Error("启动时未锁定拆分绑定 " statusBar.Text)
        if (utilityControls.potion.enable.Enabled || utilityControls.potion.key.Enabled)
            throw Error("拆分运行中未锁定喝药绑定")
        ; 不启动战斗定时器，只模拟物理按下、松开和中断。
        isPaused := false
        BeginInteraction()
        if (!interacting || temporaryPaused)
            throw Error("手动交互错误暂停了战斗")
        EndInteraction()
        splitControls.mode.Choose(2)
        BeginInteraction()
        if (!interacting || !temporaryPaused || isPaused)
            throw Error("交互按下未立即临停")
        EndInteraction()
        BeginInteraction()
        ResumeAfterClickPause()
        if !temporaryPaused
            throw Error("再次按下时旧的恢复回调仍生效")
        ToggleTabPause()
        EndInteraction()
        ResumeAfterClickPause()
        if (!tabPaused || !isPaused || temporaryPaused || interacting)
            throw Error("交互松开覆盖了 Tab 暂停")
        tabPaused := false
        isPaused := false
        BeginInteraction()
        EndInteraction()
        OnWindowChange(false)
        ResumeAfterClickPause()
        if (!isPaused || tabPaused || interacting || temporaryPaused)
            throw Error("失焦后错误恢复")
        ToggleMacro()
        ResumeAfterClickPause()
        if (isRunning || interactKey != "" || !splitControls.key.Enabled || temporaryPaused)
            throw Error("停止后交互状态未清空")
        if (!utilityControls.potion.enable.Enabled || utilityControls.potion.key.Enabled != utilityControls.potion.enable.Value)
            throw Error("停止后喝药按键启用状态错误")
    } finally {
        if isRunning
            ToggleMacro()
        DisableInteraction()
        LoadMouseSettings(original, prefix)
        if FileExist(file)
            FileDelete(file)
    }
}
try {
    TestSplitInteraction()
    Append "左键拆分、预设、冲突与交互暂停正常"
} catch as err {
    Append "左键拆分失败: " err.Message " @" err.File ":" err.Line
}

; 直接送入按下/松开序列，不向游戏发送 Tab。检查完定时器就停掉，避免触发战斗动作。
TestMapTab() {
    global isRunning, isPaused, tabPaused
    oldStrategy := skillControls[1].strategy.Value
    Critical "On"
    try {
        skillControls[1].strategy.Choose(2)
        isRunning := true
        if (!StartAllTimers() || !boundSkillTimers.Has(1))
            throw Error("未能启动测试用技能定时器")
        OnMapTab(true, true)
        ; 模拟切窗时漏收 Tab Up，窗口检查应在键已松开时清除标记。
        CheckWindow()
        if (mapTabHeld || isPaused || tabPaused)
            throw Error("系统切窗键触发了地图暂停或未解锁")

        OnMapTab(true)
        OnMapTab(true)
        if (!tabPaused || !isPaused || boundSkillTimers.Count)
            throw Error("按住 Tab 未保持暂停")
        OnMapTab(false)
        OnMapTab(true)
        OnMapTab(false)
        if (tabPaused || isPaused || !boundSkillTimers.Has(1))
            throw Error("快速关图后未恢复技能定时器")

        ; 切回游戏后，在下一次窗口检查之前立刻开图。
        OnWindowChange(false)
        OnMapTab(true)
        OnMapTab(false)
        OnWindowChange(true)
        OnWindowChange(false)
        OnWindowChange(true)
        if (!tabPaused || !isPaused || boundSkillTimers.Count)
            throw Error("窗口激活覆盖了地图暂停")
        OnMapTab(true)
        OnMapTab(false)
        if (tabPaused || isPaused || !boundSkillTimers.Has(1))
            throw Error("切窗后关图未恢复技能定时器")
    } finally {
        isRunning := false
        isPaused := false
        tabPaused := false
        OnMapTab(false)
        StopAllTimers()
        skillControls[1].strategy.Choose(oldStrategy)
        Critical "Off"
    }
}
try {
    TestMapTab()
    Append "Tab 长按、快速开关地图、切窗与技能定时器恢复正常"
} catch as err {
    Append "Tab 地图暂停失败: " err.Message " @" err.Line
}

SetTimer(Quit, -1500)
Quit(*) {
    global myGui
    try {
        myGui.Destroy()
    }
    ExitApp
}
