if engine.ActiveGamemode() ~= "sandbox" then return end

hg = hg or {}
hg.SandboxPVP = hg.SandboxPVP or {}
local PVP = hg.SandboxPVP

util.AddNetworkString("ICity_SBPVP_AAR_Chunk")
util.AddNetworkString("ICity_SBPVP_AAR_Req")
util.AddNetworkString("ICity_SBPVP_AAR_Open")

local SAMPLE_INTERVAL = 0.5
local MAX_ROUNDS_HISTORY = 3
local MAX_POINTS_PER_PLAYER = 500
local MAX_SHOTS = 650
local MAX_EVENTS = 400
local CHUNK_SIZE = 30000

local aarHistory = {}
local rec = nil
local reqCooldown = {}

local function RoundInt(n)
	return math.floor((tonumber(n) or 0) + 0.5)
end

local function ShortWepName(wepOrClass)
	if isstring(wepOrClass) and wepOrClass ~= "" then
		local stored = weapons.GetStored(wepOrClass)
		if stored and isstring(stored.PrintName) and stored.PrintName ~= "" then
			return stored.PrintName
		end
		local name = string.gsub(wepOrClass, "^weapon_", "")
		return string.sub(name, 1, 18)
	end
	if IsValid(wepOrClass) then
		local pn = wepOrClass.PrintName
		if isstring(pn) and pn ~= "" and pn ~= "Scripted Weapon" then
			return string.sub(pn, 1, 20)
		end
		local cls = wepOrClass:GetClass()
		cls = string.gsub(cls, "^weapon_", "")
		return string.sub(cls, 1, 18)
	end
	return "?"
end

local function GetParticipantSlot(ply)
	if not rec or not IsValid(ply) or not ply:IsPlayer() then return nil end
	local sid = PVP.GetSID and PVP.GetSID(ply) or ply:SteamID64()
	if not isstring(sid) or sid == "" then
		sid = ply:SteamID() or tostring(ply:UserID())
	end
	return rec.sidToSlot[sid]
end

local function GetPlyWorldPos(ply)
	if not IsValid(ply) then return Vector(0, 0, 0) end
	if IsValid(ply.FakeRagdoll) then
		return ply.FakeRagdoll:GetPos()
	end
	return ply:GetPos()
end

local function GetPlyStateCode(ply)
	if not IsValid(ply) or not ply:Alive() then return 4 end
	if ply:GetNWBool("ICitySandboxSpec", false) or ply:Team() == TEAM_SPECTATOR then return 4 end
	if ply.organism and ply.organism.incapacitated then return 2 end
	if ply:GetNetVar("handcuffed", false) or (ply.organism and ply.organism.handcuffed == true) then return 3 end
	if IsValid(ply.FakeRagdoll) then return 1 end
	return 0
end

local function GetElapsedT10()
	if not rec then return 0 end
	return math.max(0, RoundInt((CurTime() - rec.startTime) * 10))
end

local function AppendEvent(kind, t10, pos, aSlot, vSlot, extra)
	if not rec or #rec.events >= MAX_EVENTS then return end
	local px, py, pz = 0, 0, 0
	if isvector(pos) then
		px, py, pz = RoundInt(pos.x), RoundInt(pos.y), RoundInt(pos.z)
	end
	local ev = {
		t10 = t10 or GetElapsedT10(),
		k = kind,
		x = px,
		y = py,
		z = pz,
		a = aSlot or 0,
		v = vSlot or 0,
	}
	if extra then
		ev.w = extra
	end
	rec.events[#rec.events + 1] = ev
end

local function RecordSampleForSlot(slot, ply, force)
	if not rec or not IsValid(ply) then return end
	local track = rec.tracks[slot]
	if not track or #track >= MAX_POINTS_PER_PLAYER then return end

	local t10 = GetElapsedT10()
	local pos = GetPlyWorldPos(ply)
	local yaw = RoundInt(ply:EyeAngles().y)
	local st = GetPlyStateCode(ply)

	local prevSt = rec.lastState[slot]
	local prevPos = rec.lastPos[slot]
	local prevYaw = rec.lastYaw[slot] or yaw
	local prevTime = rec.lastSampleTime[slot] or -10
	local now = CurTime()

	if prevSt ~= nil and prevSt ~= st then
		if st == 2 and prevSt ~= 4 and (now - (rec.lastEvTime["ko_" .. slot] or -10)) > 0.6 then
			rec.lastEvTime["ko_" .. slot] = now
			AppendEvent("ko", t10, pos, 0, slot)
		elseif prevSt == 2 and (st == 0 or st == 1) and (now - (rec.lastEvTime["rev_" .. slot] or -10)) > 0.6 then
			rec.lastEvTime["rev_" .. slot] = now
			AppendEvent("revive", t10, pos, 0, slot)
		end
	end
	rec.lastState[slot] = st

	local shouldWrite = force
		or (prevPos == nil)
		or (prevSt ~= st)
		or (prevPos:DistToSqr(pos) > 144)
		or (math.abs(math.AngleDifference(yaw, prevYaw)) > 30)
		or ((now - prevTime) >= 2.0)

	if shouldWrite then
		track[#track + 1] = { t10, RoundInt(pos.x), RoundInt(pos.y), RoundInt(pos.z), yaw, st }
		rec.lastPos[slot] = Vector(pos.x, pos.y, pos.z)
		rec.lastYaw[slot] = yaw
		rec.lastSampleTime[slot] = now
	end
end

local function SendAARToTargets(entry, targets)
	if not entry or not entry.blob or entry.blob == "" then return end
	local blob = entry.blob
	local totalLen = #blob
	local totalChunks = math.max(1, math.ceil(totalLen / CHUNK_SIZE))

	for i = 1, totalChunks do
		local startIdx = (i - 1) * CHUNK_SIZE + 1
		local endIdx = math.min(totalLen, i * CHUNK_SIZE)
		local chunk = string.sub(blob, startIdx, endIdx)

		net.Start("ICity_SBPVP_AAR_Chunk")
		net.WriteUInt(entry.roundId, 16)
		net.WriteUInt(i, 8)
		net.WriteUInt(totalChunks, 8)
		net.WriteUInt(#chunk, 16)
		net.WriteData(chunk, #chunk)

		if targets then
			net.Send(targets)
		else
			net.Broadcast()
		end
	end
end

local function RecordShot(ply, src, dir, wepOrClass)
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	if #rec.shots >= MAX_SHOTS then return end
	if not isvector(src) or not isvector(dir) then return end

	local slot = GetParticipantSlot(ply)
	if not slot then return end

	local now = CurTime()
	if (now - (rec.lastShotTime[slot] or -10)) < 0.16 then return end
	rec.lastShotTime[slot] = now

	local tr = util.TraceLine({
		start = src,
		endpos = src + dir:GetNormalized() * 4096,
		filter = { ply, ply.FakeRagdoll },
		mask = MASK_SHOT,
	})
	local hitPos = tr.HitPos or (src + dir * 2048)
	local hitSlot = 0
	if IsValid(tr.Entity) then
		local hitEnt = tr.Entity
		if hg and hg.RagdollOwner then
			hitEnt = hg.RagdollOwner(hitEnt) or hitEnt
		end
		if hitEnt:IsPlayer() then
			hitSlot = GetParticipantSlot(hitEnt) or 0
		end
	end

	local sTbl = rec.stats[slot]
	if sTbl then
		sTbl.shots = sTbl.shots + 1
	end

	rec.shots[#rec.shots + 1] = {
		GetElapsedT10(),
		slot,
		RoundInt(src.x),
		RoundInt(src.y),
		RoundInt(src.z),
		RoundInt(hitPos.x),
		RoundInt(hitPos.y),
		RoundInt(hitPos.z),
		ShortWepName(wepOrClass),
		hitSlot,
	}
end

hook.Add("ICity_SBPVP_RoundStarted", "ICity_SBPVP_AAR_Start", function(roundId, participants, factions, startTime)
	local playersList = {}
	local sidToSlot = {}
	local tracks = {}
	local stats = {}

	local facSnapshot = {
		[1] = { name = (factions and factions[1] and factions[1].name) or "Alpha" },
		[2] = { name = (factions and factions[2] and factions[2].name) or "Bravo" },
	}

	local slot = 0
	for _, p in player.Iterator() do
		if not IsValid(p) then continue end
		local sid = PVP.GetSID and PVP.GetSID(p) or p:SteamID64()
		if not isstring(sid) or sid == "" then
			sid = p:SteamID() or tostring(p:UserID())
		end
		local fac = participants and participants[sid]
		if fac == 1 or fac == 2 then
			slot = slot + 1
			sidToSlot[sid] = slot
			playersList[slot] = {
				slot = slot,
				nick = p:Nick(),
				fac = fac,
			}
			tracks[slot] = {}
			stats[slot] = { kills = 0, deaths = 0, dmg = 0, dmgTaken = 0, shots = 0 }
		end
	end

	rec = {
		roundId = roundId or 1,
		map = game.GetMap() or "unknown",
		startTime = startTime or CurTime(),
		factions = facSnapshot,
		players = playersList,
		sidToSlot = sidToSlot,
		tracks = tracks,
		shots = {},
		events = {},
		stats = stats,
		lastState = {},
		lastPos = {},
		lastYaw = {},
		lastSampleTime = {},
		lastShotTime = {},
		lastHitPairTime = {},
		lastEvTime = {},
	}

	for _, p in player.Iterator() do
		local s = GetParticipantSlot(p)
		if s then
			RecordSampleForSlot(s, p, true)
		end
	end
end)

timer.Create("ICity_SBPVP_AAR_Sample", SAMPLE_INTERVAL, 0, function()
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	for _, p in player.Iterator() do
		local slot = GetParticipantSlot(p)
		if slot then
			RecordSampleForSlot(slot, p, false)
		end
	end
end)

hook.Add("ICity_WeaponFiredBullet", "ICity_SBPVP_AAR_HGBullet", function(owner, wep, bullet)
	if not rec or not bullet then return end
	RecordShot(owner, bullet.Src, bullet.Dir, wep)
end)

hook.Add("EntityFireBullets", "ICity_SBPVP_AAR_Bullet", function(ent, data)
	if not rec or not IsValid(ent) or not ent:IsPlayer() or not data then return end
	local wep = ent:GetActiveWeapon()
	RecordShot(ent, data.Src, data.Dir, wep)
end)

hook.Add("PostEntityTakeDamage", "ICity_SBPVP_AAR_Dmg", function(target, dmginfo, took)
	if not rec or not took or not dmginfo or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	if not IsValid(target) then return end

	local victim = target
	if hg and hg.RagdollOwner then
		victim = hg.RagdollOwner(target) or target
	end
	if not IsValid(victim) or not victim:IsPlayer() then return end

	local vSlot = GetParticipantSlot(victim)
	if not vSlot then return end

	local atk = dmginfo:GetAttacker()
	local aSlot = (IsValid(atk) and atk:IsPlayer()) and GetParticipantSlot(atk) or 0
	local dmg = math.max(0, dmginfo:GetDamage() or 0)
	if dmg <= 0.1 then return end

	if aSlot and aSlot > 0 and aSlot ~= vSlot then
		local as = rec.stats[aSlot]
		if as then as.dmg = RoundInt(as.dmg + dmg) end
	end
	local vs = rec.stats[vSlot]
	if vs then vs.dmgTaken = RoundInt(vs.dmgTaken + dmg) end

	local pairKey = tostring(aSlot or 0) .. "_" .. tostring(vSlot)
	local now = CurTime()
	if (now - (rec.lastHitPairTime[pairKey] or -10)) >= 0.35 then
		rec.lastHitPairTime[pairKey] = now
		local inf = dmginfo:GetInflictor()
		local wepName = IsValid(inf) and ShortWepName(inf) or (IsValid(atk) and atk:IsPlayer() and ShortWepName(atk:GetActiveWeapon()) or "")
		AppendEvent("hit", GetElapsedT10(), GetPlyWorldPos(victim), aSlot, vSlot, wepName)
	end
end)

hook.Add("PlayerDeath", "ICity_SBPVP_AAR_Kill", function(victim, inflictor, attacker)
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	local vSlot = GetParticipantSlot(victim)
	if not vSlot then return end

	local aSlot = (IsValid(attacker) and attacker:IsPlayer() and attacker ~= victim) and GetParticipantSlot(attacker) or 0
	if aSlot and aSlot > 0 then
		local as = rec.stats[aSlot]
		if as then as.kills = as.kills + 1 end
	end
	local vs = rec.stats[vSlot]
	if vs then vs.deaths = vs.deaths + 1 end

	local wepName = ""
	if IsValid(inflictor) and inflictor ~= attacker then
		wepName = ShortWepName(inflictor)
	elseif IsValid(attacker) and attacker:IsPlayer() then
		wepName = ShortWepName(attacker:GetActiveWeapon())
	end
	if victim.LastHitGroup and victim:LastHitGroup() == HITGROUP_HEAD then
		wepName = (wepName ~= "" and (wepName .. " [HS]") or "[HS]")
	end

	AppendEvent("kill", GetElapsedT10(), GetPlyWorldPos(victim), aSlot, vSlot, wepName)
	RecordSampleForSlot(vSlot, victim, true)
end)

hook.Add("ICity_PlayerHandcuffed", "ICity_SBPVP_AAR_Cuff", function(owner, victim, ent)
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	local vSlot = GetParticipantSlot(victim)
	if not vSlot then return end
	local aSlot = GetParticipantSlot(owner) or 0
	rec.lastEvTime["cuff_" .. vSlot] = CurTime()
	local pos = IsValid(ent) and ent:GetPos() or GetPlyWorldPos(victim)
	AppendEvent("cuff", GetElapsedT10(), pos, aSlot, vSlot)
end)

hook.Add("ICity_PlayerUncuffed", "ICity_SBPVP_AAR_Uncuff", function(owner, victim, ent)
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	local vSlot = GetParticipantSlot(victim)
	if not vSlot then return end
	local aSlot = GetParticipantSlot(owner) or 0
	rec.lastEvTime["uncuff_" .. vSlot] = CurTime()
	local pos = IsValid(ent) and ent:GetPos() or GetPlyWorldPos(victim)
	AppendEvent("uncuff", GetElapsedT10(), pos, aSlot, vSlot)
end)

hook.Add("ICity_PlayerCPRStart", "ICity_SBPVP_AAR_CPR", function(owner, victim, ent)
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	local aSlot = GetParticipantSlot(owner) or 0
	local vSlot = GetParticipantSlot(victim) or 0
	if aSlot == 0 and vSlot == 0 then return end
	local now = CurTime()
	local key = "cpr_" .. tostring(aSlot) .. "_" .. tostring(vSlot)
	if (now - (rec.lastEvTime[key] or -10)) < 2.0 then return end
	rec.lastEvTime[key] = now
	local pos = IsValid(ent) and ent:GetPos() or GetPlyWorldPos(owner)
	AppendEvent("cpr", GetElapsedT10(), pos, aSlot, vSlot)
end)

hook.Add("ICity_SBPVP_SoftLimitTriggered", "ICity_SBPVP_AAR_Reveal", function()
	if not rec then return end
	AppendEvent("reveal", GetElapsedT10(), Vector(0, 0, 0), 0, 0)
end)

hook.Add("OnEntityCreated", "ICity_SBPVP_AAR_Grenade", function(ent)
	if not rec or PVP.GetState() ~= PVP.STATE_ACTIVE then return end
	timer.Simple(0, function()
		if not rec or not IsValid(ent) then return end
		local cls = string.lower(ent:GetClass() or "")
		if not (string.find(cls, "grenade", 1, true)
			or string.find(cls, "frag", 1, true)
			or string.find(cls, "flash", 1, true)
			or string.find(cls, "smoke", 1, true)
			or string.find(cls, "molotov", 1, true)
			or string.find(cls, "ied", 1, true)
			or string.find(cls, "rpg_projectile", 1, true)) then
			return
		end
		local owner = ent:GetOwner()
		if not IsValid(owner) or not owner:IsPlayer() then return end
		local aSlot = GetParticipantSlot(owner)
		if not aSlot then return end
		AppendEvent("grenade", GetElapsedT10(), ent:GetPos(), aSlot, 0, ShortWepName(cls))
	end)
end)

hook.Add("ICity_SBPVP_RoundEnded", "ICity_SBPVP_AAR_End", function(roundId, winner, forced, reason, scoresTbl)
	if not rec then return end
	for _, p in player.Iterator() do
		local slot = GetParticipantSlot(p)
		if slot then
			RecordSampleForSlot(slot, p, true)
		end
	end

	local durationT10 = math.max(10, GetElapsedT10())
	local minX, maxX, minY, maxY, minZ, maxZ
	local zSamples = {}

	for _, track in pairs(rec.tracks) do
		for i = 1, #track do
			local pt = track[i]
			local x, y, z = pt[2], pt[3], pt[4]
			if not minX or x < minX then minX = x end
			if not maxX or x > maxX then maxX = x end
			if not minY or y < minY then minY = y end
			if not maxY or y > maxY then maxY = y end
			if not minZ or z < minZ then minZ = z end
			if not maxZ or z > maxZ then maxZ = z end
			zSamples[#zSamples + 1] = z
		end
	end

	table.sort(zSamples)
	local medianZ = (#zSamples > 0) and zSamples[math.ceil(#zSamples * 0.5)] or 0

	if not minX then
		minX, maxX, minY, maxY, minZ, maxZ = -512, 512, -512, 512, 0, 128
	end

	local payload = {
		roundId = rec.roundId,
		map = rec.map,
		duration = durationT10 / 10,
		winner = winner or 0,
		forced = forced == true,
		reason = reason or "elimination",
		scores = istable(scoresTbl) and { scoresTbl[1] or 0, scoresTbl[2] or 0 } or { 0, 0 },
		factions = rec.factions,
		players = rec.players,
		tracks = rec.tracks,
		shots = rec.shots,
		events = rec.events,
		stats = rec.stats,
		bounds = {
			minX = minX,
			maxX = maxX,
			minY = minY,
			maxY = maxY,
			minZ = minZ,
			maxZ = maxZ,
			medianZ = medianZ,
		},
	}

	local json = util.TableToJSON(payload, false)
	local compressed = json and util.Compress(json) or nil
	rec = nil

	if not compressed or compressed == "" then return end

	local entry = {
		roundId = payload.roundId,
		blob = compressed,
	}
	table.insert(aarHistory, 1, entry)
	while #aarHistory > MAX_ROUNDS_HISTORY do
		table.remove(aarHistory)
	end

	SendAARToTargets(entry, nil)
end)

net.Receive("ICity_SBPVP_AAR_Req", function(_, ply)
	if not IsValid(ply) or not ply:IsPlayer() then return end
	local now = CurTime()
	if (now - (reqCooldown[ply] or -10)) < 1.0 then return end
	reqCooldown[ply] = now

	if #aarHistory == 0 then
		if hg and hg.Lang and hg.Lang.SendChat then
			hg.Lang.SendChat(ply, "sbpvp.aar.no_data")
		else
			ply:ChatPrint("[AAR] No recorded rounds available yet.")
		end
		return
	end

	local idx = math.Clamp(net.ReadUInt(4), 1, #aarHistory)
	if idx == 0 then idx = 1 end
	SendAARToTargets(aarHistory[idx], ply)
end)

hook.Add("PlayerSay", "ICity_SBPVP_AAR_Chat", function(ply, text)
	if not IsValid(ply) or not isstring(text) then return end
	local cmd = string.lower(string.Trim(text))
	if cmd == "!aar" or cmd == "/aar" then
		if #aarHistory > 0 then
			SendAARToTargets(aarHistory[1], ply)
		end
		net.Start("ICity_SBPVP_AAR_Open")
		net.Send(ply)
		return ""
	end
end)

hook.Add("PlayerDisconnected", "ICity_SBPVP_AAR_Cleanup", function(ply)
	reqCooldown[ply] = nil
end)
