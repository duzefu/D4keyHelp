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

; 两个按钮的回调直接调用一遍（不依赖点击）
try {
    TestHealthDetect()
    DetectHealthGlobeDelayed()
    Append "检测血球回调正常: " statusBar.Text
} catch as err {
    Append "检测血球按钮回调异常: " err.Message " @" err.File ":" err.Line
}
try {
    OnHealthCheckToggled({Value: 1}, 0)
    OnHealthCheckToggled({Value: 0}, 0)
    Append "血量检测开关回调正常"
} catch as err {
    Append "血量检测开关回调异常: " err.Message " @" err.File ":" err.Line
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

SetTimer(Quit, -1500)
Quit(*) {
    global myGui
    try {
        myGui.Destroy()
    }
    ExitApp
}
