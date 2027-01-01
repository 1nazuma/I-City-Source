local PANEL = {}
local curent_panel 
local red_select = Color(139,69,19)

BILIBILI_URL = "https://space.bilibili.com/305649034"

local function CreateMainMenuFonts()
    local cvar = GetConVar("hg_font")
    local customFont = cvar and string.Trim(cvar:GetString() or "") or ""
    local itemFont = (customFont ~= "") and customFont or "Bahnschrift"

    surface.CreateFont("ZC_MM_Title", {
        font = "Bahnschrift",
        size = (hg.ScaledFontSize and hg.ScaledFontSize(40) or ScreenScale(40)),
        weight = 800,
        antialias = true,
        extended = true
    })

    surface.CreateFont("ZC_MM_Item", {
        font = itemFont,
        size = math.min(ScreenScale(14), ScreenScaleH(18.5)),
        weight = 200,
        antialias = true,
        extended = true
    })
end

local function GetMainMenuRowHeight()
    surface.SetFont("ZC_MM_Item")
    local _, th = surface.GetTextSize("Agjpqy[]")
    return math.max((th or 0) + math.max(2, ScreenScaleH(1)), ScreenScaleH(18))
end

CreateMainMenuFonts()
hook.Add("OnScreenSizeChanged", "ZC_MM_Fonts", CreateMainMenuFonts)
hook.Add("HG_FontChanged", "ZC_MM_Fonts", CreateMainMenuFonts)

local Selects = {
    {Id = "disconnect", TitleKey = "menu.disconnect", Title = "Disconnect", Func = function(luaMenu) RunConsoleCommand("disconnect") end},
    {Id = "main_menu", TitleKey = "menu.main_menu", Title = "Main Menu", Func = function(luaMenu) gui.ActivateGameUI() luaMenu:Close() end},
    {Id = "bilibili", TitleKey = "menu.bilibili", Title = "Bilibili", Func = function(luaMenu) luaMenu:Close() gui.OpenURL(BILIBILI_URL)  end},
    {Id = "traitor_role", TitleKey = "menu.traitor_role", Title = "Traitor Role",
    GamemodeOnly = true,
    NoPanel = true,
    CreatedFunc = function(self, parent, luaMenu)
        local rowH = GetMainMenuRowHeight()

        local soeBtn = vgui.Create("DLabel", self)
        soeBtn:SetFont("ZC_MM_Item")
        soeBtn:SetText("SOE")
        soeBtn:SetContentAlignment(4)
        soeBtn:SizeToContents()
        soeBtn:SetTall(rowH)
        soeBtn:SetMouseInputEnabled(false)
        soeBtn:SetTextColor(Color(225, 225, 225, 0))
        soeBtn.RColor = Color(225, 225, 225, 0)
        soeBtn.WColor = Color(225, 225, 225, 255)

        function soeBtn:DoClick()
            luaMenu:Close()
            hg.SelectPlayerRole(nil, "soe")
        end

        local stdBtn = vgui.Create("DLabel", self)
        stdBtn:SetFont("ZC_MM_Item")
        stdBtn:SetText("STD")
        stdBtn:SetContentAlignment(4)
        stdBtn:SizeToContents()
        stdBtn:SetTall(rowH)
        stdBtn:SetMouseInputEnabled(false)
        stdBtn:SetTextColor(Color(225, 225, 225, 0))
        stdBtn.RColor = Color(225, 225, 225, 0)
        stdBtn.WColor = Color(225, 225, 225, 255)

        function stdBtn:DoClick()
            luaMenu:Close()
            hg.SelectPlayerRole(nil, "standard")
        end

        self.SubButtons = {soeBtn, stdBtn}

        self.UpdateSubButtons = function(host)
            local v = host.HoverLerp or 0
            local active = v > 0.05

            surface.SetFont("ZC_MM_Item")
            local textW = surface.GetTextSize(host:GetText() or "")

            soeBtn:SetMouseInputEnabled(active)
            soeBtn:SizeToContents()
            soeBtn:SetTall(host:GetTall())
            soeBtn.HoverLerp2 = LerpFT(0.2, soeBtn.HoverLerp2 or 0, (active and soeBtn:IsHovered()) and 1 or 0)
            soeBtn:SetTextColor(soeBtn.RColor:Lerp(soeBtn.WColor:Lerp(red_select, soeBtn.HoverLerp2), v))

            local soeX = textW + ScreenScale(10) + v * ScreenScale(12)
            soeBtn:SetPos(soeX, 0)

            stdBtn:SetMouseInputEnabled(active)
            stdBtn:SizeToContents()
            stdBtn:SetTall(host:GetTall())
            stdBtn.HoverLerp2 = LerpFT(0.2, stdBtn.HoverLerp2 or 0, (active and stdBtn:IsHovered()) and 1 or 0)
            stdBtn:SetTextColor(stdBtn.RColor:Lerp(stdBtn.WColor:Lerp(red_select, stdBtn.HoverLerp2), v))

            local stdX = soeX + soeBtn:GetWide() + ScreenScale(10)
            stdBtn:SetPos(stdX, 0)

            host._expandedWidth = stdX + stdBtn:GetWide() + ScreenScale(8)
        end
    end,
    Func = function(luaMenu)
    end,
    },
    {Id = "achievements", TitleKey = "menu.achievements", Title = "Achievements", Func = function(luaMenu,pp) 
        hg.DrawAchievmentsMenu(pp)
    end},
    {Id = "monologues", TitleKey = "menu.monologues", Title = "Monologues", Func = function(luaMenu, pp)
        if hg.DrawMonologuesMenu then
            hg.DrawMonologuesMenu(pp)
        end
    end},
    {Id = "voicepacks", TitleKey = "menu.voicepacks", Title = "Voice Packs", Func = function(luaMenu, pp)
        if hg.DrawVoicePacksMenu then
            hg.DrawVoicePacksMenu(pp)
        end
    end},
    {Id = "keybinds", TitleKey = "menu.keybinds", Title = "Keybinds", Func = function(luaMenu, pp)
        if hg.DrawKeybindsMenu then
            hg.DrawKeybindsMenu(pp)
        end
    end},
    {Id = "settings", TitleKey = "menu.settings", Title = "Settings", Func = function(luaMenu,pp) 
        hg.DrawSettings(pp) 
    end},
    {Id = "appearance", TitleKey = "menu.appearance", Title = "Appearance", Func = function(luaMenu,pp) hg.CreateApperanceMenu(pp) end},
    {Id = "return", TitleKey = "menu.return", Title = "Return", Func = function(luaMenu) luaMenu:Close() end},
}

local splasheh = {
    'LIKE Z-CITY BUT MORE OPTIMIZATION',
    'INAZUMA 1NAZUMA NAZUMA',
    'THE BAD CODE WAS KILLED',
    'ALSO TRY RAID IN FUTURE',
    'HOP ON I-CITY',
    'OWO',
    'MORE FRAME RATE',
    'MORE STABILITY',
    'OPTIMIZATION IS REAL',
    'MANKIND IS DEAD',
    'BLOOD IS FUEL',
    'HELL IS FULL',
    'I WISH YOU GOOD HEALTH, DUST_ZED',
    'LOVE YOU UNTIL THE END',
    'TYSM ANTHOCYANIDIN',
    '2027 HAPPY NEW YEAR',
    '676767',
}

--print(string.upper('I wish you good health, Jason Statham'))
-- local Title = markup.Parse("error")

function PANEL:InitializeMarkup()
	local mapname = game.GetMap()
	local prefix = string.find(mapname, "_")
	if prefix then
		mapname = string.sub(mapname, prefix + 1)
	end
	local gm = splasheh[math.random(#splasheh)] .. " | " .. string.NiceName(mapname) 

    local text = "<font=ZC_MM_Title><colour=139,69,19,255>I</colour>-City: Source</font>\n<font=ZCity_Tiny><colour=105,105,105>" .. gm .. "</colour></font>"
    return markup.Parse(text)
end

local color_red = Color(255,25,25,45)
local clr_gray = Color(255,255,255,25)
local clr_verygray = Color(10,10,19,235)

function PANEL:Init()
    self:SetAlpha(0)
    self:SetSize(ScrW(), ScrH())
    self:Center()
    self:SetTitle("")
    self:SetDraggable(false)
    self:SetBorder(false)
    self:SetColorBG(clr_verygray)
    self:SetDraggable(false)
    self:ShowCloseButton(false)
    curent_panel = nil
    self.Title, self.TitleShadow = self:InitializeMarkup()

    timer.Simple(0, function()
        if self.First then
            self:First()
        end
    end)

    self.lDock = vgui.Create("DPanel", self)
    local lDock = self.lDock
    lDock:Dock(LEFT)
    lDock:SetSize(ScreenScale(190), ScrH())
    lDock:DockMargin(ScreenScale(0), ScreenScaleH(90), ScreenScale(10), ScreenScaleH(64))
    lDock.Paint = function(this, w, h)
    end

    self.Buttons = {}
    for k, v in ipairs(Selects) do
        if v.GamemodeOnly and engine.ActiveGamemode() ~= "zcity" then continue end
        self:AddSelect(lDock, v.Title, v)
    end


    local bottomDock = vgui.Create("DPanel", self)
    -- Extra credit line needs a taller dock. Move the top edge up while
    -- keeping the original bottom edge in the same place.
    bottomDock:SetPos(ScreenScale(1), ScrH() - ScrH()/10 - ScreenScaleH(50))
    bottomDock:SetSize(ScreenScale(190), ScreenScaleH(90))
    bottomDock.Paint = function(this, w, h) end
    self.panelparrent = vgui.Create("DPanel", self)
    self.panelparrent:SetPos(bottomDock:GetWide()+bottomDock:GetX(), 0)
    self.panelparrent:SetSize(ScrW() - bottomDock:GetWide()*1, ScrH())
    self.panelparrent.Paint = function(this, w, h) end
    
    local git = vgui.Create("DLabel", bottomDock)
    git:Dock(BOTTOM)
    git:DockMargin(ScreenScale(10), 0, 0, 0)
    git:SetFont("ZCity_Tiny")
    git:SetTextColor(clr_gray)
    git:SetText("GitHub: github.com/" .. hg.GitHub_ReposOwner .. "/" .. hg.GitHub_ReposName)
    git:SetContentAlignment(4)
    git:SetMouseInputEnabled(true)
    git:SizeToContents()

    function git:DoClick()
        gui.OpenURL("https://github.com/" .. hg.GitHub_ReposOwner .. "/" .. hg.GitHub_ReposName)
    end

    local version = vgui.Create("DLabel", bottomDock)
    version:Dock(BOTTOM)
    version:DockMargin(ScreenScale(10), 0, 0, 0)
    version:SetFont("ZCity_Tiny")
    version:SetTextColor(clr_gray)
    version:SetText(hg.Version)
    version:SetContentAlignment(4)
    version:SizeToContents()

    local forkAuthors = vgui.Create("DLabel", bottomDock)
    forkAuthors:Dock(BOTTOM)
    forkAuthors:DockMargin(ScreenScale(10), 0, 0, 0)
    forkAuthors:SetFont("ZCity_Tiny")
    forkAuthors:SetTextColor(clr_gray)
    forkAuthors:SetText(hg.L("menu.fork_authors", "1nazuma, Dust_zed, Anthocyanidin"))
    forkAuthors:SetContentAlignment(4)
    forkAuthors:SizeToContents()

    local zteam = vgui.Create("DLabel", bottomDock)
    zteam:Dock(BOTTOM)
    zteam:DockMargin(ScreenScale(10), 0, 0, 0)
    zteam:SetFont("ZCity_Tiny")
    zteam:SetTextColor(clr_gray)
    zteam:SetText(hg.L("menu.original_authors", "uzelezz, Sadsalat, \nMr.Point, Zac90, Deka, Mannytko"))
    zteam:SetContentAlignment(4)
    zteam:SizeToContents()

    local function LayoutBottomDock()
        if not IsValid(bottomDock) then return end
        local totalH = (IsValid(git) and git:GetTall() or 0)
            + (IsValid(version) and version:GetTall() or 0)
            + (IsValid(forkAuthors) and forkAuthors:GetTall() or 0)
            + (IsValid(zteam) and zteam:GetTall() or 0)
            + ScreenScaleH(4)
        local bottomEdge = ScrH() - math.floor(ScrH() / 10) + ScreenScaleH(40)
        bottomDock:SetSize(ScreenScale(190), totalH)
        bottomDock:SetPos(ScreenScale(1), bottomEdge - totalH)
    end
    LayoutBottomDock()

    hook.Add("HG_LanguageChanged", self, function(pnl)
        if not IsValid(pnl) then return end

        pnl.Title, pnl.TitleShadow = pnl:InitializeMarkup()

        if IsValid(forkAuthors) then
            forkAuthors:SetText(hg.L("menu.fork_authors", "1nazuma, Dust_zed, Anthocyanidin"))
            forkAuthors:SizeToContents()
        end

        if IsValid(zteam) then
            zteam:SetText(hg.L("menu.original_authors", "uzelezz, Sadsalat, \nMr.Point, Zac90, Deka, Mannytko"))
            zteam:SizeToContents()
        end

        LayoutBottomDock()
    end)

    local function RefreshMenuMetrics(pnl)
        if not IsValid(pnl) then return end

        pnl.Title, pnl.TitleShadow = pnl:InitializeMarkup()

        local rowH = GetMainMenuRowHeight()
        if pnl.Buttons then
            for _, b in ipairs(pnl.Buttons) do
                if IsValid(b) then
                    b:SizeToContents()
                    b:SetTall(rowH)
                    if b.UpdateSubButtons then
                        b:UpdateSubButtons()
                        b:SetWide(math.max(b:GetWide(), b._expandedWidth or 0))
                    end
                end
            end
        end

        LayoutBottomDock()
    end

    hook.Add("OnScreenSizeChanged", self, RefreshMenuMetrics)
    hook.Add("HG_FontChanged", self, RefreshMenuMetrics)
end

function PANEL:First( ply )
    self:AlphaTo( 255, 0.1, 0, nil )
end

local gradient_d = surface.GetTextureID("vgui/gradient-d")
local gradient_r = surface.GetTextureID("vgui/gradient-u")
local gradient_l = surface.GetTextureID("vgui/gradient-l")

local clr_1 = Color(139,69,19,35)
function PANEL:Paint(w,h)
    draw.RoundedBox( 0, 0, 0, w, h, self.ColorBG )
    hg.DrawBlur(self, 5)
    surface.SetDrawColor( self.ColorBG )
    surface.SetTexture( gradient_l )
    surface.DrawTexturedRect(0,0,w,h)
    surface.SetDrawColor( clr_1 )
    surface.SetTexture( gradient_d )
    surface.DrawTexturedRect(0,0,w,h)
    -- Draw the title at the full-screen panel level so the original large
    -- font is not clipped by the narrower left dock.
    self.Title:Draw(ScreenScale(15), ScreenScaleH(82) + ScreenScale(46), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER, 255, TEXT_ALIGN_LEFT)
end

function PANEL:AddSelect( pParent, strTitle, tbl )
    local itemId = tbl.Id or string.lower(strTitle)
    local titleKey = tbl.TitleKey
    local id = #self.Buttons + 1
    self.Buttons[id] = vgui.Create( "DLabel", pParent )
    local btn = self.Buttons[id]
    btn:SetText( titleKey and hg.L(titleKey) or strTitle )
    btn:SetContentAlignment(4)
    btn:SetMouseInputEnabled( true )
    btn:SetFont( "ZC_MM_Item" )
    btn:SizeToContents()
    btn:SetTall(GetMainMenuRowHeight())
    btn:Dock(BOTTOM)
    btn:DockMargin(ScreenScale(15), 0, 0, 0)
    btn.Func = tbl.Func
    btn.HoveredFunc = tbl.HoveredFunc
    local luaMenu = self 
    if tbl.CreatedFunc then tbl.CreatedFunc(btn, self, luaMenu) end
    btn.RColor = Color(225,225,225)
    function btn:DoClick()
        if tbl.NoPanel then return end

        if curent_panel == itemId then
			for i = 1, 3 do
				surface.PlaySound("shitty/tap_release.wav")
			end
            luaMenu.panelparrent:AlphaTo(0,0.2,0,function()
                luaMenu.panelparrent:Remove()
                luaMenu.panelparrent = nil
                luaMenu.panelparrent = vgui.Create("DPanel", luaMenu)
                
                luaMenu.panelparrent:SetPos(some_coordinates_x, 0)
                luaMenu.panelparrent:SetSize(some_size_x, some_size_y)
                luaMenu.panelparrent.Paint = function(this, w, h) end
                --btn.Func(luaMenu,luaMenu.panelparrent)
                curent_panel = nil
            end)
            return 
        end
        some_size_x = luaMenu.panelparrent:GetWide()
        some_size_y = luaMenu.panelparrent:GetTall()
        some_coordinates_x = luaMenu.panelparrent:GetX()
        luaMenu.panelparrent:AlphaTo(0,0.2,0,function()
            luaMenu.panelparrent:Remove()
            luaMenu.panelparrent = nil
            luaMenu.panelparrent = vgui.Create("DPanel", luaMenu)
            
            luaMenu.panelparrent:SetPos(some_coordinates_x, 0)
            luaMenu.panelparrent:SetSize(some_size_x, some_size_y)
            luaMenu.panelparrent.Paint = function(this, w, h) end
            btn.Func(luaMenu,luaMenu.panelparrent)
            curent_panel = itemId
        end)
		for i = 1, 3 do
			surface.PlaySound("shitty/tap_depress.wav")
		end
    end

    function btn:Think()
        surface.SetFont("ZC_MM_Item")
        local curTextW = surface.GetTextSize(self:GetText() or "")
        local isRowHovered = false

        if self.SubButtons then
            local childHovered = false
            for _, sub in ipairs(self.SubButtons) do
                if IsValid(sub) and sub:IsHovered() then
                    childHovered = true
                    break
                end
            end

            local cx, _ = self:CursorPos()
            if (self.HoverLerp or 0) <= 0.05 then
                isRowHovered = self:IsHovered() and cx >= 0 and cx <= curTextW + ScreenScale(4)
            else
                isRowHovered = (self:IsHovered() and cx >= 0 and cx <= (self._expandedWidth or curTextW)) or childHovered
            end
        else
            isRowHovered = self:IsHovered()
        end

        self.HoverLerp = LerpFT(0.2, self.HoverLerp or 0, isRowHovered and 1 or 0)

        local v = self.HoverLerp
        self:SetTextColor(self.RColor:Lerp(red_select, v))

        local displayTitle = titleKey and hg.L(titleKey) or strTitle
        local upperFn = string.utf8upper or string.upper
        local lenFn = string.utf8len
        local subFn = string.utf8sub
        local isActive = (curent_panel == itemId)
        local targetText = (isRowHovered or isActive) and upperFn(displayTitle) or displayTitle
        local crw = self:GetText()

        if (crw ~= targetText) or isActive or (self._lastDisplayTitle ~= displayTitle) then
            self._lastDisplayTitle = displayTitle
            local will_text = (isActive and itemId ~= "traitor_role") and ("[ " .. upperFn(displayTitle) .. " ]") or displayTitle
            local ntxt = ""

            if lenFn and subFn then
                local charCount = lenFn(will_text)
                local upperLimit = math.ceil(charCount * v)

                if upperLimit >= charCount then
                    ntxt = upperFn(will_text)
                elseif upperLimit <= 0 then
                    ntxt = will_text
                else
                    ntxt = upperFn(subFn(will_text, 1, upperLimit)) .. subFn(will_text, upperLimit + 1)
                end
            else
                ntxt = targetText
            end

			if self:GetText() ~= ntxt then
				surface.PlaySound("shitty/tap-resonant.wav")
			end

            self:SetText(ntxt)
        end

        self:SizeToContents()
        self:SetTall(GetMainMenuRowHeight())

        if self.UpdateSubButtons then
            self:UpdateSubButtons()
            self:SetWide(math.max(self:GetWide(), self._expandedWidth or 0))
        end
    end
end

function PANEL:Close()
    self:AlphaTo( 0, 0.1, 0, function() self:Remove() end)
    self:SetKeyboardInputEnabled(false)
    self:SetMouseInputEnabled(false)
end

vgui.Register( "ZMainMenu", PANEL, "ZFrame")

hook.Add("OnPauseMenuShow","OpenMainMenu",function()
    local run = hook.Run("OnShowZCityPause")
    if run ~= nil then
        return run
    end

    if MainMenu and IsValid(MainMenu) then
        MainMenu:Close()
        MainMenu = nil
        return false
    end

    MainMenu = vgui.Create("ZMainMenu")
    MainMenu:MakePopup()
    return false
end)
