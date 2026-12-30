if not CLIENT then
    return
end

hg = hg or {}
hg.Monologues = hg.Monologues or {}

local M = hg.Monologues

local clrPanel = Color(24, 24, 30, 210)
local clrRow = Color(38, 38, 46, 195)
local clrRowHover = Color(52, 52, 62, 220)
local clrAccent = Color(165, 80, 32, 255)
local clrAccentSoft = Color(139, 69, 19, 115)
local clrBorder = Color(90, 90, 105, 110)
local clrSubText = Color(180, 180, 190, 255)
local clrDanger = Color(190, 65, 65, 255)
local clrOk = Color(120, 210, 130, 255)

local function L(key, fallback)
    if hg.Lang and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end

    return fallback or key
end

local function OpenImportDialog(onImported)
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.48, 560), math.min(ScrH() * 0.56, 440))
    frame:Center()
    frame:SetTitle("")
    frame:MakePopup()

    local title = vgui.Create("DLabel", frame)
    title:Dock(TOP)
    title:SetTall(28)
    title:DockMargin(12, 8, 12, 4)
    title:SetFont("ZCity_setiings_fine")
    title:SetTextColor(color_white)
    title:SetText(L("monologues.import.title", "Import Monologue Pack (JSON)"))

    local entry = vgui.Create("DTextEntry", frame)
    entry:Dock(FILL)
    entry:DockMargin(12, 4, 12, 8)
    entry:SetMultiline(true)
    entry:SetFont("ZCity_Tiny")
    entry:SetPlaceholderText(L("monologues.import.placeholder", "Paste exported JSON here..."))

    local footer = vgui.Create("DPanel", frame)
    footer:Dock(BOTTOM)
    footer:SetTall(36)
    footer:DockMargin(12, 0, 12, 10)
    footer.Paint = function() end

    local statusLbl = vgui.Create("DLabel", footer)
    statusLbl:Dock(FILL)
    statusLbl:SetFont("ZCity_Tiny")
    statusLbl:SetTextColor(clrSubText)
    statusLbl:SetText("")

    local function DoImport(mergeMode)
        local ok, res = M.ImportJSON(entry:GetValue(), mergeMode)

        if ok then
            if onImported then
                onImported(res)
            end

            frame:Close()
        else
            statusLbl:SetTextColor(clrDanger)
            statusLbl:SetText(L(res, "Invalid JSON."))
        end
    end

    local cancelBtn = vgui.Create("DButton", footer)
    cancelBtn:Dock(RIGHT)
    cancelBtn:SetWide(72)
    cancelBtn:DockMargin(6, 2, 0, 2)
    cancelBtn:SetText(L("common.close", "Close"))
    cancelBtn.DoClick = function()
        frame:Close()
    end

    local overwriteBtn = vgui.Create("DButton", footer)
    overwriteBtn:Dock(RIGHT)
    overwriteBtn:SetWide(96)
    overwriteBtn:DockMargin(6, 2, 0, 2)
    overwriteBtn:SetText(L("monologues.import.overwrite", "Overwrite"))
    overwriteBtn.DoClick = function()
        DoImport(false)
    end

    local mergeBtn = vgui.Create("DButton", footer)
    mergeBtn:Dock(RIGHT)
    mergeBtn:SetWide(96)
    mergeBtn:DockMargin(6, 2, 0, 2)
    mergeBtn:SetText(L("monologues.import.merge", "Merge"))
    mergeBtn.DoClick = function()
        DoImport(true)
    end
end

function hg.DrawMonologuesMenu(parentPanel)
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

    local root = vgui.Create("DPanel", parentPanel)
    root:Dock(FILL)
    root:DockMargin(ScreenScale(12), ScreenScaleH(18), ScreenScale(18), ScreenScaleH(24))
    root.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, clrPanel)
        surface.SetDrawColor(clrBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local header = vgui.Create("DPanel", root)
    header:Dock(TOP)
    header:SetTall(ScreenScaleH(34))
    header:DockMargin(ScreenScale(8), ScreenScaleH(6), ScreenScale(8), ScreenScaleH(4))
    header.Paint = function(self, w, h)
        draw.SimpleText(L("monologues.title", "Organism Monologue Workshop"), "ZCity_setiings_category", 0, h * 0.35, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(L("monologues.subtitle", "Customize character thoughts per state with live preview & JSON packs"), "ZCity_Tiny", 0, h * 0.78, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if statusMsg ~= "" and CurTime() < statusExpire then
            draw.SimpleText(statusMsg, "ZCity_Tiny", w - 4, h * 0.78, statusClr, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    -- Top toolbar: mode buttons + preview/import/export
    local toolbar = vgui.Create("DPanel", root)
    toolbar:Dock(TOP)
    toolbar:SetTall(ScreenScaleH(24))
    toolbar:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(6))
    toolbar.Paint = function() end

    local modeDefs = {
        {Id = "mix", LabelKey = "monologues.mode.mix"},
        {Id = "replace", LabelKey = "monologues.mode.replace"},
        {Id = "official", LabelKey = "monologues.mode.official"}
    }

    for _, def in ipairs(modeDefs) do
        local mBtn = vgui.Create("DButton", toolbar)
        mBtn:Dock(LEFT)
        mBtn:SetWide(ScreenScale(68))
        mBtn:DockMargin(0, 0, 6, 0)
        mBtn:SetText("")
        mBtn.Paint = function(self, w, h)
            local active = M.GetMode() == def.Id
            draw.RoundedBox(3, 0, 0, w, h, active and clrAccentSoft or (self:IsHovered() and clrRowHover or clrRow))
            surface.SetDrawColor(active and clrAccent or clrBorder)
            surface.DrawOutlinedRect(0, 0, w, h, active and 2 or 1)
            draw.SimpleText(L(def.LabelKey, def.Id), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        mBtn.DoClick = function()
            M.SetMode(def.Id)
            surface.PlaySound("shitty/tap-resonant.wav")
        end
    end

    local function MakeToolButton(labelKey, onClick)
        local btn = vgui.Create("DButton", toolbar)
        btn:Dock(RIGHT)
        btn:SetWide(ScreenScale(64))
        btn:DockMargin(6, 0, 0, 0)
        btn:SetText("")
        btn.Paint = function(self, w, h)
            draw.RoundedBox(3, 0, 0, w, h, self:IsHovered() and clrAccent or clrRow)
            surface.SetDrawColor(clrBorder)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(L(labelKey, labelKey), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        btn.DoClick = onClick

        return btn
    end

    local RebuildEditor

    MakeToolButton("monologues.btn.export", function()
        local json = M.ExportJSON()
        SetClipboardText(json)
        surface.PlaySound("shitty/tap_depress.wav")
        SetStatus(L("monologues.status.exported", "Copied JSON to clipboard!"), clrOk)
    end)

    MakeToolButton("monologues.btn.import", function()
        OpenImportDialog(function(count)
            SetStatus(hg.Lang.Format(L("monologues.status.imported", "Imported {1} phrases."), count), clrOk)
            RebuildEditor()
        end)
    end)

    MakeToolButton("monologues.btn.preview", function()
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

    -- Body split: left category list + right editor
    local body = vgui.Create("DPanel", root)
    body:Dock(FILL)
    body:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(8))
    body.Paint = function() end

    local sidebar = vgui.Create("DScrollPanel", body)
    sidebar:Dock(LEFT)
    sidebar:SetWide(ScreenScale(116))
    sidebar:DockMargin(0, 0, ScreenScale(8), 0)

    local editor = vgui.Create("DPanel", body)
    editor:Dock(FILL)
    editor.Paint = function(self, w, h)
        draw.RoundedBox(3, 0, 0, w, h, Color(28, 28, 35, 200))
        surface.SetDrawColor(clrBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local function RebuildSidebar()
        sidebar:Clear()

        for _, grp in ipairs(M.Groups) do
            local grpLbl = vgui.Create("DPanel", sidebar)
            grpLbl:Dock(TOP)
            grpLbl:SetTall(ScreenScaleH(16))
            grpLbl:DockMargin(0, ScreenScaleH(4), 0, 2)
            grpLbl.Paint = function(self, w, h)
                draw.RoundedBox(2, 0, 0, w, h, Color(55, 42, 34, 165))
                draw.SimpleText(L(grp.TitleKey, grp.Id), "ZCity_Tiny", 8, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            for _, cat in ipairs(M.Categories) do
                if cat.Group ~= grp.Id then continue end

                local btn = vgui.Create("DButton", sidebar)
                btn:Dock(TOP)
                btn:SetTall(ScreenScaleH(19))
                btn:DockMargin(0, 0, 4, 2)
                btn:SetText("")
                btn.Paint = function(self, w, h)
                    local active = selectedCatId == cat.Id
                    local customCount = #M.GetCustomList(cat.Id)
                    draw.RoundedBox(2, 0, 0, w, h, active and clrAccentSoft or (self:IsHovered() and clrRowHover or clrRow))
                    surface.SetDrawColor(active and clrAccent or clrBorder)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    draw.SimpleText(L(cat.TitleKey, cat.Id), "ZCity_Tiny", 8, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                    if customCount > 0 then
                        draw.SimpleText("[" .. tostring(customCount) .. "]", "ZCity_Tiny", w - 8, h * 0.5, clrOk, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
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
        topInfo:SetTall(ScreenScaleH(30))
        topInfo:DockMargin(10, 8, 10, 4)
        topInfo.Paint = function(self, w, h)
            draw.SimpleText(L(cat.TitleKey, cat.Id), "ZCity_setiings_fine", 0, h * 0.34, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(L(cat.DescKey, ""), "ZCity_Tiny", 0, h * 0.78, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local clearBtn = vgui.Create("DButton", topInfo)
        clearBtn:Dock(RIGHT)
        clearBtn:SetWide(ScreenScale(62))
        clearBtn:DockMargin(0, 4, 0, 10)
        clearBtn:SetText("")
        clearBtn.Paint = function(self, w, h)
            draw.RoundedBox(3, 0, 0, w, h, self:IsHovered() and clrDanger or clrRow)
            surface.SetDrawColor(clrBorder)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(L("monologues.btn.clear_cat", "Clear"), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        clearBtn.DoClick = function()
            M.ClearCategory(selectedCatId)
            surface.PlaySound("shitty/tap_release.wav")
            SetStatus(L("monologues.status.cleared", "Category cleared."), clrSubText)
            RebuildEditor()
        end

        -- Add bar docked bottom
        local addBar = vgui.Create("DPanel", editor)
        addBar:Dock(BOTTOM)
        addBar:SetTall(ScreenScaleH(24))
        addBar:DockMargin(10, 4, 10, 8)
        addBar.Paint = function() end

        local inputEntry = vgui.Create("DTextEntry", addBar)
        inputEntry:Dock(FILL)
        inputEntry:DockMargin(0, 0, 6, 0)
        inputEntry:SetFont("ZCity_Tiny")
        inputEntry:SetPlaceholderText(L("monologues.input_placeholder", "Type a custom phrase and press Enter..."))

        local function SubmitPhrase()
            local ok, res = M.AddCustomPhrase(selectedCatId, inputEntry:GetValue())

            if ok then
                inputEntry:SetValue("")
                surface.PlaySound("shitty/tap_depress.wav")
                SetStatus(L("monologues.status.added", "Phrase added."), clrOk)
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
        addBtn:SetWide(ScreenScale(54))
        addBtn:SetText("")
        addBtn.Paint = function(self, w, h)
            draw.RoundedBox(3, 0, 0, w, h, self:IsHovered() and clrAccent or clrAccentSoft)
            surface.SetDrawColor(clrAccent)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            draw.SimpleText(L("monologues.btn.add", "Add"), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        addBtn.DoClick = SubmitPhrase

        -- Official examples strip at bottom above addBar
        local exBox = vgui.Create("DPanel", editor)
        exBox:Dock(BOTTOM)
        exBox:SetTall(ScreenScaleH(62))
        exBox:DockMargin(10, 4, 10, 2)
        exBox.Paint = function(self, w, h)
            draw.RoundedBox(2, 0, 0, w, h, Color(22, 22, 28, 190))
            surface.SetDrawColor(clrBorder)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
        end

        local exTitle = vgui.Create("DLabel", exBox)
        exTitle:Dock(TOP)
        exTitle:SetTall(ScreenScaleH(13))
        exTitle:DockMargin(8, 3, 8, 1)
        exTitle:SetFont("ZCity_Tiny")
        exTitle:SetTextColor(clrSubText)
        exTitle:SetText(L("monologues.official_examples", "Official examples (click to copy into input):"))

        local exScroll = vgui.Create("DScrollPanel", exBox)
        exScroll:Dock(FILL)
        exScroll:DockMargin(6, 0, 6, 4)

        local examples = M.GetOfficialExamples(selectedCatId)
        local showCount = math.min(#examples, 8)

        for i = 1, showCount do
            local line = examples[i]
            local exBtn = vgui.Create("DButton", exScroll)
            exBtn:Dock(TOP)
            exBtn:SetTall(ScreenScaleH(13))
            exBtn:DockMargin(0, 0, 4, 1)
            exBtn:SetText("")
            exBtn.Paint = function(self, w, h)
                if self:IsHovered() then
                    draw.RoundedBox(2, 0, 0, w, h, Color(55, 55, 68, 180))
                end

                draw.SimpleText("• " .. line, "ZCity_Tiny", 4, h * 0.5, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            exBtn.DoClick = function()
                inputEntry:SetValue(line)
                inputEntry:RequestFocus()
            end
        end

        -- Custom phrases list
        local listScroll = vgui.Create("DScrollPanel", editor)
        listScroll:Dock(FILL)
        listScroll:DockMargin(10, 2, 10, 2)

        local customList = M.GetCustomList(selectedCatId)

        if #customList == 0 then
            local emptyLbl = vgui.Create("DLabel", listScroll)
            emptyLbl:Dock(TOP)
            emptyLbl:SetTall(ScreenScaleH(26))
            emptyLbl:DockMargin(4, 6, 4, 4)
            emptyLbl:SetFont("ZCity_Tiny")
            emptyLbl:SetTextColor(clrSubText)
            emptyLbl:SetText(L("monologues.empty_list", "No custom phrases in this category yet. Official phrases are used."))
        else
            for idx, phrase in ipairs(customList) do
                local card = vgui.Create("DPanel", listScroll)
                card:Dock(TOP)
                card:SetTall(ScreenScaleH(19))
                card:DockMargin(0, 0, 4, 3)
                card.Paint = function(self, w, h)
                    draw.RoundedBox(2, 0, 0, w, h, clrRow)
                    surface.SetDrawColor(clrBorder)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    draw.SimpleText(phrase, "ZCity_Tiny", 10, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end

                local delBtn = vgui.Create("DButton", card)
                delBtn:Dock(RIGHT)
                delBtn:SetWide(ScreenScale(18))
                delBtn:DockMargin(4, 3, 4, 3)
                delBtn:SetText("")
                delBtn.Paint = function(self, w, h)
                    draw.RoundedBox(2, 0, 0, w, h, self:IsHovered() and clrDanger or Color(60, 42, 42, 200))
                    draw.SimpleText("×", "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                delBtn.DoClick = function()
                    M.RemoveCustomPhrase(selectedCatId, idx)
                    surface.PlaySound("shitty/tap_release.wav")
                    RebuildEditor()
                end
            end
        end
    end

    RebuildSidebar()
    RebuildEditor()
end

concommand.Add("hg_monologues_menu", function()
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.78, 1020), math.min(ScrH() * 0.78, 700))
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

    hg.DrawMonologuesMenu(frame)
end)
