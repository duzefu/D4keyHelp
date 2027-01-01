; ========== 启停热键管理 ==========

NormalizeStartStopHotkey(hotkey) {
    hotkey := Trim(hotkey)
    return RegExReplace(hotkey, "^\*+", "")
}

IsMouseStartStopHotkey(hotkey) {
    hotkey := NormalizeStartStopHotkey(hotkey)
    keyName := RegExReplace(hotkey, "[\^\!\+#]", "")
    return keyName = "MButton" || keyName = "XButton1" || keyName = "XButton2"
}

IsForbiddenStartStopHotkey(hotkey) {
    hotkey := NormalizeStartStopHotkey(hotkey)
    if (hotkey = "")
        return true

    keyName := RegExReplace(hotkey, "[\^\!\+#]", "")
    keyName := StrUpper(keyName)
    return (keyName = "LBUTTON"
        || keyName = "RBUTTON"
        || keyName = "F3"
        || keyName = "TAB")
}

GetStartStopHotkeyDisplay(hotkey := "") {
    global startStopHotkey

    if (hotkey = "")
        hotkey := startStopHotkey

    hotkey := NormalizeStartStopHotkey(hotkey)
    ; 先翻译原始的 +，避免把 Ctrl+ 或 Alt+ 的分隔符误当成 Shift。
    display := StrReplace(hotkey, "+", "Shift+")
    display := StrReplace(display, "^", "Ctrl+")
    display := StrReplace(display, "!", "Alt+")
    display := StrReplace(display, "#", "Win+")
    return display
}

UpdateStartStopHotkeyUi() {
    global startStopHotkey, startStopHotkeyCtrl, startStopMouseCtrl, startStopButton
    global hotkeyChangeInProgress

    hotkeyChangeInProgress := true
    try {
        if (startStopHotkeyCtrl != "") {
            if (IsMouseStartStopHotkey(startStopHotkey))
                startStopHotkeyCtrl.Value := ""
            else
                startStopHotkeyCtrl.Value := startStopHotkey
        }

        if (startStopMouseCtrl != "") {
            mouseKey := NormalizeStartStopHotkey(startStopHotkey)
            if (mouseKey = "MButton")
                startStopMouseCtrl.Choose(2)
            else if (mouseKey = "XButton1")
                startStopMouseCtrl.Choose(3)
            else if (mouseKey = "XButton2")
                startStopMouseCtrl.Choose(4)
            else
                startStopMouseCtrl.Choose(1)
        }

        UpdateStartStopButton()
    } finally {
        hotkeyChangeInProgress := false
    }
}

; 游戏会收到每次独立的 Tab，不能用启停键的最小间隔或长按超时过滤它。
OnMapTab(down, systemSwitch := false) {
    global mapTabHeld
    if (down = mapTabHeld)
        return
    mapTabHeld := down
    ; Alt+Tab 和 Win+Tab 由系统切换窗口，不改变地图暂停状态。
    if (down && !systemSwitch)
        ToggleTabPause()
}

; ---------- 启停热键防抖 ----------
; 日志里多次出现"按一次 F1，同一秒内 停止→运行 各切一次"，宏看起来像没停。原因有两类：
;   1) 按住稍久，系统按键自动连发（首次连发延迟约 250~1000ms，之后每 ~33ms 一次）
;   2) 键盘/鼠标按键抖动，一次按下产生多个按下事件（通常几十毫秒内）
; 只卡"100ms 内只认一次"挡不住第 1 类（连发在 250ms 以后才来），所以用两层：
;   - 按下锁：触发后锁住，直到检测到物理松开才解锁 —— 按多久都只算一次
;   - 最小间隔：两次生效至少隔 minIntervalMs —— 挡住抖动造成的"松开又按下"
; 松开检测用定时器轮询 GetKeyState(..., "P")；超过 HOTKEY_HOLD_TIMEOUT_MS 强制解锁，
; 防止松开事件丢失（钩子被系统摘掉等）时热键被永久锁死。

/**
 * 判断这次按下是否应当生效
 * @param {String} keyName - 键名（不带修饰符，如 F1 / XButton1）
 * @param {Integer} minIntervalMs - 两次生效的最小间隔
 * @returns {Boolean} true=生效，false=视为重复按下而忽略
 */
HotkeyDebounceAccept(keyName, minIntervalMs) {
    global hotkeyDebounceHeld, hotkeyDebounceLast, hotkeyDebounceTimers

    now := A_TickCount
    if (hotkeyDebounceHeld.Get(keyName, false)) {
        DebugLog("防抖：" keyName " 仍按住（自动连发），忽略", 2)
        return false
    }
    if (now - hotkeyDebounceLast.Get(keyName, now - minIntervalMs - 1) < minIntervalMs) {
        DebugLog("防抖：" keyName " 距上次生效 " (now - hotkeyDebounceLast[keyName]) "ms，忽略")
        return false
    }

    hotkeyDebounceLast[keyName] := now
    hotkeyDebounceHeld[keyName] := true
    checkFn := HotkeyDebounceCheckRelease.Bind(keyName, now)
    hotkeyDebounceTimers[keyName] := checkFn
    SetTimer(checkFn, 20)
    return true
}

/**
 * 定时检查键是否已物理松开，松开（或超时）后解除按下锁
 */
HotkeyDebounceCheckRelease(keyName, pressTick) {
    global hotkeyDebounceHeld, hotkeyDebounceTimers, HOTKEY_HOLD_TIMEOUT_MS

    stillDown := false
    try stillDown := GetKeyState(keyName, "P")
    if (stillDown && A_TickCount - pressTick < HOTKEY_HOLD_TIMEOUT_MS)
        return

    if (stillDown)
        DebugLog("防抖：" keyName " 按住超过 " HOTKEY_HOLD_TIMEOUT_MS "ms，强制解锁")

    if (hotkeyDebounceTimers.Has(keyName)) {
        SetTimer(hotkeyDebounceTimers[keyName], 0)
        hotkeyDebounceTimers.Delete(keyName)
    }
    hotkeyDebounceHeld[keyName] := false
}

/**
 * 启停热键回调：先过防抖，再切换宏
 * 界面上的"启动/停止"按钮仍直接调用 ToggleMacro，不受影响
 */
OnStartStopHotkey(*) {
    global startStopHotkey, HOTKEY_DEBOUNCE_STARTSTOP_MS

    ; 防抖按"去掉修饰符后的键名"记录，^F1 与 F1 都检测 F1 是否松开
    keyName := RegExReplace(NormalizeStartStopHotkey(startStopHotkey), "[\^\!\+#~\$]", "")
    if HotkeyDebounceAccept(keyName, HOTKEY_DEBOUNCE_STARTSTOP_MS)
        ToggleMacro()
}

RegisterStartStopHotkey(newHotkey := "") {
    global startStopHotkey, registeredStartStopHotkey, statusBar

    if (newHotkey = "")
        newHotkey := startStopHotkey

    newHotkey := NormalizeStartStopHotkey(newHotkey)
    if (IsForbiddenStartStopHotkey(newHotkey)) {
        if (statusBar != "")
            statusBar.Text := L("status.hotkeyInvalid", GetStartStopHotkeyDisplay())
        UpdateStartStopHotkeyUi()
        return false
    }

    oldRegistered := registeredStartStopHotkey
    try {
        HotIfWinActive("ahk_class Diablo IV Main Window Class")
        if (oldRegistered != "")
            Hotkey("*" . oldRegistered, OnStartStopHotkey, "Off")

        Hotkey("*" . newHotkey, OnStartStopHotkey, "On")
        HotIf()
    } catch as err {
        try {
            HotIf()
        }
        if (oldRegistered != "") {
            try {
                HotIfWinActive("ahk_class Diablo IV Main Window Class")
                Hotkey("*" . oldRegistered, OnStartStopHotkey, "On")
                HotIf()
            }
        }
        if (statusBar != "")
            statusBar.Text := L("status.hotkeyRegisterFailed", err.Message)
        UpdateStartStopHotkeyUi()
        return false
    }

    startStopHotkey := newHotkey
    registeredStartStopHotkey := newHotkey
    UpdateStartStopHotkeyUi()
    DebugLog("启停热键已注册: " . startStopHotkey)
    return true
}

ApplyStartStopHotkey(newHotkey, shouldSave := true) {
    global statusBar

    if (RegisterStartStopHotkey(newHotkey)) {
        if (shouldSave)
            SaveSettings()
        if (statusBar != "")
            statusBar.Text := L("status.hotkeySet", GetStartStopHotkeyDisplay())
        return true
    }
    return false
}

OnStartStopKeyboardChanged(ctrl, *) {
    global hotkeyChangeInProgress, startStopHotkey

    if (hotkeyChangeInProgress)
        return

    newHotkey := NormalizeStartStopHotkey(ctrl.Value)
    if (newHotkey = "") {
        UpdateStartStopHotkeyUi()
        return
    }

    ; 与技能按键框一样，先确认再改，避免误按改了启停键
    if (!ConfirmHotkeyChange(L("main.toggleName")
        , NormalizeStartStopHotkey(startStopHotkey), newHotkey)) {
        UpdateStartStopHotkeyUi()
        return
    }
    ApplyStartStopHotkey(newHotkey)
}

OnStartStopMouseChanged(ctrl, *) {
    global hotkeyChangeInProgress, startStopHotkey

    if (hotkeyChangeInProgress)
        return

    value := ctrl.Value
    if (value = 1) {
        UpdateStartStopHotkeyUi()
        return
    }

    mouseHotkeys := ["", "MButton", "XButton1", "XButton2"]
    if (!ConfirmHotkeyChange(L("main.toggleName")
        , NormalizeStartStopHotkey(startStopHotkey), mouseHotkeys[value])) {
        UpdateStartStopHotkeyUi()
        return
    }
    ApplyStartStopHotkey(mouseHotkeys[value])
}

; ---------- 按键框二次确认 ----------
; 界面打开时第一个按键框会自动获得焦点，此后按下的键会直接写进技能按键并自动保存。
; 玩家想按 F1 启停、按数字放技能时，很容易把技能键改掉，所以按键框的每次改动都先问一次。

/**
 * 给按键框（AddHotkey）加二次确认
 * @param {GuiControl} ctrl - AddHotkey 控件
 * @param {String} label - 用途名（如"技能一"），显示在确认框里
 */
GuardHotkeyCtrl(ctrl, label) {
    ctrl.lastKey := ctrl.Value
    ctrl.guardLabel := RegExReplace(label, "[:：]\s*$")
    ctrl.OnEvent("Change", OnGuardedHotkeyChange)
}

/**
 * 按键框内容变化：确认后才生效，选「否」恢复原值
 */
OnGuardedHotkeyChange(ctrl, *) {
    global statusBar

    newKey := ctrl.Value
    oldKey := ctrl.lastKey
    if (newKey = oldKey)
        return

    ; 确认框打开时定时器仍会读取控件，先恢复原键，确认后才应用新键。
    ctrl.Value := oldKey
    if (!ConfirmHotkeyChange(ctrl.guardLabel, oldKey, newKey)) {
        if (statusBar != "")
            statusBar.Text := L("confirm.kept", ctrl.guardLabel)
        return
    }

    ctrl.lastKey := newKey
    ctrl.Value := newKey
    ScheduleAutoSave()
    if (statusBar != "")
        statusBar.Text := L("status.hotkeyChanged", ctrl.guardLabel
            , newKey = "" ? L("common.none") : newKey)
    DebugLog("按键已修改(已确认): " ctrl.guardLabel " " oldKey " -> [" newKey "]")
}

/**
 * 询问是否真的改键
 * @returns {Boolean} true=确认修改；false=取消（默认按钮是「否」）
 */
ConfirmHotkeyChange(label, oldKey, newKey) {
    oldText := (oldKey = "") ? L("common.none") : oldKey
    newText := (newKey = "") ? L("common.none") : newKey
    try {
        return (MsgBox(L("confirm.changeKey", label, oldText, newText)
            , L("confirm.title"), "YesNo Default2 Icon!") = "Yes")
    }
    return false
}
