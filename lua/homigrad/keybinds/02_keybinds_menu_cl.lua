if not CLIENT then
    return
end

hg = hg or {}
hg.Keybinds = hg.Keybinds or {}

local K = hg.Keybinds

local matGradL = Material("vgui/gradient-l")

local GRID_X_BARS = 17
local GRID_Y_BARS = 30

local clrBgBase = Color(28, 28, 28, 255)
local clrGridLine = Color(107, 107, 107, 20)
local clrHeader = Color(56, 56, 56, 155)
local clrHeaderBevel = Color(36, 36, 36, 210)
local clrCatBg = Color(60, 60, 60, 145)
local clrCatBevel = Color(42, 42, 42, 184)
local clrRow = Color(43, 43, 43, 175)
local clrRowHover = Color(54, 54, 54, 205)
local clrRowBevel = Color(24, 24, 24, 225)
local clrPanelBase = Color(30, 28, 28, 195)
local clrPanelBorder = Color(72, 72, 72, 140)
local clrInset = Color(20, 20, 20, 235)
local clrInsetBorder = Color(58, 58, 58, 185)
local clrCrimson = Color(155, 0, 0, 255)
local clrCrimsonBright = Color(185, 28, 28, 235)
local clrCrimsonBorder = Color(165, 25, 25, 195)
local clrSubText = Color(175, 175, 175, 255)
local clrDimText = Color(128, 128, 128, 255)
local clrOk = Color(140, 220, 145, 255)
local clrWarn = Color(235, 185, 80, 255)
local clrDanger = Color(220, 72, 72, 255)
local clrSelBg = Color(155, 0, 0, 180)
local clrOverlayDim = Color(0, 0, 0, 85)

local function L(key, fallback)
    if hg.Lang and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end

    return fallback or key
end

local function FormatL(key, fallback, arg1, arg2, arg3)
    local text = L(key, fallback)

    if arg1 ~= nil then
        text = string.Replace(text, "{1}", tostring(arg1))
    end

    if arg2 ~= nil then
        text = string.Replace(text, "{2}", tostring(arg2))
    end

    if arg3 ~= nil then
        text = string.Replace(text, "{3}", tostring(arg3))
    end

    return text
end

local function TruncateTextToWidth(text, font, maxW)
    if not isstring(text) or text == "" then
        return ""
    end

    surface.SetFont(font)
    local tw = surface.GetTextSize(text)
    if maxW <= 8 or tw <= maxW then
        return text
    end

    local ellipsis = "..."
    local ellW = surface.GetTextSize(ellipsis)
    local targetW = maxW - ellW
    if targetW <= 0 then
        return ellipsis
    end

    if utf8 and utf8.len and utf8.sub then
        local total = utf8.len(text) or 0
        local lo, hi, best = 0, total, 0
        while lo <= hi do
            local mid = math.floor((lo + hi) * 0.5)
            local sub = utf8.sub(text, 1, mid)
            local sw = surface.GetTextSize(sub)
            if sw <= targetW then
                best = mid
                lo = mid + 1
            else
                hi = mid - 1
            end
        end
        return utf8.sub(text, 1, best) .. ellipsis
    end

    local len = #text
    while len > 0 and surface.GetTextSize(string.sub(text, 1, len)) > targetW do
        len = len - 1
    end
    return string.sub(text, 1, len) .. ellipsis
end

local function PaintZCityGridBackground(panel, w, h, drawLeftShadow)
    local sw, sh = ScrW(), ScrH()
    local curTime = CurTime()

    surface.SetDrawColor(clrBgBase)
    surface.DrawRect(0, 0, w, h)

    surface.SetDrawColor(clrGridLine)
    local stepX = sw / GRID_Y_BARS
    local stepY = sh / GRID_X_BARS
    local offsetX = (curTime * 30) % stepX
    local offsetY = (curTime * 30) % stepY
    local lineThick = math.max(1, ScreenScale(1))

    for i = 1, GRID_Y_BARS + 1 do
        surface.DrawRect(stepX * i - offsetX, 0, lineThick, h)
    end

    for i = 1, GRID_X_BARS + 1 do
        surface.DrawRect(0, stepY * (i - 1) + offsetY, w, lineThick)
    end

    if drawLeftShadow then
        surface.SetDrawColor(0, 0, 0, 255)
        surface.SetMaterial(matGradL)
        surface.DrawTexturedRect(0, 0, ScreenScale(2), h)
    end
end

local function StyleZScrollBar(scroll)
    if not IsValid(scroll) then
        return
    end

    local sbar = scroll:GetVBar()
    if not IsValid(sbar) then
        return
    end

    sbar:SetWide(4)
    sbar:SetHideButtons(true)

    function sbar:Paint(w, h)
        surface.SetDrawColor(0, 0, 0, 115)
        surface.DrawRect(0, 0, w, h)
    end

    function sbar.btnGrip:Paint(w, h)
        self._gripLerp = LerpFT(0.2, self._gripLerp or 0.55, self:IsHovered() and 1.0 or 0.6)
        local g = self._gripLerp
        surface.SetDrawColor(math.floor(145 * g), 12, 12, 235)
        surface.DrawRect(0, 0, w, h)
    end
end

local function PaintZFlatButton(btn, w, h, label, isActive, accentMode)
    local hovered = btn:IsHovered()
    btn._hoverLerp = LerpFT(0.22, btn._hoverLerp or 0, (hovered or isActive) and 1 or 0)
    local t = btn._hoverLerp

    surface.SetDrawColor(clrRow)
    surface.DrawRect(0, 0, w, h)

    if t > 0.01 then
        local washAlpha = isActive and math.floor(145 * t) or math.floor((accentMode and 125 or 95) * t)
        surface.SetDrawColor(155, 0, 0, washAlpha)
        surface.SetMaterial(matGradL)
        surface.DrawTexturedRect(0, 0, w, h)
    end

    local bevelH = 2
    surface.SetDrawColor(isActive and clrCrimsonBright or clrRowBevel)
    surface.DrawRect(0, h - bevelH, w, bevelH)

    if isActive or hovered then
        surface.SetDrawColor(isActive and clrCrimsonBorder or Color(145, 30, 30, 145))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    else
        surface.SetDrawColor(clrInsetBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    draw.SimpleText(label, "ZCity_setiings_fine", w * 0.5, (h - bevelH) * 0.5, (isActive or hovered) and color_white or clrSubText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function PaintZTextEntry(entry, w, h, placeholderText, isMultiline)
    local focused = entry:HasFocus()

    surface.SetDrawColor(24, 24, 24, 245)
    surface.DrawRect(0, 0, w, h)

    surface.SetDrawColor(focused and clrCrimsonBorder or Color(68, 68, 68, 230))
    surface.DrawOutlinedRect(0, 0, w, h, 1)

    if focused then
        surface.SetDrawColor(clrCrimsonBright)
        surface.DrawRect(0, h - 2, w, 2)
    end

    entry:DrawTextEntryText(color_white, clrSelBg, color_white)

    if entry:GetText() == "" and not focused and isstring(placeholderText) and placeholderText ~= "" then
        if isMultiline then
            draw.SimpleText(placeholderText, "ZCity_Tiny", 8, 8, clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(placeholderText, "ZCity_setiings_fine", 8, h * 0.5, clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

local BINDABLE_MOUSE_BUTTONS = {
    [MOUSE_MIDDLE or 109] = true,
    [MOUSE_4 or 110] = true,
    [MOUSE_5 or 111] = true
}

function hg.DrawKeybindsMenu(parentPanel, isStandalone)
    if not IsValid(parentPanel) then
        return
    end

    local statusMsg = ""
    local statusColor = clrOk
    local statusUntil = 0
    local capturingActionId = nil
    local capturingPendingMod = 0
    local captureOverlay = nil
    local showImportDrawer = false
    local deleteConfirmId = nil
    local deleteConfirmUntil = 0

    local function SetStatus(msg, col)
        statusMsg = msg or ""
        statusColor = col or clrOk
        statusUntil = RealTime() + 4.5
    end

    parentPanel:SetAlpha(0)
    parentPanel.Paint = function(self, w, h)
        PaintZCityGridBackground(self, w, h, not isStandalone)

        if isStandalone then
            surface.SetDrawColor(155, 0, 0, 220)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
        end
    end

    if not isStandalone and hg.DrawBlur then
        hg.DrawBlur(parentPanel, 5)
    end

    parentPanel:AlphaTo(255, 0.15, 0)

    local container = vgui.Create("DPanel", parentPanel)
    container:Dock(FILL)
    container:DockMargin(ScreenScale(8), ScreenScaleH(8), ScreenScale(8), ScreenScaleH(8))
    container.Paint = function() end

    -- Top header strip
    local header = vgui.Create("DPanel", container)
    header:Dock(TOP)
    header:SetTall(ScreenScaleH(38))
    header:DockMargin(0, 0, isStandalone and ScreenScale(20) or 0, ScreenScaleH(6))
    header.Paint = function(self, w, h)
        surface.SetDrawColor(clrHeader)
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(155, 0, 0, 95)
        surface.SetMaterial(matGradL)
        surface.DrawTexturedRect(0, 0, w * 0.55, h)

        surface.SetDrawColor(clrCrimsonBright)
        surface.DrawRect(0, 0, 3, h)
        surface.DrawRect(0, h - 2, w, 2)

        draw.SimpleText(L("keybinds.title", "Keybind Presets"), "ZCity_setiings_category", 18, h * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(L("keybinds.subtitle", "Customize bindings without overwriting Garry's Mod config.cfg"), "ZCity_Tiny", 18, h * 0.74, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if statusMsg ~= "" and RealTime() < statusUntil then
            local alpha = math.Clamp((statusUntil - RealTime()) * 255, 0, 255)
            local drawCol = Color(statusColor.r, statusColor.g, statusColor.b, alpha)
            draw.SimpleText(statusMsg, "ZCity_Tiny", w - 18, h * 0.5, drawCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local body = vgui.Create("DPanel", container)
    body:Dock(FILL)
    body.Paint = function() end

    -- Left column: Preset Manager
    local leftCol = vgui.Create("DPanel", body)
    leftCol:Dock(LEFT)
    local leftWidth = math.Clamp(math.floor(parentPanel:GetWide() * 0.28), ScreenScale(126), ScreenScale(176))
    leftCol:SetWide(leftWidth)
    leftCol:DockMargin(0, 0, 10, 0)
    leftCol.Paint = function(self, w, h)
        surface.SetDrawColor(clrPanelBase)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrPanelBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    -- Right column: Categorized Keybind Rows
    local rightCol = vgui.Create("DPanel", body)
    rightCol:Dock(FILL)
    rightCol.Paint = function(self, w, h)
        surface.SetDrawColor(clrPanelBase)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrPanelBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local captureBanner = vgui.Create("DPanel", rightCol)
    captureBanner:Dock(TOP)
    captureBanner:SetTall(0)
    captureBanner:DockMargin(8, 8, 8, 0)
    captureBanner.Paint = function(self, w, h)
        if h <= 2 then
            return
        end

        local pulse = 0.65 + math.sin(SysTime() * 8) * 0.35
        surface.SetDrawColor(95, 0, 0, 210)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(185, 28, 28, math.floor(200 * pulse))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        surface.DrawRect(0, h - 2, w, 2)

        local act = capturingActionId and K.ActionById[capturingActionId] or nil
        local actTitle = act and L(act.TitleKey, act.Id) or ""
        local bannerText
        if capturingPendingMod > 0 then
            local modLabel = K.GetButtonDisplayName(capturingPendingMod)
            bannerText = FormatL("keybinds.capture.combo_wait", "Binding [{1}] — Hold [{2}] + press target key (release to bind [{2}] alone) | ESC Cancel", actTitle, modLabel)
        else
            bannerText = FormatL("keybinds.capture.banner", "Binding [{1}] — Press key or modifier+key combo | ESC Cancel | Backspace / RMB Clear", actTitle)
        end
        draw.SimpleText(bannerText, "ZCity_setiings_fine", w * 0.5, (h - 2) * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local leftHeader = vgui.Create("DPanel", leftCol)
    leftHeader:Dock(TOP)
    leftHeader:SetTall(ScreenScaleH(23))
    leftHeader:DockMargin(8, 8, 8, 6)
    leftHeader.Paint = function(self, w, h)
        surface.SetDrawColor(clrCatBg)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrCatBevel)
        surface.DrawRect(0, h - 3, w, 3)
        draw.SimpleText(L("keybinds.presets_header", "Presets"), "ZCity_setiings_fine", 12, (h - 3) * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local toolRow1 = vgui.Create("DPanel", leftCol)
    toolRow1:Dock(TOP)
    toolRow1:SetTall(ScreenScaleH(20))
    toolRow1:DockMargin(8, 0, 8, 6)
    toolRow1.Paint = function() end

    local toolRow2 = vgui.Create("DPanel", leftCol)
    toolRow2:Dock(TOP)
    toolRow2:SetTall(ScreenScaleH(20))
    toolRow2:DockMargin(8, 0, 8, 8)
    toolRow2.Paint = function() end

    local presetFooter = vgui.Create("DPanel", leftCol)
    presetFooter:Dock(BOTTOM)
    presetFooter:SetTall(112)
    presetFooter:DockMargin(8, 6, 8, 8)
    presetFooter.Paint = function(self, w, h)
        surface.SetDrawColor(clrRow)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrRowBevel)
        surface.DrawRect(0, h - 3, w, 3)
        surface.SetDrawColor(clrInsetBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local importDrawer = vgui.Create("DPanel", leftCol)
    importDrawer:Dock(BOTTOM)
    importDrawer:SetTall(0)
    importDrawer:DockMargin(8, 0, 8, 6)
    importDrawer.Paint = function(self, w, h)
        if h <= 2 then
            return
        end

        surface.SetDrawColor(26, 26, 26, 240)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrCrimsonBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local presetScroll = vgui.Create("DScrollPanel", leftCol)
    presetScroll:Dock(FILL)
    presetScroll:DockMargin(8, 0, 4, 0)
    StyleZScrollBar(presetScroll)

    local searchQuery = ""
    local searchBar = vgui.Create("DPanel", rightCol)
    searchBar:Dock(TOP)
    searchBar:SetTall(ScreenScaleH(22))
    searchBar:DockMargin(8, 8, 8, 2)
    searchBar.Paint = function() end

    local searchEntry = vgui.Create("DTextEntry", searchBar)
    searchEntry:Dock(FILL)
    searchEntry:SetFont("ZCity_setiings_fine")
    searchEntry:SetTextColor(color_white)
    searchEntry:SetCursorColor(color_white)
    searchEntry:SetHighlightColor(clrSelBg)
    searchEntry:SetDrawBackground(false)
    searchEntry:SetUpdateOnType(true)
    searchEntry.Paint = function(self, w, h)
        PaintZTextEntry(self, w, h, L("keybinds.search_placeholder", "Search actions or keys..."), false)
    end
    searchEntry.OnValueChange = function(self, val)
        searchQuery = string.lower(string.Trim(val or ""))
        if RebuildRight then
            RebuildRight()
        end
    end

    local bindsScroll = vgui.Create("DScrollPanel", rightCol)
    bindsScroll:Dock(FILL)
    bindsScroll:DockMargin(8, 4, 4, 8)
    StyleZScrollBar(bindsScroll)

    local RebuildLeft
    local RebuildRight
    local StopCapture

    local function ApplyBindResult(actionId, keyCode, modCode)
        local mCode = modCode or 0
        local ok, forkedNew, replacedActionId = K.SetActionKey(actionId, keyCode, mCode)
        if not ok then
            surface.PlaySound("shitty/tap_release.wav")
            return
        end

        local act = K.ActionById[actionId]
        local actTitle = act and L(act.TitleKey, act.Id) or actionId

        if keyCode == 0 then
            surface.PlaySound("shitty/tap_release.wav")
            if forkedNew then
                SetStatus(FormatL("keybinds.status.forked_cleared", "Created custom preset and cleared {1}.", actTitle), clrWarn)
            else
                SetStatus(FormatL("keybinds.status.cleared", "Cleared binding for {1}.", actTitle), clrSubText)
            end
        else
            surface.PlaySound("shitty/tap_depress.wav")
            local keyLabel = K.GetBindSpecDisplayName(mCode, keyCode)

            if replacedActionId then
                local oldAct = K.ActionById[replacedActionId]
                local oldTitle = oldAct and L(oldAct.TitleKey, replacedActionId) or replacedActionId
                if forkedNew then
                    SetStatus(FormatL("keybinds.status.forked_replaced", "Created custom preset. {1} -> {2} (unbound {3})", actTitle, keyLabel, oldTitle), clrWarn)
                else
                    SetStatus(FormatL("keybinds.status.replaced", "{1} -> {2} (unbound {3})", actTitle, keyLabel, oldTitle), clrWarn)
                end
            elseif forkedNew then
                SetStatus(FormatL("keybinds.status.forked_bound", "Created custom preset. {1} -> {2}", actTitle, keyLabel), clrWarn)
            else
                SetStatus(FormatL("keybinds.status.bound", "Bound {1} -> {2}", actTitle, keyLabel), clrOk)
            end
        end

        RebuildLeft()
        RebuildRight()
    end

    StopCapture = function()
        capturingActionId = nil
        capturingPendingMod = 0
        K.IsCapturingKey = false

        if IsValid(captureBanner) then
            captureBanner:SetTall(0)
            captureBanner:GetParent():InvalidateLayout(true)
        end

        if IsValid(captureOverlay) then
            local ov = captureOverlay
            captureOverlay = nil
            ov:Remove()
        end
    end

    local function StartCapture(actionId)
        StopCapture()

        capturingActionId = actionId
        capturingPendingMod = 0
        K.IsCapturingKey = true

        if IsValid(captureBanner) then
            captureBanner:SetTall(ScreenScaleH(21))
            captureBanner:GetParent():InvalidateLayout(true)
        end

        local ov = vgui.Create("DPanel", parentPanel)
        ov:SetSize(parentPanel:GetWide(), parentPanel:GetTall())
        ov:SetPos(0, 0)
        ov:SetZPos(200)
        ov:SetKeyboardInputEnabled(true)
        ov:SetMouseInputEnabled(true)
        ov:RequestFocus()
        captureOverlay = ov

        ov.Paint = function(self, w, h)
            surface.SetDrawColor(clrOverlayDim)
            surface.DrawRect(0, 0, w, h)
        end

        ov.PerformLayout = function(self)
            if IsValid(parentPanel) then
                self:SetSize(parentPanel:GetWide(), parentPanel:GetTall())
            end
        end

        ov.Think = function(self)
            if not IsValid(parentPanel) then
                StopCapture()
                return
            end

            self:SetSize(parentPanel:GetWide(), parentPanel:GetTall())

            if not self:HasFocus() then
                self:RequestFocus()
            end

            if capturingPendingMod > 0 and not input.IsButtonDown(capturingPendingMod) then
                local targetId = capturingActionId
                local mod = capturingPendingMod
                StopCapture()
                if targetId then
                    ApplyBindResult(targetId, mod, 0)
                end
            end
        end

        ov.OnKeyCodePressed = function(self, code)
            local targetId = capturingActionId
            if not targetId then
                StopCapture()
                return true
            end

            if code == KEY_ESCAPE then
                surface.PlaySound("shitty/tap_release.wav")
                SetStatus(L("keybinds.status.capture_cancelled", "Key capture cancelled."), clrSubText)
                StopCapture()
                return true
            end

            if code == KEY_BACKSPACE then
                StopCapture()
                ApplyBindResult(targetId, 0, 0)
                return true
            end

            if K.IsModifierButton(code) then
                if capturingPendingMod ~= code then
                    capturingPendingMod = code
                    surface.PlaySound("shitty/tap-resonant.wav")
                end
                return true
            end

            if K.IsValidButtonCode(code) then
                local mod = capturingPendingMod
                StopCapture()
                ApplyBindResult(targetId, code, mod)
                return true
            end

            return true
        end

        ov.OnMousePressed = function(self, mcode)
            local targetId = capturingActionId
            if not targetId then
                StopCapture()
                return true
            end

            if mcode == MOUSE_LEFT then
                surface.PlaySound("shitty/tap_release.wav")
                SetStatus(L("keybinds.status.capture_cancelled", "Key capture cancelled."), clrSubText)
                StopCapture()
                return true
            end

            if mcode == MOUSE_RIGHT then
                StopCapture()
                ApplyBindResult(targetId, 0, 0)
                return true
            end

            if BINDABLE_MOUSE_BUTTONS[mcode] and K.IsValidButtonCode(mcode) then
                local mod = capturingPendingMod
                StopCapture()
                ApplyBindResult(targetId, mcode, mod)
                return true
            end

            return true
        end

        ov.OnRemove = function()
            if captureOverlay == ov then
                captureOverlay = nil
                capturingActionId = nil
                capturingPendingMod = 0
                K.IsCapturingKey = false

                if IsValid(captureBanner) then
                    captureBanner:SetTall(0)
                    captureBanner:GetParent():InvalidateLayout(true)
                end
            end
        end

        surface.PlaySound("shitty/tap-resonant.wav")
    end

    parentPanel.OnRemove = function()
        StopCapture()
    end

    -- Toolbar buttons
    local newBtn = vgui.Create("DButton", toolRow1)
    newBtn:Dock(LEFT)
    newBtn:SetWide(math.floor((leftWidth - 20) * 0.52))
    newBtn:DockMargin(0, 0, 4, 0)
    newBtn:SetText("")
    newBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("keybinds.btn.new_clone", "+ Clone Current"), false, true)
    end
    newBtn.DoClick = function()
        StopCapture()
        local _, created = K.CreateCustomPreset(K.GetActivePresetId())
        surface.PlaySound("shitty/tap_depress.wav")
        SetStatus(FormatL("keybinds.status.created", "Created preset: {1}", created and created.Name or ""), clrOk)
        RebuildLeft()
        RebuildRight()
    end

    local importBtn = vgui.Create("DButton", toolRow1)
    importBtn:Dock(FILL)
    importBtn:SetText("")
    importBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("keybinds.btn.import", "Import JSON"), showImportDrawer, false)
    end
    importBtn.DoClick = function()
        StopCapture()
        showImportDrawer = not showImportDrawer
        importDrawer:SetTall(showImportDrawer and ScreenScaleH(76) or 0)
        surface.PlaySound("shitty/tap-resonant.wav")
        leftCol:InvalidateLayout(true)
    end

    toolRow1.PerformLayout = function(self, w, h)
        if w <= 0 or not IsValid(newBtn) then
            return
        end

        newBtn:SetWide(math.floor((w - 4) * 0.52))
    end

    local exportBtn = vgui.Create("DButton", toolRow2)
    exportBtn:Dock(FILL)
    exportBtn:SetText("")
    exportBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("keybinds.btn.export", "Export Active Preset JSON"), false, false)
    end
    exportBtn.DoClick = function()
        local json = K.ExportPresetJSON(K.GetActivePresetId())
        SetClipboardText(json)
        surface.PlaySound("shitty/tap_depress.wav")
        SetStatus(L("keybinds.status.exported", "Preset JSON copied to clipboard!"), clrOk)
    end

    -- Import drawer controls
    local importEntry = vgui.Create("DTextEntry", importDrawer)
    importEntry:Dock(FILL)
    importEntry:DockMargin(6, 6, 6, 4)
    importEntry:SetMultiline(true)
    importEntry:SetFont("ZCity_Tiny")
    importEntry:SetTextColor(color_white)
    importEntry:SetCursorColor(color_white)
    importEntry:SetHighlightColor(clrSelBg)
    importEntry:SetDrawBackground(false)
    importEntry.Paint = function(self, w, h)
        PaintZTextEntry(self, w, h, L("keybinds.import_placeholder", "Paste exported preset JSON here..."), true)
    end

    local importBtns = vgui.Create("DPanel", importDrawer)
    importBtns:Dock(BOTTOM)
    importBtns:SetTall(ScreenScaleH(19))
    importBtns:DockMargin(6, 0, 6, 6)
    importBtns.Paint = function() end

    local importCancel = vgui.Create("DButton", importBtns)
    importCancel:Dock(RIGHT)
    importCancel:SetWide(ScreenScale(44))
    importCancel:DockMargin(4, 0, 0, 0)
    importCancel:SetText("")
    importCancel.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("keybinds.btn.cancel", "Cancel"), false, false)
    end
    importCancel.DoClick = function()
        showImportDrawer = false
        importDrawer:SetTall(0)
        importEntry:SetText("")
        surface.PlaySound("shitty/tap_release.wav")
        leftCol:InvalidateLayout(true)
    end

    local importConfirm = vgui.Create("DButton", importBtns)
    importConfirm:Dock(FILL)
    importConfirm:SetText("")
    importConfirm.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("keybinds.btn.confirm_import", "Import Preset"), true, true)
    end
    importConfirm.DoClick = function()
        local ok, res = K.ImportPresetJSON(importEntry:GetValue())
        if ok then
            showImportDrawer = false
            importDrawer:SetTall(0)
            importEntry:SetText("")
            surface.PlaySound("shitty/tap_depress.wav")
            SetStatus(L("keybinds.status.imported", "Preset imported and activated!"), clrOk)
            leftCol:InvalidateLayout(true)
            RebuildLeft()
            RebuildRight()
        else
            surface.PlaySound("shitty/tap_release.wav")
            SetStatus(L(res, "Invalid preset JSON."), clrDanger)
        end
    end

    RebuildLeft = function()
        if not IsValid(presetScroll) or not IsValid(presetFooter) then
            return
        end

        presetScroll:Clear()
        presetFooter:Clear()

        local activeId = K.GetActivePresetId()
        local presets = K.GetPresetList()

        for _, preset in ipairs(presets) do
            local isActive = preset.Id == activeId
            local card = vgui.Create("DButton", presetScroll)
            card:Dock(TOP)
            card:SetTall(ScreenScaleH(30))
            card:DockMargin(0, 0, 6, 6)
            card:SetText("")

            local tagText = L("keybinds.tag.custom", "CUSTOM")
            local tagCol = clrSubText
            if preset.Id == "zcity_default" then
                tagText = L("keybinds.tag.native", "NATIVE")
                tagCol = clrOk
            elseif preset.Id == "1nazuma" then
                tagText = L("keybinds.tag.recommended", "RECOMMENDED")
                tagCol = clrWarn
            elseif preset.Id == "eft" then
                tagText = L("keybinds.tag.eft", "EFT")
                tagCol = Color(205, 175, 95)
            end

            card.Paint = function(self, w, h)
                local hovered = self:IsHovered()
                self._hoverLerp = LerpFT(0.22, self._hoverLerp or 0, (hovered or isActive) and 1 or 0)
                local t = self._hoverLerp

                surface.SetDrawColor(hovered and clrRowHover or clrRow)
                surface.DrawRect(0, 0, w, h)

                if t > 0.01 then
                    surface.SetDrawColor(155, 0, 0, isActive and math.floor(135 * t) or math.floor(70 * t))
                    surface.SetMaterial(matGradL)
                    surface.DrawTexturedRect(0, 0, w, h)
                end

                surface.SetDrawColor(isActive and clrCrimsonBright or clrRowBevel)
                surface.DrawRect(0, h - 3, w, 3)

                if isActive then
                    surface.SetDrawColor(clrCrimsonBright)
                    surface.DrawRect(0, 0, 3, h)
                end

                local displayName = K.GetPresetDisplayName(preset)
                draw.SimpleText(displayName, "ZCity_setiings_fine", 14, (h - 3) * 0.36, isActive and color_white or clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(tagText, "ZCity_Tiny", 14, (h - 3) * 0.72, tagCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            card.DoClick = function()
                StopCapture()
                deleteConfirmId = nil
                K.SelectPreset(preset.Id)
                surface.PlaySound("UI/buttonclick.wav")
                RebuildLeft()
                RebuildRight()
            end
        end

        local activePreset = K.GetActivePreset()
        if not activePreset then
            return
        end

        if activePreset.IsBuiltin then
            presetFooter:SetTall(ScreenScaleH(68))
            local descLbl = vgui.Create("DLabel", presetFooter)
            descLbl:Dock(TOP)
            descLbl:DockMargin(10, 8, 10, 4)
            descLbl:SetWrap(true)
            descLbl:SetAutoStretchVertical(true)
            descLbl:SetFont("ZCity_setiings_tiny")
            descLbl:SetTextColor(clrSubText)
            descLbl:SetText(L(activePreset.DescKey or "", ""))

            local hintLbl = vgui.Create("DLabel", presetFooter)
            hintLbl:Dock(BOTTOM)
            hintLbl:DockMargin(10, 0, 10, 8)
            hintLbl:SetWrap(true)
            hintLbl:SetAutoStretchVertical(true)
            hintLbl:SetFont("ZCity_setiings_tiny")
            hintLbl:SetTextColor(clrWarn)
            hintLbl:SetText(L("keybinds.readonly_hint", "Built-in presets are read-only. Editing any key auto-creates a custom preset."))
        else
            local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20
            local nameTitleH = math.max(ScreenScaleH(14), tinyH + 4)
            presetFooter:SetTall(ScreenScaleH(68))
            local nameTitle = vgui.Create("DLabel", presetFooter)
            nameTitle:Dock(TOP)
            nameTitle:SetTall(nameTitleH)
            nameTitle:DockMargin(8, 6, 8, 2)
            nameTitle:SetFont("ZCity_Tiny")
            nameTitle:SetTextColor(clrSubText)
            nameTitle:SetText(L("keybinds.rename_label", "Preset Name"))

            local renameRow = vgui.Create("DPanel", presetFooter)
            renameRow:Dock(TOP)
            renameRow:SetTall(ScreenScaleH(20))
            renameRow:DockMargin(8, 0, 8, 6)
            renameRow.Paint = function() end

            local renameEntry = vgui.Create("DTextEntry", renameRow)
            renameEntry:Dock(FILL)
            renameEntry:DockMargin(0, 0, 4, 0)
            renameEntry:SetFont("ZCity_setiings_fine")
            renameEntry:SetTextColor(color_white)
            renameEntry:SetCursorColor(color_white)
            renameEntry:SetHighlightColor(clrSelBg)
            renameEntry:SetDrawBackground(false)
            renameEntry:SetText(activePreset.Name or "")
            renameEntry.Paint = function(self, w, h)
                PaintZTextEntry(self, w, h, L("keybinds.rename_label", "Preset Name"), false)
            end

            local function DoRename()
                local ok, errKey = K.RenameCustomPreset(activePreset.Id, renameEntry:GetValue())
                if ok then
                    surface.PlaySound("shitty/tap_depress.wav")
                    SetStatus(L("keybinds.status.renamed", "Preset renamed."), clrOk)
                    RebuildLeft()
                else
                    surface.PlaySound("shitty/tap_release.wav")
                    SetStatus(L(errKey, "Cannot rename preset."), clrDanger)
                end
            end

            renameEntry.OnEnter = DoRename

            local renameBtn = vgui.Create("DButton", renameRow)
            renameBtn:Dock(RIGHT)
            renameBtn:SetWide(ScreenScale(44))
            renameBtn:SetText("")
            renameBtn.Paint = function(self, w, h)
                PaintZFlatButton(self, w, h, L("keybinds.btn.rename", "Save"), false, false)
            end
            renameBtn.DoClick = DoRename

            local delBtn = vgui.Create("DButton", presetFooter)
            delBtn:Dock(BOTTOM)
            delBtn:SetTall(ScreenScaleH(19))
            delBtn:DockMargin(8, 0, 8, 8)
            delBtn:SetText("")
            delBtn.Paint = function(self, w, h)
                local confirming = deleteConfirmId == activePreset.Id and RealTime() < deleteConfirmUntil
                local label = confirming and L("keybinds.btn.confirm_delete", "Click again to confirm") or L("keybinds.btn.delete", "Delete Preset")
                PaintZFlatButton(self, w, h, label, confirming, true)
            end
            delBtn.DoClick = function()
                if deleteConfirmId == activePreset.Id and RealTime() < deleteConfirmUntil then
                    deleteConfirmId = nil
                    K.DeleteCustomPreset(activePreset.Id)
                    surface.PlaySound("shitty/tap_release.wav")
                    SetStatus(L("keybinds.status.deleted", "Custom preset deleted."), clrSubText)
                    RebuildLeft()
                    RebuildRight()
                else
                    deleteConfirmId = activePreset.Id
                    deleteConfirmUntil = RealTime() + 4
                    surface.PlaySound("shitty/tap-resonant.wav")
                end
            end
        end

        leftCol:InvalidateLayout(true)
    end

    RebuildRight = function()
        if not IsValid(bindsScroll) then
            return
        end

        bindsScroll:Clear()

        local activeId = K.GetActivePresetId()
        local activePreset = K.GetActivePreset()
        local isNativeView = activePreset and activePreset.IsPassive == true
        local q = searchQuery or ""

        for _, cat in ipairs(K.Categories) do
            local catActions = {}
            for _, act in ipairs(K.Actions) do
                if act.Category ~= cat.Id then continue end

                if q ~= "" then
                    local hay = string.lower(
                        L(act.TitleKey, act.Id) .. " " ..
                        L(act.DescKey, "") .. " " ..
                        (act.EngineBind or "") .. " " ..
                        (K.GetActionDisplayText(act.Id, activeId) or "")
                    )
                    if not string.find(hay, q, 1, true) then
                        continue
                    end
                end

                catActions[#catActions + 1] = act
            end

            if #catActions == 0 then continue end

            local catBanner = vgui.Create("DPanel", bindsScroll)
            catBanner:Dock(TOP)
            catBanner:SetTall(ScreenScaleH(30))
            catBanner:DockMargin(0, 8, 8, 8)
            catBanner.Paint = function(self, w, h)
                surface.SetDrawColor(clrCatBg)
                surface.DrawRect(0, 0, w, h)
                surface.SetDrawColor(clrCatBevel)
                surface.DrawRect(0, h - 5, w, 5)
                draw.SimpleText(L(cat.TitleKey, cat.Id), "ZCity_setiings_category", w * 0.5, (h - 5) * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            for _, act in ipairs(catActions) do
                local row = vgui.Create("DButton", bindsScroll)
                row:Dock(TOP)
                row:SetTall(ScreenScaleH(31))
                row:DockMargin(0, 0, 8, 8)
                row:SetText("")

                local badgeW = ScreenScale(86)
                local modeBtnW = act.SupportsMode and ScreenScale(36) or 0
                local resetBtnW = ScreenScale(18)

                row.Paint = function(self, w, h)
                    local isCapturing = capturingActionId == act.Id
                    local hovered = self:IsHovered()
                    self._hoverLerp = LerpFT(0.22, self._hoverLerp or 0, (hovered or isCapturing) and 1 or 0)
                    local t = self._hoverLerp

                    surface.SetDrawColor(hovered and clrRowHover or clrRow)
                    surface.DrawRect(0, 0, w, h)

                    if t > 0.01 then
                        surface.SetDrawColor(155, 0, 0, isCapturing and math.floor(125 * t) or math.floor(65 * t))
                        surface.SetMaterial(matGradL)
                        surface.DrawTexturedRect(0, 0, w, h)
                    end

                    surface.SetDrawColor(isCapturing and clrCrimsonBright or clrRowBevel)
                    surface.DrawRect(0, h - 3, w, 3)

                    local bx = w - badgeW - resetBtnW - 22
                    local rightEdge = act.SupportsMode and (bx - modeBtnW - 14) or (bx - 12)
                    local maxTextW = math.max(40, rightEdge - 22)

                    local title = TruncateTextToWidth(L(act.TitleKey, act.Id), "ZCity_setiings_fine", maxTextW)
                    local desc = L(act.DescKey, "")
                    local metaLine = TruncateTextToWidth(act.EngineBind and (desc .. "  •  " .. act.EngineBind) or desc, "ZCity_setiings_tiny", maxTextW)

                    draw.SimpleText(title, "ZCity_setiings_fine", 22, (h - 3) * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText(metaLine, "ZCity_setiings_tiny", 22, (h - 3) * 0.72, clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                    local by = 8
                    local bh = h - 19
                    local keyLabel, isNativeTag = K.GetActionDisplayText(act.Id, activeId)
                    local rawCode = K.GetActionKeyCode(act.Id, activeId)
                    local isUnbound = (not isNativeView and rawCode <= 0) or (isNativeView and not isNativeTag)

                    surface.SetDrawColor(clrInset)
                    surface.DrawRect(bx, by, badgeW, bh)

                    if isCapturing then
                        local pulse = 0.55 + math.sin(SysTime() * 8) * 0.45
                        surface.SetDrawColor(185, 28, 28, math.floor(220 * pulse))
                        surface.DrawOutlinedRect(bx, by, badgeW, bh, 1)
                        surface.DrawRect(bx, by + bh - 2, badgeW, 2)
                        local capText = capturingPendingMod > 0 and (K.GetButtonDisplayName(capturingPendingMod) .. " + ...") or L("keybinds.press_key", "Press Key...")
                        surface.SetFont("ZCity_setiings_fine")
                        local capFont = surface.GetTextSize(capText) > (badgeW - 10) and "ZCity_Tiny" or "ZCity_setiings_fine"
                        draw.SimpleText(capText, capFont, bx + badgeW * 0.5, by + (bh - 2) * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    else
                        surface.SetDrawColor(hovered and clrCrimsonBorder or clrInsetBorder)
                        surface.DrawOutlinedRect(bx, by, badgeW, bh, 1)
                        surface.SetDrawColor(clrRowBevel)
                        surface.DrawRect(bx, by + bh - 2, badgeW, 2)

                        local display = keyLabel
                        local textCol = isUnbound and clrDimText or color_white
                        if isNativeTag then
                            display = "[" .. L("keybinds.tag.native", "NATIVE") .. "] " .. keyLabel
                            textCol = clrOk
                        end

                        surface.SetFont("ZCity_setiings_fine")
                        local badgeFont = surface.GetTextSize(display) > (badgeW - 10) and "ZCity_Tiny" or "ZCity_setiings_fine"
                        draw.SimpleText(TruncateTextToWidth(display, badgeFont, badgeW - 8), badgeFont, bx + badgeW * 0.5, by + (bh - 2) * 0.5, textCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                end

                local resetBtn = vgui.Create("DButton", row)
                resetBtn:Dock(RIGHT)
                resetBtn:SetWide(resetBtnW)
                resetBtn:DockMargin(2, 8, 12, 11)
                resetBtn:SetText("")
                resetBtn:SetTooltip(L("keybinds.reset_key", "Reset to recommended default"))
                resetBtn.Paint = function(self, w, h)
                    surface.SetDrawColor(self:IsHovered() and Color(115, 30, 30, 220) or Color(45, 45, 48, 200))
                    surface.DrawRect(0, 0, w, h)
                    draw.SimpleText("↺", "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                resetBtn.DoClick = function()
                    if capturingActionId then return end
                    if K.ResetActionToDefault then
                        K.ResetActionToDefault(act.Id)
                        surface.PlaySound("shitty/tap-resonant.wav")
                        RebuildLeft()
                        RebuildRight()
                    end
                end

                if act.SupportsMode then
                    local modeBtn = vgui.Create("DButton", row)
                    modeBtn:Dock(RIGHT)
                    modeBtn:SetWide(modeBtnW)
                    modeBtn:DockMargin(0, 8, badgeW + 14, 11)
                    modeBtn:SetText("")
                    modeBtn.Paint = function(self, w, h)
                        local curMode = K.GetActionMode(act.Id, activeId)
                        local isToggle = curMode == "toggle"
                        surface.SetDrawColor(self:IsHovered() and Color(135, 32, 32, 235) or (isToggle and Color(70, 35, 35, 220) or Color(38, 42, 46, 220)))
                        surface.DrawRect(0, 0, w, h)
                        surface.SetDrawColor(isToggle and clrCrimsonBorder or clrInsetBorder)
                        surface.DrawOutlinedRect(0, 0, w, h, 1)
                        local mLabel = isToggle and L("keybinds.mode.toggle", "Toggle") or L("keybinds.mode.hold", "Hold")
                        draw.SimpleText(mLabel, "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                    modeBtn.DoClick = function()
                        if capturingActionId then return end
                        local curMode = K.GetActionMode(act.Id, activeId)
                        local nextMode = curMode == "toggle" and "hold" or "toggle"
                        K.SetActionMode(act.Id, nextMode)
                        surface.PlaySound("UI/buttonclick.wav")
                        RebuildLeft()
                        RebuildRight()
                    end
                end

                row.DoClick = function()
                    StartCapture(act.Id)
                end

                row.DoRightClick = function()
                    if capturingActionId then
                        return
                    end

                    ApplyBindResult(act.Id, 0, 0)
                end
            end
        end

        local bottomSpacer = vgui.Create("DPanel", bindsScroll)
        bottomSpacer:Dock(TOP)
        bottomSpacer:SetTall(10)
        bottomSpacer.Paint = function() end
    end

    hook.Add("HG_LanguageChanged", parentPanel, function(pnl)
        if not IsValid(pnl) then
            return
        end

        RebuildLeft()
        RebuildRight()
    end)

    RebuildLeft()
    RebuildRight()
end

concommand.Add("hg_keybinds_menu", function()
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.88, ScreenScale(520)), math.min(ScrH() * 0.88, ScreenScaleH(420)))
    frame:Center()
    frame:SetTitle("")
    frame:SetColorBG(clrBgBase)
    frame:SetColorBR(Color(155, 0, 0, 220))
    frame:MakePopup()

    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetSize(ScreenScale(16), ScreenScaleH(14))
    closeBtn:SetPos(frame:GetWide() - ScreenScale(20), ScreenScaleH(6))
    closeBtn:SetZPos(150)
    closeBtn:SetText("")
    closeBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, "×", false, true)
    end
    closeBtn.DoClick = function()
        surface.PlaySound("shitty/tap_release.wav")
        frame:Close()
    end

    hg.DrawKeybindsMenu(frame, true)
end)
