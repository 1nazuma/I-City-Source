-- Server-authoritative control for PhysBullets_ReplaceDefault.
--
-- The physical bullet plugin resets the global bool to false while its shared
-- Lua is loaded. Re-apply the saved setting after every file has loaded and on
-- each new map, so the menu setting stays in effect across reloads/joins.

util.AddNetworkString("hg_physbullets_set")
util.AddNetworkString("hg_physbullets_state")
util.AddNetworkString("hg_physbullets_get")

local physBullets = ConVarExists("hg_physbullets_enabled") and GetConVar("hg_physbullets_enabled") or CreateConVar(
	"hg_physbullets_enabled",
	"0",
	bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY),
	"Use physical bullets for default weapon fire (1 = on, 0 = off).",
	0,
	1
)

local function applyPhysBullets()
	SetGlobalBool("PhysBullets_ReplaceDefault", physBullets:GetBool())
end

local function sendPhysBulletsState(ply)
	net.Start("hg_physbullets_state")
	net.WriteBool(physBullets:GetBool())
	if IsValid(ply) then
		net.Send(ply)
	else
		net.Broadcast()
	end
end

local function canChangePhysBullets(ply)
	if not IsValid(ply) then return true end
	if game.SinglePlayer() then return true end
	if ply.IsListenServerHost and ply:IsListenServerHost() then return true end
	return ply:IsAdmin() or ply:IsSuperAdmin()
end

cvars.AddChangeCallback("hg_physbullets_enabled", function()
	applyPhysBullets()
	sendPhysBulletsState()
end, "hg_physbullets_enabled_apply")

net.Receive("hg_physbullets_get", function(len, ply)
	if IsValid(ply) then sendPhysBulletsState(ply) end
end)

net.Receive("hg_physbullets_set", function(len, ply)
	local enabled = net.ReadBool()
	if not canChangePhysBullets(ply) then
		if IsValid(ply) then
			ply:ChatPrint("[I-City] Only server admins can change Physical Bullets.")
			sendPhysBulletsState(ply)
		end
		return
	end

	physBullets:SetBool(enabled)
	applyPhysBullets()
	sendPhysBulletsState()
end)

-- Run after the fork loader has included every homigrad file (including the
-- physical bullet plugin's own reset).
hook.Add("HomigradRun", "hg_physbullets_apply", function()
	applyPhysBullets()
	sendPhysBulletsState()
end)

hook.Add("InitPostEntity", "hg_physbullets_apply", function()
	applyPhysBullets()
	timer.Simple(1, sendPhysBulletsState)
end)

timer.Simple(1, function()
	applyPhysBullets()
	sendPhysBulletsState()
end)

hook.Add("PostCleanupMap", "hg_physbullets_reapply", applyPhysBullets)

hook.Add("PlayerInitialSpawn", "hg_physbullets_sync", function(ply)
	timer.Simple(0.5, function()
		applyPhysBullets()
		if IsValid(ply) then sendPhysBulletsState(ply) end
	end)
end)
