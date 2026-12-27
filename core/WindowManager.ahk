; ========== 窗口管理 ==========
/**
 * 窗口切换检查函数
 * 检测暗黑4窗口是否激活，并在状态变化时触发相应事件
 */
CheckWindow() {
    static lastState := false
    static lastHookRefresh := 0
    currentState := WinActive("ahk_class Diablo IV Main Window Class")

    if (currentState != lastState) {
        OnWindowChange(currentState)
        lastState := currentState
        ; 切回游戏时重装一次钩子
        if (currentState && RefreshInputHooks("窗口激活"))
            lastHookRefresh := A_TickCount
    }

    ; 松开事件可能发生在切窗期间，不能一直保持交互状态。
    if (currentState && interacting && interactKey != ""
        && !GetKeyState(interactKey, "P") && !GetKeyState(interactKey))
        EndInteraction()

    ; 游戏在前台时每 30 秒重装一次钩子（见 RefreshInputHooks 的说明）
    if (currentState && A_TickCount - lastHookRefresh > 30000) {
        if RefreshInputHooks("定期")
            lastHookRefresh := A_TickCount
    }
}

/**
 * 强制重装键盘/鼠标低级钩子
 * F1(*F1)、Tab、左右键这些热键都依赖低级钩子。游戏把 CPU 占满时，钩子回调一旦超时，
 * Windows 会静默摘掉钩子（不通知程序），之后这些热键全部失灵，直到重启脚本。
 * 其它程序（游戏覆盖层、输入法等）后装的钩子也会排在我们前面。
 * 强制重装能把钩子恢复并重新排到最前面。
 * 有键按住时跳过，避免重装瞬间丢掉松开事件导致状态错乱。
 * @param {String} reason - 日志用的触发原因
 * @returns {Boolean} 是否完成了重装
 */
RefreshInputHooks(reason) {
    if interacting
        return false
    for key in ["LButton", "RButton", "Tab", "Shift", "Ctrl", "Alt"] {
        if GetKeyState(key)
            return false
    }

    try {
        InstallKeybdHook(true, true)
        InstallMouseHook(true, true)
    } catch as err {
        LogError("重装输入钩子失败: " err.Message)
        return false
    }

    DebugLog("已重装键盘/鼠标钩子(" reason ")", 2)
    return true
}

/**
 * 窗口切换事件处理
 * @param {Boolean} isActive - 暗黑4窗口是否激活
 */
OnWindowChange(isActive) {
    global isRunning, isPaused, previouslyPaused, interacting, temporaryPaused

    if (!isActive) {  ; 窗口失去焦点
        if (isRunning) {
            interacting := false
            temporaryPaused := false
            previouslyPaused := isPaused
            if (!isPaused) {
                StopAllTimers()
                isPaused := true
                UpdateStatus("pausedWindow", L("bar.windowInactive"))
            }
        }
    } else if (isRunning && isPaused && !previouslyPaused) {  ; 窗口获得焦点且之前不是手动暂停
        isPaused := false
        if StartAllTimers()
            UpdateStatus("running", L("bar.windowActive"))
    }
}

/**
 * 更新状态显示
 * @param {String} stateKey - 状态键（state.running / state.paused / state.stopped …），
 *                            用于取状态文字与配色，见 utils/Lang.ahk
 * @param {String} barText - 状态栏文本（调用方先按当前语言取好）
 * @param {String} statusLabel - 可选：覆盖状态文字（默认取 state.<stateKey> 的译文）
 */
UpdateStatus(stateKey, barText, statusLabel := "") {
    global statusText, statusBar
    label := (statusLabel != "") ? statusLabel : L("state." stateKey)
    statusText.Value := L("main.status.prefix") . label
    ; 根据状态着色：运行中=绿，暂停=橙，其他=灰
    switch stateKey {
        case "running":
            color := "10B981"
        case "paused", "pausedWindow", "tempPaused":
            color := "F59E0B"
        default:
            color := MUI_Hex(MUI_T.muted)
    }
    statusText.SetFont("c" color)
    statusBar.Text := barText
    DebugLog("状态更新: " label " | " barText)
}