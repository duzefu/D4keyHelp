; ========== 动作、血量检测和实用工具 ==========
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
    dodgeEnable := myGui.AddCheckbox("x644 y152 w128 h26" MUI_CardBg, L("extra.dodge"))
    dodgeKeyLabel := myGui.AddText("x774 y152 w66 h26 Center +0x200" MUI_CardBg, L("extra.key.space"))
    dodgeIntervalEdit := myGui.AddEdit("x850 y152 w84 Number", "1000")
    myGui.AddUpDown("0x80 Range100-60000", 1000)
    potionEnable := myGui.AddCheckbox("x644 y196 w128 h26" MUI_CardBg, L("extra.potion"))
    potionKey := myGui.AddHotkey("x774 y196 w66", "q")
    potionIntervalEdit := myGui.AddEdit("x850 y196 w84 Number", "15000")
    myGui.AddUpDown("0x80 Range100-60000", 15000)
    forceMoveEnable := myGui.AddCheckbox("x644 y240 w128 h26" MUI_CardBg, L("extra.forceMove"))
    forceMoveKey := myGui.AddHotkey("x774 y240 w66", "``")
    forceMoveIntervalEdit := myGui.AddEdit("x850 y240 w84 Number", "50")
    myGui.AddUpDown("0x80 Range20-60000", 50)

    MUI_Divider(myGui, 644, 275, 290)
    mouseAutoMoveEnable := myGui.AddCheckbox("x644 y284 w198 h26" MUI_CardBg, L("extra.mouseAutoMove"))
    mouseAutoMoveIntervalEdit := myGui.AddEdit("x850 y284 w84 Number", "1000")
    myGui.AddUpDown("0x80 Range100-60000", 1000)
    pauseOnClickEnable := myGui.AddCheckbox("x644 y328 w198 h26" MUI_CardBg, L("extra.pauseOnClick"))
    pauseOnClickIntervalEdit := myGui.AddEdit("x850 y328 w84 Number", "3000")
    myGui.AddUpDown("0x80 Range500-60000", 3000)
    compassEnable := myGui.AddCheckbox("x644 y372 w198 h26" MUI_CardBg, L("extra.compass"))
    compassIntervalEdit := myGui.AddEdit("x850 y372 w84 Number", "65000")
    myGui.AddUpDown("0x80 Range1000-600000", 65000)

    ; 血量相关设置集中在检测结果旁边。
    healthCheckEnable := myGui.AddCheckbox("x224 y442 w248 h26" MUI_CardBg, L("extra.healthCheck"))
    healthCheckEnable.ToolTip := L("extra.healthCheck.tip")
    healthTestButton := ModernButton(myGui, 480, 442, 114, 28, L("extra.testGlobe"), "secondary", {fontSize: 9})
    healthTestButton.ctrl.ToolTip := L("extra.testGlobe.tip")
    myGui.AddText("x36 y478 w100 h26 +0x200" MUI_CardBg, L("extra.threshold"))
    healthThresholdEdit := myGui.AddEdit("x140 y478 w58 Number", "50")
    healthThresholdEdit.ToolTip := L("extra.threshold.tip")
    myGui.AddUpDown("0x80 Range5-95", 50)
    myGui.AddText("x204 y478 w18 h26 +0x200" MUI_CardBg, "%")
    healthShieldSafeCheck := myGui.AddCheckbox("x242 y478 w310 h26 Checked" MUI_CardBg, L("extra.shieldSafe"))
    healthShieldSafeCheck.ToolTip := L("extra.shieldSafe.tip")
    healthStatusText := myGui.AddText("x36 y512 w555 h26 +0x300 c" MUI_Hex(MUI_T.muted) MUI_CardBg, L("extra.healthUnknown"))
    healthStatusText.ToolTip := L("extra.healthStatus.tip")

    ; 工具与日志
    helpButton := ModernButton(myGui, 908, 442, 26, 26, "?", "secondary", {radius: 13, fontSize: 9})
    helpButton.OnEvent("Click", OpenTransmuteHelp)
    helpButton.ctrl.ToolTip := L("extra.transmuteHelp.tip")
    upgradeYellowEnable := myGui.AddCheckbox("x644 y475 w142 h28" MUI_CardBg, L("extra.upgradeYellow"))
    ModernButton(myGui, 790, 475, 144, 28, L("extra.transmute"), "soft", {fontSize: 9}).OnEvent("Click", AutoTransmute)
    debugLogCheck := myGui.AddCheckbox("x644 y511 w142 h28 Checked" MUI_CardBg, L("extra.debugLog"))
    debugLogCheck.ToolTip := L("extra.debugLog.tip")
    clearLogButton := ModernButton(myGui, 790, 511, 144, 28, L("extra.clearLog"), "secondary", {fontSize: 9})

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
            interval: potionIntervalEdit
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
        enable: healthCheckEnable,
        threshold: healthThresholdEdit,
        shieldSafe: healthShieldSafeCheck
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
    potionEnable.OnEvent("Click", ScheduleAutoSave)
    potionIntervalEdit.OnEvent("Change", ScheduleAutoSave)
    GuardHotkeyCtrl(forceMoveKey, L("extra.forceMove"))
    forceMoveEnable.OnEvent("Click", ScheduleAutoSave)
    forceMoveIntervalEdit.OnEvent("Change", ScheduleAutoSave)

    upgradeYellowEnable.OnEvent("Click", ScheduleAutoSave)

    ; 新增功能事件
    debugLogCheck.OnEvent("Click", OnDebugLogToggled)
    clearLogButton.OnEvent("Click", OnClearLogs)
    healthCheckEnable.OnEvent("Click", OnHealthCheckToggled)
    healthCheckEnable.OnEvent("Click", ScheduleAutoSave)
    healthThresholdEdit.OnEvent("Change", ScheduleAutoSave)
    healthShieldSafeCheck.OnEvent("Click", ScheduleAutoSave)
    healthTestButton.OnEvent("Click", TestHealthDetect)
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

/**
 * 切换血量检测开关
 */
OnHealthCheckToggled(ctrl, *) {
    global healthCheckEnabled, statusBar, utilityControls

    healthCheckEnabled := (ctrl.Value = 1)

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
