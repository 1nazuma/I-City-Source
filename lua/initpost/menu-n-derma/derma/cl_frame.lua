--

----
local PANEL = {}
--[[
hg.VGUI.SecondaryColor = Color(155,0,0,240)
hg.VGUI.BackgroundColor = Color(25,25,35,220)]]
local color_blacky = Color(25,25,30,220)
local color_reddy = Color(155,0,0,240)

hg = hg or {}
hg._activeZFrames = hg._activeZFrames or {}

local function IsInsideMainMenu(panel)
    local cur = panel
    while IsValid(cur) do
        if cur:GetName() == "ZMainMenu" then
            return true
        end

        cur = cur:GetParent()
    end

    return false
end

hook.Add("OnShowZCityPause", "!00_ZFrame_EscClose", function()
    local stack = hg._activeZFrames
    if not stack then
        return
    end

    for i = #stack, 1, -1 do
        local pnl = stack[i]
        if not IsValid(pnl) then
            table.remove(stack, i)
            continue
        end

        if pnl.Closing or not pnl:IsVisible() or pnl.IgnoreEscapeClose then
            continue
        end

        if IsInsideMainMenu(pnl) then
            continue
        end

        if isfunction(pnl.OnEscapeKey) then
            if pnl:OnEscapeKey() then
                return false
            end

            continue
        end

        if not pnl.bPreventEscClose then
            pnl:Close()

            return false
        end
    end
end)

function PANEL:Init()
    self.Itensens = {}
    self:SetAlpha( 0 )
    self:SetTitle( "" )

    if IsValid(self.btnMaxim) then
        self.btnMaxim:SetVisible(false)
        self.btnMaxim:SetMouseInputEnabled(false)
    end

    if IsValid(self.btnMinim) then
        self.btnMinim:SetVisible(false)
        self.btnMinim:SetMouseInputEnabled(false)
    end

    self.DrawBorder = true

    self.ColorBG = Color(color_blacky:Unpack())
    self.ColorBR = Color(color_reddy:Unpack())
    self.BlurStrengh = 2

    hg._activeZFrames[#hg._activeZFrames + 1] = self

    timer.Simple(0,function()
        if self.First then
            self:First()
        end
    end)
end

function PANEL:ShowCloseButton(bShow)
    if IsValid(self.btnClose) then
        self.btnClose:SetVisible(bShow)
    end

    if IsValid(self.btnMaxim) then
        self.btnMaxim:SetVisible(false)
    end

    if IsValid(self.btnMinim) then
        self.btnMinim:SetVisible(false)
    end
end

function PANEL:Paint(w,h)
    draw.RoundedBox(0,0,0,w,h,self.ColorBG)
    if hg and hg.DrawBlur then
        hg.DrawBlur(self, self.BlurStrengh)
    end

    if self.DrawBorder then
        surface.SetDrawColor(self.ColorBR)
        surface.DrawOutlinedRect(0,0,w,h,1.5)
    end
end

function PANEL:SetBorder( bDraw )
    self.DrawBorder = bDraw
end

function PANEL:SetColorBG( cColor )
    self.ColorBG = cColor
end

function PANEL:SetColorBR( cColor )
    self.ColorBR = cColor
end

function PANEL:SetBlurStrengh( floatVal )
    self.BlurStrengh = floatVal
end

function PANEL:First( ply )
    self:SetY(self:GetY() + self:GetTall())
    self:MoveTo(self:GetX(), self:GetY() - self:GetTall(), 0.4, 0, 0.2, function() end)
    self:AlphaTo( 255, 0.2, 0.1, nil )

    if self.PostInit then
        self:PostInit()
    end
end

function PANEL:Close()
    if self.Closing then return end
    self.Closing = true
    self:MoveTo(self:GetX(), ScrH() / 2 + self:GetTall(), 5, 0, 0.3, function()
    end)
    self:AlphaTo( 0, 0.2, 0, function() 
        if self.OnClose then self:OnClose() end 
        self:Remove() 
    end)
    self:SetKeyboardInputEnabled(false)
    self:SetMouseInputEnabled(false)
end

vgui.Register( "ZFrame", PANEL, "DFrame")

