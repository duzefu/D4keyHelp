; ========== 左键拆分：手动交互、自动连点与战斗宏协调 ==========
; 序号兼容已保存的交互策略。
global INTERACT_MANUAL := 1, INTERACT_PAUSE := 2, INTERACT_REPEAT := 3

InteractionInterval(value) {
    return IsInteger(value) ? Max(20, Min(60000, Integer(value))) : 300
}

; 交互与技能可以同时连点。玩家按住交互键时，不能用模拟的 up 打断长按。
RepeatInteraction() {
    if (!InteractionInGame() || isPaused || temporaryPaused || interacting || compassPaused
        || isAutoTransmuting || splitControls.mode.Value != INTERACT_REPEAT
        || GetKeyState(interactKey, "P") || GetKeyState("Shift", "P"))
        return

    ; 交互不能附带原地施法的 Shift。发完恢复被本次点击临时释放的 Shift。
    restoreShift := macroShiftDown
    ReleaseMacroShift()
    try {
        Send "{" interactKey "}"
    } finally {
        if (restoreShift && shiftEnabled && !isPaused && !temporaryPaused && InteractionInGame())
            PressMacroShift()
    }
}

InteractionDelay(value) {
    return IsInteger(value) ? Max(0, Min(60000, Integer(value))) : 500
}

SplitBindingError() {
    if (splitControls.mode.Value = INTERACT_REPEAT && ResolveMouseSlotKey(splitControls.key) = "")
        return L("split.invalid")
    basic := GetMouseSlotKey(mouseControls.left.key)
    key := GetMouseSlotKey(splitControls.key)
    reserved := ["F3", "Tab", RegExReplace(startStopHotkey, "^[*^!+#]+"), GetMouseSlotKey(mouseControls.right.key)]
    for i, row in skillControls
        reserved.Push(row.key.lastKey)
    for action in [utilityControls.potion, utilityControls.forceMove]
        if action.enable.Value
            reserved.Push(action.key.lastKey)
    if utilityControls.dodge.enable.Value
        reserved.Push("Space")

    if (GetKeyName(basic) = GetKeyName(key))
        return L("split.conflict", key)
    for binding in [basic, key] {
        if (!GetKeyVK(binding) || RegExMatch(binding, "i)^(Wheel.*|[LR]?(Shift|Ctrl|Control|Alt|Win)|Pause|Break)$"))
            return L("split.invalid")
        for other in reserved {
            if (other != "" && binding = GetKeyName(RegExReplace(other, "^[!^+#]+(?=.)", "")))
                return L("split.conflict", binding)
        }
    }
    return ""
}

; 使用独立的 HotIf 条件，避免与启停键共享动态热键的变体。
InteractionInGame(*) {
    return interactKey != "" && isRunning && WinActive("ahk_class Diablo IV Main Window Class")
}

; 原生透传时游戏会先收到 Shift+点击。仅当宏占用 Shift 时拦截本次按下，
; 先释放宏的修饰键，再按原键转发。松开仍走原生事件。
InteractionWithShift(*) {
    return macroShiftDown && InteractionInGame()
}

ForwardInteraction(*) {
    key := interactKey
    ReleaseMacroShift()
    Send "{Blind}{" key " down}"
    BeginInteraction()
}

SetInteractionHotkeys(key, state) {
    try {
        HotIf(InteractionWithShift)
        Hotkey("*" key, ForwardInteraction, state)
        HotIf(InteractionInGame)
        Hotkey("~*" key, BeginInteraction, state)
        Hotkey("~*" key " Up", EndInteraction, state)
    } finally {
        HotIf()
    }
}

PrepareInteraction() {
    global interactKey
    if !splitControls.enable.Value
        return true
    problem := SplitBindingError()
    if (problem != "") {
        statusBar.Text := problem
        return false
    }
    key := GetMouseSlotKey(splitControls.key)
    try {
        SetInteractionHotkeys(key, "On")
        interactKey := key
        return true
    } catch as err {
        try SetInteractionHotkeys(key, "Off")
        statusBar.Text := L("split.registerFailed", key)
        LogError("交互键注册失败: " key " " err.Message)
        return false
    }
}

DisableInteraction() {
    global interactKey, interacting
    interacting := false
    if (interactKey = "")
        return
    key := interactKey
    interactKey := ""
    try SetInteractionHotkeys(key, "Off")
    catch as err
        LogError("交互键注销失败: " key " " err.Message)
}

BeginInteraction(*) {
    global interacting, temporaryPaused, compassPaused
    if (interacting || !isRunning || isPaused || interactKey = "")
        return
    interacting := true
    compassPaused := false  ; 短按也要取消本轮尚未发出的罗盘点击
    ReleaseMacroShift()
    if (splitControls.mode.Value = INTERACT_PAUSE) {
        ; 再次按下同时取消上一次松开安排的恢复。
        temporaryPaused := true
        StopAllTimers()
        UpdateStatus("tempPaused", L("split.paused"))
    }
}

EndInteraction(*) {
    global interacting
    if !interacting
        return
    interacting := false
    if (!isRunning || isPaused || interactKey = "")
        return
    if (splitControls.mode.Value = INTERACT_PAUSE && temporaryPaused) {
        delay := InteractionDelay(splitControls.delay.Value)
        SetTimer(ResumeAfterClickPause, -Max(1, delay))
    } else if (!temporaryPaused && shiftEnabled && MouseSkillHeld()) {
        PressMacroShift()
    }
}

MouseSkillHeld() {
    return mouseHoldStates["left"] != "" || mouseHoldStates["right"] != ""
}

PressMacroShift() {
    global macroShiftDown
    if (!macroShiftDown && !interacting && !GetKeyState("Shift", "P")) {
        Send "{Shift down}"
        macroShiftDown := true
    }
}

ReleaseMacroShift() {
    global macroShiftDown
    if macroShiftDown {
        if !GetKeyState("Shift", "P")
            Send "{Shift up}"
        macroShiftDown := false
    }
}
