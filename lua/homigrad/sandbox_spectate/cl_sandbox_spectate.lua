if engine.ActiveGamemode() ~= "sandbox" then return end

local sbSpecActive = false
local sbSpecTarget = NULL
local sbSpecViewMode = 3
local sbLastPos = nil
local sbLastAng = nil
local hullZero = Vector(0, 0, 0)

local keyDownAttack = false
local keyDownAttack2 = false
local keyDownReload = false
local keyDownJump = false

net.Receive("ICity_SBSpec_State", function()
	sbSpecActive = net.ReadBool()
	sbSpecTarget = net.ReadEntity()
	sbSpecViewMode = net.ReadInt(4)

	if not sbSpecActive then
		sbLastPos = nil
		sbLastAng = nil
		sbSpecTarget = NULL
		sbSpecViewMode = 3
		return
	end

	follow = nil
	sbLastPos = nil
	sbLastAng = nil

	timer.Simple(0.05, function()
		local lp = LocalPlayer()
		if not IsValid(lp) or not sbSpecActive then return end
		lp:SetHull(-hullZero, hullZero)
		lp:SetHullDuck(-hullZero, hullZero)
		if sbSpecViewMode == 3 then
			lp:SetMoveType(MOVETYPE_NOCLIP)
			lp:SetObserverMode(OBS_MODE_ROAMING)
		end
	end)
end)

local function SendSpecInput(key)
	net.Start("ICity_SBSpec_Input")
	net.WriteInt(key, 32)
	net.SendToServer()
end

hook.Add("Think", "ICity_SBSpec_Controls", function()
	local lp = LocalPlayer()
	if not IsValid(lp) or not lp:GetNWBool("ICitySandboxSpec", false) or lp:Alive() then return end
	if vgui.CursorVisible() or gui.IsGameUIVisible() then
		keyDownAttack = false
		keyDownAttack2 = false
		keyDownReload = false
		keyDownJump = false
		return
	end

	local vm = lp:GetNWInt("viewmode", sbSpecViewMode)

	if lp:KeyDown(IN_ATTACK) then
		if not keyDownAttack then
			keyDownAttack = true
			SendSpecInput(IN_ATTACK)
		end
	else
		keyDownAttack = false
	end

	if lp:KeyDown(IN_ATTACK2) then
		if not keyDownAttack2 then
			keyDownAttack2 = true
			SendSpecInput(IN_ATTACK2)
		end
	else
		keyDownAttack2 = false
	end

	if lp:KeyDown(IN_RELOAD) then
		if not keyDownReload then
			keyDownReload = true
			SendSpecInput(IN_RELOAD)
		end
	else
		keyDownReload = false
	end

	if lp:KeyDown(IN_JUMP) and vm ~= 3 then
		if not keyDownJump then
			keyDownJump = true
			SendSpecInput(IN_JUMP)
		end
	else
		keyDownJump = false
	end
end)

hook.Add("HG_CalcView", "ICity_SBSpec_CalcView", function(ply, origin, angles, fov)
	local lp = LocalPlayer()
	if not IsValid(lp) or not lp:GetNWBool("ICitySandboxSpec", false) or lp:Alive() then
		sbLastPos = nil
		sbLastAng = nil
		return
	end

	if istable(fov) then return end

	local vm = lp:GetNWInt("viewmode", sbSpecViewMode)
	if vm == 3 then
		if lp:GetMoveType() ~= MOVETYPE_NOCLIP then
			lp:SetMoveType(MOVETYPE_NOCLIP)
		end
		lp:SetObserverMode(OBS_MODE_ROAMING)
		sbLastPos = nil
		sbLastAng = nil
		return
	end

	local target = lp:GetNWEntity("spect", sbSpecTarget)
	if not IsValid(target) then
		lp:SetObserverMode(OBS_MODE_ROAMING)
		return
	end

	local charEnt = (hg.GetCurrentCharacter and hg.GetCurrentCharacter(target)) or target
	if not IsValid(charEnt) then return end

	local headBone = charEnt:LookupBone("ValveBiped.Bip01_Head1") or charEnt:LookupBone("ValveBiped.Bip01_Spine1") or 1
	local mat = charEnt:GetBoneMatrix(headBone)
	local pos, ang

	if mat then
		pos, ang = mat:GetTranslation(), mat:GetAngles()
	else
		local eyePos = charEnt:EyePos()
		if eyePos and eyePos ~= vector_origin then
			pos = eyePos
			ang = charEnt:EyeAngles()
		else
			pos = charEnt:GetPos() + Vector(0, 0, 64)
			ang = charEnt:GetAngles()
		end
	end

	local eyeAng = lp:EyeAngles()
	if vm == 2 then
		local tr = util.TraceHull({
			start = pos,
			endpos = pos + eyeAng:Forward() * -120,
			filter = { charEnt, lp, target },
			mins = Vector(-4, -4, -4),
			maxs = Vector(4, 4, 4),
		})
		pos = tr.HitPos + eyeAng:Forward() * 8
		ang = eyeAng
	else
		if charEnt ~= target and IsValid(charEnt) then
			local attIdx = charEnt:LookupAttachment("eyes")
			local eyeAtt = attIdx and attIdx > 0 and charEnt:GetAttachment(attIdx) or nil
			ang = eyeAtt and eyeAtt.Ang or target:EyeAngles()
		else
			ang = target:EyeAngles()
		end
		pos = pos + target:EyeAngles():Forward() * 8
	end

	ang[3] = 0

	local smoothCvar = GetConVar("hg_newspectate")
	if smoothCvar and smoothCvar:GetBool() then
		if not sbLastPos then
			sbLastPos = pos
			sbLastAng = ang
		end
		local lerpFactor = math.min(1, FrameTime() * 10)
		sbLastPos = LerpVector(lerpFactor, sbLastPos, pos)
		sbLastAng = LerpAngle(lerpFactor, sbLastAng, ang)
		return {
			origin = sbLastPos,
			angles = sbLastAng,
			fov = fov,
		}
	end

	return {
		origin = pos,
		angles = ang,
		fov = fov,
	}
end)

local colHudBg = Color(12, 12, 15, 205)
local colHudAccent = Color(175, 35, 35, 225)
local colHudMeta = Color(235, 195, 195)
local colHudHint = Color(205, 205, 212)

hook.Add("HUDPaint", "ICity_SBSpec_HUD", function()
	local lp = LocalPlayer()
	if not IsValid(lp) or not lp:GetNWBool("ICitySandboxSpec", false) or lp:Alive() then return end

	local sw, sh = ScrW(), ScrH()
	local barH = 66
	local barY = sh - barH - 12
	local barW = math.min(sw * 0.72, 780)
	local barX = (sw - barW) * 0.5

	surface.SetDrawColor(colHudBg)
	surface.DrawRect(barX, barY, barW, barH)
	surface.SetDrawColor(colHudAccent)
	surface.DrawRect(barX, barY, barW, 2)
	surface.DrawOutlinedRect(barX, barY, barW, barH, 1)

	local curVM = lp:GetNWInt("viewmode", sbSpecViewMode)
	local target = lp:GetNWEntity("spect", sbSpecTarget)

	local topLine
	if curVM == 3 then
		topLine = (hg.Lang and hg.Lang.Exists("sbspec.freeroam")) and hg.L("sbspec.freeroam") or "Free Roam Observer"
	elseif IsValid(target) then
		local charName = (target.GetPlayerName and target:GetPlayerName()) or target:Name()
		topLine = (hg.Lang and hg.Lang.Exists("sbspec.observing")) and hg.L("sbspec.observing", target:Name()) or ("Observing: " .. target:Name())
		if isstring(charName) and charName ~= "" and charName ~= target:Name() then
			topLine = topLine .. "  (" .. charName .. ")"
		end
	else
		topLine = (hg.Lang and hg.Lang.Exists("sbspec.waiting")) and hg.L("sbspec.waiting") or "Observer Mode"
	end

	local vmKey = (curVM == 1 and "spectate.vm_1p") or (curVM == 2 and "spectate.vm_3p") or "spectate.vm_free"
	local vmLabel = (hg.Lang and hg.Lang.Exists(vmKey)) and hg.L(vmKey) or (curVM == 1 and "1P" or curVM == 2 and "3P" or "FREE")

	local aliveCnt = 0
	for _, p in player.Iterator() do
		if IsValid(p) and p:Alive() and p:Team() ~= TEAM_SPECTATOR and not p:GetNWBool("ICitySandboxSpec", false) then
			aliveCnt = aliveCnt + 1
		end
	end

	local aliveText = (hg.Lang and hg.Lang.Exists("spectate.alive_count")) and hg.L("spectate.alive_count", tostring(aliveCnt)) or ("Alive: " .. tostring(aliveCnt))
	local metaLine = vmLabel .. "  |  SANDBOX  |  " .. aliveText
	local hintLine = (hg.Lang and hg.Lang.Exists("sbspec.hint")) and hg.L("sbspec.hint") or "[LMB / RMB] Switch Player  |  [R] 1P/3P/Free  |  [Space] Free Roam  |  !spec Exit"

	draw.SimpleText(topLine, "HomigradFont", barX + 16, barY + 21, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(metaLine, "HomigradFontSmall", barX + barW - 16, barY + 21, colHudMeta, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(hintLine, "HomigradFontSmall", barX + barW * 0.5, barY + 46, colHudHint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
