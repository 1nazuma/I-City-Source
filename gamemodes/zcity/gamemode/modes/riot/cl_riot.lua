MODE.name = "riot"

local MODE = MODE

net.Receive("riot_start", function()
    if RiotSound then
        RiotSound:Stop()
        RiotSound = nil
    end

    sound.PlayFile("sound/zbattle/riot.wav", "noplay", function(station)
        if IsValid(station) then
            station:SetVolume(6) 
            station:Play()
            RiotSound = station
        end
    end)
end)


local teams = {
	[0] = {
		objective = "",
		name = "a Rioter",
		color1 = Color(190,0,0),
		color2 = Color(190,0,0)
	},
	[1] = {
		objective = "",
		name = "a Law Enforcement",
		color1 = Color(0,120,190),
		color2 = Color(0,120,190)
	},
}

function MODE:RenderScreenspaceEffects()
    if zb.ROUND_START + 7.5 < CurTime() then return end
    local fade = math.Clamp(zb.ROUND_START + 7.5 - CurTime(),0,1)

    surface.SetDrawColor(0,0,0,255 * fade)
    surface.DrawRect(-1,-1,ScrW() + 1,ScrH() + 1)
end

function MODE:HUDPaint()
    if zb.ROUND_START + 8.5 < CurTime() then return end
	 
	if not lply:Alive() then return end
    local fade = math.Clamp(zb.ROUND_START + 8 - CurTime(),0,1)
	local team_ = lply:Team()
    draw.SimpleText(hg.L("mode.riot.title"), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.1, Color(0,162,255, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    local Rolename = hg.L(team_ == 0 and "mode.riot.rioter" or "mode.riot.law")
    local ColorRole = teams[team_].color1
    ColorRole.a = 255 * fade
    draw.SimpleText(hg.L("mode.you_are", Rolename), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.5, ColorRole, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local Objective = hg.L(team_ == 0 and "mode.riot.obj_rioter" or "mode.riot.obj_law")
    if Objective == "mode.riot.obj_rioter" or Objective == "mode.riot.obj_law" then
        Objective = teams[team_].objective
    end
    local ColorObj = teams[team_].color2
    ColorObj.a = 255 * fade
    draw.SimpleText( Objective, "ZB_HomicideMedium", sw * 0.5, sh * 0.9, ColorObj, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function CreateEndMenu()
    return zb.CreateRoundEndMenu()
end

net.Receive("riot_roundend", function()
    CreateEndMenu()
end)

function MODE:RoundStart()
    zb.CloseRoundEndMenu()
end
