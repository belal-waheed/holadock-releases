#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook
#NoTrayIcon
Persistent(true)

; ==============================================================================
; HolaDock Companion Engine (hola-dev.ahk - Portable Fresh-PC Edition)
; Zero hardcoded workstation paths. Optional local overrides load via
; hola-dev.local.ahk in the same directory when present.
; ==============================================================================

if (A_Args.Length > 0 && A_Args[1] = "/elevate" && !A_IsAdmin) {
    try {
        if A_IsCompiled
            Run('*RunAs "' A_ScriptFullPath '"')
        else
            Run('*RunAs "' A_AhkPath '" /restart "' A_ScriptFullPath '"')
        ExitApp()
    }
}

SendMode("Input")
ListLines(False)
KeyHistory(0)
SetWinDelay(-1)
SetControlDelay(-1)
ProcessSetPriority("H")
SetMouseDelay(-1)
SetDefaultMouseSpeed(0)
A_MaxHotkeysPerInterval := 5000
A_MenuMaskKey := "vk07"

MinimizeMemoryUsage()

MinimizeMemoryUsage() {
    try {
        hProcess := DllCall("GetCurrentProcess", "Ptr")
        DllCall("psapi\EmptyWorkingSet", "Ptr", hProcess)
    }
}

ShowBrightnessOSD(val) {
    static osdGui := ""
    static osdProgress := ""
    static osdText := ""

    if (osdGui == "") {
        osdGui := Gui("-Caption +AlwaysOnTop +ToolWindow -DPIScale", "Brightness OSD")
        osdGui.BackColor := "1E1E1E"
        try {
            cornerVal := 2
            DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", osdGui.Hwnd, "UInt", 33, "Int*", &cornerVal, "UInt", 4)
        }
        osdGui.SetFont("s13 cFFFFFF", "Segoe Fluent Icons")
        osdGui.Add("Text", "x16 y12 w24 h24", Chr(0xE706))
        osdProgress := osdGui.Add("Progress", "x48 y18 w160 h4 Background333333 c60CDFF Range0-100", val)
        osdGui.SetFont("s11 norm cFFFFFF", "Segoe UI Variable Text")
        osdText := osdGui.Add("Text", "x218 y12 w36 h24 Right", val)
    } else {
        osdProgress.Value := val
        osdText.Value := val
    }

    MonitorGetWorkArea(1, &left, &top, &right, &bottom)
    w := 270, h := 44
    x := left + ((right - left - w) // 2)
    y := bottom - h - 60

    osdGui.Show("x" . x . " y" . y . " w" . w . " h" . h . " NoActivate")
    DllCall("SetWindowPos", "Ptr", osdGui.Hwnd, "Ptr", -1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x0013)
    SetTimer(() => osdGui.Hide(), -1500)
}

AdjustBrightness(offset) {
    if !A_IsAdmin {
        ToolTip("Hardware Brightness control requires Administrative rights.")
        SetTimer(() => ToolTip(), -2500)
        return
    }
    static wmi := ""
    try {
        if (wmi = "")
            wmi := ComObjGet("winmgmts:\\.\root\WMI")

        found := false
        currentBrightness := 0
        for obj in wmi.ExecQuery("SELECT * FROM WmiMonitorBrightness WHERE Active=True") {
            currentBrightness := obj.CurrentBrightness
            found := true
        }
        if !found
            throw Error("No WMI-compatible display found.")

        newBrightness := Max(0, Min(100, currentBrightness + offset))
        for obj in wmi.ExecQuery("SELECT * FROM WmiMonitorBrightnessMethods WHERE Active=True")
            obj.WmiSetBrightness(0, newBrightness)

        ShowBrightnessOSD(newBrightness)
    } catch Error as e {
        ToolTip("Hardware Error: " . e.Message)
        SetTimer(() => ToolTip(), -2500)
    }
}

ShowVolumeOSD(val) {
    static osdGui := ""
    static osdIcon := ""
    static osdProgress := ""
    static osdText := ""

    val := Round(val)
    iconCode := (val == 0) ? 0xE74F : (val < 34 ? 0xE992 : (val < 67 ? 0xE993 : 0xE994))

    if (osdGui == "") {
        osdGui := Gui("-Caption +AlwaysOnTop +ToolWindow -DPIScale", "Volume OSD")
        osdGui.BackColor := "1E1E1E"
        try {
            cornerVal := 2
            DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", osdGui.Hwnd, "UInt", 33, "Int*", &cornerVal, "UInt", 4)
        }
        osdGui.SetFont("s13 cFFFFFF", "Segoe Fluent Icons")
        osdIcon := osdGui.Add("Text", "x16 y12 w24 h24", Chr(iconCode))
        osdProgress := osdGui.Add("Progress", "x48 y18 w160 h4 Background333333 c60CDFF Range0-100", val)
        osdGui.SetFont("s11 norm cFFFFFF", "Segoe UI Variable Text")
        osdText := osdGui.Add("Text", "x218 y12 w36 h24 Right", val)
    } else {
        osdIcon.Value := Chr(iconCode)
        osdProgress.Value := val
        osdText.Value := val
    }

    MonitorGetWorkArea(1, &left, &top, &right, &bottom)
    w := 270, h := 44
    x := left + ((right - left - w) // 2)
    y := bottom - h - 60

    osdGui.Show("x" . x . " y" . y . " w" . w . " h" . h . " NoActivate")
    DllCall("SetWindowPos", "Ptr", osdGui.Hwnd, "Ptr", -1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x0013)
    SetTimer(() => osdGui.Hide(), -1500)
}

AdjustVolume(offset) {
    try {
        currentVol := SoundGetVolume()
        newVol := Max(0, Min(100, Round(currentVol + offset)))
        SoundSetVolume(newVol)
        ShowVolumeOSD(newVol)
    } catch {
        SoundSetVolume((offset > 0 ? "+2" : "-2"))
        try {
            ShowVolumeOSD(SoundGetVolume())
        }
    }
}

#SuspendExempt
LAlt & RAlt:: {
    Suspend(-1)
    if A_IsSuspended {
        ToolTip("SCRIPT PAUSED")
        SetTimer(() => ToolTip(), -1000)
    } else {
        ToolTip("SCRIPT ACTIVE")
        SetTimer(() => ToolTip(), -1000)
    }
}
#SuspendExempt False

~LAlt up:: {
    Send("{Blind}{vkE8}")
}

~RAlt up:: {
    Send("{Blind}{vkE8}")
}

; ==============================================================================
; HARDENED MOUSE DEBOUNCE ENGINE (All 5 Buttons)
; ==============================================================================

DebounceMs := 40
lastDown  := Map("LButton", 0, "RButton", 0, "MButton", 0, "XButton1", 0, "XButton2", 0)
lastUp    := Map("LButton", 0, "RButton", 0, "MButton", 0, "XButton1", 0, "XButton2", 0)
isBlocked := Map("LButton", false, "RButton", false, "MButton", false, "XButton1", false, "XButton2", false)

HandleDown(btn) {
    global lastDown, lastUp, isBlocked, DebounceMs
    now := A_TickCount
    if (now - lastDown[btn] < DebounceMs || now - lastUp[btn] < DebounceMs) {
        isBlocked[btn] := true
        return
    }
    isBlocked[btn] := false
    lastDown[btn] := now
    Send("{Blind}{" btn " down}")
}

HandleUp(btn) {
    global lastUp, isBlocked
    if (isBlocked[btn]) {
        isBlocked[btn] := false
        return
    }
    lastUp[btn] := A_TickCount
    Send("{Blind}{" btn " up}")
}

*LButton::HandleDown("LButton")
*LButton up::HandleUp("LButton")
*RButton::HandleDown("RButton")
*RButton up::HandleUp("RButton")
*MButton::HandleDown("MButton")
*MButton up::HandleUp("MButton")
*XButton1::HandleDown("XButton1")
*XButton1 up::HandleUp("XButton1")
*XButton2::HandleDown("XButton2")
*XButton2 up::HandleUp("XButton2")

; ==============================================================================
; HARDWARE TRIGGERS & GLAZEWM TASKBAR-SAFE ZOOM (Alt + F)
; ==============================================================================

$^\::AdjustBrightness(10)
$^'::AdjustBrightness(-10)
$!=::AdjustVolume(2)
$!-::AdjustVolume(-2)
!w::Send("{F11}")
!e::Send("{F11}")

RunSilentProcess(cmdLine, captureStdout := false) {
    hRead := 0, hWrite := 0
    if captureStdout {
        sa := Buffer(24, 0)
        NumPut("UInt", 24, sa, 0)
        NumPut("Int", 1, sa, 16)
        if !DllCall("CreatePipe", "Ptr*", &hRead, "Ptr*", &hWrite, "Ptr", sa, "UInt", 0)
            return ""
        DllCall("SetHandleInformation", "Ptr", hRead, "UInt", 1, "UInt", 0)
    }

    si := Buffer(104, 0)
    NumPut("UInt", 104, si, 0)
    NumPut("UInt", captureStdout ? 0x00000101 : 0x00000001, si, 60)
    NumPut("UShort", 0, si, 64)
    if captureStdout {
        NumPut("Ptr", hWrite, si, 88)
        NumPut("Ptr", hWrite, si, 96)
    }

    pi := Buffer(24, 0)
    ok := DllCall("CreateProcessW", "Ptr", 0, "Str", cmdLine, "Ptr", 0, "Ptr", 0, "Int", captureStdout ? 1 : 0, "UInt", 0x08000000, "Ptr", 0, "Ptr", 0, "Ptr", si, "Ptr", pi)
    if captureStdout
        DllCall("CloseHandle", "Ptr", hWrite)

    if !ok {
        if captureStdout
            DllCall("CloseHandle", "Ptr", hRead)
        return ""
    }

    hProc := NumGet(pi, 0, "Ptr")
    DllCall("CloseHandle", "Ptr", NumGet(pi, A_PtrSize, "Ptr"))

    out := ""
    if captureStdout {
        buf := Buffer(4096, 0)
        bytesRead := 0
        while DllCall("ReadFile", "Ptr", hRead, "Ptr", buf, "UInt", 4096, "UInt*", &bytesRead, "Ptr", 0) && bytesRead > 0
            out .= StrGet(buf, bytesRead, "UTF-8")
        DllCall("CloseHandle", "Ptr", hRead)
    }

    DllCall("WaitForSingleObject", "Ptr", hProc, "UInt", 3000)
    DllCall("CloseHandle", "Ptr", hProc)
    return out
}

GetMonitorWorkDeltas(hwnd) {
    mi := Buffer(40, 0)
    NumPut("UInt", 40, mi, 0)
    hMon := DllCall("MonitorFromWindow", "Ptr", hwnd, "UInt", 2, "Ptr")
    if (hMon && DllCall("GetMonitorInfoW", "Ptr", hMon, "Ptr", mi, "Int")) {
        mLeft := NumGet(mi, 4, "Int")
        mTop := NumGet(mi, 8, "Int")
        mRight := NumGet(mi, 12, "Int")
        mBottom := NumGet(mi, 16, "Int")
        wLeft := NumGet(mi, 20, "Int")
        wTop := NumGet(mi, 24, "Int")
        wRight := NumGet(mi, 28, "Int")
        wBottom := NumGet(mi, 32, "Int")
        return {
            left: mLeft - wLeft,
            top: mTop - wTop,
            right: wRight - mRight,
            bottom: wBottom - mBottom
        }
    }
    return { left: 0, top: 0, right: 0, bottom: 0 }
}

ToggleGlazeZoom() {
    static busy := false
    static glazeCli := EnvGet("ProgramFiles") . "\glzr.io\GlazeWM\cli\glazewm.exe"

    if (busy || !FileExist(glazeCli))
        return
    busy := true
    try {
        json := RunSilentProcess('"' . glazeCli . '" query focused', true)
        if !RegExMatch(json, '"focused":\{"type":"window","id":"([^"]+)"', &mId)
            return
        winId := mId[1]
        stateType := RegExMatch(json, '"state":\{"type":"([^"]+)"', &mSt) ? mSt[1] : ""

        if (stateType == "fullscreen") {
            RunSilentProcess('"' . glazeCli . '" command --id ' . winId . ' adjust-borders --top 0px --right 0px --bottom 0px --left 0px')
            RunSilentProcess('"' . glazeCli . '" command --id ' . winId . ' toggle-fullscreen')
        } else {
            hwnd := RegExMatch(json, '"handle":(\d+)', &mHwnd) ? Integer(mHwnd[1]) : WinExist("A")
            d := GetMonitorWorkDeltas(hwnd)
            borderCmd := Format('"{1}" command --id {2} adjust-borders --top {3}px --right {4}px --bottom {5}px --left {6}px', glazeCli, winId, d.top, d.right, d.bottom, d.left)
            RunSilentProcess(borderCmd)
            RunSilentProcess('"' . glazeCli . '" command --id ' . winId . ' set-fullscreen --shown-on-top=false --maximized=false')
        }
    } finally {
        busy := false
    }
}

$!f::ToggleGlazeZoom()

^!3:: Run("http://localhost:3000")
^!5:: Run("http://localhost:5173")
^!8:: Run("http://localhost:8080")

^+l:: {
    clipSaved := ClipboardAll()
    A_Clipboard := ""
    Send("^c")
    if ClipWait(0.1, 0) {
        Send("^f^v!a")
    } else {
        Send("^f!a")
    }
    SetTimer(() => (A_Clipboard := clipSaved), -300)
}

; ==============================================================================
; PORTABLE LAUNCHERS & SELF-RELOAD
; ==============================================================================

#Enter:: Run("wt.exe")
#b:: Run("https://github.com")
#+e:: Run('explorer.exe "' . EnvGet("USERPROFILE") . '"')

^!r:: {
    ToolTip("[INFO] Reloading HolaDock AHK engine...")
    SetTimer(() => ToolTip(), -1500)

    localExe := A_ScriptDir . "\hola-dev.exe"
    localAhk := A_ScriptDir . "\hola-dev.ahk"
    ahkRunner := EnvGet("ProgramFiles") . "\AutoHotkey\v2\AutoHotkey64.exe"

    if (A_IsCompiled && FileExist(localExe)) {
        Run('"' . localExe . '"')
        ExitApp()
    } else if FileExist(localAhk) && FileExist(ahkRunner) {
        Run('"' . ahkRunner . '" "' . localAhk . '"')
        ExitApp()
    } else {
        Reload()
    }
}

; ==============================================================================
; SHORTCUT HUD (Win + `)
; ==============================================================================

global hudGui := ""
global searchBox := ""
global lvShortcuts := ""

hudShortcuts := [
    ["Global", "Win + ``", "Toggle Shortcut HUD (This Window)"],
    ["Global", "Win + Enter", "Launch Windows Terminal (wt.exe)"],
    ["Global", "Win + B", "Launch Default Browser (GitHub)"],
    ["Global", "Win + Shift + E", "Open File Explorer at User Profile"],
    ["Global", "Ctrl + \", "Display Brightness Up (+10%)"],
    ["Global", "Ctrl + '", "Display Brightness Down (-10%)"],
    ["Global", "Alt + =", "Master Volume Up (+2)"],
    ["Global", "Alt + -", "Master Volume Down (-2)"],
    ["Global", "Alt + W / E", "Universal Fullscreen Toggle (Fn + F11)"],
    ["Global", "Ctrl + Alt + 3/5/8", "Open Localhost 3000 / 5173 / 8080"],
    ["Global", "Ctrl + Shift + L", "Find & Select All Occurrences"],
    ["Global", "Ctrl + Alt + R", "Reload AHK Engine"],
    ["Global", "LAlt & RAlt", "Suspend / Resume Hotkey Engine"],
    ["GlazeWM", "Alt + H / J / K / L", "Focus Window Left / Down / Up / Right"],
    ["GlazeWM", "Alt + Shift + HJKL", "Move Focused Window Directionally"],
    ["GlazeWM", "Alt + 1..9", "Switch to Workspace 1 through 9"],
    ["GlazeWM", "Alt + Shift + 1..9", "Move Window to Workspace 1..9"],
    ["GlazeWM", "Alt + Shift + Space", "Toggle Floating Mode"],
    ["GlazeWM", "Alt + T", "Toggle Tiling Mode"],
    ["GlazeWM", "Alt + F", "Toggle Taskbar-Safe Fullscreen Zoom"],
    ["GlazeWM", "Alt + ``", "Close Focused Window"],
    ["GlazeWM", "Alt + V", "Toggle Horizontal / Vertical Split"],
    ["GlazeWM", "Alt + Shift + R", "Reload GlazeWM Configuration"]
]

PopulateShortcutList(filterText := "") {
    global lvShortcuts, hudShortcuts
    lvShortcuts.Opt("-Redraw")
    lvShortcuts.Delete()
    q := StrLower(Trim(filterText))
    for row in hudShortcuts {
        cat := row[1], key := row[2], desc := row[3]
        if (q = "" || InStr(StrLower(cat), q) || InStr(StrLower(key), q) || InStr(StrLower(desc), q)) {
            lvShortcuts.Add("", cat, key, desc)
        }
    }
    lvShortcuts.Opt("+Redraw")
}

OnHUDActivate(wParam, lParam, msg, hwnd) {
    global hudGui
    if (hudGui != "" && hwnd == hudGui.Hwnd && (wParam & 0xFFFF) == 0) {
        hudGui.Hide()
    }
}

ToggleShortcutHUD() {
    global hudGui, searchBox, lvShortcuts
    if (hudGui != "") {
        if WinActive("ahk_id " . hudGui.Hwnd) {
            hudGui.Hide()
            return
        } else {
            searchBox.Value := ""
            PopulateShortcutList("")
            hudGui.Show("Center")
            searchBox.Focus()
            return
        }
    }

    hudGui := Gui("+AlwaysOnTop -MaximizeBox -MinimizeBox +Owner", "Shortcut HUD")
    hudGui.BackColor := "121316"
    hudGui.MarginX := 20
    hudGui.MarginY := 20

    try {
        val := 1
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hudGui.Hwnd, "UInt", 20, "Int*", &val, "UInt", 4)
        cornerVal := 2
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hudGui.Hwnd, "UInt", 33, "Int*", &cornerVal, "UInt", 4)
    }

    hudGui.SetFont("s11 bold cCBA6F7", "Segoe UI Variable Text")
    hudGui.Add("Text", "w840", "SHORTCUT HUD   -   Press Esc to dismiss")

    hudGui.SetFont("s10 norm cF0F2F5", "Segoe UI Variable Text")
    searchBox := hudGui.Add("Edit", "w840 h32 Background1A1B20")
    try {
        DllCall("uxtheme\SetWindowTheme", "Ptr", searchBox.Hwnd, "Str", "DarkMode_CFD", "Ptr", 0)
    }

    hudGui.SetFont("s10 norm cE2E8F0", "Cascadia Code")
    lvShortcuts := hudGui.Add("ListView", "w840 h440 Background161618 cF0F2F5 Grid -Multi", ["Domain", "Shortcut", "Command / Description"])
    try {
        DllCall("uxtheme\SetWindowTheme", "Ptr", lvShortcuts.Hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
    }

    PopulateShortcutList("")
    lvShortcuts.ModifyCol(1, 100)
    lvShortcuts.ModifyCol(2, 260)
    lvShortcuts.ModifyCol(3, 460)

    searchBox.OnEvent("Change", (ctrl, *) => PopulateShortcutList(ctrl.Value))
    hudGui.OnEvent("Escape", (*) => hudGui.Hide())
    hudGui.OnEvent("Close", (*) => hudGui.Hide())
    OnMessage(0x0006, OnHUDActivate)

    hudGui.Show("w880 h560 Center")
    searchBox.Focus()
}

#`::ToggleShortcutHUD()

; Optional local workstation extensions (loaded if hola-dev.local.ahk exists beside script)
#Include *i %A_ScriptDir%\hola-dev.local.ahk
