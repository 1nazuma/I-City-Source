hg.Appearance = hg.Appearance or {}
local APmodule = hg.Appearance
local PANEL = {}

local colors = {}
colors.secondary = Color(25,25,35,195)
colors.mainText = Color(255,255,255,255)
colors.secondaryText = Color(45,45,45,125)
colors.selectionBG = Color(20,130,25,225)
colors.highlightText = Color(120,35,35)
colors.presetBG = Color(35,35,45,220)
colors.presetBorder = Color(80,80,100,255)
colors.presetHover = Color(50,50,65,240)
colors.scrollbarBG = Color(20,20,30,200)
colors.scrollbarGrip = Color(70,70,90,255)
colors.scrollbarGripHover = Color(100,100,130,255)
colors.scrollbarBorder = Color(100,100,120,200)
colors.previewBorder = Color(255,200,50,255)

local presetsDir = "zcity/appearances/presets/"

local function SavePreset(strName, tblAppearance)
    file.CreateDir(presetsDir)
    file.Write(presetsDir .. strName .. ".json", util.TableToJSON(tblAppearance, true))
end

local function LoadPreset(strName)
    if not file.Exists(presetsDir .. strName .. ".json", "DATA") then return nil end
    return util.JSONToTable(file.Read(presetsDir .. strName .. ".json", "DATA"))
end

local function GetPresetList()
    file.CreateDir(presetsDir)
    local files = file.Find(presetsDir .. "*.json", "DATA")
    local presets = {}
    for _, f in ipairs(files or {}) do
        table.insert(presets, string.StripExtension(f))
    end
    return presets
end

local function DeletePreset(strName)
    if file.Exists(presetsDir .. strName .. ".json", "DATA") then
        file.Delete(presetsDir .. strName .. ".json")
        return true
    end
    return false
end

hg.Appearance.SavePreset = SavePreset
hg.Appearance.LoadPreset = LoadPreset
hg.Appearance.GetPresetList = GetPresetList
hg.Appearance.DeletePreset = DeletePreset

local modelsPrecached = false
local function PrecacheAccessoryModels()
    if modelsPrecached then return end
    modelsPrecached = true
    
    timer.Simple(0.1, function()
        if APmodule.PlayerModels then
            for _, sexModels in SortedPairs(APmodule.PlayerModels) do
                for _, modelData in SortedPairs(sexModels) do
                    if modelData.mdl then
                        util.PrecacheModel(modelData.mdl)
                    end
                end
            end
        end
        
        if hg.Accessories then
            for _, accessory in SortedPairs(hg.Accessories) do
                if accessory.model then
                    util.PrecacheModel(accessory.model)
                end
            end
        end
    end)
end


hook.Add("InitPostEntity", "HG_PrecacheAppearanceModels", function()
    timer.Simple(5, PrecacheAccessoryModels)
end)

hg.Appearance.PrecacheModels = PrecacheAccessoryModels


local function CreateStyledScrollPanel(parent)
    local scroll = vgui.Create("DScrollPanel", parent)
    
    local sbar = scroll:GetVBar()
    sbar:SetWide(ScreenScale(4))
    sbar:SetHideButtons(true)
    
    function sbar:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, colors.scrollbarBG)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    
    function sbar.btnGrip:Paint(w, h)
        local col = self:IsHovered() and colors.scrollbarGripHover or colors.scrollbarGrip
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, col)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(2, 2, w - 4, h - 4, 1)
    end
    
    return scroll
end

local clr_ico, clr_menu = Color(30, 30, 40, 255), Color(15, 15, 20, 250)
local function CreateStyledAccessoryMenu(parent, title)
    local menu = vgui.Create("DFrame")
    menu:SetTitle(title or "")
    menu:SetSize(ScreenScale(90), ScreenScale(140))
    local cx,cy = input.GetCursorPos()
    menu:SetPos(cx,cy)
    menu:MakePopup()
    menu:SetDraggable(false)
    menu:ShowCloseButton(false)
    
    menu.CurrentPreviewIcon = nil  
    
    function menu:Paint(w, h)
        draw.RoundedBox(8, 0, 0, w, h, clr_menu)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        draw.RoundedBoxEx(8, 0, 0, w, ScreenScale(10), colors.secondary, true, true, false, false)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawLine(0, ScreenScale(10), w, ScreenScale(10))
    end

    local scroll = CreateStyledScrollPanel(menu)
    scroll:Dock(FILL)
    scroll:DockMargin(ScreenScale(2), ScreenScale(2), ScreenScale(2), ScreenScale(2))

    local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20
    local searchEntry = vgui.Create("DTextEntry", menu)
    searchEntry:Dock(TOP)
    searchEntry:SetTall(math.max(ScreenScale(11), tinyH + 8))
    searchEntry:DockMargin(ScreenScale(2), ScreenScale(11), ScreenScale(2), ScreenScale(1))
    searchEntry:SetPlaceholderText((hg.Lang and hg.Lang.Exists("appearance.search")) and hg.L("appearance.search") or "Search...")
    searchEntry:SetUpdateOnType(true)
    searchEntry:SetFont("ZCity_Tiny")
    searchEntry.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 26, 240))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        self:DrawTextEntryText(colors.mainText, colors.selectionBG, colors.mainText)
    end

    local iconLayout = vgui.Create("DIconLayout", scroll)
    iconLayout:Dock(TOP)
    iconLayout:SetSpaceX(ScreenScale(2))
    iconLayout:SetSpaceY(ScreenScale(2))

    menu.IconLayout = iconLayout
    menu.ScrollPanel = scroll

    searchEntry.OnValueChange = function(_, val)
        local q = string.lower(string.Trim(val or ""))
        for _, child in ipairs(iconLayout:GetChildren()) do
            if not IsValid(child) then continue end
            if child.Accessor == "none" or q == "" then
                child:SetVisible(true)
            else
                local hay = string.lower(tostring(child.SearchLabel or child.Accessor or ""))
                child:SetVisible(string.find(hay, q, 1, true) ~= nil)
            end
        end
        iconLayout:Layout()
    end

    function menu:AddAccessoryIcon(model, accessorKey, accessoryData, onSelect, onRightClick, isPreview)
        local ico = vgui.Create("DPanel", self.IconLayout)
        local icoSize = ScreenScale(36)
        ico:SetSize(icoSize, icoSize)
        ico.Accessor = accessorKey
        ico.SearchLabel = (accessoryData and accessoryData.name or "") .. " " .. tostring(accessorKey)
        ico.bIsHovered = false
        ico.IsPreviewing = false

        local spawnIcon = vgui.Create( "DModelPanel", ico )
        spawnIcon:Dock(FILL)
        spawnIcon:DockMargin(2,2,2,2)
        spawnIcon:SetModel(model or "models/error.mdl")
        spawnIcon:SetTooltip(string.NiceName(accessoryData and accessoryData.name or accessorKey))
        spawnIcon:SetFOV(15)
        spawnIcon:SetLookAt( accessoryData.vpos or Vector(0,0,0) )
        function spawnIcon:PreDrawModel(ent)
            if accessoryData.bSetColor then
                local colorDraw = accessoryData.vecColorOveride or ( lply.GetPlayerColor and lply:GetPlayerColor() or lply:GetNWVector("PlayerColor",Vector(1,1,1)) )
                render.SetColorModulation( colorDraw[1],colorDraw[2],colorDraw[3] )
            end
        end

        function spawnIcon:PostDrawModel(ent)
            if accessoryData.bSetColor then
                render.SetColorModulation( 1, 1, 1 )
            end
        end
        timer.Simple(0, function()
            if not IsValid(spawnIcon) or not IsValid(spawnIcon.Entity) then return end

            spawnIcon.Entity:SetSkin((isfunction(accessoryData.skin) and accessoryData.skin()) or (accessoryData.skin or 0))
            spawnIcon.Entity:SetBodyGroups(accessoryData.bodygroups or "0000000")
            if accessoryData.SubMat then
                spawnIcon.Entity:SetSubMaterial(0, accessoryData.SubMat)
            end
        end)

        function spawnIcon:DoClick()
            if onSelect then onSelect(accessorKey) end
            surface.PlaySound("player/clothes_generic_foley_0"..math.random(5)..".wav")
            menu:Close()
        end
        
        function spawnIcon:Think()
            if onRightClick and self:IsHovered() then
                ico.IsPreviewing = true

                if ico.IsPreviewing then
                    menu.CurrentPreviewIcon = ico
                else
                    menu.CurrentPreviewIcon = nil
                end

                onRightClick(accessorKey, ico.IsPreviewing)
            end
        end

        function ico:Paint(w, h)
            draw.RoundedBox(4, 0, 0, w, h, clr_ico)
        end

        function ico:Think()
            self.bIsHovered = vgui.GetHoveredPanel() == self or vgui.GetHoveredPanel() == spawnIcon
        end

        return ico
    end
    
    function menu:AddNoneOption(onSelect)
        local ico = vgui.Create("DPanel", self.IconLayout)
        local icoSize = ScreenScale(36)
        ico:SetSize(icoSize, icoSize)
        ico.Accessor = "none"
        ico.bIsHovered = false
        
        function ico:Paint(w, h)
            local borderCol = self.bIsHovered and colors.scrollbarGripHover or colors.scrollbarBorder
            draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 40, 255))
            surface.SetDrawColor(borderCol)
            surface.DrawOutlinedRect(0, 0, w, h, 1)
            
            surface.SetDrawColor(colors.highlightText)
            local margin = ScreenScale(8)
            surface.DrawLine(margin, margin, w - margin, h - margin)
            surface.DrawLine(w - margin, margin, margin, h - margin)
            
            draw.SimpleText((hg.Lang and hg.Lang.Exists("appearance.none")) and hg.L("appearance.none") or "None", "DermaDefault", w/2, h - ScreenScale(4), colors.mainText, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
        end
        
        function ico:Think()
            self.bIsHovered = vgui.GetHoveredPanel() == self
        end
        
        function ico:OnMousePressed(mc)
            if mc == MOUSE_LEFT then
                if onSelect then onSelect("none") end
                surface.PlaySound("player/clothes_generic_foley_0"..math.random(5)..".wav")
                menu:Close()
            end
        end
        
        function ico:OnCursorEntered()
            self:SetCursor("hand")
        end
        
        return ico
    end
    
    return menu
end

function PANEL:SetAppearance( tAppearacne )
    self.AppearanceTable = tAppearacne
end

function PANEL:CallbackAppearance()

end

function PANEL:First( ply )
    self:SetY(self:GetY() + self:GetTall())
    self:MoveTo(self:GetX(), self:GetY() - self:GetTall(), 0.4, 0, 0.2, function() end)
    self:AlphaTo( 255, 0.2, 0.1, nil )

    if self.PostInit then
        self:PostInit()
    end
end

local sizeX, sizeY = ScrW() * 1, ScrH() * 1

local xbars = 17
local ybars = 30

local xbars2 = 0
local ybars2 = 0

local gradient_d = Material("vgui/gradient-d")
local gradient_u = Material("vgui/gradient-u")
local gradient_l = Material("vgui/gradient-l")
local gradient_r = Material("vgui/gradient-r")

local sw, sh = ScrW(), ScrH()

function PANEL:Paint(w,h)


    surface.SetDrawColor(28,28,28,255)
    surface.DrawRect(0, 0, w, h)

    surface.SetDrawColor(107, 107, 107,20)

    for i = 1, (ybars + 1) do
        surface.DrawRect((sw / ybars) * i - (CurTime() * 30 % (sw / ybars)), 0, ScreenScale(1), sh)
    end

    for i = 1, (xbars + 1) do
        surface.DrawRect(0, (sh / xbars) * (i - 1) + (CurTime() * 30 % (sh / xbars)), sw, ScreenScale(1))
    end

    local border_size = 5
    surface.SetDrawColor(0, 0, 0)
    surface.SetMaterial(gradient_l)
    surface.DrawTexturedRect(0, 0, border_size, sh)
end

function PANEL:PostInit()
    local main = self
    local accessoryMenus = {}
    local activeDermaMenus = {}
    local function CloseAllAccessoryMenus()
        for _, menu in ipairs(accessoryMenus) do
            if IsValid(menu) then menu:Close() end
        end
        accessoryMenus = {}

        for _, dmenu in ipairs(activeDermaMenus) do
            if IsValid(dmenu) then dmenu:Remove() end
        end
        activeDermaMenus = {}
    end

    self:SetBorder(false)
    self:SetDraggable(false)
    self.modelPosID = "All"

    self.AppearanceTable = self.AppearanceTable or hg.Appearance.LoadAppearanceFile(hg.Appearance.SelectedAppearance:GetString()) or APmodule.GetRandomAppearance()

    local tMdl = APmodule.PlayerModels[1][self.AppearanceTable.AModel] or APmodule.PlayerModels[2][self.AppearanceTable.AModel]
    --print(tMdl.mdl)
    local viewer = vgui.Create( "DModelPanel", self )
    viewer:SetSize(sizeX / 2.6,sizeY)
    viewer:SetModel( util.IsValidModel( tostring(tMdl.mdl) ) and tostring(tMdl.mdl) or "models/player/group01/female_01.mdl" )
    viewer:SetFOV( 75 )
    viewer:SetLookAng( Angle( 11, 180, 0 ) )
    viewer:SetCamPos( Vector( 100, 0, 55 ) )
    viewer:SetDirectionalLight(BOX_RIGHT, Color(255, 0, 0))
    viewer:SetDirectionalLight(BOX_LEFT, Color(125, 155, 255))
    viewer:SetDirectionalLight(BOX_FRONT, Color(160, 160, 160))
    viewer:SetDirectionalLight(BOX_BACK, Color(0, 0, 0))
    viewer:SetDirectionalLight(BOX_TOP, Color(255, 255, 255))
    viewer:SetDirectionalLight(BOX_BOTTOM, Color(0, 0, 0))
    viewer:Dock(FILL)
    viewer:SetAmbientLight(Color(255, 0, 0, 255))

    function viewer:OnMouseWheeled(delta)
        self.ZoomFOVOffset = math.Clamp((self.ZoomFOVOffset or 0) - delta * 4, -22, 18)
    end
    function viewer:OnMousePressed(mc)
        if mc == MOUSE_LEFT then
            self._draggingRotate = true
            self._dragStartX = gui.MouseX()
            self._dragStartYaw = self.CustomYawOffset or 0
        elseif mc == MOUSE_RIGHT then
            self._draggingPan = true
            self._dragStartY = gui.MouseY()
            self._dragStartZ = self.CustomZOffset or 0
        end
    end
    function viewer:OnMouseReleased(mc)
        if mc == MOUSE_LEFT then
            self._draggingRotate = false
        elseif mc == MOUSE_RIGHT then
            self._draggingPan = false
        end
    end
    local offsets = {
        ["All"] = 1,
        ["Head"] = 1.15,
        ["Face"] = 1.1,
        ["Torso"] = 0.9,
        ["Legs"] = 0.4,
        ["Boots"] = 0.1,
        ["Hands"] = 0.5
    }
    function viewer:Think()
        if not IsValid(main) then return end

        if self._draggingRotate then
            if input.IsMouseDown(MOUSE_LEFT) then
                local dx = gui.MouseX() - (self._dragStartX or gui.MouseX())
                self.CustomYawOffset = (self._dragStartYaw or 0) + dx * 0.45
            else
                self._draggingRotate = false
            end
        end

        if self._draggingPan then
            if input.IsMouseDown(MOUSE_RIGHT) then
                local dy = gui.MouseY() - (self._dragStartY or gui.MouseY())
                self.CustomZOffset = math.Clamp((self._dragStartZ or 0) + dy * 0.12, -32, 22)
            else
                self._draggingPan = false
            end
        end

        local baseFOV = main.modelPosID == "All" and 75 or 35
        local targetFOV = math.Clamp(baseFOV + (self.ZoomFOVOffset or 0), 18, 82)
        self.SmoothFOV = LerpFT(0.08, self.SmoothFOV or self:GetFOV(), targetFOV)
        self.LookAngles = LerpFT(0.05, self.LookAngles or 11, main.modelPosID == "All" and 11 or 0)
        self:SetFOV( self.SmoothFOV )
        self:SetLookAng( Angle( self.LookAngles, 180, 0 ) )

        self.OffsetY = LerpFT(0.1,self.OffsetY or 0,offsets[main.modelPosID] or 1)
    end
    local funpos1x
    local funpos3x
    local activeTab = (self.AppearanceTable.AUseCustomModel == true) and "custom" or "zcity"
    local previewingCustomNow = false
    local zcFloatingButtons = {}
    local customLeftPanel, customRightPanel
    local RefreshCustomUIState, RebuildCustomModelControls, SetActiveTab
    local lastCustomModelBuilt = nil
    local isUpdatingCustomUI = false

    local function EnsureCustomFields(tbl)
        if not istable(tbl) then return end
        if tbl.AUseCustomModel == nil then tbl.AUseCustomModel = false end
        if not isstring(tbl.ACustomModel) then tbl.ACustomModel = "" end
        if tbl.ACustomSkin == nil then tbl.ACustomSkin = 0 end
        if not isstring(tbl.ACustomBodygroups) then tbl.ACustomBodygroups = "" end
        if tbl.ACustomSex == nil then tbl.ACustomSex = 0 end
        if tbl.ACustomAccessories == nil then tbl.ACustomAccessories = false end
    end

    EnsureCustomFields(self.AppearanceTable)

    local function ApplyPreviewBodygroups(ent, bgStr)
        if not IsValid(ent) then return end
        local str = isstring(bgStr) and bgStr or ""
        for _, bg in ipairs(ent:GetBodyGroups() or {}) do
            local idx = bg.id
            local ch = tonumber(string.sub(str, idx + 1, idx + 1)) or 0
            local maxVal = math.max(0, (bg.num or 1) - 1)
            ent:SetBodygroup(idx, math.Clamp(math.floor(ch), 0, maxVal))
        end
    end

    local function SetCustomBodygroupDigit(tbl, bgId, newVal)
        local maxIdx = math.max(bgId + 1, #(tbl.ACustomBodygroups or ""))
        local digits = {}
        for i = 1, maxIdx do
            local ch = string.sub(tbl.ACustomBodygroups or "", i, i)
            digits[i] = (ch ~= "" and tonumber(ch)) and ch or "0"
        end
        digits[bgId + 1] = tostring(math.Clamp(math.floor(newVal), 0, 9))
        tbl.ACustomBodygroups = table.concat(digits)
    end

    local function PickPreviewIdleSequence(ent)
        for _, seqName in ipairs({"idle_all_01", "idle_suitcase", "idle_subtle", "idle"}) do
            local seq = ent:LookupSequence(seqName)
            if seq and seq > 0 then
                return seq
            end
        end
        return 0
    end

    local function ApL(key, fallback)
        if hg.Lang and hg.Lang.Exists(key) then
            return hg.Lang.Get(key)
        end
        return fallback or key
    end

    function viewer:LayoutEntity( Entity )
        if not IsValid(main) or not main.AppearanceTable then return end

        local hasOpenPopup = false
        for _, m in ipairs(accessoryMenus) do
            if IsValid(m) then hasOpenPopup = true break end
        end

        local lookX, lookY = 0, 0
        if not hasOpenPopup and not self._draggingRotate then
            lookX, lookY = input.GetCursorPos()
            lookX = lookX / sizeX - 0.5
            lookY = lookY / sizeY - 0.5
        end

        local targetYaw = (self.Rotate and -179 or 0) + (self.CustomYawOffset or 0) - lookX * 35
        Entity.Angles = Entity.Angles or Angle(0,0,0)
        Entity.Angles = LerpAngle(FrameTime() * 8, Entity.Angles, Angle(lookY * 2, targetYaw, 0))
        local tbl = main.AppearanceTable
        EnsureCustomFields(tbl)

        local hasValidCustom = tbl.ACustomModel ~= ""
            and ((APmodule.IsCustomModelFileAvailable and APmodule.IsCustomModelFileAvailable(tbl.ACustomModel)) or util.IsValidModel(tbl.ACustomModel))
        previewingCustomNow = hasValidCustom and ((activeTab == "custom") or tbl.AUseCustomModel == true)

        Entity:SetNWVector("PlayerColor",Vector(tbl.AColor.r / 255, tbl.AColor.g / 255, tbl.AColor.b / 255))
        Entity:SetAngles(Entity.Angles)
        self:SetCamPos( Vector( 100, 0, math.Clamp(55 * (self.OffsetY or 1) + (self.CustomZOffset or 0), 8, 78) ) )

        if previewingCustomNow then
            if Entity:GetModel() ~= tbl.ACustomModel then
                util.PrecacheModel(tbl.ACustomModel)
                Entity:SetModel(tbl.ACustomModel)
                self:SetModel(tbl.ACustomModel)
                lastCustomModelBuilt = nil
            end

            Entity:SetSequence(PickPreviewIdleSequence(Entity))
            Entity:SetSubMaterial()
            local maxSkin = math.max(0, (Entity:SkinCount() or 1) - 1)
            Entity:SetSkin(math.Clamp(math.floor(tonumber(tbl.ACustomSkin) or 0), 0, maxSkin))
            ApplyPreviewBodygroups(Entity, tbl.ACustomBodygroups)

            if lastCustomModelBuilt ~= tbl.ACustomModel then
                lastCustomModelBuilt = tbl.ACustomModel
                if RebuildCustomModelControls then
                    RebuildCustomModelControls(Entity)
                end
            end

            if IsValid(Entity) and Entity:LookupBone("ValveBiped.Bip01_Head1") then
                funpos1x = lookX * 25
                funpos3x = -lookX * 75
            end
            return
        end

        Entity:SetSequence(Entity:LookupSequence("idle_suitcase"))
        Entity:SetSubMaterial()
        tMdl = APmodule.PlayerModels[1][tbl.AModel] or APmodule.PlayerModels[2][tbl.AModel]
        if not tMdl then return end

        if Entity:GetModel() ~= tMdl.mdl then
            Entity:SetModel(tMdl.mdl)
            self:SetModel(tMdl.mdl)
            tbl.AFacemap = "Default"
        end

        local mats = Entity:GetMaterials()
        local clothesTbl = tbl.AClothes or {}
        for k, v in SortedPairs(tMdl.submatSlots or {}) do
            local slot = 1
            for i = 1, #mats do
                if mats[i] == v then slot = i-1 break end
            end
            Entity:SetSubMaterial(slot, hg.Appearance.Clothes[tMdl.sex and 2 or 1][clothesTbl[k]] or hg.Appearance.Clothes[tMdl.sex and 2 or 1]["normal"] )
            Entity:SetNWString("Colthes" .. k,clothesTbl[k])
        end
        for i = 1, #mats do
            if hg.Appearance.FacemapsSlots[mats[i]] and hg.Appearance.FacemapsSlots[mats[i]][tbl.AFacemap] then
                Entity:SetSubMaterial(i - 1, hg.Appearance.FacemapsSlots[mats[i]][tbl.AFacemap])
            end
        end
        local bodygroups = Entity:GetBodyGroups()
        tbl.ABodygroups = tbl.ABodygroups or {}
        local sexIdx = tMdl.sex and 2 or 1
        for k, v in SortedPairs(bodygroups) do
            local chosen = tbl.ABodygroups[v.name]
            local bgCat = chosen and hg.Appearance.Bodygroups and hg.Appearance.Bodygroups[v.name]
            local bgSex = bgCat and bgCat[sexIdx]
            local bgEntry = bgSex and bgSex[chosen]
            if not bgEntry then continue end

            for i = 0, #v.submodels do
                local b = v.submodels[i]
                if bgEntry[1] ~= b then continue end
                Entity:SetBodygroup(k - 1, i)
            end
        end

        if IsValid(Entity) and Entity:LookupBone("ValveBiped.Bip01_Head1") then
            funpos1x = lookX * 25
            funpos3x = -lookX * 75
        end
    end

    function viewer:PostDrawModel(Entity)
        if not IsValid(main) or not main.AppearanceTable then return end

        local tbl = main.AppearanceTable
        if previewingCustomNow and not tbl.ACustomAccessories then
            Entity:SetupBones()
            return
        end

        tbl.AAttachments = tbl.AAttachments or {}
        Entity.PredictedAccessories = tbl.AAttachments
        for k,attach in ipairs(tbl.AAttachments) do
            DrawAccesories(Entity, Entity, attach, hg.Accessories[attach],false,true)
        end
        Entity:SetupBones()
    end

    function viewer.Entity:GetPlayerColor() return end

    function viewer:PaintOver(w,h)
        --surface.SetDrawColor(colors.highlightText)
        --surface.DrawOutlinedRect(0,0,w,h,1)
    end

    local topModeBar = vgui.Create("DPanel", viewer)
    topModeBar:Dock(TOP)
    topModeBar:DockMargin(ScreenScale(100), ScreenScale(4), ScreenScale(100), ScreenScale(2))
    topModeBar:SetTall(math.max(ScreenScale(15), 26))
    function topModeBar:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(18, 18, 24, 225))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local tabZCityBtn = vgui.Create("DButton", topModeBar)
    tabZCityBtn:Dock(LEFT)
    tabZCityBtn:SetFont("ZCity_Tiny")
    tabZCityBtn:SetText(ApL("appearance.tab.zcity", "Z-City Character"))
    tabZCityBtn:SetTextColor(colors.mainText)
    function tabZCityBtn:Paint(w, h)
        local isSel = (activeTab == "zcity")
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, isSel and Color(155, 0, 0, 215) or (self:IsHovered() and Color(50, 50, 65, 220) or Color(30, 30, 40, 180)))
    end
    function tabZCityBtn:DoClick()
        if SetActiveTab then SetActiveTab("zcity") end
        surface.PlaySound("shitty/tap_depress.wav")
    end

    local tabCustomBtn = vgui.Create("DButton", topModeBar)
    tabCustomBtn:Dock(RIGHT)
    tabCustomBtn:SetFont("ZCity_Tiny")
    tabCustomBtn:SetText(ApL("appearance.tab.custom", "Custom Model"))
    tabCustomBtn:SetTextColor(colors.mainText)
    function tabCustomBtn:Paint(w, h)
        local isSel = (activeTab == "custom")
        draw.RoundedBox(4, 2, 2, w - 4, h - 4, isSel and Color(155, 0, 0, 215) or (self:IsHovered() and Color(50, 50, 65, 220) or Color(30, 30, 40, 180)))
    end
    function tabCustomBtn:DoClick()
        if SetActiveTab then SetActiveTab("custom") end
        surface.PlaySound("shitty/tap_depress.wav")
    end

    function topModeBar:PerformLayout(w, h)
        local half = math.floor(w * 0.5)
        tabZCityBtn:SetWide(half)
        tabCustomBtn:SetWide(w - half)
    end

    local upPanel = vgui.Create("DPanel",viewer)
    upPanel:Dock(TOP)
    upPanel:DockMargin(ScreenScale(100),0,ScreenScale(100),0)
    upPanel:SetSize(1,ScreenScale(15))
    function upPanel:Paint(w,h)
        draw.RoundedBox(0,0,0,w,h,colors.secondary)
    end

    local modelSelector = vgui.Create( "DComboBox", upPanel )
    modelSelector:SetSize(ScreenScale(164),ScreenScale(15))
    modelSelector:SetFont("ZCity_Tiny")
    modelSelector:SetText(main.AppearanceTable.AModel)
    modelSelector:Dock(FILL)
    modelSelector:SetContentAlignment(5)
    function modelSelector:OnSelect(i,str)
        if not IsValid(main) or not main.AppearanceTable then return end

        main.AppearanceTable.AModel = str
    end

    for k, v in SortedPairs(APmodule.PlayerModels[1]) do
        modelSelector:AddChoice(k)
    end

    for k, v in SortedPairs(APmodule.PlayerModels[2]) do
        modelSelector:AddChoice(k)
    end

    -- Main bottom container
    local bottomContainer = vgui.Create("DPanel", viewer)
    bottomContainer:Dock(BOTTOM)
    bottomContainer:SetSize(1, ScreenScale(68))
    bottomContainer:DockMargin(ScreenScale(50), 0, ScreenScale(50), ScreenScale(8))
    function bottomContainer:Paint(w, h) end

    -- Optional per-preset Voice Pack binding row
    local voicePackBar = vgui.Create("DPanel", bottomContainer)
    voicePackBar:Dock(BOTTOM)
    voicePackBar:SetSize(1, ScreenScale(15))
    voicePackBar:DockMargin(ScreenScale(60), 0, ScreenScale(60), ScreenScale(4))
    function voicePackBar:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 26, 220))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local vpLabel = vgui.Create("DLabel", voicePackBar)
    vpLabel:Dock(LEFT)
    vpLabel:SetWide(ScreenScale(42))
    vpLabel:DockMargin(ScreenScale(4), 0, ScreenScale(2), 0)
    vpLabel:SetFont("ZCity_Tiny")
    vpLabel:SetTextColor(colors.mainText)
    vpLabel:SetContentAlignment(4)
    vpLabel:SetText((hg.Lang and hg.Lang.Exists("appearance.voicepack")) and hg.L("appearance.voicepack") or "Voice:")

    local vpOpenStudioBtn = vgui.Create("DButton", voicePackBar)
    vpOpenStudioBtn:Dock(RIGHT)
    vpOpenStudioBtn:SetWide(ScreenScale(36))
    vpOpenStudioBtn:SetFont("ZCity_Tiny")
    vpOpenStudioBtn:SetText((hg.Lang and hg.Lang.Exists("appearance.voicepack_studio")) and hg.L("appearance.voicepack_studio") or "Studio")
    vpOpenStudioBtn:SetTextColor(colors.mainText)
    function vpOpenStudioBtn:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(60, 60, 80, 240) or colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    function vpOpenStudioBtn:DoClick()
        if hg.VoicePacks and hg.VoicePacks.OpenStandaloneWindow then
            hg.VoicePacks.OpenStandaloneWindow()
        else
            RunConsoleCommand("hg_voicepacks")
        end
    end

    local vpPreviewBtn = vgui.Create("DButton", voicePackBar)
    vpPreviewBtn:Dock(RIGHT)
    vpPreviewBtn:SetWide(ScreenScale(18))
    vpPreviewBtn:DockMargin(ScreenScale(2), 0, ScreenScale(2), 0)
    vpPreviewBtn:SetFont("ZCity_Tiny")
    vpPreviewBtn:SetText("▶")
    vpPreviewBtn:SetTextColor(colors.mainText)
    function vpPreviewBtn:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(50, 120, 70, 235) or Color(34, 60, 42, 220))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    function vpPreviewBtn:DoClick()
        if not IsValid(main) or not main.AppearanceTable or not hg.VoicePacks then return end

        local chosen = main.AppearanceTable.AVoicePack or ""
        if chosen == "" then
            local cvar = GetConVar("hg_voicepack_selected")
            chosen = cvar and cvar:GetString() or "default"
        end

        local isFem = false
        if main.AppearanceTable.AUseCustomModel and main.AppearanceTable.ACustomModel ~= "" then
            local sx = math.floor(tonumber(main.AppearanceTable.ACustomSex) or 0)
            if sx == 2 then
                isFem = true
            elseif sx == 1 then
                isFem = false
            elseif APmodule.GuessModelFemale then
                isFem = APmodule.GuessModelFemale(main.AppearanceTable.ACustomModel)
            end
        else
            local appMdl = APmodule.PlayerModels[1][main.AppearanceTable.AModel] or APmodule.PlayerModels[2][main.AppearanceTable.AModel]
            isFem = appMdl and appMdl.sex or false
        end
        hg.VoicePacks.PreviewRandomFromPack(chosen, isFem)
    end

    local voicePackCombo = vgui.Create("DComboBox", voicePackBar)
    voicePackCombo:Dock(FILL)
    voicePackCombo:SetSortItems(false)
    voicePackCombo:SetFont("ZCity_Tiny")
    voicePackCombo:SetTextColor(colors.mainText)

    local function RefreshVoicePackCombo()
        if not IsValid(voicePackCombo) or not IsValid(main) or not main.AppearanceTable then return end

        local curVal = main.AppearanceTable.AVoicePack or ""
        local globalLabel = (hg.Lang and hg.Lang.Exists("appearance.voicepack_global")) and hg.L("appearance.voicepack_global") or "Follow Global"
        voicePackCombo:Clear()
        voicePackCombo:AddChoice(globalLabel, "", curVal == "")

        if hg.VoicePacks and hg.VoicePacks.GetOrderedPacks then
            for _, pack in ipairs(hg.VoicePacks.GetOrderedPacks()) do
                local displayName = hg.VoicePacks.GetPackDisplayName(pack)
                voicePackCombo:AddChoice(displayName, pack.Id, curVal == pack.Id)
            end
        end

        if curVal == "" then
            voicePackCombo:SetText(globalLabel)
        end
    end

    function voicePackCombo:OnSelect(idx, text, data)
        if not IsValid(main) or not main.AppearanceTable then return end

        main.AppearanceTable.AVoicePack = isstring(data) and data or ""
    end

    RefreshVoicePackCombo()

    -- Down panel (original controls)
    local downPanel = vgui.Create("DPanel", bottomContainer)
    downPanel:Dock(BOTTOM)
    downPanel:SetSize(1, ScreenScale(15))
    downPanel:DockMargin(ScreenScale(44), 0, ScreenScale(44), 0)
    function downPanel:Paint(w,h) end

    local backViewButton = vgui.Create("DButton",downPanel)
    backViewButton:SetSize(ScreenScale(54),ScreenScale(15))
    backViewButton:SetFont("ZCity_Tiny")
    backViewButton:SetText((hg.Lang and hg.Lang.Exists("appearance.rotate")) and hg.L("appearance.rotate") or "Rotate")
    backViewButton:Dock(LEFT)
    function backViewButton:DoClick()
        viewer.Rotate = not viewer.Rotate
        viewer.CustomYawOffset = 0
        viewer.CustomZOffset = 0
        viewer.ZoomFOVOffset = 0
        surface.PlaySound("pwb2/weapons/iron.wav")
    end
    function backViewButton:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end

    local randomButton = vgui.Create("DButton", downPanel)
    randomButton:SetSize(ScreenScale(54), ScreenScale(15))
    randomButton:SetFont("ZCity_Tiny")
    randomButton:SetText((hg.Lang and hg.Lang.Exists("appearance.random")) and hg.L("appearance.random") or "Random")
    randomButton:Dock(LEFT)
    randomButton:DockMargin(ScreenScale(3), 0, 0, 0)
    local NameEntry
    function randomButton:DoClick()
        if not IsValid(main) or not hg.Appearance.GetRandomAppearance then return end
        local rnd = hg.Appearance.GetRandomAppearance()
        if rnd then
            main.AppearanceTable = rnd
            if IsValid(NameEntry) then NameEntry:SetText(rnd.AName or "") end
            if IsValid(modelSelector) then modelSelector:SetText(rnd.AModel or "Male 01") end
            RefreshVoicePackCombo()
            if RefreshCustomUIState then RefreshCustomUIState() end
            surface.PlaySound("buttons/button14.wav")
            notification.AddLegacy((hg.Lang and hg.Lang.Exists("appearance.randomized")) and hg.L("appearance.randomized") or "Randomized appearance!", NOTIFY_HINT, 2)
        end
    end
    function randomButton:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(60, 60, 80, 240) or colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local ApplyButton = vgui.Create("DButton",downPanel)
    ApplyButton:SetSize(ScreenScale(72),ScreenScale(15))
    ApplyButton:SetFont("ZCity_Tiny")
    ApplyButton:SetText((hg.Lang and hg.Lang.Exists("appearance.apply")) and hg.L("appearance.apply") or "Apply")
    ApplyButton:Dock(RIGHT)
    function ApplyButton:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        local curName = main.AppearanceTable.AName or ""
        if hg.Appearance.IsInvalidName and hg.Appearance.IsInvalidName(curName) then
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy((hg.Lang and hg.Lang.Exists("appearance.invalid_name")) and hg.L("appearance.invalid_name") or "Invalid character name (2-25 chars, no special symbols).", NOTIFY_ERROR, 3)
            return
        end

        hg.Appearance.CreateAppearanceFile(hg.Appearance.SelectedAppearance:GetString(),main.AppearanceTable)

        net.Start("OnlyGet_Appearance")
            net.WriteTable(main.AppearanceTable)
        net.SendToServer()

        surface.PlaySound("pwb2/weapons/iron.wav")
        notification.AddLegacy((hg.Lang and hg.Lang.Exists("appearance.applied")) and hg.L("appearance.applied") or "Appearance saved & applied (active next round).", NOTIFY_GENERIC, 3)
    end

    function ApplyButton:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.selectionBG)
        surface.SetDrawColor(Color(30, 160, 35, 255))
        surface.DrawOutlinedRect(0,0,w,h,1)
    end

    NameEntry = vgui.Create("DTextEntry",downPanel)
    NameEntry:SetSize(ScreenScale(164),ScreenScale(15))
    NameEntry:SetFont("ZCity_Tiny")
    NameEntry:SetText(main.AppearanceTable.AName)
    NameEntry:Dock(FILL)
    NameEntry:DockMargin(ScreenScale(4), 0, ScreenScale(4), 0)
    NameEntry:SetContentAlignment(5)
    function NameEntry:OnChange()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.AppearanceTable.AName = self:GetValue()
    end
    function NameEntry:Paint(w, h)
        local isBad = hg.Appearance.IsInvalidName and hg.Appearance.IsInvalidName(self:GetValue() or "")
        draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 25, 240))
        surface.SetDrawColor(isBad and Color(220, 50, 50, 255) or colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        self:DrawTextEntryText(colors.mainText, colors.selectionBG, colors.mainText)
    end

    local presetsPanel = vgui.Create("DPanel", bottomContainer)
    presetsPanel:Dock(BOTTOM)
    presetsPanel:SetSize(1, ScreenScale(16))
    presetsPanel:DockMargin(ScreenScale(60), 0, ScreenScale(60), ScreenScale(4))
    function presetsPanel:Paint(w, h) end

    local savePresetBtn = vgui.Create("DButton", presetsPanel)
    savePresetBtn:Dock(LEFT)
    savePresetBtn:SetSize(ScreenScale(30), ScreenScale(16))
    savePresetBtn:SetFont("ZCity_Tiny")
    savePresetBtn:SetText("Save")
    savePresetBtn:SetTextColor(colors.mainText)
    savePresetBtn:DockMargin(0,0,5,0)
    function savePresetBtn:Paint(w, h)
        local bgCol = self:IsHovered() and Color(30, 150, 35, 255) or colors.selectionBG
        draw.RoundedBox(4, 0, 0, w, h, bgCol)
        surface.SetDrawColor(Color(40, 180, 45, 255))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    local presetNameEntry

    function savePresetBtn:DoClick()
        local presetName = presetNameEntry:GetValue()
        if presetName == "" or #presetName < 2 then
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy("Enter a preset name (min 2 chars)", NOTIFY_ERROR, 3)
            return
        end
        
        presetName = string.gsub(presetName, "[^%w%s_-]", "")
        
        if not IsValid(main) or not main.AppearanceTable then return end

        SavePreset(presetName, main.AppearanceTable)
        surface.PlaySound("buttons/button14.wav")
        notification.AddLegacy("Preset '" .. presetName .. "' saved!", NOTIFY_GENERIC, 3)
    end

    local loadPresetBtn = vgui.Create("DButton", presetsPanel)
    loadPresetBtn:Dock(LEFT)
    loadPresetBtn:SetSize(ScreenScale(30), ScreenScale(20))
    loadPresetBtn:SetFont("ZCity_Tiny")
    loadPresetBtn:SetText("Load")
    loadPresetBtn:SetTextColor(colors.mainText)
    loadPresetBtn:DockMargin(0,0,5,0)
    function loadPresetBtn:Paint(w, h)
        local bgCol = self:IsHovered() and Color(50, 100, 180, 255) or Color(35, 75, 150, 230)
        draw.RoundedBox(4, 0, 0, w, h, bgCol)
        surface.SetDrawColor(Color(60, 120, 200, 255))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    function loadPresetBtn:DoClick()
        local presetList = GetPresetList()
        if #presetList == 0 then
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy("No presets saved yet!", NOTIFY_ERROR, 3)
            return
        end
        
        CloseAllAccessoryMenus()

        local presetMenu = vgui.Create("DFrame")
        table.insert(accessoryMenus, presetMenu)
        presetMenu:SetTitle("Load Preset")
        presetMenu:SetSize(ScreenScale(120), ScreenScale(100))
        presetMenu:Center()
        presetMenu:MakePopup()
        presetMenu:SetDraggable(false)
        
        function presetMenu:Paint(w, h)
            draw.RoundedBox(8, 0, 0, w, h, Color(20, 20, 28, 250))
            surface.SetDrawColor(colors.presetBorder)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
            draw.RoundedBoxEx(8, 0, 0, w, ScreenScale(12), colors.secondary, true, true, false, false)
        end
        
        local scroll = CreateStyledScrollPanel(presetMenu)
        scroll:Dock(FILL)
        scroll:DockMargin(ScreenScale(2), ScreenScale(2), ScreenScale(2), ScreenScale(2))
        
        for _, presetName in SortedPairs(presetList) do
            local presetBtn = vgui.Create("DButton", scroll)
            presetBtn:Dock(TOP)
            presetBtn:DockMargin(2, 2, 2, 0)
            presetBtn:SetTall(ScreenScale(14))
            presetBtn:SetFont("ZCity_Tiny")
            presetBtn:SetText(presetName)
            presetBtn:SetTextColor(colors.mainText)
            
            function presetBtn:Paint(w, h)
                local bgCol = self:IsHovered() and colors.presetHover or colors.presetBG
                draw.RoundedBox(4, 0, 0, w, h, bgCol)
                surface.SetDrawColor(colors.scrollbarBorder)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
            end
            
            function presetBtn:DoClick()
                if not IsValid(main) then
                    if IsValid(presetMenu) then presetMenu:Close() end

                    return
                end

                local loadedPreset = LoadPreset(presetName)
                if loadedPreset then
                    main.AppearanceTable = loadedPreset
                    if IsValid(NameEntry) then NameEntry:SetText(loadedPreset.AName or "") end
                    if IsValid(modelSelector) then modelSelector:SetText(loadedPreset.AModel or "Male 01") end
                    if IsValid(presetNameEntry) then presetNameEntry:SetText(presetName) end
                    EnsureCustomFields(loadedPreset)
                    RefreshVoicePackCombo()
                    if RefreshCustomUIState then RefreshCustomUIState() end
                    surface.PlaySound("buttons/button14.wav")
                    notification.AddLegacy("Preset '" .. presetName .. "' loaded!", NOTIFY_GENERIC, 3)
                else
                    surface.PlaySound("buttons/button10.wav")
                    notification.AddLegacy("Failed to load preset!", NOTIFY_ERROR, 3)
                end
                if IsValid(presetMenu) then presetMenu:Close() end
            end
            
            function presetBtn:DoRightClick()
                local confirmMenu = DermaMenu()
                table.insert(activeDermaMenus, confirmMenu)
                confirmMenu:AddOption((hg.Lang and hg.Lang.Exists("appearance.copy_json")) and hg.L("appearance.copy_json") or "Copy Preset JSON", function()
                    local data = LoadPreset(presetName)
                    if data then
                        SetClipboardText(util.TableToJSON(data, false) or "")
                        notification.AddLegacy((hg.Lang and hg.Lang.Exists("appearance.copied_json")) and hg.L("appearance.copied_json") or "Preset JSON copied!", NOTIFY_GENERIC, 2)
                    end
                end):SetIcon("icon16/page_copy.png")
                confirmMenu:AddOption((hg.Lang and hg.Lang.Exists("appearance.delete")) and hg.L("appearance.delete") or ("Delete '" .. presetName .. "'"), function()
                    DeletePreset(presetName)
                    surface.PlaySound("buttons/button15.wav")
                    notification.AddLegacy("Preset deleted!", NOTIFY_HINT, 2)
                    presetBtn:Remove()
                end):SetIcon("icon16/cross.png")
                confirmMenu:Open()
            end
        end
    end

    local deletePresetBtn = vgui.Create("DButton", presetsPanel)
    deletePresetBtn:Dock(LEFT)
    deletePresetBtn:SetSize(ScreenScale(35), ScreenScale(20))
    deletePresetBtn:SetFont("ZCity_Tiny")
    deletePresetBtn:SetText("Delete")
    deletePresetBtn:SetTextColor(colors.mainText)
    function deletePresetBtn:Paint(w, h)
        local bgCol = self:IsHovered() and Color(180, 50, 50, 255) or Color(140, 40, 40, 230)
        draw.RoundedBox(4, 0, 0, w, h, bgCol)
        surface.SetDrawColor(Color(200, 60, 60, 255))
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    function deletePresetBtn:DoClick()
        local presetName = presetNameEntry:GetValue()
        if presetName == "" then
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy("Enter preset name to delete", NOTIFY_ERROR, 3)
            return
        end
        
        if DeletePreset(presetName) then
            surface.PlaySound("buttons/button15.wav")
            notification.AddLegacy("Preset '" .. presetName .. "' deleted!", NOTIFY_HINT, 3)
            presetNameEntry:SetText("")
        else
            surface.PlaySound("buttons/button10.wav")
            notification.AddLegacy("Preset not found!", NOTIFY_ERROR, 3)
        end
    end

    presetNameEntry = vgui.Create("DTextEntry", presetsPanel)
    presetNameEntry:Dock(FILL)
    presetNameEntry:SetSize(ScreenScale(80), ScreenScale(20))
    presetNameEntry:SetFont("ZCity_Tiny")
    presetNameEntry:SetPlaceholderText("Preset name...")
    presetNameEntry:SetContentAlignment(5)
    presetNameEntry:DockMargin(5,0,0,0)
    function presetNameEntry:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(15, 15, 20, 255))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        self:DrawTextEntryText(colors.mainText, colors.selectionBG, colors.mainText)
    end

    local previewAccessory = {nil, nil, nil}  -- [1] = hat, [2] = face, [3] = body
    local originalAccessory = {nil, nil, nil}

    local hatSelector = vgui.Create("DButton",viewer)
    hatSelector:SetSize(ScreenScale(100),ScreenScale(16))
    hatSelector:SetFont("ZCity_Tiny")
    hatSelector:SetText("Hats")
    function hatSelector:Think()
        if funpos1x then
            hatSelector:SetPos(sizeX * 0.1 + funpos1x, sizeY * 0.2)
        end
    end

    function hatSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    
    function hatSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Head"
        CloseAllAccessoryMenus()
        main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
        originalAccessory[1] = main.AppearanceTable.AAttachments[1]
        
        local hatSelectMenu = CreateStyledAccessoryMenu(nil, "Select Hat")
        table.insert(accessoryMenus, hatSelectMenu)
        
        for k, v in SortedPairs(hg.Accessories) do
            if v.placement ~= "head" and v.placement ~= "ears" then continue end
            if not lply:PS_HasItem(k) and v.bPointShop and not hg.Appearance.GetAccessToAll(lply) then continue end
            
            hatSelectMenu:AddAccessoryIcon(v.model, k, v, 
                function(accessorKey)
                    if not IsValid(main) or not main.AppearanceTable then return end

                    main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
                    main.AppearanceTable.AAttachments[1] = accessorKey
                    previewAccessory[1] = nil
                end,
                function(accessorKey, isPreviewing)
                    if not IsValid(main) or not main.AppearanceTable then return end

                    main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}

                    if isPreviewing then
                        previewAccessory[1] = accessorKey
                        main.AppearanceTable.AAttachments[1] = accessorKey
                    else
                        previewAccessory[1] = nil
                        main.AppearanceTable.AAttachments[1] = originalAccessory[1]
                    end
                end
            )
        end
        
        hatSelectMenu:AddNoneOption(function()
            if not IsValid(main) or not main.AppearanceTable then return end

            main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
            main.AppearanceTable.AAttachments[1] = "none"
            previewAccessory[1] = nil
        end)
        
        function hatSelectMenu:OnClose()
            if previewAccessory[1] and IsValid(main) and main.AppearanceTable then
                main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
                main.AppearanceTable.AAttachments[1] = originalAccessory[1]
            end

            previewAccessory[1] = nil

            if IsValid(main) then
                main.modelPosID = "All"
            end
        end

        function hatSelectMenu:OnFocusChanged(gained)
            if not gained then self:Close() end
        end
    end

    local faceSelector = vgui.Create("DButton",viewer)
    faceSelector:SetSize(ScreenScale(100),ScreenScale(16))
    faceSelector:SetFont("ZCity_Tiny")
    faceSelector:SetText("Face")
    function faceSelector:Think()
        if funpos1x then
            faceSelector:SetPos(sizeX * 0.1 + funpos1x, sizeY * 0.2 + ScreenScale(32))
        end
    end
    function faceSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    
    function faceSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Face"
        CloseAllAccessoryMenus()
        main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
        originalAccessory[2] = main.AppearanceTable.AAttachments[2]
        
        local faceSelectorMenu = CreateStyledAccessoryMenu(nil, "Select Face Accessory")
        table.insert(accessoryMenus, faceSelectorMenu)
        
        for k, v in SortedPairs(hg.Accessories) do
            if v.placement ~= "face" then continue end
            if not lply:PS_HasItem(k) and v.bPointShop and not hg.Appearance.GetAccessToAll(lply) then continue end
            
            faceSelectorMenu:AddAccessoryIcon(v.model, k, v,
                function(accessorKey)
                    if not IsValid(main) or not main.AppearanceTable then return end

                    main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
                    main.AppearanceTable.AAttachments[2] = accessorKey
                    previewAccessory[2] = nil
                end,
                function(accessorKey, isPreviewing)
                    if not IsValid(main) or not main.AppearanceTable then return end

                    main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}

                    if isPreviewing then
                        previewAccessory[2] = accessorKey
                        main.AppearanceTable.AAttachments[2] = accessorKey
                    else
                        previewAccessory[2] = nil
                        main.AppearanceTable.AAttachments[2] = originalAccessory[2]
                    end
                end
            )
        end
        
        faceSelectorMenu:AddNoneOption(function()
            if not IsValid(main) or not main.AppearanceTable then return end

            main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
            main.AppearanceTable.AAttachments[2] = "none"
            previewAccessory[2] = nil
        end)
        
        function faceSelectorMenu:OnClose()
            if previewAccessory[2] and IsValid(main) and main.AppearanceTable then
                main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
                main.AppearanceTable.AAttachments[2] = originalAccessory[2]
            end

            previewAccessory[2] = nil

            if IsValid(main) then
                main.modelPosID = "All"
            end
        end

        function faceSelectorMenu:OnFocusChanged(gained)
            if not gained then self:Close() end
        end
    end

    local bodySelector = vgui.Create("DButton",viewer)
    bodySelector:SetSize(ScreenScale(100),ScreenScale(16))
    bodySelector:SetFont("ZCity_Tiny")
    bodySelector:SetText("Body")
    function bodySelector:Think()
        if funpos3x then
            bodySelector:SetPos(sizeX * 0.1 + funpos1x, sizeY * 0.2 + ScreenScale(64))
        end
    end
    function bodySelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    bodySelector:SetPos(sizeX * 0.1, sizeY * 0.5)
    
    function bodySelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Torso"
        CloseAllAccessoryMenus()
        main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
        originalAccessory[3] = main.AppearanceTable.AAttachments[3]
        
        local bodySelectorMenu = CreateStyledAccessoryMenu(nil, "Select Body Accessory")
        table.insert(accessoryMenus, bodySelectorMenu)
        
        for k, v in SortedPairs(hg.Accessories) do
            if v.placement ~= "torso" and v.placement ~= "spine" then continue end
            if not lply:PS_HasItem(k) and v.bPointShop and not hg.Appearance.GetAccessToAll(lply) then continue end
            
            bodySelectorMenu:AddAccessoryIcon(v.model, k, v,
                function(accessorKey)
                    if not IsValid(main) or not main.AppearanceTable then return end

                    main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
                    main.AppearanceTable.AAttachments[3] = accessorKey
                    previewAccessory[3] = nil
                end,
                function(accessorKey, isPreviewing)
                    if not IsValid(main) or not main.AppearanceTable then return end

                    main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}

                    if isPreviewing then
                        previewAccessory[3] = accessorKey
                        main.AppearanceTable.AAttachments[3] = accessorKey
                    else
                        previewAccessory[3] = nil
                        main.AppearanceTable.AAttachments[3] = originalAccessory[3]
                    end
                end
            )
        end
        
        bodySelectorMenu:AddNoneOption(function()
            if not IsValid(main) or not main.AppearanceTable then return end

            main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
            main.AppearanceTable.AAttachments[3] = "none"
            previewAccessory[3] = nil
        end)
        
        function bodySelectorMenu:OnClose()
            if previewAccessory[3] and IsValid(main) and main.AppearanceTable then
                main.AppearanceTable.AAttachments = main.AppearanceTable.AAttachments or {}
                main.AppearanceTable.AAttachments[3] = originalAccessory[3]
            end

            previewAccessory[3] = nil

            if IsValid(main) then
                main.modelPosID = "All"
            end
        end

        function bodySelectorMenu:OnFocusChanged(gained)
            if not gained then self:Close() end
        end
    end

    local bodyMatSelector = vgui.Create("DButton",viewer)
    bodyMatSelector:SetSize(ScreenScale(100),ScreenScale(16))
    bodyMatSelector:SetFont("ZCity_Tiny")
    bodyMatSelector:SetText("Jacket")
    function bodyMatSelector:Think()
        if funpos3x then
            bodyMatSelector:SetPos(sizeX * 0.5 - funpos3x, sizeY * 0.2)
        end
    end
    function bodyMatSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    bodyMatSelector:SetPos(sizeX * 0.5, sizeY * 0.5)
    function bodyMatSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Torso"
        CloseAllAccessoryMenus()
        local bodyMatSelectorMenu = DermaMenu()
        table.insert(activeDermaMenus, bodyMatSelectorMenu)
        for k, v in SortedPairs(hg.Appearance.Clothes[tMdl.sex and 2 or 1]) do
            local mater = bodyMatSelectorMenu:AddOption(k,function()
                if not IsValid(main) or not main.AppearanceTable then return end

				surface.PlaySound("player/weapon_draw_0"..math.random(2, 5)..".wav")
                main.AppearanceTable.AClothes.main = k
            end)
            if hg.Appearance.ClothesDesc[k] then
                mater:SetTooltip(hg.Appearance.ClothesDesc[k].desc)
                if hg.Appearance.ClothesDesc[k].link then
                    function mater:DoRightClick()
                        gui.OpenURL(hg.Appearance.ClothesDesc[k].link)
                    end
                end
            end
        end
        local colorSelector = vgui.Create("DColorCombo",bodyMatSelectorMenu)
        function colorSelector:OnValueChanged(clr)
            if not IsValid(main) or not main.AppearanceTable then return end

            main.AppearanceTable.AColor = clr
        end
        colorSelector:SetColor(main.AppearanceTable.AColor)
        bodyMatSelectorMenu:AddPanel(colorSelector)
        bodyMatSelectorMenu:Open()
        function bodyMatSelectorMenu:OnRemove()
            if IsValid(main) then
                main.modelPosID = "All"
            end
        end
    end

    local legsMatSelector = vgui.Create("DButton",viewer)
    legsMatSelector:SetSize(ScreenScale(100),ScreenScale(16))
    legsMatSelector:SetFont("ZCity_Tiny")
    legsMatSelector:SetText("Pants")
    function legsMatSelector:Think()
        if funpos3x then
            legsMatSelector:SetPos(sizeX * 0.5 - funpos3x, sizeY * 0.2 + ScreenScale(32))
        end
    end
    function legsMatSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    legsMatSelector:SetPos(sizeX * 0.5, sizeY * 0.5)
    function legsMatSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Legs"
        CloseAllAccessoryMenus()
        local legsMatSelectorMenu = DermaMenu()
        table.insert(activeDermaMenus, legsMatSelectorMenu)
        for k, v in SortedPairs(hg.Appearance.Clothes[tMdl.sex and 2 or 1]) do
            local mater = legsMatSelectorMenu:AddOption(k,function()
                if not IsValid(main) or not main.AppearanceTable then return end

				surface.PlaySound("player/weapon_draw_0"..math.random(2, 5)..".wav")
                main.AppearanceTable.AClothes.pants = k
            end)
            if hg.Appearance.ClothesDesc[k] then
                mater:SetTooltip(hg.Appearance.ClothesDesc[k].desc)
                if hg.Appearance.ClothesDesc[k].link then
                    function mater:DoRightClick()
                        gui.OpenURL(hg.Appearance.ClothesDesc[k].link)
                    end
                end
            end
        end
        legsMatSelectorMenu:Open()
        function legsMatSelectorMenu:OnRemove()
            if IsValid(main) then
                main.modelPosID = "All"
            end
        end
    end

    local bootsMatSelector = vgui.Create("DButton",viewer)
    bootsMatSelector:SetSize(ScreenScale(100),ScreenScale(16))
    bootsMatSelector:SetFont("ZCity_Tiny")
    bootsMatSelector:SetText("Boots")
    function bootsMatSelector:Think()
        if funpos3x then
            bootsMatSelector:SetPos(sizeX * 0.5 - funpos3x, sizeY * 0.2 + ScreenScale(64))
        end
    end
    function bootsMatSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    bootsMatSelector:SetPos(sizeX * 0.5, sizeY * 0.5)
    function bootsMatSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Boots"
        CloseAllAccessoryMenus()
        local bootsMatSelectorMenu = DermaMenu()
        table.insert(activeDermaMenus, bootsMatSelectorMenu)
        for k, v in SortedPairs(hg.Appearance.Clothes[tMdl.sex and 2 or 1]) do
            local mater = bootsMatSelectorMenu:AddOption(k,function()
                if not IsValid(main) or not main.AppearanceTable then return end

				surface.PlaySound("player/weapon_draw_0"..math.random(2, 5)..".wav")
                main.AppearanceTable.AClothes.boots = k
            end)
            if hg.Appearance.ClothesDesc[k] then
                mater:SetTooltip(hg.Appearance.ClothesDesc[k].desc)
                if hg.Appearance.ClothesDesc[k].link then
                    function mater:DoRightClick()
                        gui.OpenURL(hg.Appearance.ClothesDesc[k].link)
                    end
                end
            end
        end
        bootsMatSelectorMenu:Open()
        function bootsMatSelectorMenu:OnRemove()
            if IsValid(main) then
                main.modelPosID = "All"
            end
        end
    end

    local glovesSelector = vgui.Create("DButton",viewer)
    glovesSelector:SetSize(ScreenScale(100),ScreenScale(16))
    glovesSelector:SetFont("ZCity_Tiny")
    glovesSelector:SetText("Gloves")
    function glovesSelector:Think()
        if funpos3x then
            glovesSelector:SetPos(sizeX * 0.5 - funpos3x, sizeY * 0.2 + ScreenScale(96))
        end
    end
    function glovesSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    glovesSelector:SetPos(sizeX * 0.5, sizeY * 0.5)
    function glovesSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Hands"
        CloseAllAccessoryMenus()
        local glovesSelectorMenu = DermaMenu()
        table.insert(activeDermaMenus, glovesSelectorMenu)
        for k, v in SortedPairs(hg.Appearance.Bodygroups["HANDS"][tMdl.sex and 2 or 1]) do
            if not lply:PS_HasItem(v["ID"]) and v[2] and not hg.Appearance.GetAccessToAll(lply) then continue end
            glovesSelectorMenu:AddOption(k,function()
                if not IsValid(main) or not main.AppearanceTable then return end

				surface.PlaySound("player/weapon_draw_0"..math.random(2, 5)..".wav")
                main.AppearanceTable.ABodygroups = main.AppearanceTable.ABodygroups or {}
                main.AppearanceTable.ABodygroups["HANDS"] = k
            end)
        end
        glovesSelectorMenu:Open()
        function glovesSelectorMenu:OnRemove()
            if IsValid(main) then
                main.modelPosID = "All"
            end
        end
    end

    local faceMatSelector = vgui.Create("DButton",viewer)
    faceMatSelector:SetSize(ScreenScale(100),ScreenScale(16))
    faceMatSelector:SetFont("ZCity_Tiny")
    faceMatSelector:SetText("Facemap")
    function faceMatSelector:Think()
        if funpos3x then
            faceMatSelector:SetPos(sizeX * 0.5 - funpos3x, sizeY * 0.2 + ScreenScale(96 + 32))
        end
    end
    function faceMatSelector:Paint(w,h)
        draw.RoundedBox(4,0,0,w,h,colors.secondary)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0,0,w,h,1)
    end
    faceMatSelector:SetPos(sizeX * 0.5, sizeY * 0.5)
    function faceMatSelector:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end

        main.modelPosID = "Face"
        CloseAllAccessoryMenus()
        local faceMatSelectorMenu = DermaMenu()
        table.insert(activeDermaMenus, faceMatSelectorMenu)
        for k, v in SortedPairs(hg.Appearance.FacemapsSlots[hg.Appearance.FacemapsModels[tMdl.mdl]]) do
            local mater = faceMatSelectorMenu:AddOption(k,function()
                if not IsValid(main) or not main.AppearanceTable then return end

				surface.PlaySound("player/weapon_draw_0"..math.random(2, 5)..".wav")
                main.AppearanceTable.AFacemap = k
            end)
        end
        faceMatSelectorMenu:Open()
        function faceMatSelectorMenu:OnRemove()
            if IsValid(main) then
                main.modelPosID = "All"
            end
        end
    end
    --backViewButton:
    zcFloatingButtons = {
        hatSelector,
        faceSelector,
        bodySelector,
        bodyMatSelector,
        legsMatSelector,
        bootsMatSelector,
        glovesSelector,
        faceMatSelector
    }

    -- Custom Playermodel Page (Left browser + Right tuning panel)
    customLeftPanel = vgui.Create("DPanel", viewer)
    customLeftPanel:Dock(LEFT)
    customLeftPanel:SetWide(math.max(ScreenScale(120), math.min(ScreenScale(165), main:GetWide() * 0.27)))
    customLeftPanel:DockMargin(ScreenScale(6), ScreenScale(6), ScreenScale(4), ScreenScale(6))
    function customLeftPanel:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(22, 22, 30, 225))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local customEnableBtn = vgui.Create("DButton", customLeftPanel)
    customEnableBtn:Dock(TOP)
    customEnableBtn:SetTall(math.max(ScreenScale(15), 26))
    customEnableBtn:DockMargin(6, 6, 6, 3)
    customEnableBtn:SetFont("ZCity_Tiny")
    customEnableBtn:SetText("")
    function customEnableBtn:Paint(w, h)
        local enabled = IsValid(main) and main.AppearanceTable and main.AppearanceTable.AUseCustomModel == true
        local bg = enabled and Color(32, 130, 52, 235) or Color(55, 50, 58, 225)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(bg.r + 18, bg.g + 18, bg.b + 18, 245) or bg)
        surface.SetDrawColor(enabled and Color(70, 200, 95, 255) or colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        local txt = enabled and ApL("appearance.custom.enabled", "Custom Model: ON") or ApL("appearance.custom.disabled", "Custom Model: OFF")
        draw.SimpleText(txt, "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    function customEnableBtn:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end
        main.AppearanceTable.AUseCustomModel = not main.AppearanceTable.AUseCustomModel
        surface.PlaySound("buttons/button14.wav")
    end

    local customPolicyBadge = vgui.Create("DPanel", customLeftPanel)
    customPolicyBadge:Dock(TOP)
    customPolicyBadge:SetTall(math.max(ScreenScale(12), 20))
    customPolicyBadge:DockMargin(6, 0, 6, 4)
    function customPolicyBadge:Paint(w, h)
        local mode = APmodule.GetCustomModelPolicyMode and APmodule.GetCustomModelPolicyMode() or 1
        local modeText = ApL("settings.custom_mdl." .. tostring(mode), "Mode " .. tostring(mode))
        draw.RoundedBox(3, 0, 0, w, h, Color(30, 28, 38, 220))
        draw.SimpleText(ApL("appearance.custom.policy", "Policy: ") .. modeText, "ZCity_Tiny", w * 0.5, h * 0.5, mode > 0 and Color(225, 190, 110) or Color(220, 90, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local customSearchEntry = vgui.Create("DTextEntry", customLeftPanel)
    customSearchEntry:Dock(TOP)
    customSearchEntry:SetTall(math.max(ScreenScale(12), 22, ((hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20) + 8))
    customSearchEntry:DockMargin(6, 0, 6, 4)
    customSearchEntry:SetFont("ZCity_Tiny")
    customSearchEntry:SetPlaceholderText(ApL("appearance.custom.search", "Search playermodels..."))
    customSearchEntry:SetUpdateOnType(true)
    function customSearchEntry:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(16, 16, 22, 240))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        self:DrawTextEntryText(colors.mainText, colors.selectionBG, colors.mainText)
        if self:GetValue() == "" and not self:HasFocus() then
            draw.SimpleText(self:GetPlaceholderText() or "", "ZCity_Tiny", 6, h * 0.5, Color(130, 130, 145), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    if not APmodule.ServerCustomModels and APmodule.RequestServerCustomModels then
        APmodule.RequestServerCustomModels()
    end

    local customCountLabel = vgui.Create("DLabel", customLeftPanel)
    customCountLabel:Dock(TOP)
    customCountLabel:SetTall(math.max(ScreenScale(10), 18))
    customCountLabel:DockMargin(8, 0, 8, 3)
    customCountLabel:SetFont("ZCity_Tiny")
    customCountLabel:SetTextColor(Color(180, 180, 195))
    customCountLabel:SetText("")

    local customMdlScroll = CreateStyledScrollPanel(customLeftPanel)
    customMdlScroll:Dock(FILL)
    customMdlScroll:DockMargin(6, 0, 6, 6)

    local customMdlLayout = vgui.Create("DIconLayout", customMdlScroll)
    customMdlLayout:Dock(TOP)
    customMdlLayout:SetSpaceX(4)
    customMdlLayout:SetSpaceY(4)

    local loadMoreBtn = vgui.Create("DButton", customMdlScroll)
    loadMoreBtn:Dock(TOP)
    loadMoreBtn:DockMargin(0, 6, 0, 4)
    loadMoreBtn:SetTall(28)
    loadMoreBtn:SetFont("ZCity_Tiny")
    loadMoreBtn:SetText("")
    loadMoreBtn:SetVisible(false)

    local PAGE_STEP = 96
    local allCustomModels = APmodule.GetValidCustomModels and APmodule.GetValidCustomModels() or {}
    local filteredModels = {}
    local renderedCount = 0
    local displayLimit = PAGE_STEP

    local function UpdateCustomCountLabel(isFiltered)
        if not IsValid(customCountLabel) then return end
        if isFiltered then
            local fmt = ApL("appearance.custom.count_filtered", "Matched: %d / %d")
            customCountLabel:SetText(string.format(fmt, #filteredModels, #allCustomModels))
        else
            local fmt = ApL("appearance.custom.count", "Available models: %d")
            customCountLabel:SetText(string.format(fmt, #allCustomModels))
        end
    end

    local function UpdateLoadMoreButton()
        if not IsValid(loadMoreBtn) then return end
        local remaining = #filteredModels - renderedCount
        if remaining > 0 then
            loadMoreBtn:SetVisible(true)
            local fmt = ApL("appearance.custom.load_more", "Load More (%d remaining)")
            loadMoreBtn._label = string.format(fmt, remaining)
        else
            loadMoreBtn:SetVisible(false)
            loadMoreBtn._label = ""
        end
    end

    function loadMoreBtn:Paint(w, h)
        local bg = self:IsHovered() and Color(68, 52, 56, 240) or Color(42, 42, 50, 225)
        draw.RoundedBox(4, 0, 0, w, h, bg)
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        draw.SimpleText(self._label or "", "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local function AppendCustomModelIcons(startIdx, endIdx)
        local iconSize = math.max(ScreenScale(28), 54)
        for i = startIdx, endIdx do
            local entry = filteredModels[i]
            if not entry then break end

            local cell = vgui.Create("DPanel", customMdlLayout)
            cell:SetSize(iconSize, iconSize)
            function cell:Paint(w, h)
                local isSel = IsValid(main) and main.AppearanceTable and string.lower(main.AppearanceTable.ACustomModel or "") == entry.Norm
                draw.RoundedBox(4, 0, 0, w, h, isSel and Color(155, 0, 0, 185) or Color(32, 32, 42, 230))
                surface.SetDrawColor(isSel and Color(220, 70, 70) or colors.scrollbarBorder)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
            end

            local ico = vgui.Create("SpawnIcon", cell)
            ico:Dock(FILL)
            ico:DockMargin(2, 2, 2, 2)
            ico:SetModel(entry.Model)
            ico:SetTooltip(entry.Name .. "\n" .. entry.Model)
            ico.DoClick = function()
                if not IsValid(main) or not main.AppearanceTable then return end
                util.PrecacheModel(entry.Model)
                main.AppearanceTable.ACustomModel = entry.Model
                main.AppearanceTable.AUseCustomModel = true
                main.AppearanceTable.ACustomSkin = 0
                main.AppearanceTable.ACustomBodygroups = ""
                lastCustomModelBuilt = nil
                surface.PlaySound("buttons/button14.wav")
            end
        end

        renderedCount = endIdx
        customMdlLayout:Layout()
        UpdateLoadMoreButton()
        customMdlScroll:InvalidateLayout(true)
    end

    local function PopulateCustomModelGrid(filterText, keepLimit)
        customMdlLayout:Clear()
        local q = string.lower(string.Trim(filterText or ""))
        filteredModels = {}

        for _, entry in ipairs(allCustomModels) do
            if q ~= "" then
                local hay = string.lower(entry.Name .. " " .. entry.Norm)
                if not string.find(hay, q, 1, true) then
                    continue
                end
            end
            filteredModels[#filteredModels + 1] = entry
        end

        if not keepLimit then
            displayLimit = PAGE_STEP
        end

        local endIdx = math.min(#filteredModels, displayLimit)
        renderedCount = 0
        if endIdx > 0 then
            AppendCustomModelIcons(1, endIdx)
        else
            customMdlLayout:Layout()
            UpdateLoadMoreButton()
            customMdlScroll:InvalidateLayout(true)
        end

        UpdateCustomCountLabel(q ~= "")
    end

    loadMoreBtn.DoClick = function()
        if renderedCount >= #filteredModels then return end
        local oldCount = renderedCount
        displayLimit = displayLimit + PAGE_STEP
        local newEnd = math.min(#filteredModels, displayLimit)
        AppendCustomModelIcons(oldCount + 1, newEnd)
        surface.PlaySound("shitty/tap-resonant.wav")
    end

    customSearchEntry.OnValueChange = function(_, val)
        PopulateCustomModelGrid(val, false)
    end
    PopulateCustomModelGrid("", false)

    hook.Add("ICity_CustomModelsSynced", customLeftPanel, function(pnl)
        if not IsValid(pnl) then return end
        allCustomModels = APmodule.GetValidCustomModels and APmodule.GetValidCustomModels() or {}
        PopulateCustomModelGrid(IsValid(customSearchEntry) and customSearchEntry:GetValue() or "", true)
    end)

    customRightPanel = vgui.Create("DPanel", viewer)
    customRightPanel:Dock(RIGHT)
    customRightPanel:SetWide(math.max(ScreenScale(118), math.min(ScreenScale(158), main:GetWide() * 0.26)))
    customRightPanel:DockMargin(ScreenScale(4), ScreenScale(6), ScreenScale(6), ScreenScale(6))
    function customRightPanel:Paint(w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(22, 22, 30, 225))
        surface.SetDrawColor(colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local sexLabel = vgui.Create("DLabel", customRightPanel)
    sexLabel:Dock(TOP)
    sexLabel:SetTall(math.max(ScreenScale(10), 18, ((hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20) + 4))
    sexLabel:DockMargin(8, 6, 8, 2)
    sexLabel:SetFont("ZCity_Tiny")
    sexLabel:SetTextColor(colors.mainText)
    sexLabel:SetText(ApL("appearance.custom.sex", "Voice / Hitbox Gender:"))

    local sexRow = vgui.Create("DPanel", customRightPanel)
    sexRow:Dock(TOP)
    sexRow:SetTall(math.max(ScreenScale(12), 22))
    sexRow:DockMargin(6, 0, 6, 4)
    sexRow.Paint = function() end

    local sexBtns = {}
    for _, sdef in ipairs({
        {Val = 0, Key = "appearance.custom.sex_auto", Fallback = "Auto"},
        {Val = 1, Key = "appearance.custom.sex_male", Fallback = "Male"},
        {Val = 2, Key = "appearance.custom.sex_female", Fallback = "Female"}
    }) do
        local sb = vgui.Create("DButton", sexRow)
        sb:Dock(LEFT)
        sb:DockMargin(0, 0, 3, 0)
        sb:SetFont("ZCity_Tiny")
        sb:SetText("")
        function sb:Paint(w, h)
            local cur = IsValid(main) and main.AppearanceTable and math.floor(tonumber(main.AppearanceTable.ACustomSex) or 0) or 0
            local sel = (cur == sdef.Val)
            draw.RoundedBox(3, 0, 0, w, h, sel and Color(155, 0, 0, 220) or Color(38, 38, 50, 225))
            surface.SetDrawColor(sel and Color(220, 70, 70) or colors.scrollbarBorder)
            surface.DrawOutlinedRect(0, 0, w, h, 1)

            local label = ApL(sdef.Key, sdef.Fallback)
            if sdef.Val == 0 and IsValid(main) and main.AppearanceTable and isstring(main.AppearanceTable.ACustomModel) and main.AppearanceTable.ACustomModel ~= "" and hg.Appearance and hg.Appearance.DetectEntityFemale then
                local previewEnt = (previewingCustomNow and IsValid(viewer) and IsValid(viewer.Entity)) and viewer.Entity or nil
                local isFem = hg.Appearance.DetectEntityFemale(previewEnt, main.AppearanceTable.ACustomModel)
                label = isFem and ApL("appearance.custom.sex_auto_f", "Auto (F)") or ApL("appearance.custom.sex_auto_m", "Auto (M)")
            end

            draw.SimpleText(label, "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        function sb:DoClick()
            if not IsValid(main) or not main.AppearanceTable then return end
            main.AppearanceTable.ACustomSex = sdef.Val
            surface.PlaySound("shitty/tap_depress.wav")
        end
        sexBtns[#sexBtns + 1] = sb
    end
    sexRow.PerformLayout = function(self, w, h)
        local bw = math.floor((w - 6) / 3)
        for i, sb in ipairs(sexBtns) do
            sb:SetWide(i == 3 and (w - bw * 2 - 6) or bw)
        end
    end

    local customAccToggle = vgui.Create("DButton", customRightPanel)
    customAccToggle:Dock(TOP)
    customAccToggle:SetTall(math.max(ScreenScale(13), 22))
    customAccToggle:DockMargin(6, 0, 6, 4)
    customAccToggle:SetText("")
    function customAccToggle:Paint(w, h)
        local on = IsValid(main) and main.AppearanceTable and main.AppearanceTable.ACustomAccessories == true
        draw.RoundedBox(3, 0, 0, w, h, on and Color(35, 110, 60, 230) or Color(38, 38, 50, 225))
        surface.SetDrawColor(on and Color(70, 190, 100) or colors.scrollbarBorder)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
        local txt = on and ApL("appearance.custom.acc_on", "ZC Accessories: ON") or ApL("appearance.custom.acc_off", "ZC Accessories: OFF")
        draw.SimpleText(txt, "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    function customAccToggle:DoClick()
        if not IsValid(main) or not main.AppearanceTable then return end
        main.AppearanceTable.ACustomAccessories = not main.AppearanceTable.ACustomAccessories
        surface.PlaySound("shitty/tap_depress.wav")
    end

    local customColorMixer = vgui.Create("DColorMixer", customRightPanel)
    customColorMixer:Dock(TOP)
    customColorMixer:SetTall(math.max(ScreenScale(54), 108))
    customColorMixer:DockMargin(6, 0, 6, 4)
    customColorMixer:SetPalette(false)
    customColorMixer:SetAlphaBar(false)
    customColorMixer:SetWangs(false)
    if main.AppearanceTable.AColor then
        customColorMixer:SetColor(main.AppearanceTable.AColor)
    end
    customColorMixer.ValueChanged = function(self, col)
        if isUpdatingCustomUI or not IsValid(main) or not main.AppearanceTable then return end
        main.AppearanceTable.AColor = Color(col.r, col.g, col.b)
    end

    local bgHeader = vgui.Create("DLabel", customRightPanel)
    bgHeader:Dock(TOP)
    bgHeader:SetTall(math.max(ScreenScale(10), 18, ((hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20) + 4))
    bgHeader:DockMargin(8, 2, 8, 2)
    bgHeader:SetFont("ZCity_Tiny")
    bgHeader:SetTextColor(colors.mainText)
    bgHeader:SetText(ApL("appearance.custom.skin_bg", "Skin & Bodygroups"))

    local customBgScroll = CreateStyledScrollPanel(customRightPanel)
    customBgScroll:Dock(FILL)
    customBgScroll:DockMargin(6, 0, 6, 6)

    RebuildCustomModelControls = function(ent)
        if not IsValid(customBgScroll) or not IsValid(main) or not main.AppearanceTable then return end
        customBgScroll:Clear()

        if not IsValid(ent) then return end
        local tbl = main.AppearanceTable
        EnsureCustomFields(tbl)

        local skinCount = ent:SkinCount() or 1
        if skinCount > 1 then
            local row = vgui.Create("DPanel", customBgScroll)
            row:Dock(TOP)
            row:SetTall(math.max(ScreenScale(13), 22))
            row:DockMargin(0, 0, 0, 3)
            function row:Paint(w, h)
                draw.RoundedBox(3, 0, 0, w, h, Color(32, 32, 42, 225))
                local cur = math.Clamp(math.floor(tonumber(tbl.ACustomSkin) or 0), 0, skinCount - 1)
                draw.SimpleText(ApL("appearance.custom.skin", "Skin") .. ": " .. cur .. "/" .. (skinCount - 1), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local prevBtn = vgui.Create("DButton", row)
            prevBtn:Dock(LEFT)
            prevBtn:SetWide(ScreenScale(14))
            prevBtn:SetText("<")
            prevBtn:SetFont("ZCity_Tiny")
            prevBtn.DoClick = function()
                local cur = math.floor(tonumber(tbl.ACustomSkin) or 0)
                tbl.ACustomSkin = (cur - 1 + skinCount) % skinCount
                surface.PlaySound("shitty/tap_depress.wav")
            end

            local nextBtn = vgui.Create("DButton", row)
            nextBtn:Dock(RIGHT)
            nextBtn:SetWide(ScreenScale(14))
            nextBtn:SetText(">")
            nextBtn:SetFont("ZCity_Tiny")
            nextBtn.DoClick = function()
                local cur = math.floor(tonumber(tbl.ACustomSkin) or 0)
                tbl.ACustomSkin = (cur + 1) % skinCount
                surface.PlaySound("shitty/tap_depress.wav")
            end
        end

        for _, bg in ipairs(ent:GetBodyGroups() or {}) do
            if (bg.num or 0) <= 1 then continue end
            local bgId = bg.id
            local bgNum = bg.num
            local bgName = tostring(bg.name or ("BG " .. bgId))

            local row = vgui.Create("DPanel", customBgScroll)
            row:Dock(TOP)
            row:SetTall(math.max(ScreenScale(13), 22))
            row:DockMargin(0, 0, 0, 3)
            function row:Paint(w, h)
                draw.RoundedBox(3, 0, 0, w, h, Color(32, 32, 42, 225))
                local cur = tonumber(string.sub(tbl.ACustomBodygroups or "", bgId + 1, bgId + 1)) or 0
                cur = math.Clamp(math.floor(cur), 0, bgNum - 1)
                draw.SimpleText(bgName .. ": " .. cur .. "/" .. (bgNum - 1), "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local prevBtn = vgui.Create("DButton", row)
            prevBtn:Dock(LEFT)
            prevBtn:SetWide(ScreenScale(14))
            prevBtn:SetText("<")
            prevBtn:SetFont("ZCity_Tiny")
            prevBtn.DoClick = function()
                local cur = tonumber(string.sub(tbl.ACustomBodygroups or "", bgId + 1, bgId + 1)) or 0
                SetCustomBodygroupDigit(tbl, bgId, (cur - 1 + bgNum) % bgNum)
                surface.PlaySound("shitty/tap_depress.wav")
            end

            local nextBtn = vgui.Create("DButton", row)
            nextBtn:Dock(RIGHT)
            nextBtn:SetWide(ScreenScale(14))
            nextBtn:SetText(">")
            nextBtn:SetFont("ZCity_Tiny")
            nextBtn.DoClick = function()
                local cur = tonumber(string.sub(tbl.ACustomBodygroups or "", bgId + 1, bgId + 1)) or 0
                SetCustomBodygroupDigit(tbl, bgId, (cur + 1) % bgNum)
                surface.PlaySound("shitty/tap_depress.wav")
            end
        end
    end

    RefreshCustomUIState = function()
        if not IsValid(main) or not main.AppearanceTable then return end
        EnsureCustomFields(main.AppearanceTable)
        lastCustomModelBuilt = nil
        if IsValid(customColorMixer) and main.AppearanceTable.AColor then
            isUpdatingCustomUI = true
            customColorMixer:SetColor(main.AppearanceTable.AColor)
            isUpdatingCustomUI = false
        end
        if IsValid(viewer.Entity) and activeTab == "custom" then
            RebuildCustomModelControls(viewer.Entity)
        end
    end

    SetActiveTab = function(tabName)
        activeTab = (tabName == "custom") and "custom" or "zcity"
        local isCustom = (activeTab == "custom")

        if IsValid(upPanel) then
            upPanel:SetVisible(not isCustom)
        end
        for _, btn in ipairs(zcFloatingButtons) do
            if IsValid(btn) then
                btn:SetVisible(not isCustom)
            end
        end
        if IsValid(customLeftPanel) then
            customLeftPanel:SetVisible(isCustom)
        end
        if IsValid(customRightPanel) then
            customRightPanel:SetVisible(isCustom)
        end

        CloseAllAccessoryMenus()
        if isCustom and RefreshCustomUIState then
            RefreshCustomUIState()
        end
        viewer:InvalidateLayout(true)
    end

    SetActiveTab(activeTab)

    local oldClose = self.Close
    function self:Close()
        CloseAllAccessoryMenus()
        if oldClose then oldClose(self) end
    end

    function self:OnRemove()
        CloseAllAccessoryMenus()
    end

    self:CallbackAppearance()
end

vgui.Register( "HG_AppearanceMenu", PANEL, "ZFrame")

concommand.Add("hg_appearance_menu",function()
    print('use esc menu')
end)

function hg.CreateApperanceMenu(ParentPanel)
    if hg.Appearance.PrecacheModels then
        hg.Appearance.PrecacheModels()
    end

    hg.PointShop:SendNET( "SendPointShopVars", nil, function( data )
        if not IsValid(ParentPanel) then return end

        if IsValid(zpan) then
            zpan:Close()
        end
        zpan = vgui.Create("HG_AppearanceMenu",ParentPanel)
        zpan:SetSize(ParentPanel:GetWide(),ParentPanel:GetTall())
        zpan:SetPos(0,0)
    end)
    
end