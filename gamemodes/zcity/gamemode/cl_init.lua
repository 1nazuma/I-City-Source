zb = zb or {}
include("shared.lua")
include("loader.lua")

if not ConVarExists("hg_newspectate") then
    CreateClientConVar("hg_newspectate", "1", true, false, "Enables smooth spectator camera transitions", 0, 1)
end

function CurrentRound()
	return zb.modes[zb.CROUND]
end

zb.ROUND_STATE = 0
--0 = players can join, 1 = round is active, 2 = endround
local vecZero = Vector(0.2, 0.2, 0.2)
local vecFull = Vector(1, 1, 1)
spect,prevspect,viewmode = nil,nil,1
local hullscale = Vector(0,0,0)
net.Receive("ZB_SpectatePlayer", function(len)
	spect = net.ReadEntity()
	prevspect = net.ReadEntity()
	viewmode = net.ReadInt(4)

	timer.Simple(0.1, function()
		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		-- LocalPlayer():BoneScaleChange()
		ply:SetHull(-hullscale, hullscale)
		ply:SetHullDuck(-hullscale, hullscale)

		if viewmode == 3 then
			ply:SetMoveType(MOVETYPE_NOCLIP)
		end
	end)
end)

zb.ROUND_TIME = zb.ROUND_TIME or 400
zb.ROUND_START = zb.ROUND_START or CurTime()
zb.ROUND_BEGIN = zb.ROUND_BEGIN or CurTime() + 5

net.Receive("updtime",function()
	local time = net.ReadFloat()
	local time2 = net.ReadFloat()
	local time3 = net.ReadFloat()

	zb.ROUND_TIME = time
	zb.ROUND_START = time2
	zb.ROUND_BEGIN = time3
end)

local blur = Material("pp/blurscreen")
local blur2 = Material("effects/shaders/zb_blur" )
local blursettings = {}
local hg_potatopc
hg = hg or {}
function hg.DrawBlur(panel, amount, passes, alpha)
	if is3d2d then return end
	amount = amount or 5
	hg_potatopc = hg_potatopc or hg.ConVars.potatopc

	-- old blur
	if(hg_potatopc:GetBool())then
		surface.SetDrawColor(0, 0, 0, alpha or (amount * 20))
		surface.DrawRect(0, 0, panel:GetWide(), panel:GetTall())
	else
		surface.SetMaterial(blur)
		surface.SetDrawColor(0, 0, 0, alpha or 125)
		surface.DrawRect(0, 0, panel:GetWide(), panel:GetTall())
		local x, y = panel:LocalToScreen(0, 0)
		if blursettings and blursettings[1] == amount and blursettings[2] == passes then
			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())
			return
		end
		blursettings = {amount, passes}
		for i = -(passes or 0.2), 1, 0.2 do
			blur:SetFloat("$blur", i * amount)
			blur:Recompute()

			render.UpdateScreenEffectTexture()
			surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())
		end
	end

	--surface.SetMaterial(blur2)
	--surface.SetDrawColor(color_white)
	--local x, y = panel:LocalToScreen(0, 0)
--
	--// those are currently hardcoded cuz it would be too much of a hassle to change this
	--blur2:SetFloat("$c0_x", (amount or 5) * 2500) // density
	--blur2:SetFloat("$c0_y", (passes or 0.2) * 2000) // noise (inverted)
	--blur2:SetFloat("$c0_z", 1) // blending
--
	--render.UpdateScreenEffectTexture()
	--surface.DrawTexturedRect(x * -1, y * -1, ScrW(), ScrH())

	-- surface.SetDrawColor(0, 0, 0, alpha or 125)
	-- surface.DrawRect(0, 0, panel:GetWide(), panel:GetTall())
end

hg.BlurBackground = hg.DrawBlur
BlurBackground = BlurBackground or hg.DrawBlur

local keydownattack
local keydownattack2
local keydownreload
local keydownjump

local function FormatRoundTime(secs)
	secs = math.max(0, math.floor(secs))
	local m = math.floor(secs / 60)
	local s = secs % 60

	return string.format("%02d:%02d", m, s)
end

hook.Add("HUDPaint","FUCKINGSAMENAMEUSEDINHOOKFUCKME",function()
	local lp = LocalPlayer()
	if not IsValid(lp) or lp:Alive() then return end

	local sw, sh = ScrW(), ScrH()
	local barH = 66
	local barY = sh - barH - 12
	local barW = math.min(sw * 0.72, 780)
	local barX = (sw - barW) * 0.5

	surface.SetDrawColor(12, 12, 15, 200)
	surface.DrawRect(barX, barY, barW, barH)
	surface.SetDrawColor(155, 20, 20, 210)
	surface.DrawRect(barX, barY, barW, 2)
	surface.DrawOutlinedRect(barX, barY, barW, barH, 1)

	local curVM = lp:GetNWInt("viewmode", 1)
	local spect = lp:GetNWEntity("spect")
	local inOwnRagdoll = IsValid(follow) and follow ~= lp

	local topLine
	if inOwnRagdoll then
		topLine = (hg.Lang and hg.Lang.Exists("spectate.own_corpse")) and hg.L("spectate.own_corpse") or "Death Camera"
	elseif curVM == 3 then
		topLine = (hg.Lang and hg.Lang.Exists("spectate.freeroam")) and hg.L("spectate.freeroam") or "Free Roam Camera"
	elseif IsValid(spect) then
		local charName = (spect.GetPlayerName and spect:GetPlayerName()) or spect:Name()
		topLine = hg.L("spectate.spectating_player", spect:Name()) .. "  (" .. charName .. ")"
	else
		topLine = (hg.Lang and hg.Lang.Exists("spectate.waiting")) and hg.L("spectate.waiting") or "Spectating"
	end

	local vmKey = (curVM == 1 and "spectate.vm_1p") or (curVM == 2 and "spectate.vm_3p") or "spectate.vm_free"
	local vmLabel = (hg.Lang and hg.Lang.Exists(vmKey)) and hg.L(vmKey) or (curVM == 1 and "1P" or curVM == 2 and "3P" or "FREE")

	local aliveCnt = 0
	for _, p in player.Iterator() do
		if p:Alive() and p:Team() ~= TEAM_SPECTATOR then
			aliveCnt = aliveCnt + 1
		end
	end

	local roundName = (CurrentRound and CurrentRound().name) or zb.CROUND or ""
	local timeStr = ""
	if isnumber(zb.ROUND_START) and isnumber(zb.ROUND_TIME) and zb.ROUND_TIME > 0 then
		timeStr = FormatRoundTime((zb.ROUND_START + zb.ROUND_TIME) - CurTime())
	end

	local metaParts = {vmLabel}
	if roundName ~= "" then metaParts[#metaParts + 1] = string.upper(roundName) end
	if timeStr ~= "" then metaParts[#metaParts + 1] = timeStr end
	metaParts[#metaParts + 1] = ((hg.Lang and hg.Lang.Exists("spectate.alive_count")) and hg.L("spectate.alive_count", tostring(aliveCnt)) or ("Alive: " .. tostring(aliveCnt)))

	draw.SimpleText(topLine, "HomigradFont", barX + 16, barY + 21, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(table.concat(metaParts, "  |  "), "HomigradFontSmall", barX + barW - 16, barY + 21, Color(235, 195, 195), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	local hintLine = inOwnRagdoll
		and ((hg.Lang and hg.Lang.Exists("spectate.hint_skip")) and hg.L("spectate.hint_skip") or "[LMB / RMB / R] Skip to Spectate  |  [F] Forgive TK")
		or ((hg.Lang and hg.Lang.Exists("spectate.hint_controls")) and hg.L("spectate.hint_controls") or "[LMB / RMB] Switch Player  |  [R / Space] Change View Mode")
	draw.SimpleText(hintLine, "HomigradFontSmall", barX + barW * 0.5, barY + 46, Color(205, 205, 210), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)

hook.Add("Think", "ZB_SpectateControls", function()
	local ply = LocalPlayer()
	if not IsValid(ply) or ply:Alive() then return end

	if ply:KeyDown(IN_ATTACK) then
		if not keydownattack then
			keydownattack = true
			net.Start("ZB_ChooseSpecPly")
			net.WriteInt(IN_ATTACK, 32)
			net.SendToServer()
		end
	else
		keydownattack = false
	end

	if ply:KeyDown(IN_ATTACK2) then
		if not keydownattack2 then
			keydownattack2 = true
			net.Start("ZB_ChooseSpecPly")
			net.WriteInt(IN_ATTACK2, 32)
			net.SendToServer()
		end
	else
		keydownattack2 = false
	end

	if ply:KeyDown(IN_RELOAD) then
		if not keydownreload then
			keydownreload = true
			net.Start("ZB_ChooseSpecPly")
			net.WriteInt(IN_RELOAD, 32)
			net.SendToServer()
		end
	else
		keydownreload = false
	end

	if ply:KeyDown(IN_JUMP) and ply:GetNWInt("viewmode", 1) ~= 3 then
		if not keydownjump then
			keydownjump = true
			net.Start("ZB_ChooseSpecPly")
			net.WriteInt(IN_JUMP, 32)
			net.SendToServer()
		end
	else
		keydownjump = false
	end
end)

hook.Add("HG_CalcView", "zzzzzzzUwU", function(ply, pos, angles, fov)
	if not lply:Alive() then
		local spect = lply:GetNWEntity("spect", spect)
		if not IsValid(spect) then return end

		local viewmode = lply:GetNWInt("viewmode",viewmode)
		
		if viewmode == 3 then
			if lply:GetMoveType()~=MOVETYPE_NOCLIP then
				lply:SetMoveType(MOVETYPE_NOCLIP)
			end
			lply:SetObserverMode(OBS_MODE_ROAMING)
			return
		else
			lply:SetPos(spect:GetPos())
		end
		
		local ent = hg.GetCurrentCharacter(spect)
		if not IsValid(ent) then return end
		
		local headBone = ent:LookupBone("ValveBiped.Bip01_Head1") or ent:LookupBone("ValveBiped.Bip01_Spine1") or 1
		local bon = ent:GetBoneMatrix(headBone)
		
		if not bon then 
			local eyePos = ent:EyePos()
			if eyePos and eyePos ~= vector_origin then
				pos = eyePos
				ang = ent:EyeAngles()
			else
				pos = ent:GetPos() + Vector(0, 0, 64)
				ang = ent:GetAngles()
			end
		else
			pos, ang = bon:GetTranslation(), bon:GetAngles()
		end

		local eyePos, eyeAng = lply:EyePos(), lply:EyeAngles()
		
		local tr = {}
		tr.start = pos
		tr.endpos = pos + eyeAng:Forward() * -120
		tr.filter = {ent, lply, spect}
		tr.mins = Vector(-4, -4, -4)
		tr.maxs = Vector(4, 4, 4)
		tr = util.TraceHull(tr)

		if viewmode == 2 then
			pos = tr.HitPos + eyeAng:Forward() * 8
			ang = eyeAng
		elseif viewmode == 1 then
			if ent ~= spect and IsValid(ent) then
				local eyeAtt = ent:GetAttachment(ent:LookupAttachment("eyes"))
				if eyeAtt then
					ang = eyeAtt.Ang
				else
					ang = spect:EyeAngles()
				end
			else
				ang = spect:EyeAngles()
			end
			pos = pos + spect:EyeAngles():Forward() * 8
		else
			pos = eyePos
			ang = eyeAng
		end
		
		ang[3] = 0
		
		local view
		local hg_newspectate = GetConVar("hg_newspectate")
		if hg_newspectate and hg_newspectate:GetBool() then
			if not lply.spectLastPos then
				lply.spectLastPos = pos
				lply.spectLastAng = ang
			end
			
			local lerpFactor = FrameTime() * 10
			lply.spectLastPos = LerpVector(lerpFactor, lply.spectLastPos, pos)
			lply.spectLastAng = LerpAngle(lerpFactor, lply.spectLastAng, ang)

			view = {
				origin = lply.spectLastPos,
				angles = lply.spectLastAng,
				fov = fov,
			}
		else
			view = {
				origin = pos,
				angles = ang,
				fov = fov,
			}
		end

		return view
	else
		lply.spectLastPos = nil
		lply.spectLastAng = nil
		lply:SetObserverMode(OBS_MODE_NONE)
	end
end)

zb.fade = zb.fade or 0

hook.Add("RenderScreenspaceEffects", "huyhuyUwU", function()
	if zb.fade > 0 then
		zb.fade = math.Approach(zb.fade, 0, FrameTime() * 1)

		surface.SetDrawColor(0, 0, 0, 255 * math.min(zb.fade, 1))
		surface.DrawRect(-1, -1, ScrW() + 1, ScrH() + 1 )
	end
end)

zb.ROUND_STATE = 0
net.Receive("RoundInfo", function()
	local rnd = net.ReadString()
	
	hook.Run("RoundInfoCalled", rnd)

	if zb.CROUND ~= rnd then
		if hg.DynaMusic then
			hg.DynaMusic:Stop()
		end
	end

	zb.CROUND = rnd

	zb.ROUND_STATE = net.ReadInt(4)
	
	if zb.ROUND_STATE == 0 then
		zb.fade = 7
	end

	if zb.CROUND ~= "" then
		if CurrentRound() then
			if zb.ROUND_STATE == 3 then
				if CurrentRound().EndRound then
					CurrentRound():EndRound()
				end
			elseif zb.ROUND_STATE == 1 then
				if CurrentRound().RoundStart then
					CurrentRound():RoundStart()
				end
			end
		end
	end
end)

if IsValid(scoreBoardMenu) then
	scoreBoardMenu:Remove()
	scoreBoardMenu = nil
end

hook.Add("Player Disconnected","retrymenu",function(data)
	if IsValid(scoreBoardMenu) then
		scoreBoardMenu:Remove()
		scoreBoardMenu = nil
	end
end)

--local hg_coolvetica = ConVarExists("hg_coolvetica") and GetConVar("hg_coolvetica") or CreateClientConVar("hg_coolvetica", "0", true, false, "changes every text to coolvetica because its good", 0, 1)
local hg_font = ConVarExists("hg_font") and GetConVar("hg_font") or CreateClientConVar("hg_font", "Bahnschrift", true, false, "Change UI text font")
local font = function() -- hg_coolvetica:GetBool() and "Coolvetica" or "Bahnschrift"
    local usefont = "Bahnschrift"

    if hg_font:GetString() ~= "" then
        usefont = hg_font:GetString()
    end

    return usefont
end

surface.CreateFont("ZB_InterfaceSmall", {
    font = font(),
    size = ScreenScale(6),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceMedium", {
    font = font(),
    size = ScreenScale(10),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_ScrappersMedium", {
    font = font(),
    size = ScreenScale(10),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceMediumLarge", {
    font = font(),
    size = 35,
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceLarge", {
    font = font(),
    size = ScreenScale(20),
    weight = 400,
    antialias = true
})

surface.CreateFont("ZB_InterfaceHumongous", {
    font = font(),
    size = 200,
    weight = 400,
    antialias = true
})

hg.playerInfo = hg.playerInfo or {}

local function SavePlayerInfoDebounced()
	timer.Create("ZB_SaveMutedDebounce", 0.5, 1, function()
		if not istable(hg.playerInfo) then return end
		local json = util.TableToJSON(hg.playerInfo)
		if isstring(json) then
			file.Write("zcity_muted.txt", json)
		end
	end)
end

local function addToPlayerInfo(ply, muted, volume)
	if not IsValid(ply) then return end
	hg.playerInfo[ply:SteamID()] = {muted and true or false, math.Clamp(tonumber(volume) or 1, 0, 1)}
	SavePlayerInfoDebounced()
end

local function ApplyPlayerAudioPrefs(ply)
	if not IsValid(ply) or not ply:IsPlayer() or not hg.playerInfo then return end
	local info = hg.playerInfo[ply:SteamID()]
	if not info then return end

	if not istable(info) then
		info = {info and true or false, 1}
		hg.playerInfo[ply:SteamID()] = info
	end

	if ply.SetMuted then
		ply:SetMuted(info[1] == true)
	end
	if ply.SetVoiceVolumeScale then
		ply:SetVoiceVolumeScale(info[2] or 1)
	end
end

hook.Add("NetworkEntityCreated", "ZB_ApplySavedMutePrefs", function(ent)
	if IsValid(ent) and ent:IsPlayer() then
		timer.Simple(0.2, function()
			ApplyPlayerAudioPrefs(ent)
		end)
	end
end)

hook.Add("InitPostEntity", "furryhuy", function()
	if file.Exists("zcity_muted.txt", "DATA") then
		local json = file.Read("zcity_muted.txt", "DATA")

		if json then
			hg.playerInfo = util.JSONToTable(json)
		end

		if hg.playerInfo then
			for i, ply in player.Iterator() do
				if not istable(hg.playerInfo[ply:SteamID()]) then
					local muted = hg.playerInfo[ply:SteamID()]
					hg.playerInfo[ply:SteamID()] = {}
					hg.playerInfo[ply:SteamID()][1] = muted
					hg.playerInfo[ply:SteamID()][2] = 1
				end-- compatibility with old json

				if hg.playerInfo[ply:SteamID()] then
					ply:SetMuted(hg.playerInfo[ply:SteamID()][1])
					ply:SetVoiceVolumeScale(hg.playerInfo[ply:SteamID()][2])
				end
			end	
		end
	end
end)

local colGray = Color(122,122,122,255)
local colBlue = Color(130,10,10)
local colBlueUp = Color(160,30,30)
local col = Color(255,255,255,255)

local colSpect1 = Color(75,75,75,255)
local colSpect2 = Color(85,85,85,255)

local colorBG = Color(55,55,55,255)
local colorBGBlacky = Color(40,40,40,255)

hg.muteall = false
hg.mutespect = false

local function OpenPlayerSoundSettings(selfa, ply)
	local Menu = DermaMenu()
	
	if not hg.playerInfo[ply:SteamID()] or not istable(hg.playerInfo[ply:SteamID()]) then addToPlayerInfo(ply, false, 1) end

	local mute = Menu:AddOption( hg.L("scoreboard.mute"), function(self)
		if hg.muteall then return end
		
		local nextMuted = not ply:IsMuted()
		self:SetChecked(nextMuted)
		ply:SetMuted(nextMuted)
		if IsValid(selfa) then
			selfa:SetImage(not nextMuted and "icon16/sound.png" or "icon16/sound_mute.png")
		end
		addToPlayerInfo(ply, nextMuted, hg.playerInfo[ply:SteamID()][2])
	end )

	mute:SetIsCheckable( true )
	mute:SetChecked( ply:IsMuted() )
	local volumeSlider = vgui.Create("DSlider", Menu)
	volumeSlider:SetLockY( 0.5 )
	volumeSlider:SetTrapInside( true )
	volumeSlider:SetSlideX(hg.playerInfo[ply:SteamID()][2]) 
	volumeSlider.OnValueChanged = function(self, x, y)
		if not IsValid(ply) then return end
		if hg.muteall or (hg.mutespect and not ply:Alive()) then return end
		hg.playerInfo[ply:SteamID()][2] = x
		ply:SetVoiceVolumeScale(hg.playerInfo[ply:SteamID()][2])
		addToPlayerInfo(ply, ply:IsMuted(), hg.playerInfo[ply:SteamID()][2])
	end

	function volumeSlider:Paint(w,h)
		draw.RoundedBox( 0, 0, 0, w, h, Color( 0, 0, 0 ) )
		draw.RoundedBox( 0, 0, 0, w*self:GetSlideX(), h, Color( 255, 0, 0 ) )
		draw.DrawText( ( math.Round( 100*self:GetSlideX(), 0 ) ).."%", "DermaDefault", w/2, h/4, color_white, TEXT_ALIGN_CENTER )
	end
	function volumeSlider.Knob.Paint(self) end

	Menu:AddPanel(volumeSlider)
	Menu:Open()
end



hook.Add("Player Getup", "nomorespect", function(ply)
	if not hg.mutespect then return end

	-- ply:SetMuted(ply.oldmutedspect)
	ply:SetVoiceVolumeScale(not hg.muteall and (hg.playerInfo[ply:SteamID()] and hg.playerInfo[ply:SteamID()][2] or 1) or 0)
	-- ply.oldmutedspect = nil

	-- if IsValid(ply.soundButton) then
		-- ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
	-- end
end)

hook.Add("Player_Death", "fixSpectatorVoiceMute", function(ply)
	if not hg.mutespect then return end

	-- ply.oldmutedspect = ply:IsMuted()
	-- ply:SetMuted(hg.mutespect)
	ply:SetVoiceVolumeScale(0)
	-- if IsValid(ply.soundButton) then
		-- ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
	-- end
end)

hook.Add("Player_Death", "fixSpectatorVoiceEffect", function(ply)
	if eightbit and eightbit.EnableEffect and ply.UserID then
		eightbit.EnableEffect(ply:UserID(), 0)
	end
end)

function GM:ScoreboardShow()
	if IsValid(scoreBoardMenu) then
		scoreBoardMenu:Remove()
		scoreBoardMenu = nil
	end
	Dynamic = 0
	scoreBoardMenu = vgui.Create("ZFrame")

	local sizeX,sizeY = ScrW() / 1.3 ,ScrH() / 1.2
	local posX,posY = ScrW() / 2 - sizeX / 2,ScrH() / 2 - sizeY / 2

	scoreBoardMenu:SetPos(posX,posY)
	scoreBoardMenu:SetSize(sizeX,sizeY)
	scoreBoardMenu:MakePopup()
	scoreBoardMenu:SetKeyboardInputEnabled( false )
	scoreBoardMenu:ShowCloseButton( false )

	local muteallbut = vgui.Create("DButton", scoreBoardMenu)
	local w, h = ScreenScale(30),ScreenScale(6)
	muteallbut:SetPos(scoreBoardMenu:GetWide()-w*2.3,scoreBoardMenu:GetTall() - h * 1.5)
	muteallbut:SetSize(w, h)
	muteallbut:SetText(hg.L("scoreboard.mute_all"))
	
	muteallbut.Paint = function(self,w,h)
		surface.SetDrawColor( not hg.muteall and 255 or 0, hg.muteall and 255 or 0, 0, 128)
        surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
	end

	muteallbut.DoClick = function(self,w,h)
		hg.muteall = not hg.muteall
		
		for i,ply in player.Iterator() do
			if hg.muteall then
				-- ply.oldmutedspect = ply:IsMuted()

				ply:SetVoiceVolumeScale(0)
				-- if IsValid(ply.soundButton) then
					-- ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
				-- end
			else
				ply:SetVoiceVolumeScale((not hg.mutespect or ply:Alive()) and (hg.playerInfo[ply:SteamID()] and hg.playerInfo[ply:SteamID()][2] or 1) or 0)
				-- ply:SetMuted(ply.oldmuted)
				-- if IsValid(ply.soundButton) then
					-- ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
				-- end
				-- ply.oldmuted = nil
			end
		end 
	end

	local mutespectbut = vgui.Create("DButton", scoreBoardMenu)
	local w, h = ScreenScale(30),ScreenScale(6)
	mutespectbut:SetPos(scoreBoardMenu:GetWide()-w*1.2,scoreBoardMenu:GetTall() - h * 1.5)
	mutespectbut:SetSize(w, h)
	mutespectbut:SetText(hg.L("scoreboard.mute_spectators"))
	
	mutespectbut.Paint = function(self,w,h)
		surface.SetDrawColor( not hg.mutespect and 255 or 0, hg.mutespect and 255 or 0, 0, 128)
        surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
	end

	mutespectbut.DoClick = function(self,w,h)
		hg.mutespect = not hg.mutespect
		
		for i,ply in player.Iterator() do
			if ply:Alive() then continue end

			if hg.mutespect then
				ply:SetVoiceVolumeScale(0)
				-- ply.oldmutedspect = ply:IsMuted()

				-- ply:SetMuted(true)
				-- if IsValid(ply.soundButton) then
					-- ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
				-- end
			else
				ply:SetVoiceVolumeScale(not hg.muteall and (hg.playerInfo[ply:SteamID()] and hg.playerInfo[ply:SteamID()][2] or 1) or 0)
				-- ply:SetMuted(ply.oldmutedspect)
				-- if IsValid(ply.soundButton) then
					-- ply.soundButton:SetImage(not ply:IsMuted() && "icon16/sound.png" || "icon16/sound_mute.png")
				-- end
				-- ply.oldmutedspect = nil
			end
		end 
	end

	local ServerName = GetHostName() or "ZCity | Developer Server | #01"
	local tick
	scoreBoardMenu.PaintOver = function(self,w,h)
		surface.SetDrawColor( 255, 0, 0, 128)
		surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )

		surface.SetFont( "ZB_InterfaceLarge" )
		surface.SetTextColor(col.r,col.g,col.b,col.a)
		local lengthX, lengthY = surface.GetTextSize(ServerName)
		surface.SetTextPos(w / 2 - lengthX/2,10)
		surface.DrawText(ServerName)

		local pCount, sCount = 0, 0
		for _, p in player.Iterator() do
			if p:Team() == TEAM_SPECTATOR then sCount = sCount + 1 else pCount = pCount + 1 end
		end

		local metaTxt = string.format("%s  |  %s", game.GetMap(), string.upper(tostring((CurrentRound and CurrentRound().name) or zb.CROUND or "")))
		surface.SetFont("ZB_InterfaceSmall")
		local mw, mh = surface.GetTextSize(metaTxt)
		surface.SetTextColor(215, 215, 215, 220)
		surface.SetTextPos(w * 0.5 - mw * 0.5, 10 + lengthY + 2)
		surface.DrawText(metaTxt)

		surface.SetFont( "ZB_InterfaceSmall" )
		surface.SetTextColor(col.r,col.g,col.b,col.a*0.1)
		local txt = hg.L("scoreboard.zc_version", hg.Version)
		local lengthX, lengthY = surface.GetTextSize(txt)
		surface.SetTextPos(w*0.01,h - lengthY - h*0.01)
		surface.DrawText(txt)

		surface.SetFont( "ZB_InterfaceMediumLarge" )
		surface.SetTextColor(col.r,col.g,col.b,col.a)
		local playersLabel = hg.L("scoreboard.players") .. " (" .. tostring(pCount) .. ")"
		local lengthX, lengthY = surface.GetTextSize(playersLabel)
		surface.SetTextPos(w / 4 - lengthX/2,ScreenScale(25))
		surface.DrawText(playersLabel)

		surface.SetFont( "ZB_InterfaceMediumLarge" )
		surface.SetTextColor(col.r,col.g,col.b,col.a)
		local spectLabel = hg.L("scoreboard.spectators") .. " (" .. tostring(sCount) .. ")"
		local lengthX, lengthY = surface.GetTextSize(spectLabel)
		surface.SetTextPos(w * 0.75 - lengthX/2,ScreenScale(25))
		surface.DrawText(spectLabel)
		tick = math.Round(1 / engine.ServerFrameTime())
		local txt = hg.L("scoreboard.sv_tick", tick)
		local lengthX, lengthY = surface.GetTextSize(txt)
		surface.SetTextPos(w * 0.5 - lengthX/2,ScreenScale(25))
		surface.DrawText(txt)
	end
	-- TEAMSELECTION
	if LocalPlayer():Team() ~= TEAM_SPECTATOR then
		local isPending = LocalPlayer():GetNW2Bool("PendingSpectator", false)
		local optOutBtn = vgui.Create("DButton", scoreBoardMenu)
		optOutBtn:SetPos(sizeX * 0.78, sizeY * 0.095)
		optOutBtn:SetSize(ScrW() / 10, ScrH() / 30)
		optOutBtn:SetText("")
		optOutBtn.DoClick = function()
			net.Start("ZB_TogglePendingSpectator")
			net.SendToServer()
			scoreBoardMenu:Remove()
			scoreBoardMenu = nil
		end
		optOutBtn.Paint = function(self, w, h)
			local active = LocalPlayer():GetNW2Bool("PendingSpectator", false)
			surface.SetDrawColor(active and 195 or 40, active and 130 or 40, 20, 195)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(active and 255 or 190, active and 195 or 40, 40, 200)
			surface.DrawOutlinedRect(0, 0, w, h, 1.5)
			local lblKey = active and "afk.btn_cancel_next" or "afk.btn_optout_next"
			local lblTxt = (hg.Lang and hg.Lang.Exists(lblKey)) and hg.L(lblKey) or (active and "Cancel Auto-Spec" or "Spec Next Round")
			draw.SimpleText(lblTxt, "ZB_InterfaceSmall", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		local SPECTATE = vgui.Create("DButton",scoreBoardMenu)
		SPECTATE:SetPos(sizeX * 0.925,sizeY * 0.095)
		SPECTATE:SetSize(ScrW() / 20,ScrH() / 30)
		SPECTATE:SetText("")
		
		SPECTATE.DoClick = function()
			net.Start("ZB_SpecMode")
				net.WriteBool(true)
			net.SendToServer()
			scoreBoardMenu:Remove()
			scoreBoardMenu = nil
		end

		SPECTATE.Paint = function(self,w,h)
			surface.SetDrawColor( 255, 0, 0, 128)
			surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
			surface.SetFont( "ZB_InterfaceMedium" )
			surface.SetTextColor(col.r,col.g,col.b,col.a)
			local joinText = hg.L("scoreboard.join")
			local lengthX, lengthY = surface.GetTextSize(joinText)
			surface.SetTextPos(w / 2 - lengthX / 2, 2)
			surface.DrawText(joinText)
		end
	end

	if LocalPlayer():Team() == TEAM_SPECTATOR then
		local PLAYING = vgui.Create("DButton",scoreBoardMenu)
		PLAYING:SetPos(sizeX * 0.010,sizeY * 0.095)
		PLAYING:SetSize(ScrW() / 20,ScrH() / 30)
		PLAYING:SetText("")
		
		PLAYING.DoClick = function()
			net.Start("ZB_SpecMode")
				net.WriteBool(false)
			net.SendToServer()
			scoreBoardMenu:Remove()
			scoreBoardMenu = nil
		end

		PLAYING.Paint = function(self,w,h)
			surface.SetDrawColor( 255, 0, 0, 128)
			surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
			surface.SetFont( "ZB_InterfaceMedium" )
			surface.SetTextColor(col.r,col.g,col.b,col.a)
			local joinText = hg.L("scoreboard.join")
			local lengthX, lengthY = surface.GetTextSize(joinText)
			surface.SetTextPos(w / 2 - lengthX / 2, 2)
			surface.DrawText(joinText)
		end
	end

	--без матов

	local DScrollPanel = vgui.Create("DScrollPanel", scoreBoardMenu)
	DScrollPanel:SetPos(10, ScreenScaleH(58))
	DScrollPanel:SetSize(sizeX/2 - 10, sizeY - ScreenScaleH(72))
	function DScrollPanel:Paint( w, h )
		-- BlurBackground(self)

		surface.SetDrawColor(0, 0, 0, 125)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor( 255, 0, 0, 128)
        surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
	end

	local disappearance = lply:GetNetVar("disappearance", nil)
	for i, ply in player.Iterator() do -- надо это говно переделать.
		if ply:Team() == TEAM_SPECTATOR then continue end
		if CurrentRound().name == "fear" and not ply:Alive() then continue end
		if disappearance and ply ~= lply then continue end

		local but = vgui.Create("DButton", DScrollPanel)
		but:SetSize(100, ScreenScaleH(22))
		but:Dock(TOP)
		but:DockMargin(8, 6, 8, -1)
		but:SetText("")
		
		local soundButton = vgui.Create("DImageButton", but)
		soundButton:Dock(RIGHT)
		soundButton:SetSize( 30, 0 )
		soundButton:DockMargin(5,10,45,10)
		
		soundButton:SetImage(not ply:IsMuted() and "icon16/sound.png" or "icon16/sound_mute.png") 
		soundButton.DoClick = function(self)
			OpenPlayerSoundSettings(self, ply) 
		end
		ply.soundButton = soundButton
	
		but.Paint = function(self, w, h)
			if not IsValid(ply) then return end
			surface.SetDrawColor(colBlueUp.r, colBlueUp.g, colBlueUp.b, colBlueUp.a)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(colBlue.r, colBlue.g, colBlue.b, colBlue.a)
			surface.DrawRect(0, h / 2, w, h / 2)
	
			surface.SetFont("ZB_InterfaceMediumLarge")
			surface.SetTextColor(col.r, col.g, col.b, col.a)
			local plyName = ply:Name() or hg.L("scoreboard.he_quited")
			local lengthX, lengthY = surface.GetTextSize(plyName)
			surface.SetTextPos(15, h / 2 - lengthY / 2)
			surface.DrawText(plyName)
	
			surface.SetFont("ZB_InterfaceMediumLarge")
			surface.SetTextColor(col.r, col.g, col.b, col.a)
			local plyPing = ply:Ping() or hg.L("scoreboard.he_quited")
			local lengthX, lengthY = surface.GetTextSize(plyPing)
			surface.SetTextPos(w - lengthX - 15, h / 2 - lengthY / 2)
			surface.DrawText(plyPing)
		end

		function but:DoClick()
			self:DoRightClick()
		end

		function but:DoRightClick()
			local Menu = DermaMenu()
			Menu:AddOption( hg.L("scoreboard.account"), function(self)
				zb.Experience.AccountMenu( ply )
			end)
			Menu:AddOption( hg.L("scoreboard.copy_steamid"), function(self)
				SetClipboardText(ply:SteamID())
			end)

			Menu:Open()
		end
	
		DScrollPanel:AddItem(but)
	end
	-- SPECTATORS
	local DScrollPanel = vgui.Create("DScrollPanel", scoreBoardMenu)
	DScrollPanel:SetPos(sizeX/2 + 5, ScreenScaleH(58))
	DScrollPanel:SetSize(sizeX/2 - 15, sizeY - ScreenScaleH(72))
	function DScrollPanel:Paint( w, h )
		-- BlurBackground(self)

		surface.SetDrawColor(0, 0, 0, 125)
		surface.DrawRect(0, 0, w, h)

		surface.SetDrawColor( 255, 0, 0, 128)
        surface.DrawOutlinedRect( 0, 0, w, h, 2.5 )
	end

	for i, ply in player.Iterator() do
		if ply:Team() ~= TEAM_SPECTATOR then continue end
		if CurrentRound().name == "fear" and not ply:Alive() then continue end
		if disappearance and ply ~= lply then continue end

		local but = vgui.Create("DButton", DScrollPanel)
		but:SetSize(100, ScreenScaleH(22))
		but:Dock(TOP)
		but:DockMargin( 8, 6, 8, -1 )
		but:SetText("")

		local soundButton = vgui.Create("DImageButton", but)
		soundButton:Dock(RIGHT)
		soundButton:SetSize( 30, 0 )
		soundButton:DockMargin(5,10,45,10)
		
		soundButton:SetImage(not ply:IsMuted() and "icon16/sound.png" or "icon16/sound_mute.png") 
		soundButton.DoClick = function(self)
			OpenPlayerSoundSettings(self, ply)
		end
		ply.soundButton = soundButton

		but.Paint = function(self,w,h)
			if not IsValid(ply) then return end
			surface.SetDrawColor(colSpect2.r,colSpect2.g,colSpect2.b,colSpect2.a)
			surface.DrawRect(0,0,w,h)
			surface.SetDrawColor(colSpect1.r,colSpect1.g,colSpect1.b,colSpect1.a)
			surface.DrawRect(0,h/2,w,h/2)

			surface.SetFont( "ZB_InterfaceMediumLarge" )
			surface.SetTextColor(col.r,col.g,col.b,col.a)
			local plyName = ply:Name() or hg.L("scoreboard.he_quited")
			local lengthX, lengthY = surface.GetTextSize(plyName)
			surface.SetTextPos(15,h/2 - lengthY/2)
			surface.DrawText(plyName)

			surface.SetFont( "ZB_InterfaceMediumLarge" )
			surface.SetTextColor(col.r,col.g,col.b,col.a)
			local plyPing = ply:Ping() or hg.L("scoreboard.he_quited")
			local lengthX, lengthY = surface.GetTextSize(plyPing)
			surface.SetTextPos(w - lengthX -15,h/2 - lengthY/2)
			surface.DrawText(plyPing)
		end

		function but:DoClick()
			if ply:IsBot() then chat.AddText(hg.L("common.that_bot")) return end
			gui.OpenURL("https://steamcommunity.com/profiles/"..ply:SteamID64())
		end

		function but:DoRightClick()
			local Menu = DermaMenu()
			Menu:AddOption( hg.L("scoreboard.account"), function(self)
				zb.Experience.AccountMenu( ply )
			end)
			Menu:AddOption( hg.L("scoreboard.copy_steamid"), function(self)
				SetClipboardText(ply:SteamID())
			end)
			--Menu:AddOption( "Medal", function(self) 
			--	zb.Experience.OpenMenu(ply)
			--	timer.Simple( .1, function()
			--		zb.Experience.Menu(ply)
			--	end)
			--end) 

			Menu:Open()
		end

		DScrollPanel:AddItem(but)
	end

	return true
end

function GM:ScoreboardHide()
	if IsValid(scoreBoardMenu) then
		scoreBoardMenu:Close()
		scoreBoardMenu = nil
	end
end

-- свет от молнии а саму молнию я не сделал skill issue
if CLIENT then
	net.Receive("PunishLightningEffect", function()
		local target = net.ReadEntity()
		if not IsValid(target) then return end
		local dlight = DynamicLight(target:EntIndex())
		if dlight then
			dlight.pos = target:GetPos()
			dlight.r = 126
			dlight.g = 139
			dlight.b = 212
			dlight.brightness = 1
			dlight.Decay = 1000
			dlight.Size = 500
			dlight.DieTime = CurTime() + 1
		end
	end)
end

local lightningMaterial = Material("sprites/lgtning")

net.Receive("AnotherLightningEffect", function()
    local target = net.ReadEntity()
	if not IsValid(target) then return end
    local points = {}
    for i = 1, 27 do
        points[i] = target:GetPos() + Vector(0, 0, i * 50) + Vector(math.Rand(-20,20),math.Rand(-20,20),math.Rand(-20,20))
    end
    hook.Add( "PreDrawTranslucentRenderables", "LightningExample", function(isDrawingDepth, isDrawingSkybox)
        if isDrawingDepth or isDrawingSkybox then return end
        local uv = math.Rand(0, 1)
        render.OverrideBlend( true, BLEND_SRC_COLOR, BLEND_SRC_ALPHA, BLENDFUNC_ADD, BLEND_ONE, BLEND_ZERO, BLENDFUNC_ADD )
        render.SetMaterial(lightningMaterial)
        render.StartBeam(27)
        for i = 1, 27 do
            render.AddBeam(points[i], 20, uv * i, Color(255,255,255,255))
        end
        render.EndBeam()
        render.OverrideBlend( false )
    end )
    timer.Simple(0.1, function()
        hook.Remove("PreDrawTranslucentRenderables", "LightningExample")
    end)
end)

function GM:AddHint( name, delay )
	return false
end

hook.Add("Player Spawn", "GuiltKnown",function(ply)
	if ply == LocalPlayer() then
		system.FlashWindow()
	end
end)
