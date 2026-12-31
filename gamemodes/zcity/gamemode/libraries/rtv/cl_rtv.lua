-- Values
local maps = {}
local time = 0
local votes = {}
local winmap = ""
local rtvStarted = false
local rtvEnded = false

local VoteCD = 0

-- RTV CL Functions
local BlurBackground = hg.BlurBackground

local myVote = ""
local rtvButtons = {}

function zb.RTVMenu()
    system.FlashWindow()

    if IsValid(zb.ActiveRTVMenu) then
        zb.ActiveRTVMenu:Remove()
    end

    local RTVMenu = vgui.Create("ZB_RTVMenu")
    zb.ActiveRTVMenu = RTVMenu
    RTVMenu:SetSize(ScrW() / 2.0, ScrH() / 1.05)
    RTVMenu:Center()
    RTVMenu:SetTitle("")
    RTVMenu:SetBackgroundBlur(true)
    RTVMenu:ShowCloseButton(false)
    RTVMenu:SetDraggable(false)
    RTVMenu:MakePopup()
    RTVMenu:SetKeyboardInputEnabled(false)

    local header = vgui.Create("DPanel", RTVMenu)
    header:Dock(TOP)
    header:SetTall(math.max(36, ScrH() * 0.045))
    header:DockMargin(8, 8, ScreenScale(32), 2)
    header.Paint = function(self, w, h)
        local txt
        if rtvEnded and winmap ~= "" then
            txt = ((hg.Lang and hg.Lang.Exists("rtv.winner_banner")) and hg.L("rtv.winner_banner", winmap)) or ("Winning map: " .. winmap)
        else
            local rem = math.max(0, math.ceil((time or 0) - CurTime()))
            txt = ((hg.Lang and hg.Lang.Exists("rtv.countdown")) and hg.L("rtv.countdown", tostring(rem))) or ("Map Vote — " .. tostring(rem) .. "s left")
        end
        draw.SimpleText(txt, "HomigradFont", 6, h * 0.5, rtvEnded and Color(255, 220, 120) or color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local MAPSPanel = vgui.Create("DScrollPanel", RTVMenu)
    MAPSPanel:Dock(FILL)
    MAPSPanel:DockMargin(5, 4, 5, ScrH() * 0.01)
    function MAPSPanel.Paint() end

    table.Empty(rtvButtons)

    for k, v in ipairs(maps) do
        local MapButton = vgui.Create("ZB_RTVButton", MAPSPanel)
        MapButton:Dock(TOP)
        MapButton:DockMargin(0, 5, 4, 0)
        MapButton:SetSize(0, ScrH() * 0.06)
        rtvButtons[#rtvButtons + 1] = MapButton
        
        if v == "random" then
            MapButton:SetText(hg.L("rtv.random_map"))
            MapButton.Map = "random"
            MapButton.MapIcon = Material("icon64/random.png")
            if MapButton.MapIcon:IsError() then
                MapButton.MapIcon = Material("icon64/tool.png")
            end
        else
            local parts = string.Explode("_", v)
            local prefix = (#parts > 1) and ("[" .. string.upper(table.remove(parts, 1)) .. "] ") or ""
            if parts[1] then
                parts[1] = string.upper(string.Left(parts[1], 1)) .. string.sub(parts[1], 2)
            end
            MapButton:SetText(prefix .. table.concat(parts, " "))
            MapButton.Map = v
            MapButton.MapIcon = Material("maps/thumb/" .. MapButton.Map .. ".png")
            if MapButton.MapIcon:IsError() then
                MapButton.MapIcon = Material("icon64/tool.png")
            end
        end

        function MapButton:Think()
            self.Votes = votes[self.Map] or 0
            if self.Map ~= "random" and self.Map == winmap then 
                self.Win = true 
            else 
                self.Win = false 
            end
            self:SetSelected(myVote == self.Map)
        end

        function MapButton:DoClick()
            if VoteCD > CurTime() then return end
            myVote = self.Map
            net.Start("ZB_RockTheVote_vote")
                net.WriteString(self.Map)
            net.SendToServer()
            VoteCD = CurTime() + 1
        end
    end

    local button = vgui.Create("DButton", RTVMenu)
    button:SetPos(ScrW() / 2.0 - ScreenScale(25), ScreenScale(5))
    button:SetSize(ScreenScale(20), ScreenScale(10))
    button:SetText("")

    function button:Paint(w, h)
        BlurBackground(self)

        surface.SetDrawColor(255, 0, 0, 128)
        surface.DrawOutlinedRect(0, 0, w, h, 2.5)

        local x, y = w / 2, h / 2
        local txt = hg.L("common.exit")
        surface.SetFont("HomigradFont")
        surface.SetTextColor(255, 255, 255, 255)
        local tw, th = surface.GetTextSize(txt)
        surface.SetTextPos(x - tw / 2, y - th / 2)
        surface.DrawText(txt)
    end

    function button:DoClick()
        if IsValid(RTVMenu) then
            RTVMenu:Remove()
        end
    end
end

hook.Add("HUDPaint", "ZB_RTV_ReopenBanner", function()
    if not rtvStarted or rtvEnded then return end
    if IsValid(zb.ActiveRTVMenu) then return end

    local rem = math.max(0, math.ceil((time or 0) - CurTime()))
    if rem <= 0 then return end

    local sw = ScrW()
    local txt = ((hg.Lang and hg.Lang.Exists("rtv.reopen_banner")) and hg.L("rtv.reopen_banner", tostring(rem))) or ("Map vote active (" .. tostring(rem) .. "s) — type !rtv to reopen")
    surface.SetFont("HomigradFontSmall")
    local tw = surface.GetTextSize(txt) + 28
    surface.SetDrawColor(16, 16, 20, 210)
    surface.DrawRect(sw * 0.5 - tw * 0.5, 10, tw, 28)
    surface.SetDrawColor(180, 35, 35, 220)
    surface.DrawOutlinedRect(sw * 0.5 - tw * 0.5, 10, tw, 28, 1)
    draw.SimpleText(txt, "HomigradFontSmall", sw * 0.5, 24, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

function zb.StartRTV()
    maps = net.ReadTable()
    time = net.ReadFloat()
    myVote = ""
    winmap = ""
    rtvEnded = false
    zb.RTVMenu()
    rtvStarted = true
end

net.Receive("RTVMenu", function()
    zb.RTVMenu()
end)

function zb.RTVregVote()
    votes = net.ReadTable()
end

function zb.EndRTV()
    winmap = net.ReadString()
    rtvEnded = true
end

-- NETWORKING

net.Receive("ZB_RockTheVote_start", zb.StartRTV)
net.Receive("ZB_RockTheVote_voteCLreg", zb.RTVregVote)
net.Receive("ZB_RockTheVote_end", zb.EndRTV)
