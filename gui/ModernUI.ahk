; ========== 现代化UI组件（GDI+ 绘制圆角按钮 / 卡片 / 分段选择器） ==========

global MUI_gdipToken := 0
global MUI_FontName := "Microsoft YaHei UI"
global MUI_CardBitmaps := []
global MUI_HeaderBg := ""
global MUI_FieldSubclassCb := 0

; 当前主题与调色板（RGB），由 MUI_SetTheme 设置
global MUI_Theme := "light"
global MUI_T := {}
global MUI_CardBg := ""     ; 卡片内 Text/Checkbox 的背景选项，如 " BackgroundFFFFFF"

MUI_Hex(color) {
    return Format("{:06X}", color)
}

/**
 * 读取保存的主题（light/dark）
 */
MUI_LoadThemeSetting(file) {
    theme := "light"
    try theme := IniRead(file, "UI", "Theme", "light")
    return (theme = "dark") ? "dark" : "light"
}

/**
 * 设置主题调色板与按钮样式（在创建 GUI 之前调用）
 */
MUI_SetTheme(name) {
    global MUI_Theme, MUI_T, MUI_CardBg, MUI_HeaderBg
    MUI_Theme := (name = "dark") ? "dark" : "light"

    if (MUI_Theme = "dark") {
        MUI_T := {
            window: 0x141417, card: 0x202024, cardBorder: 0x38383E, segTrack: 0x29292F,
            title: 0xFCF6F1, text: 0xE8E5E5, muted: 0xBAB6BB, faint: 0xAAA6AE,
            input: 0x19191D, inputText: 0xF5F2F1, fieldBorder: 0x505056, header: 0x2B2B31, accent: 0xFA9588
        }
        ModernButton.Styles := Map(
            "primary",   {fill: [0xB43741, 0xC93F49, 0x932932], text: 0xFFFFFF, border: "", bold: true},
            "danger",    {fill: [0xEA6664, 0xFA7975, 0xDE5757], text: 0x201113, border: "", bold: true},
            "secondary", {fill: [0x2C2C32, 0x39393F, 0x424249], text: MUI_T.text, border: 0x48484F, bold: false},
            "soft",      {fill: [0x43292F, 0x562F36, 0x622E35], text: 0xFFADA3, border: "", bold: false},
            "segOff",    {fill: [MUI_T.segTrack, 0x37373E, 0x43434A], text: MUI_T.muted, border: "", bold: false}
        )
        ; 让下拉列表等系统弹出部分跟随深色（uxtheme 序号 135: SetPreferredAppMode, 2=ForceDark）
        try {
            hUx := DllCall("LoadLibrary", "Str", "uxtheme", "Ptr")
            if (pFn := DllCall("GetProcAddress", "Ptr", hUx, "Ptr", 135, "Ptr"))
                DllCall(pFn, "Int", 2)
        }
    } else {
        MUI_T := {
            window: 0xF3F1EF, card: 0xFFFFFF, cardBorder: 0xDDDAD8, segTrack: 0xE5E2E0,
            title: 0x252326, text: 0x353238, muted: 0x625F66, faint: 0x69656B,
            input: 0xFFFFFF, inputText: 0x27252A, fieldBorder: 0xC8C5C6, header: 0xF5F4F3, accent: 0xA32636
        }
        ModernButton.Styles := Map(
            "primary",   {fill: [0xA32636, 0xBD3041, 0x84202E], text: 0xFFFFFF, border: "", bold: true},
            "danger",    {fill: [0xD3312D, 0xBC2525, 0x9E1F1F], text: 0xFFFFFF, border: "", bold: true},
            "secondary", {fill: [0xFFFFFF, 0xF5F4F3, 0xECEAE9], text: MUI_T.text, border: 0xD4D0D0, bold: false},
            "soft",      {fill: [0xFBECEE, 0xF8DEE1, 0xF4CFD3], text: MUI_T.accent, border: "", bold: false},
            "segOff",    {fill: [MUI_T.segTrack, 0xF1EEEC, 0xD8D4D2], text: 0x504D52, border: "", bold: false}
        )
    }
    ModernButton.Styles["segOn"] := ModernButton.Styles["primary"]
    MUI_CardBg := " Background" MUI_Hex(MUI_T.card)
    MUI_HeaderBg := " Background" MUI_Hex(MUI_T.header)
}

/**
 * 只接管外观，输入、下拉列表及按键处理仍交给原生控件。
 */
MUI_ApplyNativeTheme(gui) {
    global MUI_FieldSubclassCb
    dark := MUI_Theme = "dark"
    if dark && DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", gui.Hwnd, "Int", 20, "Int*", 1, "Int", 4) != 0
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", gui.Hwnd, "Int", 19, "Int*", 1, "Int", 4)

    if !MUI_FieldSubclassCb
        MUI_FieldSubclassCb := CallbackCreate(MUI_FieldProc, "F", 6)
    for ctrl in gui {
        switch ctrl.Type {
            case "Edit", "ComboBox", "DDL", "DropDownList":
                ctrl.Opt("Background" MUI_Hex(MUI_T.input))
                ctrl.SetFont("c" MUI_Hex(MUI_T.inputText))
                if ctrl.Type = "Edit"
                    SendMessage(0xD3, 1, Round(6 * A_ScreenDPI / 96), ctrl) ; EM_SETMARGINS
            case "UpDown", "CheckBox", "Hotkey":
            default:
                continue
        }
        if dark && ctrl.Type != "CheckBox"
            DllCall("uxtheme\SetWindowTheme", "Ptr", ctrl.Hwnd, "Str", "DarkMode_CFD", "Ptr", 0)
        if ctrl.Type != "ComboBox" {
            ddl := ctrl.Type = "DDL" || ctrl.Type = "DropDownList"
            DllCall("comctl32\SetWindowSubclass", "Ptr", ctrl.Hwnd, "Ptr", MUI_FieldSubclassCb, "UPtr", 1, "UPtr", ddl)
        }
    }
}

MUI_BGR(rgb) {
    return ((rgb & 0xFF) << 16) | (rgb & 0xFF00) | ((rgb >> 16) & 0xFF)
}

/**
 * 快捷键控件当前值的显示文本（与系统控件一致：修饰键 + 键名）
 */
MUI_HotkeyText(hwnd) {
    hk := DllCall("SendMessageW", "Ptr", hwnd, "UInt", 0x402, "Ptr", 0, "Ptr", 0, "Ptr")  ; HKM_GETHOTKEY
    vk := hk & 0xFF
    mods := (hk >> 8) & 0xFF
    if !vk
        return L("common.none")
    text := ""
    if (mods & 0x2)
        text .= "Ctrl+"
    if (mods & 0x1)
        text .= "Shift+"
    if (mods & 0x4)
        text .= "Alt+"
    scan := DllCall("MapVirtualKeyW", "UInt", vk, "UInt", 0, "UInt")
    lp := (scan << 16) | ((mods & 0x8) ? (1 << 24) : 0)
    buf := Buffer(128, 0)
    if DllCall("GetKeyNameTextW", "Int", lp, "Ptr", buf, "Int", 64)
        name := StrGet(buf)
    else
        name := GetKeyName(Format("vk{:02X}", vk))
    return text . name
}

MUI_FieldProc(hWnd, uMsg, wParam, lParam, id, ddl) {
    ; 下拉框切换选项和焦点时会绕开 WM_PAINT 直接画选中项，随后刷新整框。
    if ddl && (uMsg = 0x14E || uMsg = 0x111 || uMsg = 0x100 || uMsg = 7 || uMsg = 8 || uMsg = 0x14F) {
        result := DllCall("comctl32\DefSubclassProc", "Ptr", hWnd, "UInt", uMsg, "Ptr", wParam, "Ptr", lParam, "Ptr")
        DllCall("InvalidateRect", "Ptr", hWnd, "Ptr", 0, "Int", false)
        return result
    }
    ; 仅在重绘消息中查询控件，窗口销毁期间让系统自行处理。
    if (uMsg = 0xF || uMsg = 0x318 || uMsg = 0x85) && (ctrl := GuiCtrlFromHwnd(hWnd)) {
        if (uMsg = 0x85) {
            if (ctrl.Type = "Hotkey" || ctrl.Type = "Edit")
                return MUI_FieldBorder(hWnd)
        } else if (ctrl.Type != "Edit") {
            ; WM_PAINT / WM_PRINTCLIENT 共用一套绘制，后者使用调用者传入的 DC。
            ps := Buffer(72, 0)
            dc := uMsg = 0xF ? DllCall("BeginPaint", "Ptr", hWnd, "Ptr", ps, "Ptr") : wParam
            if dc {
                saved := DllCall("SaveDC", "Ptr", dc)
                try MUI_PaintField(ctrl, dc)
                finally {
                    DllCall("RestoreDC", "Ptr", dc, "Int", saved)
                    if (uMsg = 0xF)
                        DllCall("EndPaint", "Ptr", hWnd, "Ptr", ps)
                }
            }
            return 0
        }
    }
    return DllCall("comctl32\DefSubclassProc", "Ptr", hWnd, "UInt", uMsg, "Ptr", wParam, "Ptr", lParam, "Ptr")
}

MUI_FieldBorder(hWnd) {
    dc := DllCall("GetWindowDC", "Ptr", hWnd, "Ptr")
    rc := Buffer(16, 0)
    DllCall("GetWindowRect", "Ptr", hWnd, "Ptr", rc)
    DllCall("OffsetRect", "Ptr", rc, "Int", -NumGet(rc, 0, "Int"), "Int", -NumGet(rc, 4, "Int"))
    brush := DllCall("GetStockObject", "Int", 18, "Ptr")  ; DC_BRUSH
    DllCall("SetDCBrushColor", "Ptr", dc, "UInt", MUI_BGR(MUI_T.fieldBorder))
    DllCall("FrameRect", "Ptr", dc, "Ptr", rc, "Ptr", brush)
    DllCall("InflateRect", "Ptr", rc, "Int", -1, "Int", -1)
    DllCall("SetDCBrushColor", "Ptr", dc, "UInt", MUI_BGR(MUI_T.input))
    DllCall("FrameRect", "Ptr", dc, "Ptr", rc, "Ptr", brush)
    DllCall("ReleaseDC", "Ptr", hWnd, "Ptr", dc)
    return 0
}

; 用同一套画笔绘制上下箭头、下拉箭头和勾选标记。
MUI_Tick(dc, x, y, dx, dy, color, check := false) {
    pen := DllCall("CreatePen", "Int", 0, "Int", Max(1, Round(A_ScreenDPI / 72)), "UInt", MUI_BGR(color), "Ptr")
    old := DllCall("SelectObject", "Ptr", dc, "Ptr", pen, "Ptr")
    DllCall("MoveToEx", "Ptr", dc, "Int", x - dx, "Int", y, "Ptr", 0)
    DllCall("LineTo", "Ptr", dc, "Int", x, "Int", y + dy)
    DllCall("LineTo", "Ptr", dc, "Int", x + dx + (check ? 2 : 0), "Int", check ? y - dy : y)
    DllCall("SelectObject", "Ptr", dc, "Ptr", old)
    DllCall("DeleteObject", "Ptr", pen)
}

MUI_PaintField(ctrl, dc) {
    hwnd := ctrl.Hwnd, kind := ctrl.Type, scale := A_ScreenDPI / 96
    MUI_GetClientSize(hwnd, &w, &h)
    focus := DllCall("GetFocus", "Ptr") = hwnd
    edge := focus ? MUI_T.accent : MUI_T.fieldBorder
    ink := ctrl.Enabled ? MUI_T.inputText : MUI_T.faint
    brush := DllCall("GetStockObject", "Int", 18, "Ptr")
    rect := Buffer(16, 0)
    NumPut("Int", w, "Int", h, rect, 8)
    bg := kind = "CheckBox" ? MUI_T.card : MUI_T.input
    DllCall("SetDCBrushColor", "Ptr", dc, "UInt", MUI_BGR(bg))
    DllCall("FillRect", "Ptr", dc, "Ptr", rect, "Ptr", brush)
    pad := Round(6 * scale), dx := Round(4 * scale), dy := Round(3 * scale)
    switch kind {
        case "CheckBox":
            size := Round(13 * scale), top := (h - size) // 2
            checked := ctrl.Value = 1
            color := !ctrl.Enabled ? MUI_T.faint : checked ? ModernButton.Styles["primary"].fill[1] : MUI_T.muted
            DllCall("SelectObject", "Ptr", dc, "Ptr", DllCall("GetStockObject", "Int", 19, "Ptr"))
            DllCall("SelectObject", "Ptr", dc, "Ptr", brush)
            DllCall("SetDCPenColor", "Ptr", dc, "UInt", MUI_BGR(color))
            DllCall("SetDCBrushColor", "Ptr", dc, "UInt", MUI_BGR(checked ? color : bg))
            DllCall("RoundRect", "Ptr", dc, "Int", 0, "Int", top, "Int", size, "Int", top + size, "Int", dx, "Int", dx)
            if checked
                MUI_Tick(dc, size // 2 - 1, h // 2, dy, dy, 0xFFFFFF, true)
            if focus
                DllCall("DrawFocusRect", "Ptr", dc, "Ptr", rect)
            pad := size + pad
            text := ctrl.Text
        case "Hotkey":
            text := MUI_HotkeyText(hwnd)
        default:
            DllCall("SetDCBrushColor", "Ptr", dc, "UInt", MUI_BGR(edge))
            DllCall("FrameRect", "Ptr", dc, "Ptr", rect, "Ptr", brush)
            if (kind = "UpDown") {
                MUI_Tick(dc, w // 2, (h + 2 * dy) // 4, dx, -dy, MUI_T.muted)
                MUI_Tick(dc, w // 2, (3 * h - 2 * dy) // 4, dx, dy, MUI_T.muted)
                return
            }
            MUI_Tick(dc, w - 2 * pad, (h - dy) // 2, dx, dy, MUI_T.muted)
            NumPut("Int", w - 3 * pad, rect, 8)
            text := ctrl.Text
    }
    DllCall("SelectObject", "Ptr", dc, "Ptr", SendMessage(0x31, 0, 0, ctrl))
    DllCall("SetBkMode", "Ptr", dc, "Int", 1)
    DllCall("SetTextColor", "Ptr", dc, "UInt", MUI_BGR(ink))
    NumPut("Int", pad, rect)
    DllCall("DrawTextW", "Ptr", dc, "Str", text, "Int", -1, "Ptr", rect, "UInt", 0x824)
    if (kind = "Hotkey" && focus) {
        DllCall("DrawTextW", "Ptr", dc, "Str", text, "Int", -1, "Ptr", rect, "UInt", 0xC20)
        DllCall("SetCaretPos", "Int", NumGet(rect, 8, "Int"), "Int", (h - NumGet(rect, 12, "Int")) // 2)
    }
}

/**
 * 启动 GDI+ 并注册鼠标消息（在创建 GUI 之前调用）
 */
MUI_Startup() {
    global MUI_gdipToken
    if MUI_gdipToken
        return
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    si := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
    NumPut("UInt", 1, si)
    token := 0
    DllCall("gdiplus\GdiplusStartup", "UPtr*", &token, "Ptr", si, "Ptr", 0)
    MUI_gdipToken := token

    OnMessage(0x0020, MUI_OnSetCursor)     ; WM_SETCURSOR
    OnMessage(0x0200, MUI_OnMouseMove)     ; WM_MOUSEMOVE
    OnMessage(0x0201, MUI_OnLButtonDown)   ; WM_LBUTTONDOWN
    OnMessage(0x0203, MUI_OnLButtonDown)   ; WM_LBUTTONDBLCLK
    OnMessage(0x0202, MUI_OnLButtonUp)     ; WM_LBUTTONUP
    OnMessage(0x0205, MUI_OnRButtonUp)     ; WM_RBUTTONUP
    OnExit(MUI_Shutdown)
}

MUI_Shutdown(*) {
    global MUI_gdipToken
    if MUI_gdipToken {
        DllCall("gdiplus\GdiplusShutdown", "UPtr", MUI_gdipToken)
        MUI_gdipToken := 0
    }
}

/**
 * 创建圆角矩形路径
 */
MUI_RoundRectPath(x, y, w, h, r) {
    path := 0
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    r := Min(r, w / 2, h / 2)
    if (r <= 0) {
        DllCall("gdiplus\GdipAddPathRectangle", "Ptr", path, "Float", x, "Float", y, "Float", w, "Float", h)
        return path
    }
    d := r * 2
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
    return path
}

/**
 * 绘制圆角矩形位图（可带居中文字），返回 HBITMAP
 * @param {Object} s - {bg, fill, border, radius, text, textColor, fontSize, bold}
 *                     border 为 "" 表示无边框；radius 为 96 DPI 下的像素值，fontSize 为磅值
 */
MUI_RenderRoundRect(wPx, hPx, s) {
    global MUI_FontName
    scale := A_ScreenDPI / 96

    pBitmap := 0, G := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", wPx, "Int", hPx, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &pBitmap)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pBitmap, "Ptr*", &G)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", G, "Int", 4)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", G, "Int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", G, "Int", 5)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", G, "UInt", 0xFF000000 | s.bg)

    hasBorder := s.HasProp("border") && s.border != ""
    bw := hasBorder ? Max(1, Round(scale)) : 0
    path := MUI_RoundRectPath(bw / 2, bw / 2, wPx - bw, hPx - bw, s.radius * scale)

    brush := 0
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | s.fill, "Ptr*", &brush)
    DllCall("gdiplus\GdipFillPath", "Ptr", G, "Ptr", brush, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)

    if hasBorder {
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | s.border, "Float", bw, "Int", 2, "Ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "Ptr", G, "Ptr", pen, "Ptr", path)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)

    if s.HasProp("icon")
        MUI_DrawIcon(G, s.icon, wPx)
    if (s.HasProp("text") && s.text != "") {
        family := 0, font := 0, fmt := 0, tBrush := 0
        if DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", MUI_FontName, "Ptr", 0, "Ptr*", &family) != 0
            DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &family)
        ; 字号：pt -> px（UnitPixel）
        DllCall("gdiplus\GdipCreateFont", "Ptr", family, "Float", s.fontSize * A_ScreenDPI / 72, "Int", s.bold ? 1 : 0, "Int", 2, "Ptr*", &font)
        DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", &fmt)  ; NoWrap
        DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", fmt, "Int", 1)
        DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", fmt, "Int", 1)
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | s.textColor, "Ptr*", &tBrush)
        rect := Buffer(16, 0)
        NumPut("Float", 0, "Float", 0, "Float", wPx, "Float", hPx, rect)
        DllCall("gdiplus\GdipDrawString", "Ptr", G, "WStr", s.text, "Int", -1, "Ptr", font, "Ptr", rect, "Ptr", fmt, "Ptr", tBrush)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", tBrush)
        DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", fmt)
        DllCall("gdiplus\GdipDeleteFont", "Ptr", font)
        DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", family)
    }

    hbm := 0
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", pBitmap, "Ptr*", &hbm, "UInt", 0)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", G)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pBitmap)
    return hbm
}

/**
 * 获取控件客户区的物理像素尺寸
 */
MUI_GetClientSize(hwnd, &w, &h) {
    rc := Buffer(16, 0)
    DllCall("GetClientRect", "Ptr", hwnd, "Ptr", rc)
    w := NumGet(rc, 8, "Int")
    h := NumGet(rc, 12, "Int")
}

/**
 * 添加圆角卡片背景（必须在卡片内的控件之前添加）
 * 卡片内的 Text/Checkbox 需追加 MUI_CardBg 背景选项
 * @param {Object} opts - 可选 {bg, fill, border, radius}
 */
MUI_AddCard(gui, x, y, w, h, opts := "") {
    global MUI_CardBitmaps, MUI_T
    if !IsObject(opts)
        opts := {}
    s := {
        bg: opts.HasProp("bg") ? opts.bg : MUI_T.window,
        fill: opts.HasProp("fill") ? opts.fill : MUI_T.card,
        border: opts.HasProp("border") ? opts.border : MUI_T.cardBorder,
        radius: opts.HasProp("radius") ? opts.radius : 12
    }
    if opts.HasProp("icon")
        s.icon := opts.icon
    pic := gui.AddPicture("x" x " y" y " w" w " h" h " +0x4E", "")
    MUI_GetClientSize(pic.Hwnd, &wPx, &hPx)
    hbm := MUI_RenderRoundRect(wPx, hPx, s)
    prev := SendMessage(0x172, 0, hbm, pic)  ; STM_SETIMAGE
    if prev
        DllCall("DeleteObject", "Ptr", prev)
    MUI_CardBitmaps.Push(hbm)
    return pic
}

; 图标路径按 24 × 24 设计，随控件实际像素尺寸绘制。
MUI_DrawIcon(g, name, size) {
    static paths := Map(
        "mark", [[12,3,19,10,12,21,5,10,12,3], [3,5,5,10,12,14,19,10,21,5], [12,9,12,20]],
        "skills", [[14,2,4,14,11,14,10,22,20,9,13,9,14,2]],
        "extra", [[2,6,7,6], [11,6,22,6], [7,4,11,4,11,8,7,8,7,4],
            [2,17,14,17], [18,17,22,17], [14,15,18,15,18,19,14,19,14,15]],
        "health", [[1,12,6,12,10,3,14,21,18,12,23,12]],
        "tools", [[8,4,8,8,12,12,16,12,19,9,20,13,16,17,11,17,6,22,2,18,7,13,5,9,5,6,8,4]])
    scale := size / 24, pen := 0
    color := name = "mark" ? 0xFFFFFF : MUI_T.accent
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000 | color, "Float", scale * (name = "mark" ? 1.4 : 2), "Int", 2, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
    for line in paths[name] {
        points := Buffer(line.Length * 4)
        for i, v in line
            NumPut("Float", v * scale, points, (i - 1) * 4)
        DllCall("gdiplus\GdipDrawLines", "Ptr", g, "Ptr", pen, "Ptr", points, "Int", line.Length // 2)
    }
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

MUI_Icon(gui, x, y, size, name, bg) {
    fill := name = "mark" ? ModernButton.Styles["primary"].fill[1] : bg
    MUI_AddCard(gui, x, y, size, size, {bg: bg, fill: fill, border: "", radius: 8, icon: name})
}

MUI_Heading(gui, x, y, name) {
    MUI_Icon(gui, x, y + 3, 20, name, MUI_T.card)
    gui.SetFont("s11 bold c" MUI_Hex(MUI_T.title), MUI_FontName)
    gui.AddText("x" (x + 28) " y" y " w140 h26 +0x200" MUI_CardBg, L("main.section." name))
}

MUI_HeaderStrip(gui, x, width) {
    gui.SetFont("s9 norm c" MUI_Hex(MUI_T.muted), MUI_FontName)
    gui.AddText("x" x " y115 w" width " h26" MUI_HeaderBg)
}

MUI_Divider(gui, x, y, width) {
    gui.AddText("x" x " y" y " w" width " h1 Background" MUI_Hex(MUI_T.cardBorder))
}

; ========== 圆角按钮 ==========
class ModernButton {
    static byHwnd := Map()
    static hoverHwnd := 0
    static pressedHwnd := 0

    ; name -> {fill: [常态, 悬停, 按下], text, border, bold}，由 MUI_SetTheme 按主题填充
    static Styles := Map()

    /**
     * @param {Object} opts - 可选 {bg, radius, fontSize}，bg 默认为卡片色
     */
    __New(gui, x, y, w, h, text, style := "primary", opts := "") {
        global MUI_T
        if !IsObject(opts)
            opts := {}
        this._text := text
        this.style := style
        this.bg := opts.HasProp("bg") ? opts.bg : MUI_T.card
        this.radius := opts.HasProp("radius") ? opts.radius : 8
        this.fontSize := opts.HasProp("fontSize") ? opts.fontSize : 10
        this.handlers := Map()
        this.bitmaps := []
        this.state := 0   ; 0=常态 1=悬停 2=按下
        ; SS_NOTIFY | SS_CENTERIMAGE | SS_BITMAP
        this.ctrl := gui.AddPicture("x" x " y" y " w" w " h" h " +0x14E", "")
        this.Hwnd := this.ctrl.Hwnd
        ModernButton.byHwnd[this.Hwnd] := this
        this.Render()
    }

    Text {
        get => this._text
        set {
            if (value != this._text) {
                this._text := value
                this.Render()
            }
        }
    }

    SetStyle(style) {
        if (style != this.style) {
            this.style := style
            this.Render()
        }
    }

    SetState(state) {
        if (state != this.state) {
            this.state := state
            this._Apply()
        }
    }

    OnEvent(name, fn) {
        if !this.handlers.Has(name)
            this.handlers[name] := []
        this.handlers[name].Push(fn)
    }

    Fire(name) {
        if !this.handlers.Has(name)
            return
        for fn in this.handlers[name]
            fn(this)
    }

    Render() {
        MUI_GetClientSize(this.Hwnd, &wPx, &hPx)
        st := ModernButton.Styles[this.style]
        old := this.bitmaps
        this.bitmaps := []
        Loop 3 {
            this.bitmaps.Push(MUI_RenderRoundRect(wPx, hPx, {
                bg: this.bg, fill: st.fill[A_Index], border: st.border, radius: this.radius,
                text: this._text, textColor: st.text, fontSize: this.fontSize, bold: st.bold
            }))
        }
        this._Apply(old)
        for h in old
            DllCall("DeleteObject", "Ptr", h)
    }

    _Apply(pending := "") {
        hbm := this.bitmaps[this.state + 1]
        prev := SendMessage(0x172, 0, hbm, this.ctrl)  ; STM_SETIMAGE
        ; 32位位图可能被静态控件复制，释放不属于自己的旧句柄
        if (prev && !MUI_ArrayHas(this.bitmaps, prev) && !(IsObject(pending) && MUI_ArrayHas(pending, prev)))
            DllCall("DeleteObject", "Ptr", prev)
    }
}

MUI_ArrayHas(arr, val) {
    for v in arr
        if (v = val)
            return true
    return false
}

MUI_PointInClient(hwnd, lParam) {
    x := (lParam & 0xFFFF) << 48 >> 48          ; 带符号 LOWORD
    y := ((lParam >> 16) & 0xFFFF) << 48 >> 48  ; 带符号 HIWORD
    MUI_GetClientSize(hwnd, &w, &h)
    return (x >= 0 && y >= 0 && x < w && y < h)
}

MUI_OnSetCursor(wParam, lParam, msg, hwnd) {
    if ModernButton.byHwnd.Has(wParam) {
        DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32649, "Ptr"))  ; IDC_HAND
        return true
    }
}

; 鼠标停留时显示控件说明，状态栏可查看被省略的完整信息。
MUI_CheckTip(hwnd := 0) {
    static last := 0, shown := ""
    if hwnd {
        if (last = hwnd)
            return
        last := hwnd
        shown := ""
        ToolTip(,,, 19)
        SetTimer(MUI_CheckTip, -550)
        return
    }
    MouseGetPos(,,, &under, 2)
    if (!under || under != last || !(ctrl := GuiCtrlFromHwnd(under))) {
        last := 0
        ToolTip(,,, 19)
        return
    }
    if (ctrl.Type = "Hotkey")
        text := MUI_HotkeyText(ctrl.Hwnd)
    else if (ctrl = statusBar)
        text := ctrl.Text
    else if ctrl.HasProp("ToolTip")
        text := ctrl.ToolTip
    else
        return
    if (shown != text) {
        ToolTip(text,,, 19)
        shown := text
    }
    SetTimer(MUI_CheckTip, -150)
}

MUI_OnMouseMove(wParam, lParam, msg, hwnd) {
    MUI_CheckTip(hwnd)
    if !ModernButton.byHwnd.Has(hwnd)
        return
    if (ModernButton.pressedHwnd = hwnd) {
        ModernButton.byHwnd[hwnd].SetState(MUI_PointInClient(hwnd, lParam) ? 2 : 0)
        return
    }
    if (ModernButton.hoverHwnd != hwnd) {
        MUI_ClearHover()
        ModernButton.hoverHwnd := hwnd
        ModernButton.byHwnd[hwnd].SetState(1)
        SetTimer(MUI_CheckHover, 50)
    }
}

MUI_CheckHover() {
    h := ModernButton.hoverHwnd
    if !h {
        SetTimer(MUI_CheckHover, 0)
        return
    }
    if (ModernButton.pressedHwnd = h)
        return
    under := 0
    try MouseGetPos(,,, &under, 2)
    if (under != h)
        MUI_ClearHover()
}

MUI_ClearHover() {
    h := ModernButton.hoverHwnd
    ModernButton.hoverHwnd := 0
    SetTimer(MUI_CheckHover, 0)
    if (h && ModernButton.byHwnd.Has(h))
        ModernButton.byHwnd[h].SetState(0)
}

MUI_OnLButtonDown(wParam, lParam, msg, hwnd) {
    if !ModernButton.byHwnd.Has(hwnd)
        return
    ModernButton.pressedHwnd := hwnd
    DllCall("SetCapture", "Ptr", hwnd)
    ModernButton.byHwnd[hwnd].SetState(2)
    return 0
}

MUI_OnLButtonUp(wParam, lParam, msg, hwnd) {
    p := ModernButton.pressedHwnd
    if !p
        return
    ModernButton.pressedHwnd := 0
    DllCall("ReleaseCapture")
    if !ModernButton.byHwnd.Has(p)
        return
    btn := ModernButton.byHwnd[p]
    if (hwnd = p && MUI_PointInClient(p, lParam)) {
        ModernButton.hoverHwnd := p
        btn.SetState(1)
        SetTimer(MUI_CheckHover, 50)
        ; 异步触发，避免在消息回调中执行耗时逻辑
        SetTimer(() => btn.Fire("Click"), -1)
    } else {
        btn.SetState(0)
    }
    return 0
}

MUI_OnRButtonUp(wParam, lParam, msg, hwnd) {
    if !ModernButton.byHwnd.Has(hwnd)
        return
    btn := ModernButton.byHwnd[hwnd]
    SetTimer(() => btn.Fire("ContextMenu"), -1)
    return 0
}

; ========== 分段选择器（替代 Tab2，兼容 Value/Choose/Delete/Add/OnEvent 用法） ==========
class ModernSegmented {
    __New(gui, x, y, segW, h, names) {
        global MUI_T
        pad := 4, gap := 4
        this.width := pad * 2 + names.Length * segW + (names.Length - 1) * gap
        MUI_AddCard(gui, x, y, this.width, h, {fill: MUI_T.segTrack, border: "", radius: 10})
        this._value := 1
        this.handlers := Map()
        this.buttons := []
        for i, name in names {
            bx := x + pad + (i - 1) * (segW + gap)
            btn := ModernButton(gui, bx, y + pad, segW, h - pad * 2, name, i = 1 ? "segOn" : "segOff", {bg: MUI_T.segTrack, radius: 7, fontSize: 10})
            btn.OnEvent("Click", this._OnSegClick.Bind(this, i))
            btn.OnEvent("ContextMenu", this._OnSegContext.Bind(this, i))
            this.buttons.Push(btn)
        }
    }

    Value => this._value

    Choose(index) {
        this._value := index
        for i, btn in this.buttons
            btn.SetStyle(i = index ? "segOn" : "segOff")
    }

    ; Tab2 兼容：名称通过 Add 重新设置
    Delete() {
    }

    Add(names) {
        for i, name in names {
            if (i <= this.buttons.Length)
                this.buttons[i].Text := name
        }
    }

    OnEvent(name, fn) {
        if !this.handlers.Has(name)
            this.handlers[name] := []
        this.handlers[name].Push(fn)
    }

    _Fire(name) {
        if !this.handlers.Has(name)
            return
        for fn in this.handlers[name]
            fn(this)
    }

    _OnSegClick(index, *) {
        if (index = this._value)
            return
        this.Choose(index)
        this._Fire("Change")
    }

    _OnSegContext(index, *) {
        this._Fire("ContextMenu")
    }
}
