if not CLIENT then
    return
end

hg = hg or {}
hg.Monologues = hg.Monologues or {}

local M = hg.Monologues

local matGradL = Material("vgui/gradient-l")
local matGradD = Material("vgui/gradient-d")

local GRID_X_BARS = 17
local GRID_Y_BARS = 30

local clrBgBase = Color(28, 28, 28, 255)
local clrGridLine = Color(107, 107, 107, 20)
local clrHeader = Color(56, 56, 56, 155)
local clrHeaderBevel = Color(36, 36, 36, 210)
local clrRow = Color(43, 43, 43, 180)
local clrRowHover = Color(54, 54, 54, 205)
local clrRowBevel = Color(24, 24, 24, 225)
local clrEditorBase = Color(30, 28, 28, 195)
local clrEditorWash = Color(92, 0, 0, 72)
local clrEditorBottom = Color(20, 19, 19, 255)
local clrEditorBorder = Color(120, 20, 20, 110)
local clrInset = Color(20, 20, 20, 205)
local clrInsetBorder = Color(58, 58, 58, 185)
local clrCrimson = Color(155, 0, 0, 255)
local clrCrimsonBright = Color(185, 28, 28, 235)
local clrCrimsonBorder = Color(165, 25, 25, 195)
local clrSubText = Color(175, 175, 175, 255)
local clrDimText = Color(128, 128, 128, 255)
local clrOk = Color(140, 220, 145, 255)
local clrDanger = Color(220, 72, 72, 255)
local clrSelBg = Color(155, 0, 0, 180)

local function L(key, fallback)
    if hg.Lang and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end

    return fallback or key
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

local function OpenImportDialog(onImported)
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.56, ScreenScale(310)), math.min(ScrH() * 0.62, ScreenScaleH(260)))
    frame:Center()
    frame:SetTitle("")
    frame:SetColorBG(clrBgBase)
    frame:SetColorBR(Color(155, 0, 0, 220))
    frame:MakePopup()

    frame.Paint = function(self, w, h)
        PaintZCityGridBackground(self, w, h, false)
        surface.SetDrawColor(155, 0, 0, 220)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
    end

    local titleBar = vgui.Create("DPanel", frame)
    titleBar:Dock(TOP)
    titleBar:SetTall(ScreenScaleH(22))
    titleBar:DockMargin(12, 10, 42, 6)
    titleBar.Paint = function(self, w, h)
        surface.SetDrawColor(clrHeader)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrHeaderBevel)
        surface.DrawRect(0, h - 3, w, 3)
        surface.SetDrawColor(clrCrimsonBright)
        surface.DrawRect(0, 0, 3, h)
        draw.SimpleText(L("monologues.import.title", "Import Monologue Pack (JSON)"), "ZCity_setiings_fine", 12, (h - 3) * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local placeholder = L("monologues.import.placeholder", "Paste exported JSON here...")
    local entry = vgui.Create("DTextEntry", frame)
    entry:Dock(FILL)
    entry:DockMargin(12, 2, 12, 8)
    entry:SetMultiline(true)
    entry:SetFont("ZCity_Tiny")
    entry:SetTextColor(color_white)
    entry:SetCursorColor(color_white)
    entry:SetHighlightColor(clrSelBg)
    entry:SetDrawBackground(false)
    entry.Paint = function(self, w, h)
        PaintZTextEntry(self, w, h, placeholder, true)
    end

    local footer = vgui.Create("DPanel", frame)
    footer:Dock(BOTTOM)
    footer:SetTall(ScreenScaleH(21))
    footer:DockMargin(12, 0, 12, 12)
    footer.Paint = function() end

    local statusLbl = vgui.Create("DLabel", footer)
    statusLbl:Dock(FILL)
    statusLbl:SetFont("ZCity_Tiny")
    statusLbl:SetTextColor(clrSubText)
    statusLbl:SetText("")

    local function DoImport(mergeMode)
        local ok, res = M.ImportJSON(entry:GetValue(), mergeMode)

        if ok then
            surface.PlaySound("shitty/tap_depress.wav")

            if onImported then
                onImported(res)
            end

            frame:Close()
        else
            surface.PlaySound("shitty/tap_release.wav")
            statusLbl:SetTextColor(clrDanger)
            statusLbl:SetText(L(res, "Invalid JSON."))
        end
    end

    local cancelBtn = vgui.Create("DButton", footer)
    cancelBtn:Dock(RIGHT)
    cancelBtn:SetWide(ScreenScale(44))
    cancelBtn:DockMargin(6, 2, 0, 2)
    cancelBtn:SetText("")
    cancelBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("common.close", "Close"), false, false)
    end
    cancelBtn.DoClick = function()
        surface.PlaySound("shitty/tap_release.wav")
        frame:Close()
    end

    local overwriteBtn = vgui.Create("DButton", footer)
    overwriteBtn:Dock(RIGHT)
    overwriteBtn:SetWide(ScreenScale(56))
    overwriteBtn:DockMargin(6, 2, 0, 2)
    overwriteBtn:SetText("")
    overwriteBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("monologues.import.overwrite", "Overwrite"), false, true)
    end
    overwriteBtn.DoClick = function()
        DoImport(false)
    end

    local mergeBtn = vgui.Create("DButton", footer)
    mergeBtn:Dock(RIGHT)
    mergeBtn:SetWide(ScreenScale(56))
    mergeBtn:DockMargin(6, 2, 0, 2)
    mergeBtn:SetText("")
    mergeBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("monologues.import.merge", "Merge"), true, true)
    end
    mergeBtn.DoClick = function()
        DoImport(true)
    end
end

function hg.DrawMonologuesMenu(parentPanel, isStandalone)
    if not IsValid(parentPanel) then
        return
    end

    local selectedCatId = M.Categories[1].Id
    local statusMsg = ""
    local statusClr = clrSubText
    local statusExpire = 0

    local function SetStatus(msg, clr)
        statusMsg = msg or ""
        statusClr = clr or clrSubText
        statusExpire = CurTime() + 4
    end

    if not isStandalone then
        parentPanel:SetAlpha(0)
        parentPanel.Paint = function(self, w, h)
            PaintZCityGridBackground(self, w, h, true)
        end

        if hg.DrawBlur then
            hg.DrawBlur(parentPanel, 5)
        end

        parentPanel:AlphaTo(255, 0.15, 0)
    end

    local root = vgui.Create("DPanel", parentPanel)
    root:Dock(FILL)
    root:DockMargin(ScreenScale(8), ScreenScaleH(isStandalone and 22 or 8), ScreenScale(8), ScreenScaleH(8))
    root.Paint = function(self, w, h)
        if isStandalone then
            PaintZCityGridBackground(self, w, h, false)
        end
    end

    -- Top Settings-style category header bar
    local header = vgui.Create("DPanel", root)
    header:Dock(TOP)
    header:SetTall(ScreenScaleH(38))
    header:DockMargin(0, 0, 0, ScreenScaleH(6))
    header.Paint = function(self, w, h)
        surface.SetDrawColor(clrHeader)
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(clrHeaderBevel)
        surface.DrawRect(0, h - 5, w, 5)

        surface.SetDrawColor(clrCrimsonBright)
        surface.DrawRect(0, 0, 3, h)

        draw.SimpleText(L("monologues.title", "Organism Monologue Workshop"), "ZCity_setiings_category", 18, (h - 5) * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(L("monologues.subtitle", "Customize character thoughts per state with live preview & JSON pack sharing"), "ZCity_Tiny", 18, (h - 5) * 0.76, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if statusMsg ~= "" and CurTime() < statusExpire then
            draw.SimpleText(statusMsg, "ZCity_Tiny", w - 18, (h - 5) * 0.76, statusClr, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    -- Flat Z-City mode & action toolbar
    local toolbar = vgui.Create("DPanel", root)
    toolbar:Dock(TOP)
    toolbar:SetTall(ScreenScaleH(25))
    toolbar:DockMargin(0, 0, 0, ScreenScaleH(6))
    toolbar.Paint = function() end

    local modeDefs = {
        {Id = "mix", LabelKey = "monologues.mode.mix"},
        {Id = "replace", LabelKey = "monologues.mode.replace"},
        {Id = "official", LabelKey = "monologues.mode.official"}
    }

    local modeBtns = {}
    local toolBtns = {}

    for _, def in ipairs(modeDefs) do
        local mBtn = vgui.Create("DButton", toolbar)
        mBtn:Dock(LEFT)
        mBtn:SetWide(ScreenScale(68))
        mBtn:DockMargin(0, 0, 6, 0)
        mBtn:SetText("")
        mBtn.Paint = function(self, w, h)
            PaintZFlatButton(self, w, h, L(def.LabelKey, def.Id), M.GetMode() == def.Id, true)
        end
        mBtn.DoClick = function()
            M.SetMode(def.Id)
            surface.PlaySound("shitty/tap-resonant.wav")
        end
        modeBtns[#modeBtns + 1] = mBtn
    end

    local function MakeToolButton(labelKey, accentMode, onClick)
        local btn = vgui.Create("DButton", toolbar)
        btn:Dock(RIGHT)
        btn:SetWide(ScreenScale(64))
        btn:DockMargin(6, 0, 0, 0)
        btn:SetText("")
        btn.Paint = function(self, w, h)
            PaintZFlatButton(self, w, h, L(labelKey, labelKey), false, accentMode)
        end
        btn.DoClick = onClick
        toolBtns[#toolBtns + 1] = btn

        return btn
    end

    toolbar.PerformLayout = function(self, w, h)
        if w <= 0 then
            return
        end

        local gap = 6
        local centerGap = math.max(12, math.floor(w * 0.03))
        local usable = math.max(120, w - centerGap - gap * 4)
        local leftBtnW = math.floor((usable * 0.52) / #modeBtns)
        local rightBtnW = math.floor((usable * 0.48) / #toolBtns)

        for _, b in ipairs(modeBtns) do
            if IsValid(b) then
                b:SetWide(leftBtnW)
            end
        end

        for _, b in ipairs(toolBtns) do
            if IsValid(b) then
                b:SetWide(rightBtnW)
            end
        end
    end

    local RebuildEditor
    local RebuildSidebar

    MakeToolButton("monologues.btn.export", false, function()
        local json = M.ExportJSON()
        SetClipboardText(json)
        surface.PlaySound("shitty/tap_depress.wav")
        SetStatus(L("monologues.status.exported", "Copied JSON to clipboard!"), clrOk)
    end)

    MakeToolButton("monologues.btn.import", false, function()
        surface.PlaySound("shitty/tap_depress.wav")
        OpenImportDialog(function(count)
            SetStatus(hg.Lang.Format(L("monologues.status.imported", "Imported {1} phrases."), count), clrOk)
            RebuildSidebar()
            RebuildEditor()
        end)
    end)

    MakeToolButton("monologues.btn.preview", true, function()
        local sample = M.PickPhrase(selectedCatId)

        if sample == "" then
            return
        end

        if hg.CreateNotification then
            hg.CreateNotification(sample, 3, Color(255, 215, 185))
        else
            LocalPlayer():Notify(sample, 3, Color(255, 215, 185))
        end

        surface.PlaySound("shitty/tap_depress.wav")
        SetStatus(L("monologues.status.previewed", "Preview sent to thought HUD."), color_white)
    end)

    -- Two-column Z-City body
    local body = vgui.Create("DPanel", root)
    body:Dock(FILL)
    body.Paint = function() end

    local sidebar = vgui.Create("DScrollPanel", body)
    sidebar:Dock(LEFT)
    sidebar:SetWide(ScreenScale(142))
    sidebar:DockMargin(0, 0, ScreenScale(8), 0)
    StyleZScrollBar(sidebar)

    local editor = vgui.Create("DPanel", body)
    editor:Dock(FILL)
    editor.Paint = function(self, w, h)
        surface.SetDrawColor(clrEditorBase)
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(clrEditorWash)
        surface.SetMaterial(matGradD)
        surface.DrawTexturedRect(0, 0, w, h)

        surface.SetDrawColor(clrEditorBottom)
        surface.DrawRect(0, h - 3, w, 3)

        surface.SetDrawColor(clrEditorBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    RebuildSidebar = function()
        sidebar:Clear()

        for _, grp in ipairs(M.Groups) do
            local grpLbl = vgui.Create("DPanel", sidebar)
            grpLbl:Dock(TOP)
            grpLbl:SetTall(ScreenScaleH(22))
            grpLbl:DockMargin(0, ScreenScaleH(5), 6, 3)
            grpLbl.Paint = function(self, w, h)
                surface.SetDrawColor(60, 60, 60, 165)
                surface.DrawRect(0, 0, w, h)
                surface.SetDrawColor(clrHeaderBevel)
                surface.DrawRect(0, h - 4, w, 4)
                draw.SimpleText(L(grp.TitleKey, grp.Id), "ZCity_setiings_fine", 12, (h - 4) * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            for _, cat in ipairs(M.Categories) do
                if cat.Group ~= grp.Id then continue end

                local btn = vgui.Create("DButton", sidebar)
                btn:Dock(TOP)
                btn:SetTall(ScreenScaleH(25))
                btn:DockMargin(0, 0, 6, 4)
                btn:SetText("")
                btn.Paint = function(self, w, h)
                    local active = selectedCatId == cat.Id
                    local hovered = self:IsHovered()
                    self._hoverLerp = LerpFT(0.22, self._hoverLerp or 0, (active or hovered) and 1 or 0)
                    local t = self._hoverLerp
                    local customCount = #M.GetCustomList(cat.Id)

                    surface.SetDrawColor(38, 38, 38, 175)
                    surface.DrawRect(0, 0, w, h)

                    if t > 0.01 then
                        surface.SetDrawColor(155, 0, 0, active and math.floor(150 * t) or math.floor(95 * t))
                        surface.SetMaterial(matGradL)
                        surface.DrawTexturedRect(0, 0, w, h)
                    end

                    surface.SetDrawColor(24, 24, 24, 215)
                    surface.DrawRect(0, h - 2, w, 2)

                    if active then
                        surface.SetDrawColor(clrCrimsonBright)
                        surface.DrawRect(0, 0, 3, h)
                    end

                    draw.SimpleText(L(cat.TitleKey, cat.Id), "ZCity_setiings_fine", active and 14 or 12, (h - 2) * 0.5, (active or hovered) and color_white or clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                    if customCount > 0 then
                        draw.SimpleText("[" .. tostring(customCount) .. "]", "ZCity_Tiny", w - 10, (h - 2) * 0.5, active and color_white or clrOk, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    end
                end
                btn.DoClick = function()
                    selectedCatId = cat.Id
                    surface.PlaySound("shitty/tap_depress.wav")
                    RebuildEditor()
                end
            end
        end
    end

    RebuildEditor = function()
        editor:Clear()

        local cat = M.CategoryById[selectedCatId]

        if not cat then
            return
        end

        local topInfo = vgui.Create("DPanel", editor)
        topInfo:Dock(TOP)
        topInfo:SetTall(ScreenScaleH(36))
        topInfo:DockMargin(12, 10, 12, 8)
        topInfo.Paint = function(self, w, h)
            surface.SetDrawColor(43, 43, 43, 175)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(clrRowBevel)
            surface.DrawRect(0, h - 3, w, 3)
            surface.SetDrawColor(clrCrimsonBright)
            surface.DrawRect(0, 0, 3, h)

            draw.SimpleText(L(cat.TitleKey, cat.Id), "ZCity_Small", 16, (h - 3) * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(L(cat.DescKey, ""), "ZCity_Tiny", 16, (h - 3) * 0.76, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local clearConfirmUntil = 0
        local clearBtn = vgui.Create("DButton", topInfo)
        clearBtn:Dock(RIGHT)
        clearBtn:SetWide(ScreenScale(84))
        clearBtn:DockMargin(0, 5, 6, 8)
        clearBtn:SetText("")
        clearBtn.Paint = function(self, w, h)
            local confirming = RealTime() < clearConfirmUntil
            local label = confirming and L("monologues.btn.confirm_clear", "Click again!") or L("monologues.btn.clear_cat", "Clear")
            PaintZFlatButton(self, w, h, label, confirming, true)
        end
        clearBtn.DoClick = function()
            if RealTime() < clearConfirmUntil then
                clearConfirmUntil = 0
                M.ClearCategory(selectedCatId)
                surface.PlaySound("shitty/tap_release.wav")
                SetStatus(L("monologues.status.cleared", "Category cleared."), clrSubText)
                RebuildSidebar()
                RebuildEditor()
            else
                clearConfirmUntil = RealTime() + 3
                surface.PlaySound("shitty/tap-resonant.wav")
            end
        end

        -- Add input bar docked at bottom
        local addBar = vgui.Create("DPanel", editor)
        addBar:Dock(BOTTOM)
        addBar:SetTall(ScreenScaleH(28))
        addBar:DockMargin(12, 6, 12, 12)
        addBar.Paint = function() end

        local inputPlaceholder = L("monologues.input_placeholder", "Type a custom phrase and press Enter...")
        local inputEntry = vgui.Create("DTextEntry", addBar)
        inputEntry:Dock(FILL)
        inputEntry:DockMargin(0, 0, 6, 0)
        inputEntry:SetFont("ZCity_setiings_fine")
        inputEntry:SetTextColor(color_white)
        inputEntry:SetCursorColor(color_white)
        inputEntry:SetHighlightColor(clrSelBg)
        inputEntry:SetDrawBackground(false)
        inputEntry.Paint = function(self, w, h)
            PaintZTextEntry(self, w, h, inputPlaceholder, false)
        end

        local function SubmitPhrase()
            local ok, res = M.AddCustomPhrase(selectedCatId, inputEntry:GetValue())

            if ok then
                inputEntry:SetValue("")
                surface.PlaySound("shitty/tap_depress.wav")
                SetStatus(L("monologues.status.added", "Phrase added."), clrOk)
                RebuildSidebar()
                RebuildEditor()
            else
                SetStatus(L(res, "Could not add phrase."), clrDanger)
            end
        end

        inputEntry.OnEnter = function()
            SubmitPhrase()
        end

        local addBtn = vgui.Create("DButton", addBar)
        addBtn:Dock(RIGHT)
        addBtn:SetWide(ScreenScale(68))
        addBtn:SetText("")
        addBtn.Paint = function(self, w, h)
            PaintZFlatButton(self, w, h, L("monologues.btn.add", "Add"), true, true)
        end
        addBtn.DoClick = SubmitPhrase

        -- Official localized examples inset panel
        local exBox = vgui.Create("DPanel", editor)
        exBox:Dock(BOTTOM)
        exBox:SetTall(ScreenScaleH(84))
        exBox:DockMargin(12, 6, 12, 0)
        exBox.Paint = function(self, w, h)
            surface.SetDrawColor(clrInset)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(clrInsetBorder)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end

        local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20
        local fineH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_setiings_fine")) or 22

        local exTitle = vgui.Create("DLabel", exBox)
        exTitle:Dock(TOP)
        exTitle:SetTall(math.max(ScreenScaleH(16), tinyH + 4))
        exTitle:DockMargin(10, 4, 10, 2)
        exTitle:SetFont("ZCity_Tiny")
        exTitle:SetTextColor(clrSubText)
        exTitle:SetText(L("monologues.official_examples", "Official examples (click to copy into input):"))

        local exScroll = vgui.Create("DScrollPanel", exBox)
        exScroll:Dock(FILL)
        exScroll:DockMargin(6, 0, 6, 4)
        StyleZScrollBar(exScroll)

        local examples = M.GetOfficialExamples(selectedCatId)

        for _, line in ipairs(examples) do
            local exBtn = vgui.Create("DButton", exScroll)
            exBtn:Dock(TOP)
            exBtn:SetTall(math.max(ScreenScaleH(17), fineH + 4))
            exBtn:DockMargin(0, 0, 6, 2)
            exBtn:SetText("")
            exBtn.Paint = function(self, w, h)
                if self:IsHovered() then
                    surface.SetDrawColor(155, 0, 0, 75)
                    surface.SetMaterial(matGradL)
                    surface.DrawTexturedRect(0, 0, w, h)
                end

                draw.SimpleText("• " .. line, "ZCity_setiings_fine", 6, h * 0.5, self:IsHovered() and color_white or clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            exBtn.DoClick = function()
                surface.PlaySound("shitty/tap-resonant.wav")
                inputEntry:SetValue(line)
                inputEntry:RequestFocus()
            end
        end

        -- Custom phrases list
        local listScroll = vgui.Create("DScrollPanel", editor)
        listScroll:Dock(FILL)
        listScroll:DockMargin(12, 2, 12, 2)
        StyleZScrollBar(listScroll)

        local customList = M.GetCustomList(selectedCatId)

        if #customList == 0 then
            local emptyLbl = vgui.Create("DLabel", listScroll)
            emptyLbl:Dock(TOP)
            emptyLbl:SetTall(ScreenScaleH(28))
            emptyLbl:DockMargin(6, 8, 6, 4)
            emptyLbl:SetFont("ZCity_setiings_fine")
            emptyLbl:SetTextColor(clrSubText)
            emptyLbl:SetText(L("monologues.empty_list", "No custom phrases in this category yet. Official phrases are used."))
        else
            for idx, phrase in ipairs(customList) do
                local card = vgui.Create("DButton", listScroll)
                card:Dock(TOP)
                card:SetTall(ScreenScaleH(27))
                card:DockMargin(0, 0, 6, 5)
                card:SetText("")
                card.Paint = function(self, w, h)
                    surface.SetDrawColor(self:IsHovered() and Color(55, 42, 42, 225) or clrRow)
                    surface.DrawRect(0, 0, w, h)
                    surface.SetDrawColor(self:IsHovered() and clrCrimsonBright or clrRowBevel)
                    surface.DrawRect(0, h - 3, w, 3)
                    draw.SimpleText(phrase, "ZCity_setiings_fine", 14, (h - 3) * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
                card.DoClick = function()
                    inputEntry:SetValue(phrase)
                    inputEntry:RequestFocus()
                    surface.PlaySound("shitty/tap-resonant.wav")
                end

                local delBtn = vgui.Create("DButton", card)
                delBtn:Dock(RIGHT)
                delBtn:SetWide(ScreenScale(22))
                delBtn:DockMargin(4, 3, 4, 6)
                delBtn:SetText("")
                delBtn.Paint = function(self, w, h)
                    surface.SetDrawColor(self:IsHovered() and clrCrimson or Color(58, 32, 32, 220))
                    surface.DrawRect(0, 0, w, h)
                    draw.SimpleText("×", "ZCity_setiings_fine", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                delBtn.DoClick = function()
                    M.RemoveCustomPhrase(selectedCatId, idx)
                    surface.PlaySound("shitty/tap_release.wav")
                    RebuildSidebar()
                    RebuildEditor()
                end

                local previewBtn = vgui.Create("DButton", card)
                previewBtn:Dock(RIGHT)
                previewBtn:SetWide(ScreenScale(22))
                previewBtn:DockMargin(4, 3, 0, 6)
                previewBtn:SetText("")
                previewBtn.Paint = function(self, w, h)
                    surface.SetDrawColor(self:IsHovered() and Color(55, 115, 70, 225) or Color(38, 48, 40, 220))
                    surface.DrawRect(0, 0, w, h)
                    draw.SimpleText("▶", "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                previewBtn.DoClick = function()
                    local lp = LocalPlayer()
                    if IsValid(lp) and lp.Notify then
                        lp:Notify(phrase, 3.5)
                    end
                    surface.PlaySound("shitty/tap_depress.wav")
                end
            end
        end
    end

    RebuildSidebar()
    RebuildEditor()
end

concommand.Add("hg_monologues_menu", function()
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.86, ScreenScale(500)), math.min(ScrH() * 0.86, ScreenScaleH(410)))
    frame:Center()
    frame:SetTitle("")
    frame:SetColorBG(clrBgBase)
    frame:SetColorBR(Color(155, 0, 0, 220))
    frame:MakePopup()

    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetSize(ScreenScale(16), ScreenScaleH(14))
    closeBtn:SetPos(frame:GetWide() - ScreenScale(20), ScreenScaleH(6))
    closeBtn:SetZPos(10)
    closeBtn:SetText("")
    closeBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, "×", false, true)
    end
    closeBtn.DoClick = function()
        surface.PlaySound("shitty/tap_release.wav")
        frame:Close()
    end

    hg.DrawMonologuesMenu(frame, true)
end)
