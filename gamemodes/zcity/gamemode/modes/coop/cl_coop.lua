MODE.name = "coop"

local MODE = MODE

net.Receive("coop_start",function()
    surface.PlaySound("hl2mode1.wav")
	hg.DynaMusic:Start("hl_coop")
end)

local teams = {
	[0] = {
		objective = "Go to the end of the map!",
		name = "rebel",
		color1 = Color(155,55,0),
		color2 = Color(129,129,129)
	}
}

function MODE:RenderScreenspaceEffects()
    if zb.ROUND_START + 7.5 < CurTime() then return end
    local fade = math.Clamp(zb.ROUND_START + 7.5 - CurTime(),0,1)

    surface.SetDrawColor(0,0,0,255 * fade)
    surface.DrawRect(-1,-1,ScrW() + 1,ScrH() + 1)
end

function MODE:HUDPaint()

	local startTimer = GetGlobalVar("coop_first_round_timer", 0)

	if startTimer > CurTime() then
		surface.SetFont("ZB_HomicideMediumLarge")

		local awaitText = hg.L("mode.coop.awaiting")
		local w, h = surface.GetTextSize(awaitText)
		local w2, h2 = surface.GetTextSize("00:00")

		surface.SetTextPos(sw * 0.5 - (w + w2) * 0.5, sh * 0.1 - h * 0.5)
		surface.SetTextColor(Color(0,162,255, 255))
		surface.DrawText(awaitText)
		
		surface.SetTextPos(sw * 0.5 + (w - w2) * 0.5, sh * 0.1 - h * 0.5)
		surface.DrawText(string.FormattedTime(startTimer - CurTime(), "%02i:%02i"))
	end

    if zb.ROUND_START + 8.5 < CurTime() then return end

	if not lply:Alive() then return end
    local fade = math.Clamp(zb.ROUND_START + 8 - CurTime(),0,1)
	local team_ = lply:Team()
    draw.SimpleText(hg.L("mode.coop.title"), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.1, Color(0,162,255, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    local Rolename = (lply.role and lply.role.name) or hg.L("common.unknown")
    local ColorRole = teams[0].color1
    ColorRole.a = 255 * fade
    draw.SimpleText(hg.L("mode.you_are", Rolename), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.5, ColorRole, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local Objective = hg.L(lply.PlayerClassName == "Gordon" and "mode.coop.obj_gordon" or "mode.coop.obj_rebel")
    local ColorObj = teams[0].color2
    ColorObj.a = 255 * fade
    draw.SimpleText( Objective, "ZB_HomicideMedium", sw * 0.5, sh * 0.9, ColorObj, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function CreateEndMenu()
    return zb.CreateRoundEndMenu()
end

net.Receive("coop_roundend", function()
    CreateEndMenu()
end)

function MODE:RoundStart()
    zb.CloseRoundEndMenu()
end
