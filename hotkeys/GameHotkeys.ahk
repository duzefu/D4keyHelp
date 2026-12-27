; ========== 热键设置 ==========
#HotIf WinActive("ahk_class Diablo IV Main Window Class")

#MaxThreadsPerHotkey 2
*F3::AutoTransmute()
#MaxThreadsPerHotkey 1

; Tab：开/关地图时暂停/继续宏
;   ~ ：原生 Tab 直接放行给游戏（不再由脚本补发，避免顺序/丢键问题）
;   * ：按住 Shift/Ctrl/Alt 时也触发。之前写成 Tab:: 时，只要修饰键处于按下状态
;       （开启 Shift 选项时 SendKey 会短暂按住 Shift，玩家也可能按着 Shift），
;       热键就不触发而 Tab 照样进游戏 —— 地图打开了宏却没暂停，之后暂停状态整体反相
;   防抖：按住期间的自动连发、按键抖动都只算一次（见 HotkeyDebounceAccept）
~*Tab::{
    global HOTKEY_DEBOUNCE_TAB_MS
    if HotkeyDebounceAccept("Tab", HOTKEY_DEBOUNCE_TAB_MS)
        ToggleTabPause()
}

; 交互键由独立热键处理，避免再次转发或触发点击暂停。
#HotIf WinActive("ahk_class Diablo IV Main Window Class") && interactKey != "LButton"
LButton::ForwardMouseClick("LButton")
#HotIf WinActive("ahk_class Diablo IV Main Window Class") && interactKey != "RButton"
RButton::ForwardMouseClick("RButton")
#HotIf

ForwardMouseClick(key) {
    global isRunning, isPaused, pauseOnClickEnabled, temporaryPaused, pauseOnClick
    
    ; 发送原始鼠标按下事件（允许长按）
    Send "{" key " down}"
    
    ; 等待直到释放按键
    KeyWait key
    
    ; 发送释放事件
    Send "{" key " up}"

    ; 检查是否需要暂停宏
    if (isRunning && !isPaused && pauseOnClickEnabled && !interacting
        && WinActive("ahk_class Diablo IV Main Window Class")) {
        ; 暂停宏
        StopAllTimers()
        temporaryPaused := true
        UpdateStatus("tempPaused", L("bar.clickPaused"))
        DebugLog("检测到鼠标点击，临时暂停宏")
        
        ; 设置恢复定时器
        pauseInterval := ToInt(pauseOnClick.interval.Value)
        SetTimer(ResumeAfterClickPause, -Max(1, pauseInterval))
    }
}

#HotIf

; 设置窗口状态检查定时器
SetTimer CheckWindow, 100
