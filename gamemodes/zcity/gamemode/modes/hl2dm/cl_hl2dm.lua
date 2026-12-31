MODE.name = "hl2dm"

local MODE = MODE

net.Receive("hl2dm_start",function()
    surface.PlaySound("hl2mode1.wav")
	hg.DynaMusic:Start( "hl_coop" )
end)

local teams = {
	[0] = {
		objective = "Kill all combines and survive.",
		name = "a Rebel",
		name_refugee = "the Refugee",
		color1 = Color(230,100,5),
		color2 = Color(210,80,0),
		color3 = Color(25, 110, 25),
        color4 = Color(5, 90, 5),
		color_subrole = Color(180, 15, 15),
	},
	[1] = {
        objective = "Destroy all rebel forces.",
        name = "a Combine Soldier",
        name_elite = "the Elite Combine Soldier",
        name_shotgunner = "the Combine Shotgunner",
        color1 = Color(0, 200, 220), -- самый
        color2 = Color(0, 180, 200),
        color3 = Color(180, 15, 15),
		color4 = Color(160, 0, 0),
        color5 = Color(190, 185, 185),
		color6 = Color(170, 175, 175),
	},
}

function MODE:RenderScreenspaceEffects()
    if zb.ROUND_START + 7.5 < CurTime() then return end
    local fade = math.Clamp(zb.ROUND_START + 7.5 - CurTime(),0,1)

    surface.SetDrawColor(0,0,0,255 * fade)
    surface.DrawRect(-1,-1,ScrW() + 1,ScrH() + 1)
end

--// Ну вроде сделал его чуточку читаемым 
function MODE:HUDPaint()
    if zb.ROUND_START + 8.5 < CurTime() then return end
     
    if not lply:Alive() then return end

    local fade = math.Clamp(zb.ROUND_START + 8 - CurTime(), 0, 1)
    local team_id = lply:Team()
    local role = lply:GetNWString("PlayerRole")
    local team_data = teams[team_id]

    draw.SimpleText(hg.L("mode.hl2dm.title"), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.1, Color(0, 162, 255, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	--; Любимое ООП шарика
    local role_data = {
        name = hg.L(team_id == 0 and "mode.hl2dm.rebel" or "mode.hl2dm.combine") .. (role ~= "" and (" — " .. role) or ""),
        color = team_data.color1,
        objective = hg.L(team_id == 0 and "mode.hl2dm.obj_rebel" or "mode.hl2dm.obj_combine")
    }
    
    role_data.color.a = 255 * fade

    draw.SimpleText(hg.L("mode.you_are", role_data.name), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.5, role_data.color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local objective_color = team_data.color2

    objective_color.a = 255 * fade

    draw.SimpleText(role_data.objective, "ZB_HomicideMedium", sw * 0.5, sh * 0.9, objective_color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

hook.Add("radialOptions", "CMB_Airstrike", function()
     
	local org = lply.organism
	
    if lply:GetNWString("PlayerRole") == "Elite" and not org.otrub then -- that's a feature apparently
		local tbl = {
			function()
				net.Start("ZB_RequestAirStrike") 
				net.SendToServer()
			end,
			hg.L("radial.request_airstrike")
		}
		hg.radialOptions[#hg.radialOptions + 1] = tbl
    end
end)

local winnersounds = {
	[0] = { -- rebel wins
		"vo/episode_1/npc/male01/cit_kill04.wav",
		"vo/episode_1/npc/male01/cit_kill01.wav",
		"vo/episode_1/npc/male01/cit_kill09.wav",
		"vo/episode_1/npc/male01/cit_kill14.wav"
	},
	[1] = { -- combine wins
		"vo/episode_1/npc/male01/cit_buddykilled11.wav",
		"vo/episode_1/npc/male01/cit_buddykilled07.wav",
		"vo/episode_1/npc/male01/cit_buddykilled10.wav",
		"vo/episode_1/npc/male01/cit_buddykilled04.wav"
	},
	[2] = {"npc/combine_soldier/vo/overwatchtargetcontained.wav"}, -- draw
	[3] = {"npc/combine_soldier/vo/overwatchsectoroverrun.wav"} -- everybody died
}

net.Receive("hl2dm_roundend", function()
    local winnerteam = net.ReadInt(3)

    surface.PlaySound("ambient/alarms/warningbell1.wav")

    local title
    if winnerteam == 0 then
        title = (hg.Lang and hg.Lang.Exists("roundend.winner_rebel")) and hg.L("roundend.winner_rebel") or "Rebels Win"
    elseif winnerteam == 1 then
        title = (hg.Lang and hg.Lang.Exists("roundend.winner_combine")) and hg.L("roundend.winner_combine") or "Combine Wins"
    elseif winnerteam == 2 then
        title = (hg.Lang and hg.Lang.Exists("roundend.draw")) and hg.L("roundend.draw") or "Draw"
    end

    zb.CreateRoundEndMenu({playSound = false, title = title, winnerMode = (winnerteam == 0 or winnerteam == 1)})
end)

function MODE:RoundStart()
    zb.CloseRoundEndMenu()
end
