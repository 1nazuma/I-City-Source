if not CLIENT then
    return
end

hg = hg or {}
hg.VoicePacks = hg.VoicePacks or {}

local VP = hg.VoicePacks

VP.ClientConVars = VP.ClientConVars or {}
VP.ClientConVars.Selected = ConVarExists("hg_voicepack_selected") and GetConVar("hg_voicepack_selected")
    or CreateClientConVar("hg_voicepack_selected", "default", true, false, "Selected global custom voice pack ID.")
VP.ClientConVars.PitchMode = ConVarExists("hg_voicepack_pitch_mode") and GetConVar("hg_voicepack_pitch_mode")
    or CreateClientConVar("hg_voicepack_pitch_mode", "auto", true, false, "Voice pitch mode: auto or custom.")
VP.ClientConVars.Pitch = ConVarExists("hg_voicepack_pitch") and GetConVar("hg_voicepack_pitch")
    or CreateClientConVar("hg_voicepack_pitch", "100", true, false, "Custom voice pitch (85-115).", VP.MIN_PITCH, VP.MAX_PITCH)
VP.ClientConVars.OrgFallback = ConVarExists("hg_voicepack_organism_fallback") and GetConVar("hg_voicepack_organism_fallback")
    or CreateClientConVar("hg_voicepack_organism_fallback", "auto", true, false, "Organism physiological sound fallback (auto, citizen_male, citizen_female, or voice pack ID).")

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
local clrOk = Color(110, 205, 130, 255)
local clrWarn = Color(220, 175, 85, 255)
local clrDanger = Color(220, 72, 72, 255)
local clrSelBg = Color(155, 0, 0, 180)

local function L(key, fallback)
    if hg.Lang and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end

    return fallback or key
end

local function Lf(key, fallback, ...)
    local text = L(key, fallback)
    local args = {...}

    for i = 1, #args do
        text = string.gsub(text, "{" .. i .. "}", function()
            return tostring(args[i])
        end)
    end

    return text
end

function VP.SyncToServer()
    if not IsValid(LocalPlayer()) then
        return
    end

    local packId = VP.SanitizePackId(VP.ClientConVars.Selected:GetString())
    if packId == "" then
        packId = "default"
    end

    local pitchMode = string.lower(VP.ClientConVars.PitchMode:GetString() or "auto")
    if pitchMode ~= "custom" then
        pitchMode = "auto"
    end

    local pitch = math.Clamp(math.Round(VP.ClientConVars.Pitch:GetInt() or 100), VP.MIN_PITCH, VP.MAX_PITCH)

    local orgFallback = VP.SanitizePackId(VP.ClientConVars.OrgFallback:GetString())
    if orgFallback == "" or orgFallback == "default" then
        orgFallback = "auto"
    end

    net.Start("hg_voicepack_sync")
        net.WriteString(packId)
        net.WriteString(pitchMode)
        net.WriteInt(pitch, 16)
        net.WriteString(orgFallback)
    net.SendToServer()
end

hook.Add("InitPostEntity", "ICity_VP_InitialSync", function()
    timer.Simple(1.0, function()
        VP.SyncToServer()
    end)
end)

cvars.AddChangeCallback("hg_voicepack_selected", function()
    VP.SyncToServer()
end, "ICity_VP_SelectedSync")

cvars.AddChangeCallback("hg_voicepack_pitch_mode", function()
    VP.SyncToServer()
end, "ICity_VP_PitchModeSync")

cvars.AddChangeCallback("hg_voicepack_pitch", function()
    VP.SyncToServer()
end, "ICity_VP_PitchSync")

cvars.AddChangeCallback("hg_voicepack_organism_fallback", function()
    VP.SyncToServer()
end, "ICity_VP_OrgFallbackSync")

function VP.StopPreview()
    local lp = LocalPlayer()
    if IsValid(lp) and isstring(VP._lastPreviewSound) and VP._lastPreviewSound ~= "" then
        lp:StopSound(VP._lastPreviewSound)
    end

    VP._lastPreviewSound = nil
end

function VP.GetPreviewPitchForPack(packId)
    local pack = VP.GetPack(packId)
    if pack and pack.LockPitch then
        return 100
    end

    local mode = string.lower(VP.ClientConVars.PitchMode:GetString() or "auto")
    if mode == "custom" then
        return math.Clamp(math.Round(VP.ClientConVars.Pitch:GetInt() or 100), VP.MIN_PITCH, VP.MAX_PITCH)
    end

    return (pack and pack.DefaultPitch) or 100
end

function VP.PreviewSound(sndPath, explicitPitch, packIdForPitch)
    local lp = LocalPlayer()
    if not IsValid(lp) or not isstring(sndPath) or sndPath == "" then
        return false
    end

    VP.StopPreview()

    local pitch = explicitPitch or VP.GetPreviewPitchForPack(packIdForPitch or VP.ClientConVars.Selected:GetString())
    pitch = math.Clamp(math.Round(pitch or 100), VP.MIN_PITCH, VP.MAX_PITCH)

    lp:EmitSound(sndPath, 75, pitch, 1, CHAN_AUTO)
    VP._lastPreviewSound = sndPath

    return true
end

function VP.PreviewRandomFromPack(packId, isFemaleOverride)
    local lp = LocalPlayer()
    local isFemale = isFemaleOverride
    if isFemale == nil then
        isFemale = IsValid(lp) and ThatPlyIsFemale and ThatPlyIsFemale(lp) or false
    end

    local slots = VP.GetPreviewSlots(packId, isFemale)
    local pool = {}

    for _, slotId in ipairs({"idle", "kill", "scared", "yell", "reload", "pain_mid"}) do
        local list = slots[slotId]
        if list and #list > 0 then
            for _, s in ipairs(list) do
                pool[#pool + 1] = s
            end
        end
    end

    if #pool == 0 then
        for _, list in pairs(slots) do
            if istable(list) then
                for _, s in ipairs(list) do
                    pool[#pool + 1] = s
                end
            end
        end
    end

    if #pool == 0 then
        return false
    end

    return VP.PreviewSound(pool[math.random(#pool)], nil, packId)
end

local function PaintZCityGridBackground(w, h)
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

    surface.SetDrawColor(0, 0, 0, 255)
    surface.SetMaterial(matGradL)
    surface.DrawTexturedRect(0, 0, ScreenScale(2), h)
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
        surface.SetDrawColor(self:IsHovered() and clrCrimsonBright or clrCrimson)
        surface.DrawRect(0, 0, w, h)
    end
end

local function PaintZFlatButton(btn, w, h, label, active, danger, fontName)
    local bg = clrRow
    local bevel = clrRowBevel
    local txtCol = color_white

    if not btn:IsEnabled() then
        bg = Color(30, 30, 30, 160)
        bevel = clrRowBevel
        txtCol = clrDimText
    elseif active then
        bg = btn:IsHovered() and clrCrimsonBright or clrSelBg
        bevel = clrCrimsonBorder
    elseif danger then
        bg = btn:IsHovered() and Color(150, 30, 30, 235) or Color(78, 28, 28, 220)
        bevel = Color(140, 35, 35, 220)
    elseif btn:IsHovered() then
        bg = clrRowHover
    end

    surface.SetDrawColor(bg)
    surface.DrawRect(0, 0, w, h)
    surface.SetDrawColor(bevel)
    surface.DrawRect(0, h - 3, w, 3)

    if label and label ~= "" then
        draw.SimpleText(label, fontName or "ZCity_Tiny", w * 0.5, (h - 2) * 0.5, txtCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function GetSourceBadge(pack)
    if pack.Source == "workshop" then
        return L("voicepacks.badge.workshop", "Workshop"), Color(65, 130, 190, 225)
    elseif pack.Source == "lua" then
        return L("voicepacks.badge.lua", "Lua API"), Color(115, 90, 185, 225)
    elseif pack.IsTacticalBuiltin then
        return L("voicepacks.badge.tactical", "Tactical"), Color(185, 110, 45, 225)
    end

    return L("voicepacks.badge.builtin", "Built-in"), Color(75, 125, 85, 225)
end

local function TruncateTextToWidth(text, fontName, maxW)
    if not isstring(text) or text == "" then
        return ""
    end

    if maxW <= 8 then
        return ""
    end

    surface.SetFont(fontName)
    if surface.GetTextSize(text) <= maxW then
        return text
    end

    local ell = "..."
    local ellW = surface.GetTextSize(ell)
    local targetW = maxW - ellW
    if targetW <= 0 then
        return ""
    end

    local chars = {}
    for _, cp in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(cp)
    end

    local lo, hi = 0, #chars
    while lo < hi do
        local mid = math.floor((lo + hi + 1) / 2)
        local candidate = table.concat(chars, "", 1, mid)
        if surface.GetTextSize(candidate) <= targetW then
            lo = mid
        else
            hi = mid - 1
        end
    end

    if lo <= 0 then
        return ell
    end

    return table.concat(chars, "", 1, lo) .. ell
end

local function OpenCreatorGuideModal()
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.72, ScreenScale(360)), math.min(ScrH() * 0.74, ScreenScaleH(310)))
    frame:Center()
    frame:SetTitle("")
    frame:SetColorBG(clrBgBase)
    frame:SetColorBR(clrCrimsonBorder)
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

    local header = vgui.Create("DPanel", frame)
    header:Dock(TOP)
    header:SetTall(ScreenScaleH(26))
    header:DockMargin(ScreenScale(8), ScreenScaleH(8), ScreenScale(28), ScreenScaleH(4))
    header.Paint = function(self, w, h)
        draw.SimpleText(L("voicepacks.guide.title", "Workshop Voice Pack Guide"), "ZCity_setiings_fine", 4, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local sampleText = [[
=== ZERO-CODE WORKSHOP FOLDER LAYOUT ===
Place audio files (.wav / .mp3 / .ogg) in:
  sound/icity_voicepacks/<pack_id>/<slot>/
(No JSON inside sound/, 100% Workshop gmad.exe safe!)

Supported slot folder names:
  idle/            (alias: normal, chatter, talk)
  scared/  yell/  cheer/  satisfied/
  help/            (alias: yell_for_help)
  someone_died/    (alias: man_down)
  die/             (alias: taunt, attack)
  kill/            (alias: enemy_down, frag)
  teammate_death/  (alias: ally_down)
  reload/          (alias: reloading)
  grenade_throw/   (alias: grenade, frag_out)
  pain_mid/        (alias: pain, hurt)
  pain_heavy/      (alias: moan, agony)
  burn/            (alias: fire, burn_scream)
  laugh/           (alias: berserk)
  mumble/          (alias: braindead, concussion)
  -- Organism physiological slots --
  breath/  inhale/  exhale/
  cough/   cough_blood/  sneeze/
  wheeze/  drown/   freezing/

=== OPTIONAL LUA METADATA (lua/icity_voicepacks/<pack_id>.lua) ===
hg.VoicePacks.Register("my_pack", {
    Name = "My Voice Pack",
    Desc = "Custom voice pack description",
    Author = "Your Name",
    LockPitch = false,
    DefaultPitch = 100,
    BaseDirectory = "icity_voicepacks/my_pack"
})
]]

    local body = vgui.Create("DTextEntry", frame)
    body:Dock(FILL)
    body:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(6))
    body:SetMultiline(true)
    body:SetEditable(false)
    body:SetFont("ZCity_Tiny")
    body:SetText(sampleText)
    body:SetTextColor(color_white)
    body.Paint = function(self, w, h)
        surface.SetDrawColor(clrInset)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrInsetBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        self:DrawTextEntryText(color_white, clrSelBg, color_white)
    end

    local copyBtn = vgui.Create("DButton", frame)
    copyBtn:Dock(BOTTOM)
    copyBtn:SetTall(ScreenScaleH(18))
    copyBtn:DockMargin(ScreenScale(8), 0, ScreenScale(8), ScreenScaleH(8))
    copyBtn:SetText("")
    copyBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("voicepacks.guide.copy", "Copy Template to Clipboard"), true, false)
    end
    copyBtn.DoClick = function()
        SetClipboardText(sampleText)
        surface.PlaySound("buttons/button14.wav")
        notification.AddLegacy(L("voicepacks.guide.copied", "Template copied to clipboard!"), NOTIFY_GENERIC, 2)
    end
end

function hg.DrawVoicePacksMenu(parent, isStandalone)
    if not IsValid(parent) then
        return
    end

    VP.ScanAllDirectories()

    local oldOnRemove = parent.OnRemove
    parent.OnRemove = function(self)
        VP.StopPreview()
        if oldOnRemove then
            oldOnRemove(self)
        end
    end

    local selectedPackId = VP.SanitizePackId(VP.ClientConVars.Selected:GetString())
    if selectedPackId == "" or not VP.Packs[selectedPackId] then
        selectedPackId = "default"
    end

    local activeGroupFilter = "all"
    local searchText = ""

    local root = vgui.Create("DPanel", parent)
    root:Dock(FILL)
    if isStandalone then
        root:DockMargin(ScreenScale(6), ScreenScaleH(24), ScreenScale(6), ScreenScaleH(6))
    end
    root.Paint = function(self, w, h)
        PaintZCityGridBackground(w, h)
    end

    -- Left sidebar: pack search, list, pitch controls, guide
    local leftPane = vgui.Create("DPanel", root)
    leftPane:Dock(LEFT)
    leftPane:SetWide(math.max(ScreenScale(145), math.min(ScreenScale(195), parent:GetWide() * 0.36)))
    leftPane:DockMargin(ScreenScale(6), ScreenScaleH(6), ScreenScale(4), ScreenScaleH(6))
    leftPane.Paint = function(self, w, h)
        surface.SetDrawColor(clrEditorBase)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrEditorBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local leftHeader = vgui.Create("DPanel", leftPane)
    leftHeader:Dock(TOP)
    leftHeader:SetTall(ScreenScaleH(22))
    leftHeader.Paint = function(self, w, h)
        surface.SetDrawColor(clrHeader)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrHeaderBevel)
        surface.DrawRect(0, h - 3, w, 3)
        draw.SimpleText(L("voicepacks.title", "Voice Packs Studio"), "ZCity_setiings_fine", 10, (h - 2) * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20

    local searchEntry = vgui.Create("DTextEntry", leftPane)
    searchEntry:Dock(TOP)
    searchEntry:SetTall(math.max(ScreenScaleH(16), tinyH + 8))
    searchEntry:DockMargin(6, 6, 6, 4)
    searchEntry:SetFont("ZCity_Tiny")
    searchEntry:SetPlaceholderText(L("voicepacks.search", "Search voice packs..."))
    searchEntry:SetUpdateOnType(true)
    searchEntry.Paint = function(self, w, h)
        surface.SetDrawColor(clrInset)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrInsetBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        self:DrawTextEntryText(color_white, clrSelBg, color_white)
        if self:GetValue() == "" and not self:HasFocus() then
            draw.SimpleText(self:GetPlaceholderText() or "", "ZCity_Tiny", 6, h * 0.5, clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local packScroll = vgui.Create("DScrollPanel", leftPane)
    packScroll:Dock(FILL)
    packScroll:DockMargin(6, 2, 6, 4)
    StyleZScrollBar(packScroll)

    -- Bottom pitch, organism fallback & action controls inside sidebar
    local bottomBox = vgui.Create("DPanel", leftPane)
    bottomBox:Dock(BOTTOM)
    bottomBox:SetTall(math.max(ScreenScale(68), 146) + ScreenScaleH(6))
    bottomBox:DockMargin(6, 2, 6, 6)
    bottomBox.Paint = function(self, w, h)
        surface.SetDrawColor(clrInset)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrInsetBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local pitchTitle = vgui.Create("DPanel", bottomBox)
    pitchTitle:Dock(TOP)
    pitchTitle:SetTall(math.max(ScreenScale(10), tinyH + 4))
    pitchTitle:DockMargin(6, 4, 6, 1)
    pitchTitle.Paint = function(self, w, h)
        local pack = VP.GetPack(selectedPackId)
        local txt = L("voicepacks.pitch.title", "Voice Pitch")
        if pack and pack.LockPitch then
            txt = txt .. " (" .. L("voicepacks.pitch.locked", "Locked 100%") .. ")"
        end
        draw.SimpleText(TruncateTextToWidth(txt, "ZCity_Tiny", w), "ZCity_Tiny", 0, h * 0.5, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local pitchModeBtn = vgui.Create("DButton", bottomBox)
    pitchModeBtn:Dock(TOP)
    pitchModeBtn:SetTall(math.max(ScreenScale(10), 20))
    pitchModeBtn:DockMargin(6, 0, 6, 2)
    pitchModeBtn:SetText("")

    local pitchRow = vgui.Create("DPanel", bottomBox)
    pitchRow:Dock(TOP)
    pitchRow:SetTall(math.max(ScreenScale(11), 22))
    pitchRow:DockMargin(6, 0, 6, 3)
    pitchRow.Paint = function() end

    local pitchResetBtn = vgui.Create("DButton", pitchRow)
    pitchResetBtn:Dock(RIGHT)
    pitchResetBtn:SetWide(ScreenScale(16))
    pitchResetBtn:DockMargin(4, 1, 0, 1)
    pitchResetBtn:SetText("")
    pitchResetBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, "↺", false, false)
    end

    local pitchSlider = vgui.Create("DNumSlider", pitchRow)
    pitchSlider:Dock(FILL)
    pitchSlider:SetMin(VP.MIN_PITCH)
    pitchSlider:SetMax(VP.MAX_PITCH)
    pitchSlider:SetDecimals(0)
    pitchSlider:SetText("")
    pitchSlider:SetValue(VP.ClientConVars.Pitch:GetInt())
    if IsValid(pitchSlider.Label) then pitchSlider.Label:SetVisible(false) end
    if IsValid(pitchSlider.TextArea) then
        pitchSlider.TextArea:SetTextColor(color_white)
        pitchSlider.TextArea:SetFont("ZCity_Tiny")
    end

    pitchSlider.OnValueChanged = function(self, val)
        local rounded = math.Clamp(math.Round(val), VP.MIN_PITCH, VP.MAX_PITCH)
        if VP.ClientConVars.Pitch:GetInt() ~= rounded then
            RunConsoleCommand("hg_voicepack_pitch", tostring(rounded))
        end
    end

    pitchResetBtn.DoClick = function()
        pitchSlider:SetValue(100)
        RunConsoleCommand("hg_voicepack_pitch", "100")
        RunConsoleCommand("hg_voicepack_pitch_mode", "auto")
        surface.PlaySound("shitty/tap_release.wav")
    end

    pitchModeBtn.Paint = function(self, w, h)
        local isCustom = string.lower(VP.ClientConVars.PitchMode:GetString() or "auto") == "custom"
        local label = isCustom and L("voicepacks.pitch.custom", "Mode: Custom Pitch") or L("voicepacks.pitch.auto", "Mode: Auto (Natural)")
        PaintZFlatButton(self, w, h, label, isCustom, false)
    end
    pitchModeBtn.DoClick = function()
        local isCustom = string.lower(VP.ClientConVars.PitchMode:GetString() or "auto") == "custom"
        RunConsoleCommand("hg_voicepack_pitch_mode", isCustom and "auto" or "custom")
        surface.PlaySound("shitty/tap_depress.wav")
    end

    local orgFbLabel = vgui.Create("DPanel", bottomBox)
    orgFbLabel:Dock(TOP)
    orgFbLabel:SetTall(math.max(ScreenScale(10), tinyH + 4))
    orgFbLabel:DockMargin(6, 2, 6, 1)
    orgFbLabel.Paint = function(self, w, h)
        draw.SimpleText(TruncateTextToWidth(L("voicepacks.org_fallback.title", "Organism Fallback"), "ZCity_Tiny", w), "ZCity_Tiny", 0, h * 0.5, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local orgFbCombo = vgui.Create("DComboBox", bottomBox)
    orgFbCombo:Dock(TOP)
    orgFbCombo:SetTall(math.max(ScreenScale(10), 22))
    orgFbCombo:DockMargin(6, 0, 6, 4)
    orgFbCombo:SetSortItems(false)
    orgFbCombo:SetFont("ZCity_Tiny")
    orgFbCombo:SetTextColor(color_white)

    local function RefreshOrgFallbackCombo()
        if not IsValid(orgFbCombo) then return end

        local cur = VP.SanitizePackId(VP.ClientConVars.OrgFallback:GetString())
        if cur == "" or cur == "default" then cur = "auto" end

        orgFbCombo:Clear()
        local autoLbl = L("voicepacks.org_fallback.auto", "Follow Character Gender")
        local maleLbl = L("voicepacks.org_fallback.male", "Force HL2 Male")
        local femLbl = L("voicepacks.org_fallback.female", "Force HL2 Female")

        orgFbCombo:AddChoice(autoLbl, "auto", cur == "auto")
        orgFbCombo:AddChoice(maleLbl, "citizen_male", cur == "citizen_male")
        orgFbCombo:AddChoice(femLbl, "citizen_female", cur == "citizen_female")

        local matched = (cur == "auto" or cur == "citizen_male" or cur == "citizen_female")
        for _, pack in ipairs(VP.GetOrderedPacks()) do
            if pack.Id == "default" or pack.Id == "citizen_male" or pack.Id == "citizen_female" then continue end
            if pack.GroupCounts and (pack.GroupCounts.organism or 0) > 0 then
                orgFbCombo:AddChoice(VP.GetPackDisplayName(pack), pack.Id, cur == pack.Id)
                if cur == pack.Id then matched = true end
            end
        end

        if not matched then
            orgFbCombo:SetText(autoLbl)
        end
    end

    orgFbCombo.OnSelect = function(self, idx, text, data)
        local chosen = isstring(data) and data or "auto"
        RunConsoleCommand("hg_voicepack_organism_fallback", chosen)
        timer.Simple(0.05, function()
            VP.SyncToServer()
        end)
        surface.PlaySound("shitty/tap_depress.wav")
    end

    RefreshOrgFallbackCombo()

    local utilRow = vgui.Create("DPanel", bottomBox)
    utilRow:Dock(BOTTOM)
    utilRow:SetTall(math.max(ScreenScale(11), 22))
    utilRow:DockMargin(6, 0, 6, 5)
    utilRow.Paint = function() end

    local rescanBtn = vgui.Create("DButton", utilRow)
    rescanBtn:Dock(LEFT)
    rescanBtn:SetText("")

    local guideBtn = vgui.Create("DButton", utilRow)
    guideBtn:Dock(RIGHT)
    guideBtn:SetText("")

    utilRow.PerformLayout = function(self, w, h)
        local half = math.floor((w - 4) * 0.5)
        rescanBtn:SetWide(half)
        guideBtn:SetWide(w - half - 4)
    end

    rescanBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("voicepacks.btn.rescan", "Rescan"), false, false)
    end

    guideBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("voicepacks.btn.guide", "Creator Guide"), false, false)
    end
    guideBtn.DoClick = function()
        surface.PlaySound("shitty/tap_depress.wav")
        OpenCreatorGuideModal()
    end

    -- Right detail panel
    local rightPane = vgui.Create("DPanel", root)
    rightPane:Dock(FILL)
    rightPane:DockMargin(0, ScreenScaleH(6), ScreenScale(6), ScreenScaleH(6))
    rightPane.Paint = function(self, w, h)
        surface.SetDrawColor(clrEditorBase)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrEditorWash)
        surface.SetMaterial(matGradD)
        surface.DrawTexturedRect(0, 0, w, h * 0.35)
        surface.SetDrawColor(clrEditorBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local detailHeader = vgui.Create("DPanel", rightPane)
    detailHeader:Dock(TOP)
    detailHeader:SetTall(math.max(ScreenScale(32), 68))
    detailHeader:DockMargin(8, 8, 8, 4)
    detailHeader.Paint = function(self, w, h)
        surface.SetDrawColor(clrEditorBottom)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(clrCrimson)
        surface.DrawRect(0, h - 2, w, 2)
    end

    local detailActions = vgui.Create("DPanel", detailHeader)
    detailActions:Dock(RIGHT)
    detailActions:SetWide(ScreenScale(148))
    detailActions:DockMargin(6, 6, 8, 8)
    detailActions.Paint = function() end

    local detailInfo = vgui.Create("DPanel", detailHeader)
    detailInfo:Dock(FILL)
    detailInfo:DockMargin(12, 6, 8, 8)
    detailInfo.Paint = function(self, w, h)
        local pack = VP.GetPack(selectedPackId)
        if not pack then return end

        local name = VP.GetPackDisplayName(pack)
        local desc = VP.GetPackDisplayDesc(pack)
        local author = (pack.Author and pack.Author ~= "") and ("  |  " .. pack.Author) or ""

        surface.SetFont("ZCity_setiings_fine")
        local _, titleH = surface.GetTextSize("Ag")
        local maxTextW = math.max(20, w - 4)
        local drawName = TruncateTextToWidth(name, "ZCity_setiings_fine", maxTextW)
        local drawDesc = TruncateTextToWidth(desc .. author, "ZCity_Tiny", maxTextW)

        local titleY = math.max(2, math.floor((h - (titleH + 4 + draw.GetFontHeight("ZCity_Tiny"))) * 0.5))
        local descY = titleY + titleH + 4

        draw.SimpleText(drawName, "ZCity_setiings_fine", 0, titleY, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(drawDesc, "ZCity_Tiny", 0, descY, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local equipBtn = vgui.Create("DButton", detailActions)
    equipBtn:Dock(TOP)
    equipBtn:SetTall(math.max(ScreenScale(11), 22))
    equipBtn:DockMargin(0, 0, 0, 4)
    equipBtn:SetText("")

    local previewBar = vgui.Create("DPanel", detailActions)
    previewBar:Dock(BOTTOM)
    previewBar:SetTall(math.max(ScreenScale(10), 20))
    previewBar.Paint = function() end

    local previewRandBtn = vgui.Create("DButton", previewBar)
    previewRandBtn:Dock(LEFT)
    previewRandBtn:SetText("")

    local stopBtn = vgui.Create("DButton", previewBar)
    stopBtn:Dock(RIGHT)
    stopBtn:SetText("")

    previewBar.PerformLayout = function(self, w, h)
        local leftW = math.floor(w * 0.62)
        previewRandBtn:SetWide(leftW)
        stopBtn:SetWide(w - leftW - 4)
    end

    previewRandBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("voicepacks.btn.preview_random", "▶ Random Preview"), false, false)
    end
    previewRandBtn.DoClick = function()
        VP.PreviewRandomFromPack(selectedPackId)
    end

    stopBtn.Paint = function(self, w, h)
        PaintZFlatButton(self, w, h, L("voicepacks.btn.stop", "■ Stop"), false, true)
    end
    stopBtn.DoClick = function()
        VP.StopPreview()
    end

    local coverageBar = vgui.Create("DPanel", rightPane)
    coverageBar:Dock(TOP)
    coverageBar:SetTall(math.max(ScreenScale(11), 22))
    coverageBar:DockMargin(8, 0, 8, 4)
    coverageBar.Paint = function(self, w, h)
        local pack = VP.GetPack(selectedPackId)
        local isFem = IsValid(LocalPlayer()) and ThatPlyIsFemale and ThatPlyIsFemale(LocalPlayer()) or false
        local refPack = (pack and pack.IsDynamicGender) and VP.GetPack(isFem and "citizen_female" or "citizen_male") or pack
        local gc = refPack and refPack.GroupCounts or {chatter = 0, emotion = 0, tactical = 0, trauma = 0, organism = 0}

        local x = 0
        for _, grp in ipairs(VP.Groups) do
            local have = gc[grp.Id] or 0
            local total = VP.GroupTotals[grp.Id] or 0
            local text = L(grp.TitleKey, grp.Id) .. " " .. have .. "/" .. total
            surface.SetFont("ZCity_Tiny")
            local tw = surface.GetTextSize(text) + 14
            local col = have > 0 and Color(40, 82, 52, 215) or Color(48, 42, 42, 185)
            surface.SetDrawColor(col)
            surface.DrawRect(x, 0, tw, h)
            surface.SetDrawColor(have > 0 and clrOk or clrInsetBorder)
            surface.DrawRect(x, h - 2, tw, 2)
            draw.SimpleText(text, "ZCity_Tiny", x + tw * 0.5, (h - 2) * 0.5, have > 0 and color_white or clrDimText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            x = x + tw + 5
        end

        if pack and not VP.CanPlayerUsePack(LocalPlayer(), pack.Id) then
            local lockTxt = TruncateTextToWidth(L("voicepacks.locked_tactical", "Disabled by server ConVar"), "ZCity_Tiny", math.max(0, w - x - 8))
            if lockTxt ~= "" then
                draw.SimpleText(lockTxt, "ZCity_Tiny", w - 4, h * 0.5, clrDanger, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    local tabBar = vgui.Create("DPanel", rightPane)
    tabBar:Dock(TOP)
    tabBar:SetTall(math.max(ScreenScale(11), 22))
    tabBar:DockMargin(8, 0, 8, 4)
    tabBar.Paint = function() end

    local linesScroll = vgui.Create("DScrollPanel", rightPane)
    linesScroll:Dock(FILL)
    linesScroll:DockMargin(8, 0, 8, 8)
    StyleZScrollBar(linesScroll)

    local RebuildPackList
    local RebuildDetail

    equipBtn.Paint = function(self, w, h)
        local curGlobal = VP.SanitizePackId(VP.ClientConVars.Selected:GetString())
        if curGlobal == "" then curGlobal = "default" end

        local canUse = VP.CanPlayerUsePack(LocalPlayer(), selectedPackId)
        local isEquipped = (curGlobal == selectedPackId)

        local label = isEquipped and L("voicepacks.btn.active_global", "Active Global Voice Pack")
            or (canUse and L("voicepacks.btn.set_global", "Set as Global Default") or L("voicepacks.btn.server_locked", "Locked by Server"))

        PaintZFlatButton(self, w, h, label, isEquipped, not canUse)
    end

    equipBtn.DoClick = function()
        if not VP.CanPlayerUsePack(LocalPlayer(), selectedPackId) then
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy(L("voicepacks.locked_tactical", "Disabled by server ConVar"), NOTIFY_ERROR, 2.5)
            return
        end

        RunConsoleCommand("hg_voicepack_selected", selectedPackId)
        timer.Simple(0.05, function()
            VP.SyncToServer()
        end)
        surface.PlaySound("buttons/button14.wav")
        notification.AddLegacy(Lf("voicepacks.toast.equipped", "Global voice pack set to: {1}", VP.GetPackDisplayName(VP.GetPack(selectedPackId))), NOTIFY_GENERIC, 2.5)
        RebuildPackList()
    end

    local tabDefs = {
        {Id = "all", LabelKey = "voicepacks.tab.all", Fallback = "All"}
    }
    for _, grp in ipairs(VP.Groups) do
        tabDefs[#tabDefs + 1] = {Id = grp.Id, LabelKey = grp.TitleKey, Fallback = grp.Id}
    end

    local tabButtons = {}
    for _, tdef in ipairs(tabDefs) do
        local tb = vgui.Create("DButton", tabBar)
        tb:Dock(LEFT)
        tb:DockMargin(0, 0, 4, 0)
        surface.SetFont("ZCity_Tiny")
        local label = L(tdef.LabelKey, tdef.Fallback)
        tb:SetWide(math.max(ScreenScale(34), surface.GetTextSize(label) + ScreenScale(10)))
        tb:SetText("")
        tb.Paint = function(self, w, h)
            PaintZFlatButton(self, w, h, L(tdef.LabelKey, tdef.Fallback), activeGroupFilter == tdef.Id, false)
        end
        tb.DoClick = function()
            activeGroupFilter = tdef.Id
            surface.PlaySound("shitty/tap_depress.wav")
            RebuildDetail()
        end
        tabButtons[#tabButtons + 1] = {Btn = tb, Def = tdef}
    end

    tabBar.PerformLayout = function(self, w, h)
        local gap = 4
        local desired = {}
        local totalDesired = 0
        surface.SetFont("ZCity_Tiny")
        for i, entry in ipairs(tabButtons) do
            local label = L(entry.Def.LabelKey, entry.Def.Fallback)
            local dw = math.max(ScreenScale(32), surface.GetTextSize(label) + ScreenScale(10))
            desired[i] = dw
            totalDesired = totalDesired + dw
        end

        local avail = math.max(100, w - gap * (#tabButtons - 1))
        if totalDesired > avail then
            local scale = avail / totalDesired
            for i, entry in ipairs(tabButtons) do
                entry.Btn:SetWide(math.max(24, math.floor(desired[i] * scale)))
            end
        else
            for i, entry in ipairs(tabButtons) do
                entry.Btn:SetWide(desired[i])
            end
        end
    end

    RebuildPackList = function()
        packScroll:Clear()

        local curGlobal = VP.SanitizePackId(VP.ClientConVars.Selected:GetString())
        if curGlobal == "" then curGlobal = "default" end

        local q = string.lower(string.Trim(searchText))
        local ordered = VP.GetOrderedPacks()

        for _, pack in ipairs(ordered) do
            local name = VP.GetPackDisplayName(pack)
            local desc = VP.GetPackDisplayDesc(pack)

            if q ~= "" then
                local hay = string.lower(pack.Id .. " " .. name .. " " .. desc .. " " .. (pack.Author or ""))
                if not string.find(hay, q, 1, true) then
                    continue
                end
            end

            local isSel = (pack.Id == selectedPackId)
            local isGlobal = (pack.Id == curGlobal)
            local canUse = VP.CanPlayerUsePack(LocalPlayer(), pack.Id)
            local badgeText, badgeCol = GetSourceBadge(pack)

            local card = vgui.Create("DButton", packScroll)
            card:Dock(TOP)
            card:SetTall(ScreenScaleH(34))
            card:DockMargin(0, 0, 0, 4)
            card:SetText("")

            card.Paint = function(self, w, h)
                local bg = isSel and clrSelBg or (self:IsHovered() and clrRowHover or clrRow)
                surface.SetDrawColor(bg)
                surface.DrawRect(0, 0, w, h)
                surface.SetDrawColor(isSel and clrCrimsonBorder or clrRowBevel)
                surface.DrawRect(0, h - 3, w, 3)

                draw.SimpleText(name, "ZCity_Tiny", 8, 6, canUse and color_white or clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                surface.SetFont("ZCity_Tiny")
                local bw = surface.GetTextSize(badgeText) + 10
                surface.SetDrawColor(badgeCol)
                surface.DrawRect(8, h - 18, bw, 12)
                draw.SimpleText(badgeText, "ZCity_Tiny", 8 + bw * 0.5, h - 12, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                local metaText = pack.IsDynamicGender and L("voicepacks.meta.auto_gender", "Auto M/F") or Lf("voicepacks.meta.lines", "{1} lines", pack.TotalCount or 0)
                if isGlobal then
                    metaText = "★ " .. metaText
                elseif not canUse then
                    metaText = "LOCKED"
                end

                draw.SimpleText(metaText, "ZCity_Tiny", w - 8, h - 12, isGlobal and clrWarn or (canUse and clrSubText or clrDanger), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

            card.DoClick = function()
                selectedPackId = pack.Id
                surface.PlaySound("shitty/tap_depress.wav")
                RebuildPackList()
                RebuildDetail()
            end
        end
    end

    RebuildDetail = function()
        linesScroll:Clear()

        local pack = VP.GetPack(selectedPackId)
        if not pack then return end

        local isFem = IsValid(LocalPlayer()) and ThatPlyIsFemale and ThatPlyIsFemale(LocalPlayer()) or false
        local slotsData = VP.GetPreviewSlots(selectedPackId, isFem)

        for _, slot in ipairs(VP.Slots) do
            if activeGroupFilter ~= "all" and slot.Group ~= activeGroupFilter then
                continue
            end

            local list = slotsData[slot.Id] or {}
            local count = #list

            local sec = vgui.Create("DPanel", linesScroll)
            sec:Dock(TOP)
            sec:DockMargin(0, 0, 0, 5)
            sec:SetTall(math.max(ScreenScale(13), 24))
            local btnW = ScreenScale(26)
            sec.Paint = function(self, w, h)
                surface.SetDrawColor(count > 0 and clrHeader or Color(38, 34, 34, 155))
                surface.DrawRect(0, 0, w, h)
                surface.SetDrawColor(count > 0 and clrCrimsonBorder or clrRowBevel)
                surface.DrawRect(0, h - 2, w, 2)

                surface.SetFont("ZCity_Tiny")
                local title = L(slot.TitleKey, slot.Id) .. "  [" .. slot.Id .. "/]  (" .. count .. ")"
                local descRightX = (count > 0) and (w - btnW - 14) or (w - 8)
                local maxTitleW = math.max(40, descRightX - 12)
                local drawTitle = TruncateTextToWidth(title, "ZCity_Tiny", maxTitleW)
                draw.SimpleText(drawTitle, "ZCity_Tiny", 8, (h - 2) * 0.5, count > 0 and color_white or clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local titleW = surface.GetTextSize(drawTitle)
                local maxDescW = descRightX - (18 + titleW)
                if maxDescW > 36 then
                    local descText = TruncateTextToWidth(L(slot.DescKey, ""), "ZCity_Tiny", maxDescW)
                    if descText ~= "" then
                        draw.SimpleText(descText, "ZCity_Tiny", descRightX, (h - 2) * 0.5, clrSubText, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                    end
                end
            end

            if count > 0 then
                local randSlotBtn = vgui.Create("DButton", sec)
                randSlotBtn:Dock(RIGHT)
                randSlotBtn:SetWide(btnW)
                randSlotBtn:DockMargin(4, 2, 4, 4)
                randSlotBtn:SetText("")
                randSlotBtn.Paint = function(self, w, h)
                    PaintZFlatButton(self, w, h, "▶", false, false)
                end
                randSlotBtn.DoClick = function()
                    VP.PreviewSound(list[math.random(#list)], nil, selectedPackId)
                end

                local showMax = math.min(count, 24)
                for i = 1, showMax do
                    local sndPath = list[i]
                    local row = vgui.Create("DPanel", linesScroll)
                    row:Dock(TOP)
                    row:SetTall(math.max(ScreenScale(10), 19))
                    row:DockMargin(10, 0, 0, 2)
                    row.Paint = function(self, w, h)
                        surface.SetDrawColor(clrRow)
                        surface.DrawRect(0, 0, w, h)
                        draw.SimpleText(sndPath, "ZCity_Tiny", 8, h * 0.5, clrSubText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    end

                    local pbtn = vgui.Create("DButton", row)
                    pbtn:Dock(RIGHT)
                    pbtn:SetWide(ScreenScale(24))
                    pbtn:DockMargin(4, 2, 4, 2)
                    pbtn:SetText("")
                    pbtn.Paint = function(self, w, h)
                        PaintZFlatButton(self, w, h, "▶", false, false)
                    end
                    pbtn.DoClick = function()
                        VP.PreviewSound(sndPath, nil, selectedPackId)
                    end
                end

                if count > showMax then
                    local moreLbl = vgui.Create("DPanel", linesScroll)
                    moreLbl:Dock(TOP)
                    moreLbl:SetTall(math.max(ScreenScaleH(14), tinyH + 4))
                    moreLbl:DockMargin(10, 0, 0, 2)
                    moreLbl.Paint = function(self, w, h)
                        draw.SimpleText(Lf("voicepacks.more_lines", "... +{1} more audio files", count - showMax), "ZCity_Tiny", 8, h * 0.5, clrDimText, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    end
                end
            end
        end
    end

    searchEntry.OnValueChange = function(self, val)
        searchText = val or ""
        RebuildPackList()
    end

    rescanBtn.DoClick = function()
        local count = VP.ScanAllDirectories()
        surface.PlaySound("buttons/button14.wav")
        notification.AddLegacy(Lf("voicepacks.toast.rescanned", "Rescanned voice packs ({1} workshop packs found).", count), NOTIFY_GENERIC, 2.5)
        RefreshOrgFallbackCombo()
        RebuildPackList()
        RebuildDetail()
    end

    RebuildPackList()
    RebuildDetail()
end

function VP.OpenStandaloneWindow()
    local frame = vgui.Create("ZFrame")
    frame:SetSize(math.min(ScrW() * 0.88, ScreenScale(520)), math.min(ScrH() * 0.86, ScreenScaleH(410)))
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

    hg.DrawVoicePacksMenu(frame, true)
end

concommand.Add("hg_voicepacks", function()
    VP.OpenStandaloneWindow()
end)

concommand.Add("hg_voicepacks_rescan", function()
    local count = VP.ScanAllDirectories()
    print("[VoicePacks] Rescanned directories. Found " .. tostring(count) .. " external voice packs.")
end)
