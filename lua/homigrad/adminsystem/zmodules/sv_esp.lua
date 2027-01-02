if not hg or not hg.AdminSystem then return end

local AS = hg.AdminSystem
local ESP = {}

local adminMode = {}
local espPlayers = {}
local syncQueue = {}
local allESP = {}

local ESP_FLAG_ALIVE = 1
local ESP_FLAG_RAGDOLL = 2
local ESP_FLAG_UNCONSCIOUS = 4
local ESP_FLAG_VEHICLE = 8
local ESP_FLAG_SPEC = 16

local function SendAdminNotice(ply, key, fallback)
	if not IsValid(ply) then return end
	if hg and hg.Lang and hg.Lang.SendChat then
		hg.Lang.SendChat(ply, key)
		return
	end
	ply:ChatPrint(fallback)
end

local function CollectActiveESPAdmins()
	local recipients = {}
	for _, ply in player.Iterator() do
		if not IsValid(ply) then continue end
		if not ply:IsAdmin() then
			local sid = ply:SteamID64() or ply:SteamID()
			if sid then
				espPlayers[sid] = nil
				allESP[sid] = nil
				adminMode[sid] = nil
			end
			continue
		end

		if ESP:IsEnabled(ply) then
			recipients[#recipients + 1] = ply
		end
	end
	return recipients
end

local function BroadcastPlayerPositions()
	local recipients = CollectActiveESPAdmins()
	if #recipients == 0 then return end

	local allPlayers = player.GetAll()
	local count = math.min(#allPlayers, 255)
	if count <= 0 then return end

	net.Start("AS_ESP_Positions")
	net.WriteUInt(count, 8)

	for i = 1, count do
		local target = allPlayers[i]
		local isValidTgt = IsValid(target)
		local entIdx = isValidTgt and target:EntIndex() or 0
		local charEnt = isValidTgt and ((hg.GetCurrentCharacter and hg.GetCurrentCharacter(target)) or target) or nil
		local pos = IsValid(charEnt) and charEnt:GetPos() or (isValidTgt and target:GetPos() or vector_origin)
		local hp = isValidTgt and math.Clamp(target:Health() or 0, -32768, 32767) or 0
		local flags = 0

		if isValidTgt then
			if target:Alive() then
				flags = bit.bor(flags, ESP_FLAG_ALIVE)
			end
			if IsValid(target.FakeRagdoll) then
				flags = bit.bor(flags, ESP_FLAG_RAGDOLL)
			end
			if target.organism and target.organism.otrub then
				flags = bit.bor(flags, ESP_FLAG_UNCONSCIOUS)
			end
			if target:InVehicle() then
				flags = bit.bor(flags, ESP_FLAG_VEHICLE)
			end
			if target:Team() == TEAM_SPECTATOR or target:GetNWBool("ICitySandboxSpec", false) then
				flags = bit.bor(flags, ESP_FLAG_SPEC)
			end
		end

		net.WriteUInt(entIdx, 12)
		net.WriteVector(pos)
		net.WriteInt(hp, 16)
		net.WriteUInt(flags, 8)
	end

	net.Send(recipients)
end

function ESP:Init()
	util.AddNetworkString("AS_Sync")
	util.AddNetworkString("AS_ESP_Positions")

	self:SetupHooks()
	self:SetupCommands()

	timer.Create("AS_AllESP_Sync", 1, 0, function()
		for steamId in pairs(allESP) do
			local ply = player.GetBySteamID64(steamId) or player.GetBySteamID(steamId)
			if not IsValid(ply) or not ply:IsSuperAdmin() then
				allESP[steamId] = nil
			end
		end
	end)

	timer.Create("AS_SyncQueue", 0.1, 0, function()
		for steamId, ply in pairs(syncQueue) do
			if IsValid(ply) then
				self:DoSync(ply)
			end
			syncQueue[steamId] = nil
		end
	end)

	timer.Create("AS_ESP_PosBroadcast", 0.2, 0, function()
		BroadcastPlayerPositions()
	end)
end

function ESP:IsInAdminMode(ply)
	if not IsValid(ply) then return false end
	local steamId = ply:SteamID64() or ply:SteamID()
	return adminMode[steamId] or false
end

function ESP:ToggleAdminMode(ply)
	if not IsValid(ply) or not ply:IsAdmin() then return false end

	if engine.ActiveGamemode() == "sandbox" and hg.SandboxSpectate and hg.SandboxSpectate.Toggle then
		return hg.SandboxSpectate.Toggle(ply)
	end

	local steamId = ply:SteamID64() or ply:SteamID()

	if adminMode[steamId] then
		adminMode[steamId] = nil
		ply:SetTeam(1)
	else
		if ply:Alive() then ply:Kill() end
		ply:SetTeam(TEAM_SPECTATOR)
		adminMode[steamId] = true
	end

	self:QueueSync(ply)
	return true
end

function ESP:ToggleESP(ply)
	if not IsValid(ply) or not ply:IsAdmin() then return false end

	local steamId = ply:SteamID64() or ply:SteamID()
	if espPlayers[steamId] or allESP[steamId] then
		espPlayers[steamId] = nil
		allESP[steamId] = nil
		self:QueueSync(ply)
		SendAdminNotice(ply, "admin_esp.disabled", "[Admin View] Disabled.")
		return true
	end

	espPlayers[steamId] = true
	self:QueueSync(ply)
	SendAdminNotice(ply, "admin_esp.enabled", "[Admin View] Enabled (SteamID + live positions). Use !admesp to toggle.")
	return true
end

function ESP:IsEnabled(ply)
	if not IsValid(ply) or not ply:IsAdmin() then return false end
	local steamId = ply:SteamID64() or ply:SteamID()
	if ply:IsSuperAdmin() and allESP[steamId] then return true end
	return espPlayers[steamId] or false
end

function ESP:QueueSync(ply)
	if not IsValid(ply) then return end
	local steamId = ply:SteamID64() or ply:SteamID()
	syncQueue[steamId] = ply
end

function ESP:IsAllESP(ply)
	if not IsValid(ply) then return false end
	local steamId = ply:SteamID64() or ply:SteamID()
	return ply:IsSuperAdmin() and allESP[steamId] or false
end

function ESP:DoSync(ply)
	if not IsValid(ply) then return end

	local steamId = ply:SteamID64() or ply:SteamID()
	local isAdmin = ply:IsAdmin()
	local enabled = isAdmin and (espPlayers[steamId] or false) or false
	local inAdminMode = isAdmin and (adminMode[steamId] or false) or false
	local isAllESP = ply:IsSuperAdmin() and (allESP[steamId] or false) or false

	net.Start("AS_Sync")
	net.WriteBool(enabled or isAllESP)
	net.WriteBool(inAdminMode)
	net.WriteBool(isAllESP)
	net.Send(ply)
end

local ESP_CHAT_COMMANDS = {
	["!admesp"] = true,
	["/admesp"] = true,
	["!esp"] = true,
	["/esp"] = true,
}

function ESP:SetupHooks()
	hook.Add("PlayerChangedTeam", "AS_TeamCheck", function(ply, oldTeam, newTeam)
		if not IsValid(ply) then return end
		if not self:IsInAdminMode(ply) then return end

		if newTeam ~= TEAM_SPECTATOR then
			local steamId = ply:SteamID64() or ply:SteamID()
			adminMode[steamId] = nil
			self:QueueSync(ply)
		end
	end)

	hook.Add("PlayerDisconnected", "AS_Cleanup", function(ply)
		if not IsValid(ply) then return end
		local steamId = ply:SteamID64() or ply:SteamID()
		espPlayers[steamId] = nil
		adminMode[steamId] = nil
		allESP[steamId] = nil
		syncQueue[steamId] = nil
	end)

	hook.Add("PlayerSay", "AS_ESP_ChatCmd", function(ply, text)
		if not IsValid(ply) or not isstring(text) then return end
		local cmd = string.lower(string.Trim(text))
		if not ESP_CHAT_COMMANDS[cmd] then return end
		if not ply:IsAdmin() then return end

		ESP:ToggleESP(ply)
		return ""
	end)
end

function ESP:SetupCommands()
	concommand.Add("zb_adminmode", function(ply)
		if not IsValid(ply) or not ply:IsAdmin() then return end
		ESP:ToggleAdminMode(ply)
	end)

	concommand.Add("zb_admesp", function(ply)
		if not IsValid(ply) or not ply:IsAdmin() then return end
		ESP:ToggleESP(ply)
	end)

	concommand.Add("hg_admin_esp", function(ply)
		if not IsValid(ply) or not ply:IsAdmin() then return end
		ESP:ToggleESP(ply)
	end)

	concommand.Add("zb_allesp", function(ply, cmd, args)
		if not IsValid(ply) or not ply:IsSuperAdmin() then return end
		local steamId = ply:SteamID64() or ply:SteamID()
		local enable = tonumber(args[1] or "0") == 1
		allESP[steamId] = enable or nil
		ESP:QueueSync(ply)
	end)
end

AS:RegisterModule("esp", ESP)
