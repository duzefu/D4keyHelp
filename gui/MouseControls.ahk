; ========== 动作、自动喝药和实用工具 ==========
global POTION_TIMED := 1, POTION_BY_HP := 2

/**
 * 创建额外设置区域
 * 包含：Shift开关、调试日志、翻滚、喝药（含血量检测）、强移、鼠标自动移动、
 *       鼠标点击暂停、罗盘专用、自动嬗变、血量检测与血球检测点
 */
CreateExtraSettings() {
    global myGui, utilityControls, mouseAutoMove, pauseOnClick, compassControl
    global healthStatusText

    ; 动作列直接用动作名作开关，按键和间隔各自对齐。
    shiftCheck := myGui.AddCheckbox("x818 y79 w120 h26" MUI_CardBg, L("extra.shift"))
    shiftCheck.OnEvent("Click", ToggleShift)
    dodgeEnable := myGui.AddCheckbox("x644 y150 w128 h26" MUI_CardBg, L("extra.dodge"))
    dodgeKeyLabel := myGui.AddText("x774 y150 w66 h26 Center +0x200" MUI_CardBg, L("extra.key.space"))
    dodgeIntervalEdit := myGui.AddEdit("x850 y150 w84 Number", "1000")
    myGui.AddUpDown("0x80 Range100-60000", 1000)
    forceMoveEnable := myGui.AddCheckbox("x644 y201 w128 h26" MUI_CardBg, L("extra.forceMove"))
    forceMoveKey := myGui.AddHotkey("x774 y201 w66", "``")
    forceMoveIntervalEdit := myGui.AddEdit("x850 y201 w84 Number", "50")
    myGui.AddUpDown("0x80 Range20-60000", 50)

    MUI_Divider(myGui, 644, 239, 290)
    mouseAutoMoveEnable := myGui.AddCheckbox("x644 y252 w198 h26" MUI_CardBg, L("extra.mouseAutoMove"))
    mouseAutoMoveIntervalEdit := myGui.AddEdit("x850 y252 w84 Number", "1000")
    myGui.AddUpDown("0x80 Range100-60000", 1000)
    pauseOnClickEnable := myGui.AddCheckbox("x644 y303 w198 h26" MUI_CardBg, L("extra.pauseOnClick"))
    pauseOnClickIntervalEdit := myGui.AddEdit("x850 y303 w84 Number", "3000")
    myGui.AddUpDown("0x80 Range500-60000", 3000)
    compassEnable := myGui.AddCheckbox("x644 y354 w198 h26" MUI_CardBg, L("extra.compass"))
    compassIntervalEdit := myGui.AddEdit("x850 y354 w84 Number", "65000")
    myGui.AddUpDown("0x80 Range1000-600000", 65000)

    ; 自动喝药：两种策略共用按键和间隔，血球测试始终可用。
    potionEnable := myGui.AddCheckbox("x514 y416 w80 h26" MUI_CardBg, L("potion.enable"))
    myGui.AddText("x36 y450 w100 h26 +0x200" MUI_CardBg, L("main.col.hotkey"))
    potionKey := myGui.AddHotkey("x140 y450 w80", "q")
    myGui.AddText("x232 y450 w46 h26 +0x200" MUI_CardBg, L("main.col.strategy"))
    potionMode := myGui.AddDropDownList("x280 y450 w118 Choose1", [L("potion.timed"), L("potion.byHp")])
    potionMode.ToolTip := L("extra.healthCheck.tip")
    myGui.AddText("x410 y450 w92 h26 +0x200" MUI_CardBg, L("potion.interval"))
    potionIntervalEdit := myGui.AddEdit("x504 y450 w90 Number", "15000")
    potionSpinner := myGui.AddUpDown("0x80 Range100-60000", 15000)

    myGui.AddText("x36 y485 w100 h26 +0x200" MUI_CardBg, L("extra.threshold"))
    healthThresholdEdit := myGui.AddEdit("x140 y485 w58 Number", "50")
    healthThresholdEdit.ToolTip := L("extra.threshold.tip")
    thresholdSpinner := myGui.AddUpDown("0x80 Range5-95", 50)
    myGui.AddText("x204 y485 w18 h26 +0x200" MUI_CardBg, "%")
    healthShieldSafeCheck := myGui.AddCheckbox("x280 y485 w194 h26 Checked" MUI_CardBg, L("extra.shieldSafe"))
    healthShieldSafeCheck.ToolTip := L("extra.shieldSafe.tip")
    healthTestButton := ModernButton(myGui, 480, 484, 114, 28, L("extra.testGlobe"), "secondary", {fontSize: 9})
    healthTestButton.ctrl.ToolTip := L("extra.testGlobe.tip")
    healthStatusText := myGui.AddText("x36 y518 w555 h24 +0x300 c" MUI_Hex(MUI_T.muted) MUI_CardBg, L("extra.healthUnknown"))
    healthStatusText.ToolTip := L("extra.healthStatus.tip")

    ; 工具与日志
    helpButton := ModernButton(myGui, 908, 416, 26, 26, "?", "secondary", {radius: 13, fontSize: 9})
    helpButton.OnEvent("Click", OpenTransmuteHelp)
    helpButton.ctrl.ToolTip := L("extra.transmuteHelp.tip")
    upgradeYellowEnable := myGui.AddCheckbox("x644 y453 w142 h32" MUI_CardBg, L("extra.upgradeYellow"))
    ModernButton(myGui, 790, 453, 144, 32, L("extra.transmute"), "soft", {fontSize: 9}).OnEvent("Click", AutoTransmute)
    debugLogCheck := myGui.AddCheckbox("x644 y502 w142 h32 Checked" MUI_CardBg, L("extra.debugLog"))
    debugLogCheck.ToolTip := L("extra.debugLog.tip")
    clearLogButton := ModernButton(myGui, 790, 502, 144, 32, L("extra.clearLog"), "secondary", {fontSize: 9})

    ; 存储控件引用
    utilityControls := {
        dodge: {
            key: dodgeKeyLabel,
            enable: dodgeEnable,
            interval: dodgeIntervalEdit
        },
        potion: {
            key: potionKey,
            enable: potionEnable,
            mode: potionMode,
            interval: potionIntervalEdit,
            spinner: potionSpinner
        },
        forceMove: {
            key: forceMoveKey,
            enable: forceMoveEnable,
            interval: forceMoveIntervalEdit
        },
        upgradeYellow: {
            enable: upgradeYellowEnable
        }
    }

    mouseAutoMove := {
        enable: mouseAutoMoveEnable,
        interval: mouseAutoMoveIntervalEdit
    }

    pauseOnClick := {
        enable: pauseOnClickEnable,
        interval: pauseOnClickIntervalEdit
    }

    compassControl := {
        enable: compassEnable,
        interval: compassIntervalEdit
    }

    ; 新增控件挂在 utilityControls 上，供保存/加载使用
    utilityControls.healthCheck := {
        threshold: healthThresholdEdit,
        spinner: thresholdSpinner,
        shieldSafe: healthShieldSafeCheck,
        testButton: healthTestButton
    }
    utilityControls.debugLog := debugLogCheck

    ; 注册事件
    mouseAutoMoveEnable.OnEvent("Click", ToggleMouseAutoMove)
    mouseAutoMoveEnable.OnEvent("Click", ScheduleAutoSave)
    mouseAutoMoveIntervalEdit.OnEvent("Change", ScheduleAutoSave)

    pauseOnClickEnable.OnEvent("Click", TogglePauseOnClick)
    pauseOnClickEnable.OnEvent("Click", ScheduleAutoSave)
    pauseOnClickIntervalEdit.OnEvent("Change", ScheduleAutoSave)

    compassEnable.OnEvent("Click", ToggleCompass)
    compassEnable.OnEvent("Click", ScheduleAutoSave)
    compassIntervalEdit.OnEvent("Change", ScheduleAutoSave)

    ; 功能键控件自动保存事件
    dodgeEnable.OnEvent("Click", ScheduleAutoSave)
    dodgeIntervalEdit.OnEvent("Change", ScheduleAutoSave)
    ; 喝药/强移按键框同样二次确认，避免误按改键
    GuardHotkeyCtrl(potionKey, L("extra.potion"))
    potionEnable.OnEvent("Click", OnPotionEnableChanged)
    potionEnable.OnEvent("Click", ScheduleAutoSave)
    potionMode.OnEvent("Change", OnPotionModeChanged)
    potionMode.OnEvent("Change", ScheduleAutoSave)
    potionIntervalEdit.OnEvent("Change", ScheduleAutoSave)
    GuardHotkeyCtrl(forceMoveKey, L("extra.forceMove"))
    forceMoveEnable.OnEvent("Click", ScheduleAutoSave)
    forceMoveIntervalEdit.OnEvent("Change", ScheduleAutoSave)

    upgradeYellowEnable.OnEvent("Click", ScheduleAutoSave)

    ; 新增功能事件
    debugLogCheck.OnEvent("Click", OnDebugLogToggled)
    clearLogButton.OnEvent("Click", OnClearLogs)
    healthThresholdEdit.OnEvent("Change", (*) => UpdateHealthStatusText(true))
    healthThresholdEdit.OnEvent("Change", ScheduleAutoSave)
    healthShieldSafeCheck.OnEvent("Click", ScheduleAutoSave)
    healthTestButton.OnEvent("Click", TestHealthDetect)
    UpdatePotionControls()
}

/**
 * 切换调试日志开关
 */
OnDebugLogToggled(ctrl, *) {
    global statusBar

    enabled := SetLogEnabled(ctrl.Value)
    if (statusBar != "")
        statusBar.Text := enabled ? L("status.logEnabled") : L("status.logDisabled")
}

/**
 * 清理日志文件
 */
OnClearLogs(*) {
    global statusBar

    freed := ClearLogs()
    if (statusBar != "")
        statusBar.Text := L("status.logCleared", Round(freed / 1024, 1))
}

; 首次创建、切换预设、启停喝药和拆分键位锁定都走同一套控件状态。
UpdatePotionControls(*) {
    global healthCheckEnabled
    potion := utilityControls.potion, health := utilityControls.healthCheck
    enabled := potion.enable.Value = 1
    healthCheckEnabled := potion.mode.Value = POTION_BY_HP
    ; 拆分模式运行中会锁定总开关和按键，切换策略不能解锁已校验的键位。
    potion.key.Enabled := enabled && potion.enable.Enabled
    for ctrl in [potion.mode, potion.interval, potion.spinner]
        ctrl.Enabled := enabled
    for ctrl in [health.threshold, health.spinner, health.shieldSafe]
        ctrl.Enabled := enabled && healthCheckEnabled
    ; Windows 切换 Enabled 时会直接画系统复选框，刷新以恢复主题配色。
    health.shieldSafe.Redraw()
    UpdateHealthStatusText(true)
}

OnPotionEnableChanged(ctrl, *) {
    UpdatePotionControls()
    statusBar.Text := ctrl.Value ? L("potion.enabled", utilityControls.potion.mode.Text) : L("potion.disabled")
}

OnPotionModeChanged(*) {
    UpdatePotionControls()
    if (!healthCheckEnabled) {
        if (statusBar != "")
            statusBar.Text := L("health.off")
        return
    }

    ; 开启时把过慢的喝药间隔调小：否则血量掉到阈值下方也要等很久才喝
    interval := utilityControls.potion.interval.Value
    if (interval > 5000) {
        utilityControls.potion.interval.Value := 1500
        DebugLog("血量检测开启，喝药间隔由 " interval "ms 调整为 1500ms")
        if (statusBar != "")
            statusBar.Text := L("health.onAdjusted", interval)
        return
    }

    if (statusBar != "")
        statusBar.Text := L("health.on")
}

/**
 * 打开说明文档（链接随界面语言切换：中文 README.md / 英文 README_EN.md）
 */
OpenTransmuteHelp(*) {
    Run L("extra.transmuteHelp.url")
}
