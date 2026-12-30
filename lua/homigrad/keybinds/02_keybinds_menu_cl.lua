if not CLIENT then
    return
end

hg = hg or {}
hg.Keybinds = hg.Keybinds or {}

local KB = hg.Keybinds

local clrPanel = Color(24, 24, 30, 210)
local clrRow = Color(38, 38, 46, 195)
local clrRowHover = Color(48, 48, 58, 220)
local clrAccent = Color(165, 80, 32, 255)
local clrAccentSoft = Color(139, 69, 19, 110)
local clrBorder = Color(90, 90, 105, 110)
local clrSubText = Color(180, 180, 190, 255)
local clrWarn = Color(235, 180, 75, 255)

local function L(key, fallback)
    if hg.Lang and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end

    return fallback or key
end

local function IsBindableButton(code)
    if code == MOUSE_MIDDLE or code == MOUSE_4 or code == MOUSE_5 then
        return true
    end

    if code >= KEY_FIRST and code <= KEY_LAST then
        if code == KEY_ESCAPE or code == KEY_BACKSPACE or code == KEY_DELETE then
            return false
        end

        if code == KEY_LWIN or code == KEY_RWIN or code == KEY_APPS then
            return false
        end

        return true
    end

    return false
end

local function FindDuplicateActions(targetActionId, keyCode)
    if keyCode <= KEY_NONE or not KB.Config or not KB.Config.binds then
        return nil
    end

    local targetAct = KB.ActionById[targetActionId]

    if not targetAct then
        return nil
    end

    for actionId, code in pairs(KB.Config.binds) do
        if actionId ~= targetActionId and code == keyCode then
            local other = KB.ActionById[actionId]

            if other then
                -- Allow sprint hold_breath to overlap safely only on different non-conflicting types; flag all duplicates cleanly.
                return other
            end
        end
    end

    return nil
end

function hg.DrawKeybindsMenu(parentPanel)
    if not IsValid(parentPanel) then
        return
    end

    local root = vgui.Create("DPanel", parentPanel)
    root:Dock(FILL)
    root:DockMargin(ScreenScale(12), ScreenScaleH(18), ScreenScale(18), ScreenScaleH(24))
    root.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, clrPanel)
        surface.SetDrawColor(clrBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local capturingActionId = nil
    local captureReadyTime = 0
    local captureButtons = {}
    local presetButtons = {}
    local statusText = ""
    local statusColor = clrSubText
    local statusExpire = 0

    local function SetStatus(msg, clr)
        statusText = msg or ""
        statusColor = clr or clrSubText
        statusExpire = CurTime() + 4
    end

    local function StopCapture()
        capturingActionId = nil
        KB.IsCapturingKey = false
        KB.OnCaptureCancelled = nil
    end

    root.OnRemove = function()
        StopCapture()
    end

    local header = vgui.Create("DPanel", root)
    header:Dock(TOP)
    header:SetTall(ScreenScaleH(34))
    header:DockMargin(ScreenScale(8), ScreenScaleH(6), ScreenScale(8), ScreenScaleH(4))
    header.Paint = function(self, w, h)
        draw.SimpleText(L("keybinds.title", "Independent Keybinds"), "ZCity_setiings_category", 0, h * 0.35, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(L("keybinds.subtitle", "Saved locally for I-City only — never alters global GMod config.cfg"), "ZCity_Tiny", 0, h * 0.78, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if statusText ~= "" and CurTime() < statusExpire then
            draw.SimpleText(statusText, "ZCity_Tiny", w - 4, h * 0.78, statusColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local resetBtn = vgui.Create("DButton", header)
    resetBtn:Dock(RIGHT)
    resetBtn:SetWide(ScreenScale(82))
    resetBtn:DockMargin(0, ScreenScaleH(3), 0, ScreenScaleH(12))
    resetBtn:SetText("")
    resetBtn.Paint = function(self, w, h)
        draw.RoundedBox(3, 0, 0, w, h, self:IsHovered() and clrAccent or clrRow)
        surface.SetDrawColor(clrBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(L("keybinds.reset_preset", "Reset Preset"), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    resetBtn.DoClick = function()
        local targetPreset = KB.Config.preset

        if targetPreset == "custom" or not KB.Presets[targetPreset] then
            targetPreset = "icity"
        end

        KB.ApplyPreset(targetPreset)
        surface.PlaySound("shitty/tap_release.wav")
        SetStatus(L("keybinds.status_reset", "Preset restored."), color_white)
    end

    -- Preset cards bar
    local presetBar = vgui.Create("DPanel", root)
    presetBar:Dock(TOP)
    presetBar:SetTall(ScreenScaleH(38))
    presetBar:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(6))
    presetBar.Paint = function() end

    for _, presetId in ipairs(KB.PresetOrder) do
        local preset = KB.Presets[presetId]
        local card = vgui.Create("DButton", presetBar)
        card:Dock(LEFT)
        card:DockMargin(0, 0, ScreenScale(4), 0)
        card:SetText("")
        card.PresetId = presetId

        card.Paint = function(self, w, h)
            local active = KB.Config.preset == presetId
            local bg = active and clrAccentSoft or (self:IsHovered() and clrRowHover or clrRow)
            draw.RoundedBox(3, 0, 0, w, h, bg)
            surface.SetDrawColor(active and clrAccent or clrBorder)
            surface.DrawOutlinedRect(0, 0, w, h, active and 2 or 1)
            draw.SimpleText(L(preset.TitleKey, presetId), "ZCity_setiings_tiny", w * 0.5, h * 0.34, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(L(preset.DescKey, ""), "ZCity_Tiny", w * 0.5, h * 0.72, clrSubText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        card.DoClick = function()
            StopCapture()
            KB.ApplyPreset(presetId)
            surface.PlaySound("shitty/tap_depress.wav")
            SetStatus(L("keybinds.status_preset_applied", "Preset applied."), color_white)
        end

        presetButtons[#presetButtons + 1] = card
    end

    presetBar.PerformLayout = function(self, w, h)
        local count = #presetButtons

        if count == 0 then
            return
        end

        local gap = ScreenScale(4)
        local cardW = math.floor((w - gap * (count - 1)) / count)

        for _, card in ipairs(presetButtons) do
            card:SetWide(cardW)
        end
    end

    -- Smart switches strip
    local toggleBar = vgui.Create("DPanel", root)
    toggleBar:Dock(TOP)
    toggleBar:SetTall(ScreenScaleH(26))
    toggleBar:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(6))
    toggleBar.Paint = function(self, w, h)
        draw.RoundedBox(3, 0, 0, w, h, Color(30, 30, 36, 185))
    end

    local toggleDefs = {
        {Field = "enabled", LabelKey = "keybinds.opt.enabled"},
        {Field = "ads_qe_lean", LabelKey = "keybinds.opt.ads_qe_lean"},
        {Field = "lean_toggle", LabelKey = "keybinds.opt.lean_toggle"},
        {Field = "block_conflicts", LabelKey = "keybinds.opt.block_conflicts"}
    }

    local toggleItems = {}

    for _, def in ipairs(toggleDefs) do
        local chk = vgui.Create("DButton", toggleBar)
        chk:Dock(LEFT)
        chk:SetText("")
        chk.Paint = function(self, w, h)
            local on = KB.Config[def.Field] == true
            local boxSize = math.max(12, math.floor(h * 0.48))
            local bx = 8
            local by = math.floor((h - boxSize) * 0.5)

            draw.RoundedBox(2, bx, by, boxSize, boxSize, on and clrAccent or Color(20, 20, 24, 240))
            surface.SetDrawColor(on and color_white or clrBorder)
            surface.DrawOutlinedRect(bx, by, boxSize, boxSize, 1)
            draw.SimpleText(L(def.LabelKey, def.Field), "ZCity_Tiny", bx + boxSize + 6, h * 0.5, on and color_white or clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        chk.DoClick = function()
            KB.Config[def.Field] = not KB.Config[def.Field]
            KB.ReleaseAllHeld()
            KB.Save()
            surface.PlaySound("shitty/tap-resonant.wav")
        end

        toggleItems[#toggleItems + 1] = chk
    end

    toggleBar.PerformLayout = function(self, w, h)
        local count = #toggleItems

        if count == 0 then
            return
        end

        local itemW = math.floor(w / count)

        for _, item in ipairs(toggleItems) do
            item:SetWide(itemW)
        end
    end

    -- Scrollable categorized action list
    local scroll = vgui.Create("DScrollPanel", root)
    scroll:Dock(FILL)
    scroll:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(8))

    for _, cat in ipairs(KB.Categories) do
        local catPanel = vgui.Create("DPanel", scroll)
        catPanel:Dock(TOP)
        catPanel:SetTall(ScreenScaleH(18))
        catPanel:DockMargin(0, ScreenScaleH(4), 0, ScreenScaleH(2))
        catPanel.Paint = function(self, w, h)
            draw.RoundedBox(2, 0, 0, w, h, Color(55, 42, 34, 165))
            draw.SimpleText(L(cat.TitleKey, cat.Id), "ZCity_setiings_tiny", 10, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        for _, act in ipairs(KB.Actions) do
            if act.Category ~= cat.Id then continue end

            local row = vgui.Create("DPanel", scroll)
            row:Dock(TOP)
            row:SetTall(ScreenScaleH(24))
            row:DockMargin(0, 0, 4, 2)
            row.Paint = function(self, w, h)
                local hovered = self:IsHovered() or (IsValid(captureButtons[act.Id]) and captureButtons[act.Id]:IsHovered())
                draw.RoundedBox(2, 0, 0, w, h, hovered and clrRowHover or clrRow)
                draw.SimpleText(L(act.TitleKey, act.Id), "ZCity_Tiny", 12, h * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local desc = L(act.DescKey, "")
                local showAdsHint = false

                if KB.Config.ads_qe_lean and act.Id == "lean_left" and KB.GetBind("lean_left") <= KEY_NONE then
                    desc = L("keybinds.hint.ads_q", "ADS + Q active") .. (desc ~= "" and (" | " .. desc) or "")
                    showAdsHint = true
                elseif KB.Config.ads_qe_lean and act.Id == "lean_right" then
                    desc = L("keybinds.hint.ads_e", "ADS + E active") .. (desc ~= "" and (" | " .. desc) or "")
                    showAdsHint = true
                end

                draw.SimpleText(desc, "ZCity_Tiny", 12, h * 0.72, showAdsHint and clrWarn or clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local btn = vgui.Create("DButton", row)
            btn:Dock(RIGHT)
            btn:SetWide(ScreenScale(76))
            btn:DockMargin(4, 3, 6, 3)
            btn:SetText("")
            btn.Paint = function(self, w, h)
                local isCap = capturingActionId == act.Id
                local code = KB.GetBind(act.Id)
                local bg = isCap and clrAccent or (self:IsHovered() and Color(64, 64, 76, 235) or Color(22, 22, 28, 220))
                local label = isCap and L("keybinds.capturing", "Press a key...") or KB.GetKeyName(code)
                local dup = (not isCap and code > KEY_NONE) and FindDuplicateActions(act.Id, code) or nil

                draw.RoundedBox(3, 0, 0, w, h, bg)
                surface.SetDrawColor(isCap and color_white or (dup and clrWarn or clrBorder))
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.SimpleText(label, "ZCity_Tiny", w * 0.5, h * 0.5, isCap and color_white or (code == KEY_NONE and clrSubText or color_white), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            btn.DoClick = function()
                capturingActionId = act.Id
                captureReadyTime = SysTime() + 0.1
                KB.IsCapturingKey = true
                KB.OnCaptureCancelled = function()
                    capturingActionId = nil
                    SetStatus(L("keybinds.status_cancelled", "Binding cancelled."), clrSubText)
                end
                surface.PlaySound("shitty/tap_depress.wav")
            end

            btn.DoRightClick = function()
                StopCapture()
                KB.SetBind(act.Id, KEY_NONE)
                surface.PlaySound("shitty/tap_release.wav")
                SetStatus(L("keybinds.status_cleared", "Key cleared."), clrSubText)
            end

            captureButtons[act.Id] = btn
        end
    end

    root.Think = function()
        if not capturingActionId or SysTime() < captureReadyTime then
            return
        end

        if input.IsKeyDown(KEY_ESCAPE) then
            StopCapture()
            surface.PlaySound("shitty/tap_release.wav")
            SetStatus(L("keybinds.status_cancelled", "Binding cancelled."), clrSubText)

            return
        end

        if input.IsKeyDown(KEY_BACKSPACE) or input.IsKeyDown(KEY_DELETE) then
            local targetId = capturingActionId
            StopCapture()
            KB.SetBind(targetId, KEY_NONE)
            surface.PlaySound("shitty/tap_release.wav")
            SetStatus(L("keybinds.status_cleared", "Key cleared."), clrSubText)

            return
        end

        local mouseCandidates = {MOUSE_MIDDLE, MOUSE_4, MOUSE_5}

        for _, code in ipairs(mouseCandidates) do
            if input.IsMouseDown(code) then
                local targetId = capturingActionId
                StopCapture()
                local dup = FindDuplicateActions(targetId, code)
                KB.SetBind(targetId, code)
                surface.PlaySound("shitty/tap_depress.wav")

                if dup then
                    SetStatus(hg.Lang.Format(L("keybinds.status_duplicate", "Bound (shared with {1})"), L(dup.TitleKey, dup.Id)), clrWarn)
                else
                    SetStatus(hg.Lang.Format(L("keybinds.status_bound", "Bound to {1}"), KB.GetKeyName(code)), color_white)
                end

                return
            end
        end

        for code = KEY_FIRST, KEY_LAST do
            if IsBindableButton(code) and input.IsKeyDown(code) then
                local targetId = capturingActionId
                StopCapture()
                local dup = FindDuplicateActions(targetId, code)
                KB.SetBind(targetId, code)
                surface.PlaySound("shitty/tap_depress.wav")

                if dup then
                    SetStatus(hg.Lang.Format(L("keybinds.status_duplicate", "Bound (shared with {1})"), L(dup.TitleKey, dup.Id)), clrWarn)
                else
                    SetStatus(hg.Lang.Format(L("keybinds.status_bound", "Bound to {1}"), KB.GetKeyName(code)), color_white)
                end

                return
            end
        end
    end
end

concommand.Add("hg_keybinds_menu", function()
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.72, 960), math.min(ScrH() * 0.78, 700))
    frame:Center()
    frame:SetTitle("")
    frame:MakePopup()

    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetSize(28, 24)
    closeBtn:SetPos(frame:GetWide() - 36, 8)
    closeBtn:SetText("X")
    closeBtn.DoClick = function()
        frame:Close()
    end

    hg.DrawKeybindsMenu(frame)
end)
