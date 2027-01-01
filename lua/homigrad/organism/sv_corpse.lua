-- Corpse organism lifecycle.
--
-- All corpses are removed from the normal Org Think list; only the blood
-- module continues on a dedicated loop, so both player and NPC corpses still
-- bleed and remain responsive to later blood transfusions.
-- All corpses use a small independent vitals-decay timer instead of the full
-- organism module set.

hg = hg or {}
hg.organism = hg.organism or {}

local corpseVitals = hg.organism.corpseVitals or {}
local corpseBlood = hg.organism.corpseBlood or {}
hg.organism.corpseVitals = corpseVitals
hg.organism.corpseBlood = corpseBlood

local BLOOD_FLOOR = 1.5

-- If the old Hardcore addon is still mounted, its corpse patch must not
-- compete with this core implementation. Remove only its corpse hooks/timers;
-- its unrelated NPC spine-death hook is left alone.
local function DisableLegacyCorpsePatch()
	if not hook or not timer then return end
	hook.Remove("CreateEntityRagdoll", "zc_hc_npc_corpse_track")
	hook.Remove("RagdollDeath", "zc_hc_player_corpse_track")
	hook.Remove("Org Think", "zc_hc_corpse_vitals_active")
	hook.Remove("EntityTakeDamage", "zc_hc_corpse_hit_cleanup")
	timer.Remove("zc_hc_npc_corpse_manager")
	timer.Remove("zc_hc_corpse_cleanup")
	timer.Remove("zc_hc_corpse_vitals")
end

DisableLegacyCorpsePatch()
timer.Simple(0, DisableLegacyCorpsePatch)
timer.Simple(2, DisableLegacyCorpsePatch)
hook.Add("InitPostEntity", "homigrad-corpse-disable-legacy", DisableLegacyCorpsePatch)
timer.Remove("homigrad-player-corpse-blood")

local function ClearCorpseFountain(org)
	if not org or not IsValid(org.owner) then return end
	local ent = org.owner
	if istable(hg.fountains) and hg.fountains[ent] then
		hg.fountains[ent] = nil
		if isfunction(SetNetVar) then SetNetVar("fountains", hg.fountains) end
	end
end

function hg.organism.RegisterCorpse(org, kind, sourcePlayer)
	if not org then return end
	org.zc_corpseKind = kind
	org.zc_corpseDormant = false
	org.zc_corpseInitialSynced = false
	org.alive = false

	if IsValid(org.owner) then
		hg.organism.list[org.owner] = nil
		if org.owner.SetCollisionGroup then
			-- The normal Org Think loop used to switch slow death ragdolls
			-- to COLLISION_GROUP_WEAPON. Corpses are no longer in that loop.
			org.owner:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		end
	end

	if kind == "player" and IsValid(org.owner) then
		local owner = org.owner

		-- The death ragdoll gets its NetVars in DoPlayerDeath and its organism
		-- is merged during PostPlayerDeath. Keep an explicit fallback copy so
		-- existing wounds cannot be lost during that hand-off.
		local sourceOrg = sourcePlayer and sourcePlayer.organism
		local inheritedWounds = sourceOrg and sourceOrg.wounds
		if not istable(inheritedWounds) or #inheritedWounds == 0 then
			inheritedWounds = owner:GetNetVar("wounds")
		end
		if istable(inheritedWounds) and #inheritedWounds > 0 then
			org.wounds = table.Copy(inheritedWounds)
		end

		local inheritedArterial = sourceOrg and sourceOrg.arterialwounds
		if not istable(inheritedArterial) or #inheritedArterial == 0 then
			inheritedArterial = owner:GetNetVar("arterialwounds")
		end
		if istable(inheritedArterial) and #inheritedArterial > 0 then
			org.arterialwounds = table.Copy(inheritedArterial)
		end

		org.wounds = istable(org.wounds) and org.wounds or {}
		org.arterialwounds = istable(org.arterialwounds) and org.arterialwounds or {}
		owner:SetNetVar("wounds", org.wounds)
		owner:SetNetVar("arterialwounds", org.arterialwounds)
	end

	if kind ~= "player" and IsValid(org.owner) then
		local owner = org.owner
		local netWounds = owner:GetNetVar("wounds")
		local netArterial = owner:GetNetVar("arterialwounds")
		if istable(netWounds) and #netWounds > 0 and (not istable(org.wounds) or #org.wounds == 0) then
			org.wounds = table.Copy(netWounds)
		end
		if istable(netArterial) and #netArterial > 0 and (not istable(org.arterialwounds) or #org.arterialwounds == 0) then
			org.arterialwounds = table.Copy(netArterial)
		end
		org.wounds = istable(org.wounds) and org.wounds or {}
		org.arterialwounds = istable(org.arterialwounds) and org.arterialwounds or {}
		owner:SetNetVar("wounds", org.wounds)
		owner:SetNetVar("arterialwounds", org.arterialwounds)
	end

	corpseVitals[org] = {
		kind = kind,
		lastTime = CurTime(),
		done = false,
	}

	corpseBlood[org] = true

	-- Start the inherited bleed immediately instead of waiting for the
	-- next 0.1s timer tick.
	local blood = hg.organism.module and hg.organism.module.blood
	if blood and blood[2] and IsValid(org.owner) then
		local wasPly = org.isPly
		org.isPly = false
		blood[2](org.owner, org, 0.1)
		org.isPly = wasPly
	end
end

function hg.organism.IsCorpseOrg(org)
	return istable(org) and org.zc_corpseKind ~= nil
end

function hg.organism.WakeCorpseBlood(org)
	if not hg.organism.IsCorpseOrg(org) or not IsValid(org.owner) then return end
	org.zc_corpseDormant = false
	corpseBlood[org] = true
end

local function DecayCorpseVitals(org, dt)
	if not org then return true end
	dt = tonumber(dt) or 0

	-- Reuse the native pain/pulse decay logic instead of maintaining a second
	-- partial copy here. The modules stay skipped for normal dead objects unless
	-- this corpse decay flag is set.
	local modules = hg.organism.module
	local pain = modules and modules.pain
	local pulse = modules and modules.pulse
	local oldCorpseDecay = org.zc_corpseDecay
	org.zc_corpseDecay = true
	if pain and pain[2] then pain[2](org.owner, org, dt) end
	if pulse and pulse[2] then pulse[2](org.owner, org, dt) end
	org.zc_corpseDecay = oldCorpseDecay

	if org.o2 and org.o2[1] then
		local losing = dt * 1 * math.Clamp(org.o2[1] / 30, 0.25, 1)
		org.o2[1] = math.max(org.o2[1] - losing, 0)
	end

	local o2Empty = not org.o2 or not org.o2[1] or org.o2[1] <= 0
	if o2Empty then org.lungsfunction = false end

	return org.pain <= 0.01 and org.avgpain <= 0.01 and org.shock <= 0.01
		and org.immobilization <= 0.01 and org.disorientation <= 0.01
		and org.consciousness <= 0.01 and o2Empty
		and (tonumber(org.pulse) or 0) <= 0.01
		and (tonumber(org.heartbeat) or 0) <= 0.01
end

timer.Create("homigrad-corpse-vitals", 1, 0, function()
	local now = CurTime()

	for org, data in pairs(corpseVitals) do
		if not org or not IsValid(org.owner) then
			corpseVitals[org] = nil
			corpseBlood[org] = nil
		else
			local dt = math.Clamp(now - (data.lastTime or now), 0, 5)
			data.lastTime = now

			if not data.done then
				data.done = DecayCorpseVitals(org, dt)
			end
			-- Vitals are fully decayed and the blood module handles any later
			-- changes, so this corpse no longer needs the 1s vitals timer.
			if data.done then
				corpseVitals[org] = nil
			end
		end
	end
end)

timer.Create("homigrad-corpse-blood", 0.1, 0, function()
	local blood = hg.organism.module and hg.organism.module.blood
	if not blood or not blood[2] then return end

	local now = CurTime()
	for org in pairs(corpseBlood) do
		if not org or not IsValid(org.owner) then
			corpseBlood[org] = nil
		else
			local wasPly = org.isPly
			org.isPly = false
			blood[2](org.owner, org, 0.1)
			org.isPly = wasPly

			local bloodLeft = tonumber(org.blood) or 0
			local bleedRate = tonumber(org.bleed) or 0
			local hasArterial = istable(org.arterialwounds) and #org.arterialwounds > 0
			local hasWounds = istable(org.wounds) and #org.wounds > 0
			local doneBleeding = bloodLeft <= BLOOD_FLOOR or (bleedRate <= 0.001 and not hasArterial and not hasWounds)

			if bloodLeft <= BLOOD_FLOOR then
				ClearCorpseFountain(org)
			end

			if doneBleeding then
				if not org.zc_corpseInitialSynced then
					org.owner.fullsend = true
					org.zc_corpseInitialSynced = true
				end
				org.owner:SetNetVar("wounds", org.wounds)
				org.owner:SetNetVar("arterialwounds", org.arterialwounds)
				if hg.send_bareinfo then hg.send_bareinfo(org) end
				org.owner.fullsend = nil
				org.zc_corpseDormant = true
				corpseBlood[org] = nil
			elseif (org.zc_corpseSyncAt or 0) <= now then
				org.zc_corpseSyncAt = now + 1
				if not org.zc_corpseInitialSynced then
					org.owner.fullsend = true
					org.zc_corpseInitialSynced = true
				end
				org.owner:SetNetVar("wounds", org.wounds)
				org.owner:SetNetVar("arterialwounds", org.arterialwounds)
				if hg.send_bareinfo then hg.send_bareinfo(org) end
				org.owner.fullsend = nil
			end
		end
	end
end)

hook.Add("Org Clear", "homigrad-corpse-clear", function(org)
	if type(org) ~= "table" then return end
	corpseVitals[org] = nil
	corpseBlood[org] = nil
end)
