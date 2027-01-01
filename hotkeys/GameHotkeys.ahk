; ========== 热键设置 ==========
#HotIf WinActive("ahk_class Diablo IV Main Window Class")

#MaxThreadsPerHotkey 2
*F3::AutoTransmute()
#MaxThreadsPerHotkey 1

; 原生 Tab 透传给游戏，施法按住 Shift 时仍能触发。切换期间的按键按顺序排队。
~*Tab::{
    Critical "On"
    OnMapTab(true, GetKeyState("Alt", "P") || GetKeyState("LWin", "P") || GetKeyState("RWin", "P"))
}

; 按下回调可能还在排队，不能用按住标记过滤 Up 事件。
; 即使切窗后才松开，也只清除游戏内按下的标记，不切换宏。
#HotIf
~*Tab Up::OnMapTab(false)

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
