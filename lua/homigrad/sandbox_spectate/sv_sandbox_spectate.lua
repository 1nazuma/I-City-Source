if engine.ActiveGamemode() ~= "sandbox" then return end

hg = hg or {}
hg.SandboxSpectate = hg.SandboxSpectate or {}
local SB = hg.SandboxSpectate

local hg_sandbox_spectate_enable = ConVarExists("hg_sandbox_spectate_enable") and GetConVar("hg_sandbox_spectate_enable")
	or CreateConVar("hg_sandbox_spectate_enable", "1", bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY), "Sandbox spectator mode policy (0 = disabled, 1 = everyone, 2 = admins only).", 0, 2)

util.AddNetworkString("ICity_SBSpec_State")
util.AddNetworkString("ICity_SBSpec_Input")

local function SendSpecNotice(ply, key, fallback)
	if not IsValid(ply) then return end
	if hg and hg.Lang and hg.Lang.SendChat then
		hg.Lang.SendChat(ply, key)
		return
	end
	ply:ChatPrint(fallback)
end

local function CanUseSandboxSpectate(ply)
	if not IsValid(ply) or not ply:IsPlayer() then return false, "sbspec.disabled", "Spectator mode is disabled." end
	local mode = hg_sandbox_spectate_enable:GetInt()
	if mode <= 0 then
		return false, "sbspec.disabled", "Sandbox spectator mode is currently disabled."
	end
	if mode == 2 and not ply:IsAdmin() then
		return false, "sbspec.admin_only", "Sandbox spectator mode is restricted to admins."
	end
	return true
end

local function GetSpectateTargets(excludePly)
	local out = {}
	for _, p in player.Iterator() do
		if not IsValid(p) or p == excludePly then continue end
		if not p:Alive() then continue end
		if p:Team() == TEAM_SPECTATOR then continue end
		if p:GetNWBool("ICitySandboxSpec", false) then continue end
		out[#out + 1] = p
	end

	table.sort(out, function(a, b)
		return a:EntIndex() < b:EntIndex()
	end)
	return out
end

local function SyncSpectateState(ply)
	if not IsValid(ply) then return end
	local active = ply:GetNWBool("ICitySandboxSpec", false)
	local target = active and ply._sbSpecTarget or NULL
	local vm = active and (ply._sbSpecViewMode or 3) or 0
	if not IsValid(target) then target = NULL end

	ply:SetNWEntity("spect", target)
	ply:SetNWInt("viewmode", vm)

	net.Start("ICity_SBSpec_State")
	net.WriteBool(active)
	net.WriteEntity(target)
	net.WriteInt(vm, 4)
	net.Send(ply)
end

function SB.IsSpectating(ply)
	return IsValid(ply) and ply:GetNWBool("ICitySandboxSpec", false)
end

function SB.Enter(ply, forceBypass)
	if not IsValid(ply) or not ply:IsPlayer() then return false end
	if ply:GetNWBool("ICitySandboxSpec", false) then return true end

	if not forceBypass then
		local allowed, denyKey, denyFallback = CanUseSandboxSpectate(ply)
		if not allowed then
			SendSpecNotice(ply, denyKey, denyFallback)
			return false
		end
	end

	if ply:InVehicle() then
		ply:ExitVehicle()
	end

	if IsValid(ply.FakeRagdoll) then
		if hg.FakeUp then
			pcall(hg.FakeUp, ply, nil, true)
		end
		if IsValid(ply.FakeRagdoll) then
			SafeRemoveEntity(ply.FakeRagdoll)
		end
		ply.FakeRagdoll = nil
		ply:SetNWEntity("FakeRagdoll", NULL)
	end

	local oldTeam = ply:Team()
	ply._sbSpecOldTeam = (oldTeam ~= TEAM_SPECTATOR) and oldTeam or TEAM_UNASSIGNED
	local savedPos = ply:GetPos()
	local savedAng = ply:EyeAngles()

	ply:SetNWBool("ICitySandboxSpec", true)
	ply:StripWeapons()
	ply:SetTeam(TEAM_SPECTATOR)
	if ply:Alive() then
		ply:KillSilent()
	end
	ply:Spectate(OBS_MODE_ROAMING)
	ply:SetMoveType(MOVETYPE_NOCLIP)
	ply:SetPos(savedPos + Vector(0, 0, 56))
	ply:SetEyeAngles(savedAng)

	local targets = GetSpectateTargets(ply)
	ply._sbSpecIdx = 1
	ply._sbSpecTarget = targets[1] or NULL
	ply._sbSpecViewMode = 3

	SyncSpectateState(ply)
	SendSpecNotice(ply, "sbspec.entered", "[Spectator] Entered Sandbox Observer Mode. Use !spec to return.")
	return true
end

function SB.Exit(ply, skipSpawn, forceExit)
	if not IsValid(ply) or not ply:IsPlayer() then return false end
	if not ply:GetNWBool("ICitySandboxSpec", false) then return false end

	if not forceExit and hg.SandboxPVP and hg.SandboxPVP.ShouldLockSpectator and hg.SandboxPVP.ShouldLockSpectator(ply) then
		SendSpecNotice(ply, "sbpvp.spec_locked", "[PVP] You are locked in spectator until the current round ends.")
		return false
	end

	ply:SetNWBool("ICitySandboxSpec", false)
	ply:SetNWEntity("spect", NULL)
	ply:SetNWInt("viewmode", 0)
	ply._sbSpecTarget = nil
	ply._sbSpecViewMode = nil
	ply._sbSpecIdx = nil

	ply:UnSpectate()
	ply:SetObserverMode(OBS_MODE_NONE)
	ply:SetTeam(ply._sbSpecOldTeam or TEAM_UNASSIGNED)
	ply._sbSpecOldTeam = nil

	net.Start("ICity_SBSpec_State")
	net.WriteBool(false)
	net.WriteEntity(NULL)
	net.WriteInt(0, 4)
	net.Send(ply)

	if not skipSpawn then
		ply:Spawn()
		SendSpecNotice(ply, "sbspec.exited", "[Spectator] Exited Sandbox Observer Mode.")
	end
	return true
end

function SB.Toggle(ply)
	if not IsValid(ply) or not ply:IsPlayer() then return false end
	if ply:GetNWBool("ICitySandboxSpec", false) then
		return SB.Exit(ply, false)
	end
	return SB.Enter(ply)
end

local function MoveToTargetFreePos(ply, target)
	if not IsValid(ply) or not IsValid(target) then return end
	local charEnt = (hg.GetCurrentCharacter and hg.GetCurrentCharacter(target)) or target
	local basePos = IsValid(charEnt) and charEnt:GetPos() or target:GetPos()
	ply:SetPos(basePos + Vector(0, 0, 56))
end

net.Receive("ICity_SBSpec_Input", function(_, ply)
	if not IsValid(ply) or not ply:GetNWBool("ICitySandboxSpec", false) then return end
	local now = CurTime()
	if (ply._nextSBSpecInput or 0) > now then return end
	ply._nextSBSpecInput = now + 0.08

	local key = net.ReadInt(32)
	local targets = GetSpectateTargets(ply)
	local curVM = ply._sbSpecViewMode or 3

	if #targets == 0 then
		ply._sbSpecTarget = NULL
		ply._sbSpecViewMode = 3
		ply:SetObserverMode(OBS_MODE_ROAMING)
		ply:SetMoveType(MOVETYPE_NOCLIP)
		SyncSpectateState(ply)
		return
	end

	local idx = math.Clamp(ply._sbSpecIdx or 1, 1, #targets)
	if IsValid(ply._sbSpecTarget) then
		for i = 1, #targets do
			if targets[i] == ply._sbSpecTarget then
				idx = i
				break
			end
		end
	end

	if key == IN_ATTACK then
		idx = (idx % #targets) + 1
		ply._sbSpecIdx = idx
		ply._sbSpecTarget = targets[idx]
		if curVM == 3 then
			ply._sbSpecViewMode = 2
		end
		MoveToTargetFreePos(ply, ply._sbSpecTarget)
		SyncSpectateState(ply)
	elseif key == IN_ATTACK2 then
		idx = idx - 1
		if idx < 1 then idx = #targets end
		ply._sbSpecIdx = idx
		ply._sbSpecTarget = targets[idx]
		if curVM == 3 then
			ply._sbSpecViewMode = 2
		end
		MoveToTargetFreePos(ply, ply._sbSpecTarget)
		SyncSpectateState(ply)
	elseif key == IN_RELOAD then
		local nextVM = (curVM % 3) + 1
		if nextVM == 3 and IsValid(ply._sbSpecTarget) then
			MoveToTargetFreePos(ply, ply._sbSpecTarget)
			ply:SetObserverMode(OBS_MODE_ROAMING)
			ply:SetMoveType(MOVETYPE_NOCLIP)
		else
			ply._sbSpecTarget = targets[idx]
		end
		ply._sbSpecIdx = idx
		ply._sbSpecViewMode = nextVM
		SyncSpectateState(ply)
	elseif key == IN_JUMP and curVM ~= 3 then
		if IsValid(ply._sbSpecTarget) then
			MoveToTargetFreePos(ply, ply._sbSpecTarget)
		end
		ply._sbSpecViewMode = 3
		ply:SetObserverMode(OBS_MODE_ROAMING)
		ply:SetMoveType(MOVETYPE_NOCLIP)
		SyncSpectateState(ply)
	end
end)

hook.Add("PlayerDeathThink", "ICity_SBSpec_Hold", function(ply)
	if IsValid(ply) and ply:GetNWBool("ICitySandboxSpec", false) then
		return false
	end
end)

hook.Add("PlayerSpawn", "ICity_SBSpec_Cleanup", function(ply)
	if IsValid(ply) and ply:GetNWBool("ICitySandboxSpec", false) then
		SB.Exit(ply, true)
	end
end)

hook.Add("SetupPlayerVisibility", "ICity_SBSpec_PVS", function(ply)
	if not IsValid(ply) or not ply:GetNWBool("ICitySandboxSpec", false) then return end
	if (ply._sbSpecViewMode or 3) == 3 then return end

	local target = ply._sbSpecTarget
	if IsValid(target) then
		local charEnt = (hg.GetCurrentCharacter and hg.GetCurrentCharacter(target)) or target
		if IsValid(charEnt) and not charEnt:TestPVS(ply) then
			AddOriginToPVS(charEnt:GetPos())
		end
	end
end)

timer.Create("ICity_SBSpec_Maintain", 0.25, 0, function()
	for _, ply in player.Iterator() do
		if not IsValid(ply) or not ply:GetNWBool("ICitySandboxSpec", false) then continue end
		local vm = ply._sbSpecViewMode or 3
		if vm == 3 then continue end

		local target = ply._sbSpecTarget
		if not IsValid(target) or not target:Alive() or target:Team() == TEAM_SPECTATOR or target:GetNWBool("ICitySandboxSpec", false) then
			local targets = GetSpectateTargets(ply)
			if #targets > 0 then
				ply._sbSpecIdx = 1
				ply._sbSpecTarget = targets[1]
				MoveToTargetFreePos(ply, targets[1])
			else
				ply._sbSpecTarget = NULL
				ply._sbSpecViewMode = 3
				ply:SetObserverMode(OBS_MODE_ROAMING)
				ply:SetMoveType(MOVETYPE_NOCLIP)
			end
			SyncSpectateState(ply)
		else
			local charEnt = (hg.GetCurrentCharacter and hg.GetCurrentCharacter(target)) or target
			if IsValid(charEnt) then
				ply:SetPos(charEnt:GetPos())
			end
		end
	end
end)

local function BlockWhileSpectating(ply)
	if IsValid(ply) and ply:GetNWBool("ICitySandboxSpec", false) then
		return false
	end
end

for _, hookName in ipairs({
	"PlayerUse",
	"CanPlayerSuicide",
	"PlayerCanPickupWeapon",
	"PlayerCanPickupItem",
	"PlayerSpawnProp",
	"PlayerSpawnObject",
	"PlayerSpawnNPC",
	"PlayerSpawnSENT",
	"PlayerSpawnSWEP",
	"PlayerSpawnVehicle",
	"PlayerSpawnRagdoll",
	"PlayerSpawnEffect",
}) do
	hook.Add(hookName, "ICity_SBSpec_Guard", BlockWhileSpectating)
end

local SPEC_CHAT_COMMANDS = {
	["!spec"] = true,
	["/spec"] = true,
	["!spectate"] = true,
	["/spectate"] = true,
}

hook.Add("PlayerSay", "ICity_SBSpec_ChatCmd", function(ply, text)
	if not IsValid(ply) or not isstring(text) then return end
	local cmd = string.lower(string.Trim(text))
	if not SPEC_CHAT_COMMANDS[cmd] then return end
	SB.Toggle(ply)
	return ""
end)

local function FindTargetByQuery(query)
	local q = string.lower(string.Trim(query or ""))
	if q == "" then return nil end
	for _, p in player.Iterator() do
		if IsValid(p) and string.find(string.lower(p:Nick()), q, 1, true) then
			return p
		end
	end
	return nil
end

local function HandleSpecCommand(ply, _, args)
	if not IsValid(ply) then return end
	if args and args[1] and args[1] ~= "" and ply:IsAdmin() then
		local target = FindTargetByQuery(table.concat(args, " "))
		if IsValid(target) then
			SB.Toggle(target)
			return
		end
	end
	SB.Toggle(ply)
end

concommand.Add("hg_spectate", HandleSpecCommand)
concommand.Add("hg_sb_spectate", HandleSpecCommand)
