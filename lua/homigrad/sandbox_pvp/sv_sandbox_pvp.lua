if engine.ActiveGamemode() ~= "sandbox" then return end

hg = hg or {}
hg.SandboxPVP = hg.SandboxPVP or {}
local PVP = hg.SandboxPVP

util.AddNetworkString("ICity_SBPVP_Sync")
util.AddNetworkString("ICity_SBPVP_Spawns")
util.AddNetworkString("ICity_SBPVP_Action")
util.AddNetworkString("ICity_SBPVP_OpenMenu")

local DATA_DIR = "icity_sandbox_pvp"
local MAX_SPAWNS_PER_FACTION = 32

local state = PVP.STATE_IDLE
local countdownEnd = 0
local countdownForced = false
local roundStartTime = 0
local endedUntil = 0
local lastWinner = 0
local scores = { [1] = 0, [2] = 0 }

local autoStart = true
local resetOnStart = true
local lockBuild = true
local cleanCorpses = false
local infiniteHandcuffs = true
local softTimeLimit = 180
local hardTimeLimit = 300
local softLimitTriggered = false
local lastWinReason = ""
local roundCounter = 0

local factions = {
	[1] = {
		name = PVP.DefaultFactions[1].name,
		className = PVP.DefaultFactions[1].className,
		spawns = {},
	},
	[2] = {
		name = PVP.DefaultFactions[2].name,
		className = PVP.DefaultFactions[2].className,
		spawns = {},
	},
}

local playerFaction = {}
local playerReady = {}
local roundParticipants = {}
local playerAssignedSpawn = {}

local function GetSID(ply)
	if not IsValid(ply) then return "" end
	local sid = ply:SteamID64()
	if not isstring(sid) or sid == "" then
		sid = ply:SteamID() or tostring(ply:UserID())
	end
	return sid
end

local function NotifyPlayer(ply, key, fallback, ...)
	if not IsValid(ply) then return end
	if hg and hg.Lang and hg.Lang.SendChat then
		hg.Lang.SendChat(ply, key, ...)
		return
	end
	ply:ChatPrint(fallback)
end

local function NotifyAll(key, fallback, ...)
	if hg and hg.Lang and hg.Lang.SendChat then
		hg.Lang.SendChat(nil, key, ...)
		return
	end
	PrintMessage(HUD_PRINTTALK, fallback)
end

local function GetMapConfigPath()
	local mapName = string.lower(game.GetMap() or "default")
	mapName = string.gsub(mapName, "[^%w_%-]", "_")
	return DATA_DIR .. "/" .. mapName .. ".json"
end

local function SaveConfig()
	if not file.Exists(DATA_DIR, "DATA") then
		file.CreateDir(DATA_DIR)
	end

	local payload = {
		autoStart = autoStart,
		resetOnStart = resetOnStart,
		lockBuild = lockBuild,
		cleanCorpses = cleanCorpses,
		infiniteHandcuffs = infiniteHandcuffs,
		softTimeLimit = softTimeLimit,
		hardTimeLimit = hardTimeLimit,
		factions = {},
	}

	for fac = 1, 2 do
		local src = factions[fac]
		local spList = {}
		for i = 1, #src.spawns do
			local sp = src.spawns[i]
			spList[i] = {
				pos = { sp.pos.x, sp.pos.y, sp.pos.z },
				ang = { sp.ang.p, sp.ang.y, sp.ang.r },
			}
		end
		payload.factions[tostring(fac)] = {
			name = src.name,
			className = src.className,
			spawns = spList,
		}
	end

	local json = util.TableToJSON(payload, true)
	if isstring(json) and json ~= "" then
		file.Write(GetMapConfigPath(), json)
		return true
	end
	return false
end

local function LoadConfig()
	local path = GetMapConfigPath()
	if not file.Exists(path, "DATA") then return end

	local raw = file.Read(path, "DATA")
	if not isstring(raw) or raw == "" then return end

	local data = util.JSONToTable(raw)
	if not istable(data) then return end

	if isbool(data.autoStart) then autoStart = data.autoStart end
	if isbool(data.resetOnStart) then resetOnStart = data.resetOnStart end
	if isbool(data.lockBuild) then lockBuild = data.lockBuild end
	if isbool(data.cleanCorpses) then cleanCorpses = data.cleanCorpses end
	if isbool(data.infiniteHandcuffs) then infiniteHandcuffs = data.infiniteHandcuffs end
	if isnumber(data.softTimeLimit) then softTimeLimit = math.Clamp(math.floor(data.softTimeLimit), 0, 3600) end
	if isnumber(data.hardTimeLimit) then hardTimeLimit = math.Clamp(math.floor(data.hardTimeLimit), 0, 3600) end

	if istable(data.factions) then
		for fac = 1, 2 do
			local saved = data.factions[tostring(fac)] or data.factions[fac]
			if istable(saved) then
				if isstring(saved.name) and string.Trim(saved.name) ~= "" then
					factions[fac].name = string.sub(string.Trim(saved.name), 1, 24)
				end
				if isstring(saved.className) then
					factions[fac].className = PVP.ResolveFactionClass(saved.className)
				end
				local spOut = {}
				if istable(saved.spawns) then
					for i = 1, math.min(#saved.spawns, MAX_SPAWNS_PER_FACTION) do
						local sp = saved.spawns[i]
						if istable(sp) and istable(sp.pos) and istable(sp.ang) then
							spOut[#spOut + 1] = {
								pos = Vector(tonumber(sp.pos[1]) or 0, tonumber(sp.pos[2]) or 0, tonumber(sp.pos[3]) or 0),
								ang = Angle(tonumber(sp.ang[1]) or 0, tonumber(sp.ang[2]) or 0, tonumber(sp.ang[3]) or 0),
							}
						end
					end
				end
				factions[fac].spawns = spOut
			end
		end
	end
end

local function GetPlayerFaction(ply)
	local sid = GetSID(ply)
	local fac = playerFaction[sid]
	if fac == 1 or fac == 2 or fac == 0 then
		return fac
	end
	return PVP.FACTION_SPEC
end

local function IsPlayerHandcuffedTrapped(ply)
	if not IsValid(ply) then return false end
	local cuffed = ply:GetNetVar("handcuffed", false) or (ply.organism and ply.organism.handcuffed == true)
	if not cuffed then return false end
	if ply:HasWeapon("weapon_handcuffs_key") then return false end
	return true
end

local function IsPlayerCombatCapable(ply)
	if not IsValid(ply) or not ply:Alive() then return false end
	if ply:GetNWBool("ICitySandboxSpec", false) then return false end
	if ply:Team() == TEAM_SPECTATOR then return false end
	if ply.organism and ply.organism.incapacitated then return false end
	if IsPlayerHandcuffedTrapped(ply) then return false end
	return true
end

function PVP.ShouldLockSpectator(ply)
	if not IsValid(ply) then return false end
	if state ~= PVP.STATE_ACTIVE then return false end
	local sid = GetSID(ply)
	return roundParticipants[sid] == 1 or roundParticipants[sid] == 2
end

function PVP.IsInfiniteHandcuffsActive()
	return state ~= PVP.STATE_IDLE and infiniteHandcuffs == true
end

function PVP.GetState()
	return state
end

function PVP.GetRoundStartTime()
	return roundStartTime
end

function PVP.GetParticipants()
	return roundParticipants
end

function PVP.GetFactions()
	return factions
end

function PVP.IsPlayerCombatCapable(ply)
	return IsPlayerCombatCapable(ply)
end

function PVP.GetSID(ply)
	return GetSID(ply)
end

local function UnlockAllPlayers()
	for _, ply in player.Iterator() do
		if IsValid(ply) then
			ply:SetNWBool("ICityPVPLocked", false)
			ply._pvpLockPos = nil
		end
	end
end

local function BroadcastSpawnsToAdmins(targetPly)
	local recipients = {}
	if IsValid(targetPly) then
		if targetPly:IsAdmin() then
			recipients[1] = targetPly
		end
	else
		for _, p in player.Iterator() do
			if IsValid(p) and p:IsAdmin() then
				recipients[#recipients + 1] = p
			end
		end
	end
	if #recipients == 0 then return end

	net.Start("ICity_SBPVP_Spawns")
	for fac = 1, 2 do
		local list = factions[fac].spawns
		net.WriteUInt(#list, 8)
		for i = 1, #list do
			net.WriteVector(list[i].pos)
			net.WriteAngle(list[i].ang)
		end
	end
	net.Send(recipients)
end

local function BroadcastState(targetPly)
	local players = player.GetAll()
	local classes = PVP.GetAvailableClasses()

	net.Start("ICity_SBPVP_Sync")
	net.WriteUInt(state, 4)
	net.WriteFloat(countdownEnd)
	net.WriteFloat(roundStartTime)
	net.WriteFloat(endedUntil)
	net.WriteUInt(lastWinner, 3)
	net.WriteUInt(math.min(scores[1] or 0, 65535), 16)
	net.WriteUInt(math.min(scores[2] or 0, 65535), 16)
	net.WriteBool(autoStart)
	net.WriteBool(resetOnStart)
	net.WriteBool(lockBuild)
	net.WriteBool(cleanCorpses)
	net.WriteBool(infiniteHandcuffs)
	net.WriteUInt(math.Clamp(math.floor(softTimeLimit), 0, 3600), 12)
	net.WriteUInt(math.Clamp(math.floor(hardTimeLimit), 0, 3600), 12)
	net.WriteBool(softLimitTriggered)
	net.WriteString(lastWinReason)

	for fac = 1, 2 do
		net.WriteString(factions[fac].name)
		net.WriteString(PVP.ResolveFactionClass(factions[fac].className))
		net.WriteUInt(#factions[fac].spawns, 8)
	end

	net.WriteUInt(math.min(#classes, 64), 8)
	for i = 1, math.min(#classes, 64) do
		net.WriteString(classes[i])
	end

	local count = math.min(#players, 128)
	net.WriteUInt(count, 8)
	for i = 1, count do
		local p = players[i]
		local sid = GetSID(p)
		local fac = GetPlayerFaction(p)
		local ready = playerReady[sid] == true
		local alive = IsValid(p) and p:Alive() or false
		local incap = IsValid(p) and (p.organism and p.organism.incapacitated == true) or false
		local inSpec = IsValid(p) and (p:GetNWBool("ICitySandboxSpec", false) or p:Team() == TEAM_SPECTATOR) or false
		local isParticipant = (roundParticipants[sid] == 1 or roundParticipants[sid] == 2)

		net.WriteUInt(IsValid(p) and p:EntIndex() or 0, 12)
		net.WriteUInt(fac, 2)
		net.WriteBool(ready)
		net.WriteBool(alive)
		net.WriteBool(incap)
		net.WriteBool(inSpec)
		net.WriteBool(isParticipant)
		net.WriteBool(IsPlayerHandcuffedTrapped(p))
	end

	if IsValid(targetPly) then
		net.Send(targetPly)
	else
		net.Broadcast()
	end
end

local function ComputeSpawnForIndex(fac, idxInFac)
	local list = factions[fac] and factions[fac].spawns
	if not list or #list == 0 then
		return nil, nil
	end

	local slot = ((idxInFac - 1) % #list) + 1
	local lap = math.floor((idxInFac - 1) / #list)
	local base = list[slot]
	local pos = Vector(base.pos.x, base.pos.y, base.pos.z)
	local ang = Angle(0, base.ang.y, 0)

	if lap > 0 then
		local ringAngle = (lap * 137.5) * (math.pi / 180)
		local radius = 38 + (math.floor((lap - 1) / 6) * 28)
		pos.x = pos.x + math.cos(ringAngle) * radius
		pos.y = pos.y + math.sin(ringAngle) * radius
	end

	return pos, ang
end

local function CleanupPlayerForMatch(ply)
	if not IsValid(ply) then return end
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
end

local function TeleportPlayerToSpawn(ply, pos, ang)
	if not IsValid(ply) or not pos then return end
	ply:SetPos(pos)
	ply:SetVelocity(-ply:GetVelocity())
	if ang then
		ply:SetEyeAngles(ang)
	end
end

local function CancelCountdown(reasonPly)
	if state ~= PVP.STATE_COUNTDOWN then return end
	UnlockAllPlayers()
	roundParticipants = {}
	playerAssignedSpawn = {}
	countdownForced = false
	state = PVP.STATE_PREP
	BroadcastState()

	if IsValid(reasonPly) then
		NotifyAll("sbpvp.countdown_cancelled_by", "[PVP] Countdown cancelled (" .. reasonPly:Nick() .. " unreadied).", reasonPly:Nick())
	else
		NotifyAll("sbpvp.countdown_cancelled", "[PVP] Countdown cancelled.")
	end
end

local function StartCountdown(forced)
	local facPlayers = { [1] = {}, [2] = {} }
	for _, p in player.Iterator() do
		if not IsValid(p) then continue end
		local fac = GetPlayerFaction(p)
		if fac == 1 or fac == 2 then
			facPlayers[fac][#facPlayers[fac] + 1] = p
		end
	end

	if not forced and (#facPlayers[1] < 1 or #facPlayers[2] < 1) then
		return false
	end
	if #facPlayers[1] == 0 and #facPlayers[2] == 0 then
		return false
	end

	state = PVP.STATE_COUNTDOWN
	countdownForced = forced == true
	countdownEnd = CurTime() + PVP.COUNTDOWN_SECONDS
	roundParticipants = {}
	playerAssignedSpawn = {}

	for fac = 1, 2 do
		local hasSpawns = #factions[fac].spawns > 0
		if not hasSpawns then
			for _, p in player.Iterator() do
				if IsValid(p) and p:IsAdmin() then
					NotifyPlayer(p, "sbpvp.no_spawns_warn", "[PVP] Warning: Faction " .. factions[fac].name .. " has no spawn points!", factions[fac].name)
				end
			end
		end

		for i = 1, #facPlayers[fac] do
			local ply = facPlayers[fac][i]
			local sid = GetSID(ply)
			roundParticipants[sid] = fac

			if ply:GetNWBool("ICitySandboxSpec", false) and hg.SandboxSpectate and hg.SandboxSpectate.Exit then
				hg.SandboxSpectate.Exit(ply, false, true)
			end
			CleanupPlayerForMatch(ply)
			if not ply:Alive() then
				ply:Spawn()
			end

			local spPos, spAng = ComputeSpawnForIndex(fac, i)
			if spPos then
				playerAssignedSpawn[sid] = { pos = spPos, ang = spAng }
				TeleportPlayerToSpawn(ply, spPos, spAng)
				ply._pvpLockPos = spPos
			else
				local curPos = ply:GetPos()
				playerAssignedSpawn[sid] = { pos = curPos, ang = ply:EyeAngles() }
				ply._pvpLockPos = curPos
			end
			ply:SetNWBool("ICityPVPLocked", true)
		end
	end

	BroadcastState()
	NotifyAll("sbpvp.countdown_start", "[PVP] Match starting in " .. tostring(PVP.COUNTDOWN_SECONDS) .. "s! Players locked at spawns.", tostring(PVP.COUNTDOWN_SECONDS))
	return true
end

local function CheckAllReadyAndStart()
	if state ~= PVP.STATE_PREP or not autoStart then return end

	local countA, countB = 0, 0
	for _, p in player.Iterator() do
		if not IsValid(p) then continue end
		local fac = GetPlayerFaction(p)
		if fac == 1 or fac == 2 then
			if fac == 1 then countA = countA + 1 else countB = countB + 1 end
			if playerReady[GetSID(p)] ~= true then
				return
			end
		end
	end

	if countA >= 1 and countB >= 1 then
		StartCountdown(false)
	end
end

local function BeginActiveRound()
	UnlockAllPlayers()
	state = PVP.STATE_ACTIVE
	roundStartTime = CurTime()
	softLimitTriggered = false
	lastWinReason = ""
	roundCounter = roundCounter + 1

	for _, p in player.Iterator() do
		if not IsValid(p) then continue end
		local sid = GetSID(p)
		local fac = roundParticipants[sid]

		if fac == 1 or fac == 2 then
			local sp = playerAssignedSpawn[sid]
			local cls = PVP.ResolveFactionClass(factions[fac].className)

			if p:GetNWBool("ICitySandboxSpec", false) and hg.SandboxSpectate and hg.SandboxSpectate.Exit then
				hg.SandboxSpectate.Exit(p, true, true)
			end
			CleanupPlayerForMatch(p)

			if resetOnStart or not p:Alive() then
				p:Spawn()
				timer.Simple(0.05, function()
					if not IsValid(p) or state ~= PVP.STATE_ACTIVE then return end
					if sp then
						TeleportPlayerToSpawn(p, sp.pos, sp.ang)
					end
					if p.SetPlayerClass then
						p:SetPlayerClass(cls)
					end
				end)
			else
				p:SetHealth(p:GetMaxHealth())
				if hg.organism and hg.organism.Clear and p.organism then
					hg.organism.Clear(p.organism)
				end
				if sp then
					TeleportPlayerToSpawn(p, sp.pos, sp.ang)
				end
				if p.SetPlayerClass then
					p:SetPlayerClass(cls)
				end
			end
		elseif GetPlayerFaction(p) == PVP.FACTION_SPEC then
			if hg.SandboxSpectate and hg.SandboxSpectate.Enter then
				hg.SandboxSpectate.Enter(p, true)
			end
		end
	end

	BroadcastState()
	hook.Run("ICity_SBPVP_RoundStarted", roundCounter, roundParticipants, factions, roundStartTime)
	NotifyAll("sbpvp.round_started", "[PVP] Round started! Good luck.")
end

local function ResetToPrep()
	UnlockAllPlayers()
	softLimitTriggered = false
	for sid in pairs(playerReady) do
		playerReady[sid] = false
	end

	for _, p in player.Iterator() do
		if not IsValid(p) then continue end
		local sid = GetSID(p)
		local wasParticipant = (roundParticipants[sid] == 1 or roundParticipants[sid] == 2)
		if wasParticipant and p:GetNWBool("ICitySandboxSpec", false) and hg.SandboxSpectate and hg.SandboxSpectate.Exit then
			hg.SandboxSpectate.Exit(p, false, true)
		end
	end

	roundParticipants = {}
	playerAssignedSpawn = {}
	countdownForced = false

	if cleanCorpses then
		local activeFakeRagdolls = {}
		for _, p in player.Iterator() do
			if IsValid(p) and p:Alive() and IsValid(p.FakeRagdoll) then
				activeFakeRagdolls[p.FakeRagdoll] = true
			end
		end
		for _, rag in ipairs(ents.FindByClass("prop_ragdoll")) do
			if IsValid(rag) and not activeFakeRagdolls[rag] and rag:GetNWString("PlayerName", "") ~= "" then
				SafeRemoveEntity(rag)
			end
		end
	end

	state = PVP.STATE_PREP
	BroadcastState()
end

local function EndRound(winnerFaction, forced, winReason)
	UnlockAllPlayers()
	local wasActive = (state == PVP.STATE_ACTIVE)
	softLimitTriggered = false
	lastWinner = winnerFaction or 0
	lastWinReason = winReason or "elimination"

	if forced then
		if wasActive then
			hook.Run("ICity_SBPVP_RoundEnded", roundCounter, 0, true, "forced", { scores[1] or 0, scores[2] or 0 })
		end
		ResetToPrep()
		NotifyAll("sbpvp.round_force_ended", "[PVP] Round was ended by an admin.")
		return
	end

	if winnerFaction == 1 or winnerFaction == 2 then
		scores[winnerFaction] = (scores[winnerFaction] or 0) + 1
		if lastWinReason == "time" then
			NotifyAll("sbpvp.round_won_time", "[PVP] Time limit reached! " .. factions[winnerFaction].name .. " wins by survivors!", factions[winnerFaction].name)
		else
			NotifyAll("sbpvp.round_won", "[PVP] " .. factions[winnerFaction].name .. " wins the round!", factions[winnerFaction].name)
		end
	else
		if lastWinReason == "time" then
			NotifyAll("sbpvp.round_draw_time", "[PVP] Time limit reached! Equal survivors — Draw!")
		else
			NotifyAll("sbpvp.round_draw", "[PVP] Round ended in a draw!")
		end
	end

	if wasActive then
		hook.Run("ICity_SBPVP_RoundEnded", roundCounter, winnerFaction or 0, false, lastWinReason, { scores[1] or 0, scores[2] or 0 })
	end

	state = PVP.STATE_ENDED
	endedUntil = CurTime() + PVP.ENDED_HOLD_SECONDS
	BroadcastState()
end

local function SetEnabled(enabled)
	if enabled then
		if state == PVP.STATE_IDLE then
			state = PVP.STATE_PREP
			for sid in pairs(playerReady) do
				playerReady[sid] = false
			end
			BroadcastState()
			BroadcastSpawnsToAdmins()
			NotifyAll("sbpvp.mode_enabled", "[PVP] Sandbox PVP lobby opened! Press F4 or type !pvp to join.")
		end
	else
		UnlockAllPlayers()
		for _, p in player.Iterator() do
			if IsValid(p) then
				local sid = GetSID(p)
				local wasParticipant = (roundParticipants[sid] == 1 or roundParticipants[sid] == 2)
				if wasParticipant and p:GetNWBool("ICitySandboxSpec", false) and hg.SandboxSpectate and hg.SandboxSpectate.Exit then
					hg.SandboxSpectate.Exit(p, false, true)
				end
			end
		end
		roundParticipants = {}
		playerAssignedSpawn = {}
		playerReady = {}
		countdownForced = false
		softLimitTriggered = false
		state = PVP.STATE_IDLE
		BroadcastState()
		NotifyAll("sbpvp.mode_disabled", "[PVP] Sandbox PVP mode disabled.")
	end
end

function PVP.AddSpawnPoint(factionId, pos, ang, adminPly)
	if IsValid(adminPly) and not adminPly:IsAdmin() then return false end
	if factionId ~= 1 and factionId ~= 2 then return false end
	if not isvector(pos) then return false end
	local list = factions[factionId].spawns
	if #list >= MAX_SPAWNS_PER_FACTION then
		if IsValid(adminPly) then
			NotifyPlayer(adminPly, "sbpvp.spawn_limit", "[PVP] Spawn limit reached for this faction.")
		end
		return false
	end

	list[#list + 1] = {
		pos = Vector(pos.x, pos.y, pos.z),
		ang = isangle(ang) and Angle(0, ang.y, 0) or angle_zero,
	}

	SaveConfig()
	BroadcastState()
	BroadcastSpawnsToAdmins()
	if IsValid(adminPly) then
		NotifyPlayer(adminPly, "sbpvp.spawn_added", "[PVP] Added spawn #" .. tostring(#list) .. " for " .. factions[factionId].name .. ".", factions[factionId].name, tostring(#list))
	end
	return true
end

function PVP.RemoveNearestSpawnPoint(pos, maxDist, adminPly)
	if IsValid(adminPly) and not adminPly:IsAdmin() then return false end
	if not isvector(pos) then return false end
	local limitSqr = (maxDist or 180) ^ 2
	local bestFac, bestIdx, bestDistSqr = nil, nil, limitSqr

	for fac = 1, 2 do
		local list = factions[fac].spawns
		for i = 1, #list do
			local d = list[i].pos:DistToSqr(pos)
			if d <= bestDistSqr then
				bestDistSqr = d
				bestFac = fac
				bestIdx = i
			end
		end
	end

	if bestFac and bestIdx then
		table.remove(factions[bestFac].spawns, bestIdx)
		SaveConfig()
		BroadcastState()
		BroadcastSpawnsToAdmins()
		if IsValid(adminPly) then
			NotifyPlayer(adminPly, "sbpvp.spawn_removed", "[PVP] Removed spawn point from " .. factions[bestFac].name .. ".", factions[bestFac].name)
		end
		return true
	end
	return false
end

function PVP.ClearSpawns(factionId, adminPly)
	if IsValid(adminPly) and not adminPly:IsAdmin() then return false end
	if factionId ~= 1 and factionId ~= 2 then return false end
	factions[factionId].spawns = {}
	SaveConfig()
	BroadcastState()
	BroadcastSpawnsToAdmins()
	if IsValid(adminPly) then
		NotifyPlayer(adminPly, "sbpvp.spawns_cleared", "[PVP] Cleared spawns for " .. factions[factionId].name .. ".", factions[factionId].name)
	end
	return true
end

local function TogglePlayerReady(ply)
	if not IsValid(ply) then return end
	if state ~= PVP.STATE_PREP and state ~= PVP.STATE_COUNTDOWN then return end
	local fac = GetPlayerFaction(ply)
	if fac ~= 1 and fac ~= 2 then
		NotifyPlayer(ply, "sbpvp.join_first", "[PVP] Join a faction before readying up.")
		return
	end

	local sid = GetSID(ply)
	local newReady = not (playerReady[sid] == true)
	playerReady[sid] = newReady

	if not newReady and state == PVP.STATE_COUNTDOWN then
		CancelCountdown(ply)
		return
	end

	BroadcastState()
	CheckAllReadyAndStart()
end

net.Receive("ICity_SBPVP_Action", function(_, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	local action = net.ReadString()

	if action == "request_sync" then
		BroadcastState(ply)
		if ply:IsAdmin() then
			BroadcastSpawnsToAdmins(ply)
		end
		return
	elseif action == "join_faction" then
		local fac = net.ReadUInt(2)
		if fac ~= 0 and fac ~= 1 and fac ~= 2 then return end
		if state == PVP.STATE_ACTIVE then
			NotifyPlayer(ply, "sbpvp.cannot_switch_active", "[PVP] Cannot switch faction during an active round.")
			return
		end
		local sid = GetSID(ply)
		local oldFac = GetPlayerFaction(ply)
		playerFaction[sid] = fac
		playerReady[sid] = false

		if state == PVP.STATE_COUNTDOWN and (oldFac == 1 or oldFac == 2) then
			CancelCountdown(ply)
			return
		end
		BroadcastState()
		return
	elseif action == "toggle_ready" then
		TogglePlayerReady(ply)
		return
	end

	-- Strict admin validation for all management actions
	if not ply:IsAdmin() then return end

	if action == "set_enabled" then
		SetEnabled(net.ReadBool())
	elseif action == "force_start" then
		if state == PVP.STATE_IDLE then
			SetEnabled(true)
		end
		if state == PVP.STATE_PREP then
			if not StartCountdown(true) then
				NotifyPlayer(ply, "sbpvp.need_players", "[PVP] Assign at least one player to a faction first.")
			end
		end
	elseif action == "force_end" then
		if state == PVP.STATE_COUNTDOWN then
			CancelCountdown()
		elseif state == PVP.STATE_ACTIVE or state == PVP.STATE_ENDED then
			EndRound(0, true)
		end
	elseif action == "reset_scores" then
		scores[1] = 0
		scores[2] = 0
		BroadcastState()
	elseif action == "set_rule" then
		local rule = net.ReadString()
		local val = net.ReadBool()
		if rule == "autoStart" then
			autoStart = val
		elseif rule == "resetOnStart" then
			resetOnStart = val
		elseif rule == "lockBuild" then
			lockBuild = val
		elseif rule == "cleanCorpses" then
			cleanCorpses = val
		elseif rule == "infiniteHandcuffs" then
			infiniteHandcuffs = val
		else
			return
		end
		SaveConfig()
		BroadcastState()
		if rule == "autoStart" and val then
			CheckAllReadyAndStart()
		end
	elseif action == "set_timers" then
		local newSoft = math.Clamp(net.ReadUInt(12), 0, 3600)
		local newHard = math.Clamp(net.ReadUInt(12), 0, 3600)
		softTimeLimit = newSoft
		hardTimeLimit = newHard
		SaveConfig()
		BroadcastState()
	elseif action == "set_faction" then
		local fac = net.ReadUInt(2)
		if fac ~= 1 and fac ~= 2 then return end
		local name = string.Trim(net.ReadString() or "")
		local cls = net.ReadString() or "default"
		if name ~= "" then
			factions[fac].name = string.sub(name, 1, 24)
		end
		factions[fac].className = PVP.ResolveFactionClass(cls)
		SaveConfig()
		BroadcastState()
	elseif action == "add_spawn_here" then
		local fac = net.ReadUInt(2)
		PVP.AddSpawnPoint(fac, ply:GetPos() + Vector(0, 0, 2), Angle(0, ply:EyeAngles().y, 0), ply)
	elseif action == "undo_spawn" then
		local fac = net.ReadUInt(2)
		if fac == 1 or fac == 2 then
			local list = factions[fac].spawns
			if #list > 0 then
				table.remove(list, #list)
				SaveConfig()
				BroadcastState()
				BroadcastSpawnsToAdmins()
			end
		end
	elseif action == "clear_spawns" then
		local fac = net.ReadUInt(2)
		PVP.ClearSpawns(fac, ply)
	elseif action == "save_config" then
		if SaveConfig() then
			NotifyPlayer(ply, "sbpvp.config_saved", "[PVP] Map configuration saved.")
		end
	end
end)

hook.Add("StartCommand", "ICity_SBPVP_LockCmd", function(ply, cmd)
	if not IsValid(ply) or not ply:GetNWBool("ICityPVPLocked", false) then return end
	cmd:ClearMovement()
	cmd:ClearButtons()
	if ply._pvpLockPos and ply:GetPos():DistToSqr(ply._pvpLockPos) > 16 then
		ply:SetPos(ply._pvpLockPos)
		ply:SetVelocity(-ply:GetVelocity())
	end
end)

timer.Create("ICity_SBPVP_Tick", 0.25, 0, function()
	if state == PVP.STATE_COUNTDOWN then
		local countA, countB = 0, 0
		for _, p in player.Iterator() do
			if not IsValid(p) then continue end
			local fac = roundParticipants[GetSID(p)]
			if fac == 1 then countA = countA + 1 elseif fac == 2 then countB = countB + 1 end
		end

		if not countdownForced and (countA == 0 or countB == 0) then
			CancelCountdown()
			return
		end
		if CurTime() >= countdownEnd then
			BeginActiveRound()
		end
	elseif state == PVP.STATE_ACTIVE then
		local elapsed = CurTime() - roundStartTime
		if softTimeLimit > 0 and not softLimitTriggered and elapsed >= softTimeLimit then
			softLimitTriggered = true
			hook.Run("ICity_SBPVP_SoftLimitTriggered", elapsed)
			BroadcastState()
			NotifyAll("sbpvp.soft_limit_reached", "[PVP] Soft time limit reached! Remaining combatants are now revealed.")
		end

		local aliveA, aliveB = 0, 0
		for _, p in player.Iterator() do
			if not IsValid(p) then continue end
			local fac = roundParticipants[GetSID(p)]
			if fac ~= 1 and fac ~= 2 then continue end
			if IsPlayerCombatCapable(p) then
				if fac == 1 then aliveA = aliveA + 1 else aliveB = aliveB + 1 end
			end
		end

		if aliveA == 0 and aliveB > 0 then
			EndRound(2, false, "elimination")
		elseif aliveB == 0 and aliveA > 0 then
			EndRound(1, false, "elimination")
		elseif aliveA == 0 and aliveB == 0 then
			EndRound(0, false, "elimination")
		elseif hardTimeLimit > 0 and elapsed >= hardTimeLimit then
			if aliveA > aliveB then
				EndRound(1, false, "time")
			elseif aliveB > aliveA then
				EndRound(2, false, "time")
			else
				EndRound(0, false, "time")
			end
		end
	elseif state == PVP.STATE_ENDED then
		if CurTime() >= endedUntil then
			ResetToPrep()
		end
	end
end)

hook.Add("PlayerDeath", "ICity_SBPVP_Death", function(ply)
	if state ~= PVP.STATE_ACTIVE or not IsValid(ply) then return end
	local sid = GetSID(ply)
	if roundParticipants[sid] ~= 1 and roundParticipants[sid] ~= 2 then return end

	timer.Simple(2.5, function()
		if not IsValid(ply) or state ~= PVP.STATE_ACTIVE or ply:Alive() then return end
		if hg.SandboxSpectate and hg.SandboxSpectate.Enter then
			hg.SandboxSpectate.Enter(ply, true)
		end
	end)
end)

hook.Add("PlayerDeathThink", "ICity_SBPVP_BlockRespawn", function(ply)
	if state ~= PVP.STATE_ACTIVE or not IsValid(ply) then return end
	local sid = GetSID(ply)
	if roundParticipants[sid] == 1 or roundParticipants[sid] == 2 then
		return false
	end
end)

local function BlockBuildDuringActive(ply)
	if state ~= PVP.STATE_ACTIVE or not lockBuild or not IsValid(ply) then return end
	local sid = GetSID(ply)
	if roundParticipants[sid] ~= 1 and roundParticipants[sid] ~= 2 then return end
	if ply:IsAdmin() and ply:GetNWBool("ICitySandboxSpec", false) then return end
	return false
end

hook.Add("PlayerNoClip", "ICity_SBPVP_BlockNoclip", function(ply, desired)
	if not desired then return end
	if state ~= PVP.STATE_ACTIVE or not lockBuild or not IsValid(ply) then return end
	local sid = GetSID(ply)
	if (roundParticipants[sid] == 1 or roundParticipants[sid] == 2) and not ply:GetNWBool("ICitySandboxSpec", false) then
		return false
	end
end)

for _, hookName in ipairs({
	"PlayerSpawnProp",
	"PlayerSpawnObject",
	"PlayerSpawnNPC",
	"PlayerSpawnSENT",
	"PlayerSpawnSWEP",
	"PlayerSpawnVehicle",
	"PlayerSpawnRagdoll",
	"PlayerSpawnEffect",
}) do
	hook.Add(hookName, "ICity_SBPVP_BuildGuard", BlockBuildDuringActive)
end

hook.Add("ShowSpare2", "ICity_SBPVP_F4", function(ply)
	if not IsValid(ply) then return end
	BroadcastState(ply)
	if ply:IsAdmin() then
		BroadcastSpawnsToAdmins(ply)
	end
	net.Start("ICity_SBPVP_OpenMenu")
	net.Send(ply)
end)

hook.Add("PlayerSay", "ICity_SBPVP_Chat", function(ply, text)
	if not IsValid(ply) or not isstring(text) then return end
	local cmd = string.lower(string.Trim(text))
	if cmd == "!pvp" or cmd == "/pvp" then
		BroadcastState(ply)
		if ply:IsAdmin() then
			BroadcastSpawnsToAdmins(ply)
		end
		net.Start("ICity_SBPVP_OpenMenu")
		net.Send(ply)
		return ""
	elseif cmd == "!ready" or cmd == "/ready" then
		TogglePlayerReady(ply)
		return ""
	end
end)

hook.Add("PlayerDisconnected", "ICity_SBPVP_Disconnect", function(ply)
	local sid = GetSID(ply)
	local wasInRound = (roundParticipants[sid] == 1 or roundParticipants[sid] == 2)
	playerFaction[sid] = nil
	playerReady[sid] = nil
	roundParticipants[sid] = nil
	playerAssignedSpawn[sid] = nil

	if state == PVP.STATE_COUNTDOWN and wasInRound then
		BroadcastState()
	elseif state == PVP.STATE_PREP then
		BroadcastState()
		CheckAllReadyAndStart()
	else
		BroadcastState()
	end
end)

hook.Add("PlayerInitialSpawn", "ICity_SBPVP_InitSync", function(ply)
	timer.Simple(1.5, function()
		if not IsValid(ply) then return end
		BroadcastState(ply)
		if ply:IsAdmin() then
			BroadcastSpawnsToAdmins(ply)
		end
	end)
end)

hook.Add("SetupPlayerVisibility", "ICity_SBPVP_SoftRevealPVS", function()
	if state ~= PVP.STATE_ACTIVE or not softLimitTriggered then return end
	for _, p in player.Iterator() do
		if not IsValid(p) then continue end
		local fac = roundParticipants[GetSID(p)]
		if (fac == 1 or fac == 2) and IsPlayerCombatCapable(p) then
			AddOriginToPVS(p:GetPos())
			if IsValid(p.FakeRagdoll) then
				AddOriginToPVS(p.FakeRagdoll:GetPos())
			end
		end
	end
end)

hook.Add("InitPostEntity", "ICity_SBPVP_LoadMapCfg", function()
	LoadConfig()
end)

if player.GetCount() >= 0 then
	LoadConfig()
end
