; ========== 技能控件（仿D3keyHelper表格风格） ==========
; 表头、技能行和交互行共用列位置，预留英文策略名及下拉箭头宽度。
global skillColumns := {hotkey: "x130 w90", strategy: "x230 w120", interval: "x360 w120"
    , delay: "x490 w90", random: "x590 w80"}

/**
 * 创建技能行（4个技能 + 左键技能 + 右键技能）
 * 每行包含：标签、快捷键、策略下拉框、执行间隔、延迟、延迟随机
 */
CreateSkillRows() {
    global myGui, skillControls, mouseControls, strategyNames

    skillControls := Map()

    ; 行标签（文案随界面语言）
    skillLabels := [L("skill.1"), L("skill.2"), L("skill.3"), L("skill.4"), L("skill.left"), L("skill.right")]
    defaultKeys := ["1", "2", "3", "4", "LButton", "RButton"]

    Loop 6 {
        yPos := 134 + (A_Index - 1) * 38
        row := A_Index

        ; 行标签
        label := myGui.AddText("x25 y" (yPos + 4) " w95 h22 Right" MUI_CardBg, skillLabels[row])

        ; 快捷键（技能1-4用Hotkey；左右键用可输入的下拉框：下拉选鼠标左/右键，或直接输入键名）
        if (row <= 4) {
            keyCtrl := myGui.AddHotkey(skillColumns.hotkey " y" yPos, defaultKeys[row])
        } else {
            keyCtrl := myGui.AddComboBox(skillColumns.hotkey " y" yPos, GetMouseSlotKeyNames())
            SetMouseSlotKey(keyCtrl, defaultKeys[row])
            keyCtrl.ToolTip := L("mouseKey.tip")
            keyCtrl.OnEvent("Change", OnMouseSlotKeyChange)
            keyCtrl.OnEvent("LoseFocus", OnMouseSlotKeyBlur)
        }

        ; 策略下拉框（禁用/连点/维持BUFF/按住；名称随语言，存盘用的是序号）
        strategyCtrl := myGui.AddDropDownList(skillColumns.strategy " y" yPos " Choose1", strategyNames)

        ; 执行间隔（Edit + UpDown）
        intervalEdit := myGui.AddEdit(skillColumns.interval " y" yPos " Number", "300")
        intervalUpDown := myGui.AddUpDown("0x80 Range20-60000", 300)

        ; 延迟（Edit + UpDown）
        delayEdit := myGui.AddEdit(skillColumns.delay " y" yPos, "10")
        delayUpDown := myGui.AddUpDown("0x80 Range-30000-30000", 10)

        ; 延迟随机复选框
        randomCheck := myGui.AddCheckbox("x624 y" (yPos + 3) " Checked" MUI_CardBg, "")

        ; 构造行数据对象
        rowData := {
            label: label,
            key: keyCtrl,
            strategy: strategyCtrl,
            interval: intervalEdit,
            intervalUpDown: intervalUpDown,
            delay: delayEdit,
            delayUpDown: delayUpDown,
            random: randomCheck
        }

        ; 存储到对应的控件集合
        ; 技能按键框要二次确认（界面打开时它会自带焦点，误按就会改键），见 GuardHotkeyCtrl
        if (row <= 4)
            GuardHotkeyCtrl(keyCtrl, skillLabels[row])
        else
            keyCtrl.OnEvent("Change", ScheduleAutoSave)

        if (row <= 4) {
            skillControls[row] := rowData
        } else if (row = 5) {
            mouseControls := {}
            mouseControls.left := rowData
        } else {
            mouseControls.right := rowData
        }

        ; 注册通用自动保存事件
        strategyCtrl.OnEvent("Change", ScheduleAutoSave)
        intervalEdit.OnEvent("Change", ScheduleAutoSave)
        delayEdit.OnEvent("Change", ScheduleAutoSave)
        randomCheck.OnEvent("Click", ScheduleAutoSave)
    }
    CreateSplitControls()
}

CreateSplitControls() {
    global splitControls
    toggle := myGui.AddCheckbox("x522 y77 w128 h23" MUI_CardBg, L("split.enable"))
    ModernButton(myGui, 654, 72, 30, 30, "?", "secondary", {radius: 15, fontSize: 10})
        .OnEvent("Click", (*) => MsgBox(L("split.help"), L("split.enable"), "Iconi"))
    label := myGui.AddText("Hidden x25 y330 w95 h22 Right" MUI_CardBg, L("split.interact"))
    key := myGui.AddComboBox(skillColumns.hotkey " Hidden y326", GetMouseSlotKeyNames())
    SetMouseSlotKey(key, "LButton")
    mode := myGui.AddDropDownList(skillColumns.strategy " Hidden y326 Choose1"
        , [L("split.manual"), L("split.pause"), L("split.repeat")])
    ; 自动连点和技能行共用执行间隔列，与暂停模式的恢复延迟分开记忆。
    interval := myGui.AddEdit(skillColumns.interval " Hidden y326 Number Limit5", "300")
    intervalSpinner := myGui.AddUpDown("Hidden 0x80 Range20-60000", 300)
    delayLabel := myGui.AddText(skillColumns.interval " Hidden y330 h22 Right" MUI_CardBg, L("split.delay"))
    delay := myGui.AddEdit(skillColumns.delay " Hidden y326 Number Limit5", "500")
    spinner := myGui.AddUpDown("Hidden 0x80 Range0-60000", 500)
    splitControls := {enable: toggle, label: label, key: key, mode: mode, delayLabel: delayLabel
        , delay: delay, spinner: spinner, interval: interval, intervalSpinner: intervalSpinner, alternateKey: ""}
    toggle.OnEvent("Click", ToggleSplit)
    key.OnEvent("LoseFocus", CommitInteractionKey)
    mode.OnEvent("Change", UpdateSplitTiming)
    mode.OnEvent("Change", ScheduleAutoSave)
    interval.OnEvent("Change", ScheduleAutoSave)
    interval.OnEvent("LoseFocus", (ctrl, *) => ctrl.Value := InteractionInterval(ctrl.Value))
    delay.OnEvent("Change", ScheduleAutoSave)
    delay.OnEvent("LoseFocus", (ctrl, *) => ctrl.Value := InteractionDelay(ctrl.Value))
}

CommitInteractionKey(ctrl, *) {
    if (splitControls.mode.Value = INTERACT_REPEAT && ResolveMouseSlotKey(ctrl) = "") {
        ; 输入错误时不能退回旧键后继续连点，尤其是默认的鼠标左键。
        SetMouseSlotKey(ctrl, ctrl.lastValidKey)
        splitControls.mode.Choose(INTERACT_MANUAL)
        UpdateSplitTiming()
        statusBar.Text := L("split.repeatDisabled")
    } else {
        OnMouseSlotKeyBlur(ctrl)
    }
    ScheduleAutoSave()
}

ToggleSplit(*) {
    ; 两个模式各自记住技能键，首次开启时优先沿用已改绑的技能。
    ctrl := mouseControls.left.key
    old := GetMouseSlotKey(ctrl)
    next := splitControls.alternateKey
    if (next = "")
        next := old = "LButton" ? "5" : old
    splitControls.alternateKey := old
    SetMouseSlotKey(ctrl, next)
    UpdateSplitLayout()
    ScheduleAutoSave()
}

UpdateSplitLayout() {
    enabled := splitControls.enable.Value
    mouseControls.left.label.Text := L(enabled ? "split.basic" : "skill.left")
    ; 窗口尺寸不变，拆分时收紧行距为交互行留出位置。
    rows := [skillControls[1], skillControls[2], skillControls[3], skillControls[4], mouseControls.left, mouseControls.right]
    for i, row in rows {
        y := 134 + (i - 1) * (enabled ? 32 : 38)
        row.label.Move(, y + 4)
        row.random.Move(, y + 3)
        for ctrl in [row.key, row.strategy, row.interval, row.intervalUpDown, row.delay, row.delayUpDown]
            ctrl.Move(, y)
    }
    for ctrl in [splitControls.label, splitControls.key, splitControls.mode]
        ctrl.Visible := enabled
    UpdateSplitTiming()
    WinRedraw(myGui.Hwnd)
}

UpdateSplitTiming(*) {
    mode := splitControls.enable.Value ? splitControls.mode.Value : INTERACT_MANUAL
    for ctrl in [splitControls.delayLabel, splitControls.delay, splitControls.spinner]
        ctrl.Visible := mode = INTERACT_PAUSE
    for ctrl in [splitControls.interval, splitControls.intervalSpinner]
        ctrl.Visible := mode = INTERACT_REPEAT
}

; 运行时固定已校验的键位，避免热键监听和界面配置不一致。
LockSplitBindings(locked) {
    splitControls.enable.Enabled := !locked
    if !splitControls.enable.Value
        return
    for ctrl in [splitControls.key, splitControls.mode, splitControls.delay, splitControls.spinner
        , splitControls.interval, splitControls.intervalSpinner
        , mouseControls.left.key, mouseControls.right.key, startStopHotkeyCtrl, startStopMouseCtrl
        , utilityControls.potion.key, utilityControls.forceMove.key, utilityControls.potion.enable
        , utilityControls.forceMove.enable, utilityControls.dodge.enable]
        ctrl.Enabled := !locked
    for i, row in skillControls
        row.key.Enabled := !locked
}