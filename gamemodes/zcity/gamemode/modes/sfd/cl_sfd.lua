
MODE.name = "superfighters"

local MODE = MODE

local radius = nil
local mapsize = 7500
-- MODE.MapSize = mapsize

StartTime = StartTime or 0

zb.ROUND_START = zb.ROUND_START or 0

ZonePos = ZonePos or Vector(0,0,0)
dmmusic = dmmusic or nil

local roundend = false
local snd_musicvolume_cvar = GetConVar("snd_musicvolume")

local function restartMusic()
	if IsValid(dmmusic) then
		dmmusic:Stop()
		dmmusic = nil
	end
end

net.Receive("supfight_start",function()	
	roundend = false

	restartMusic()

    StartTime = CurTime()
	ZonePos = net.ReadVector()
    --surface.PlaySound("snd_jack_hmcd_deathmatch.mp3")
end)

local fighter = {
    objective = "Kill everyone.",
    name = "Superfighter",
    color1 = Color(0,120,190)
}

--local zonemodel = ClientsideModel("models/hunter/misc/sphere375x375.mdl",RENDERGROUP_TRANSLUCENT)
--zonemodel:SetNoDraw(true)
--zonemodel:SetMaterial("hmcd_dmzone")

local mat = Material("hmcd_dmzone")

local mapsize = 7500

function MODE:PostDrawTranslucentRenderables(bDepth, bSkybox, isDraw3DSkybox)
	if(not bSkybox and not isDraw3DSkybox)then
		--render.SetMaterial(mat)
		--render.DrawSphere( ZonePos, -(mapsize * math.max(( (zb.ROUND_START + 300) - CurTime()) / 300,0.025)), 60, 60, color_white )
	end
	--zonemodel:DrawModel()
end

function MODE:RenderScreenspaceEffects()
	
    if zb.ROUND_START + 7.5 < CurTime() then return end
	
    local fade = math.Clamp(zb.ROUND_START + 7.5 - CurTime(),0,1)

    surface.SetDrawColor(0,0,0,255 * fade)
    surface.DrawRect(-1,-1,ScrW() + 1,ScrH() + 1)
end

function MODE:HUDPaint()
	if zb.ROUND_START + 5 > CurTime() then
		draw.SimpleText( string.FormattedTime(zb.ROUND_START + 5 - CurTime(), "%02i:%02i:%02i"	), "ZB_HomicideMedium", sw * 0.5, sh * 0.75, Color(255,55,55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		local ply = LocalPlayer()
		if IsValid(dmmusic) then
			if dmmusic:GetTime() >= (dmmusic:GetLength() - 1) then
				restartMusic()

				return
			end

			if dmmusic:GetState() ~= GMOD_CHANNEL_PLAYING then
				dmmusic:Play()
				
				return
			end

			local vol = math.Clamp((CurTime() - (zb.ROUND_START + 7)),0.1, ply:Alive() and ply.organism.otrub and 0.1 or 1 + math.min((ply.organism.adrenaline or 0) * 25,2))
			if roundend then
				vol = math.Clamp((roundend - CurTime() + 1) / 2,0.1, ply:Alive() and ply.organism.otrub and 0.1 or 1 + math.min((ply.organism.adrenaline or 0) * 25,2))
			end
			snd_musicvolume_cvar = snd_musicvolume_cvar or GetConVar("snd_musicvolume")
			local musicVolume = snd_musicvolume_cvar and snd_musicvolume_cvar:GetFloat() or 1
			dmmusic:SetVolume(vol*musicVolume)
		end
	end
	
	for i, ply in player.Iterator() do
		if ply == LocalPlayer() or not ply:Alive() then continue end
		local dist = ply:GetPos():Distance(LocalPlayer():GetPos())
		local pos = ply:EyePos() + vector_up * 15
		local posscr = pos:ToScreen()
		dist = math.Clamp(dist / 128, 1, 16)
		local width = ScrW() / 8 / dist
		local height = ScrH() / 64 / dist
		local health = ply:Health() / 100
		surface.SetDrawColor(122,122,122,255)
		surface.DrawRect(posscr.x - width / 2, posscr.y - height, width, height)
		surface.SetDrawColor(255 * (1 - health),255 * health,0,255)
		surface.DrawRect(posscr.x - width / 2, posscr.y - height, width * health, height)
		
		surface.SetTextColor(255,255,255,255)
		surface.SetFont("ScoreboardDefault")
		local txt = ply:Name()
		local w, h = surface.GetTextSize(txt)
		surface.SetTextPos(posscr.x - w / 2, posscr.y - h * 1 - height)
		surface.DrawText(txt)
		--draw.DrawText(txt, "ScoreboardDefault", posscr.x, posscr.y - h * 1 - height, color_white, TEXT_ALIGN_CENTER )
	end

	 
	if not lply:Alive() then return end
    if zb.ROUND_START + 8.5 < CurTime() then return end
    local fade = math.Clamp(zb.ROUND_START + 8 - CurTime(),0,1)
    
    draw.SimpleText(hg.L("mode.sfd.title"), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.1, Color(0,162,255, 255 * fade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    local Rolename = hg.L("mode.sfd.fighter")
	local ColorRole = fighter.color1
    ColorRole.a = 255 * fade
    draw.SimpleText(hg.L("mode.you_are_a", Rolename), "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.5, ColorRole, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local Objective = hg.L("mode.sfd.obj")
    local ColorObj = fighter.color1
    ColorObj.a = 255 * fade
    draw.SimpleText( Objective, "ZB_HomicideMedium", sw * 0.5, sh * 0.9, ColorObj, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local wonply = nil

local function CreateEndMenu()
    return zb.CreateRoundEndMenu({
        winnerMode = true,
        title = function()
            return hg.L("roundend.won", IsValid(wonply) and wonply:GetPlayerName() or hg.L("common.nobody"))
        end
    })
end

net.Receive("supfight_end",function()
	local ent = net.ReadEntity()
	wonply = nil
	if IsValid(ent) then
		ent.won = true
		wonply = ent
	end
	
	roundend = CurTime()

	hook.Remove("Think", "ZoneSoundThink")
	
	if(MODE.SoundStation and MODE.SoundStation:IsValid())then
		MODE.SoundStation:Stop()
		
		MODE.SoundStation = nil
	end
	
    CreateEndMenu()
end)

function MODE:RoundStart()
    for _, ply in player.Iterator() do
        ply.won = nil
    end

    zb.CloseRoundEndMenu()
end