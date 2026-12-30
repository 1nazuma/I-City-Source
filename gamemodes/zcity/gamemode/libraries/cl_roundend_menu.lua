zb = zb or {}

local colGray = Color(85, 85, 85, 255)
local colRed = Color(130, 10, 10)
local colRedUp = Color(160, 30, 30)
local colGold = Color(217, 201, 99)
local colGoldUp = Color(207, 181, 59)
local colBlue = Color(10, 10, 160)
local colBlueUp = Color(40, 40, 160)
local colWhite = Color(255, 255, 255, 255)
local colSpect1 = Color(75, 75, 75, 255)
local colOutline = Color(255, 0, 0, 128)
local colCloseOutline = Color(122, 122, 122, 255)
local colBlack = Color(0, 0, 0, 255)
local colBotErr = Color(255, 0, 0)

function zb.CloseRoundEndMenu()
    if IsValid(zb.RoundEndMenu) then
        zb.RoundEndMenu:Remove()
    end

    if IsValid(hmcdEndMenu) and hmcdEndMenu ~= zb.RoundEndMenu then
        hmcdEndMenu:Remove()
    end

    zb.RoundEndMenu = nil
    hmcdEndMenu = nil
end

function zb.CreateRoundEndMenu(opts)
    opts = opts or {}

    zb.CloseRoundEndMenu()

    local frame = vgui.Create("ZFrame")

    if not IsValid(frame) then
        return false
    end

    zb.RoundEndMenu = frame
    hmcdEndMenu = frame

    if opts.playSound ~= false then
        surface.PlaySound("ambient/alarms/warningbell1.wav")
    end

    local sizeX, sizeY = ScrW() / 2.5, ScrH() / 1.2
    local posX, posY = ScrW() / 1.3 - sizeX / 2, ScrH() / 2 - sizeY / 2

    frame:SetPos(posX, posY)
    frame:SetSize(sizeX, sizeY)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(false)
    frame:ShowCloseButton(false)

    local closebutton = vgui.Create("DButton", frame)
    closebutton:SetPos(5, 5)
    closebutton:SetSize(ScrW() / 20, ScrH() / 30)
    closebutton:SetText("")

    closebutton.DoClick = function()
        zb.CloseRoundEndMenu()
    end

    closebutton.Paint = function(self, w, h)
        surface.SetDrawColor(colCloseOutline)
        surface.DrawOutlinedRect(0, 0, w, h, 2.5)
        surface.SetFont("ZB_InterfaceMedium")
        surface.SetTextColor(colWhite)
        local closeText = hg.L("common.close")
        local lengthX = surface.GetTextSize(closeText)
        surface.SetTextPos(w / 2 - lengthX / 2, 4)
        surface.DrawText(closeText)
    end

    frame.Paint = function(self, w, h)
        if hg and hg.DrawBlur then
            hg.DrawBlur(self)
        end

        local title = isfunction(opts.title) and opts.title() or opts.title or hg.L("roundend.players")
        surface.SetFont("ZB_InterfaceMediumLarge")
        surface.SetTextColor(colWhite)
        local lengthX = surface.GetTextSize(title)
        surface.SetTextPos(w / 2 - lengthX / 2, 20)
        surface.DrawText(title)

        surface.SetDrawColor(colOutline)
        surface.DrawOutlinedRect(0, 0, w, h, 2.5)
    end

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:SetPos(10, 80)
    scroll:SetSize(sizeX - 20, sizeY - 90)

    scroll.Paint = function(self, w, h)
        if hg and hg.DrawBlur then
            hg.DrawBlur(self)
        end

        surface.SetDrawColor(colOutline)
        surface.DrawOutlinedRect(0, 0, w, h, 2.5)
    end

    local winnerMode = opts.winnerMode == true
    local mvpMode = opts.mvpMode == true

    for _, ply in player.Iterator() do
        if not IsValid(ply) or ply:Team() == TEAM_SPECTATOR then continue end

        local but = vgui.Create("DButton", scroll)
        but:SetSize(100, 50)
        but:Dock(TOP)
        but:DockMargin(8, 6, 8, -1)
        but:SetText("")

        but.Paint = function(self, w, h)
            if not IsValid(ply) then return end

            local col1, col2

            if winnerMode then
                local isWinner = ply.won or (mvpMode and ply.most_violent_player)
                col1 = (isWinner and colGold) or (ply:Alive() and colBlue) or colGray
                col2 = (isWinner and colGoldUp) or (ply:Alive() and colBlueUp) or colSpect1
            else
                col1 = (ply:Alive() and colRed) or colGray
                col2 = (ply:Alive() and colRedUp) or colSpect1
            end

            surface.SetDrawColor(col1)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(col2)
            surface.DrawRect(0, h / 2, w, h / 2)

            local rpName = ply:GetPlayerName() or hg.L("scoreboard.he_quited")
            local plyCol = ply:GetPlayerColor():ToColor()
            surface.SetFont("ZB_InterfaceMediumLarge")
            local _, lengthY = surface.GetTextSize(rpName)

            surface.SetTextColor(colBlack)
            surface.SetTextPos(w / 2 + 1, h / 2 - lengthY / 2 + 1)
            surface.DrawText(rpName)

            surface.SetTextColor(plyCol)
            surface.SetTextPos(w / 2, h / 2 - lengthY / 2)
            surface.DrawText(rpName)

            local status = (mvpMode and ply.most_violent_player and hg.L("roundend.mvp")) or (not ply:Alive() and hg.L("roundend.died")) or ""
            surface.SetTextColor(colWhite)
            surface.SetTextPos(15, h / 2 - lengthY / 2)
            surface.DrawText(ply:Name() .. status)

            local frags = tostring(ply:Frags())
            local fragW = surface.GetTextSize(frags)
            surface.SetTextPos(w - fragW - 15, h / 2 - lengthY / 2)
            surface.DrawText(frags)
        end

        but.DoClick = function()
            if not IsValid(ply) then return end

            if ply:IsBot() then
                chat.AddText(colBotErr, hg.L("common.bot_blocked"))

                return
            end

            gui.OpenURL("https://steamcommunity.com/profiles/" .. ply:SteamID64())
        end

        but.DoRightClick = function()
            if not IsValid(ply) then return end

            local menu = DermaMenu()
            menu:AddOption(hg.L("scoreboard.open_steam_profile"), function()
                if not IsValid(ply) then return end

                if ply:IsBot() then
                    chat.AddText(colBotErr, hg.L("common.bot_blocked"))

                    return
                end

                gui.OpenURL("https://steamcommunity.com/profiles/" .. ply:SteamID64())
            end)
            menu:AddOption(hg.L("scoreboard.copy_steamid"), function()
                if not IsValid(ply) then return end

                SetClipboardText(ply:SteamID())
            end)
            menu:Open()
        end

        scroll:AddItem(but)
    end

    return true
end
