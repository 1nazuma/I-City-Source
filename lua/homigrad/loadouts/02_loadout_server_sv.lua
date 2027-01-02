if not SERVER then return end

hg = hg or {}
hg.Loadouts = hg.Loadouts or {}

local L = hg.Loadouts

util.AddNetworkString("hg_loadouts_action")
util.AddNetworkString("hg_loadouts_sync")
util.AddNetworkString("hg_loadouts_notify")
util.AddNetworkString("hg_loadouts_admin_set")

local GIVE_COOLDOWN = 3
local APPLY_RESTORE_DELAY = 0.25
local MAX_CLIP = 99999
local MAX_COUNT = 99999
local MAX_AMMO = 999999

-- Server-wide settings. They are archived with the usual GMod convar
-- persistence, and the Admin Settings tab writes them through a validated
-- network message.
local cvPlayerGive = CreateConVar(
	"hg_loadouts_playergive",
	"0",
	FCVAR_ARCHIVE + FCVAR_NOTIFY,
	"Allow non-admin players to give their own presets to other players",
	0,
	1
)
local cvAdminWeapons = CreateConVar(
	"hg_loadouts_adminweapons",
	"0",
	FCVAR_ARCHIVE + FCVAR_NOTIFY,
	"Allow non-admin players to use AdminOnly weapons in presets (admins always bypass)",
	0,
	1
)

-- The first release of this setting defaulted to 1. Reset it once so an
-- already-archived old default cannot keep allowing admin weapons. From now
-- on only the Admin Settings tab (or the convar) controls it.
local ADMIN_WEAPON_SETTING_MARKER = L.DataDir .. "/adminweapons_v2.flag"
if not file.Exists(ADMIN_WEAPON_SETTING_MARKER, "DATA") then
	cvAdminWeapons:SetInt(0)
	if not file.Exists(L.DataDir, "DATA") then
		file.CreateDir(L.DataDir)
	end
	file.Write(ADMIN_WEAPON_SETTING_MARKER, "1")
end

print("[Loadouts] Admin weapons in presets for non-admins: " .. (cvAdminWeapons:GetBool() and "allowed" or "blocked") .. " (admins always allowed). Player giving: " .. (cvPlayerGive:GetBool() and "allowed" or "admin only") .. ".")

local function clampInteger(value, minimum, maximum)
	if type(value) ~= "number" then
		return nil
	end
	if value ~= value or value == math.huge or value == -math.huge then
		return nil
	end

	value = math.floor(value)
	if value < minimum then
		value = minimum
	elseif value > maximum then
		value = maximum
	end
	return value
end

local function notify(ply, key, ...)
	if not IsValid(ply) then
		return
	end

	local args = { ... }
	net.Start("hg_loadouts_notify")
	net.WriteString(key or "error_generic")
	net.WriteUInt(#args, 4)
	for i = 1, #args do
		net.WriteString(tostring(args[i]))
	end
	net.Send(ply)
end

local function getDataId(ply)
	if not IsValid(ply) or not ply.SteamID64 then
		return nil
	end

	local id = ply:SteamID64()
	if type(id) ~= "string" or id == "" then
		id = ply.SteamID()
	end
	if type(id) ~= "string" or id == "" then
		id = ply:UniqueID()
	end
	if type(id) ~= "string" or id == "" then
		return nil
	end

	id = string.gsub(id, "[^%w_%-]", "_")
	if #id > 80 then
		id = string.sub(id, 1, 80)
	end
	return id
end

local function getDataPath(ply)
	local id = getDataId(ply)
	if not id then
		return nil
	end
	return L.DataDir .. "/" .. id .. ".json"
end

local function normalizeLoadedData(data)
	if type(data) ~= "table" then
		data = {}
	end

	if type(data.presets) ~= "table" then
		data.presets = {}
	else
		-- JSON can turn numeric-looking object keys into numeric Lua keys.
		-- Preset names are always strings, so normalize the keys after every
		-- disk/cache load instead of letting "1" and 1 become different names.
		local normalized = {}
		for rawName, preset in pairs(data.presets) do
			local name
			if type(rawName) == "string" then
				name = rawName
			elseif type(rawName) == "number" then
				name = tostring(rawName)
			end

			if name and name ~= "" and type(preset) == "table" then
				normalized[name] = preset
			end
		end
		data.presets = normalized
	end

	if type(data.autospawn) == "number" then
		data.autospawn = tostring(data.autospawn)
	end

	if type(data.autospawn) ~= "string" or data.autospawn == "" then
		data.autospawn = nil
	elseif not data.presets[data.autospawn] then
		data.autospawn = nil
	end

	data.version = L.DataVersion
	return data
end

local function getPlayerData(ply)
	if not IsValid(ply) or not ply:IsPlayer() then
		return nil
	end

	if type(ply.HGLoadoutsData) == "table" then
		ply.HGLoadoutsData = normalizeLoadedData(ply.HGLoadoutsData)
		return ply.HGLoadoutsData
	end

	local path = getDataPath(ply)
	if not path then
		return nil
	end

	if not file.Exists(L.DataDir, "DATA") then
		file.CreateDir(L.DataDir)
	end

	local data
	local raw = file.Read(path, "DATA")
	if type(raw) == "string" and raw ~= "" then
		data = util.JSONToTable(raw)
	end

	if type(data) ~= "table" then
		local backup = file.Read(path .. ".bak", "DATA")
		if type(backup) == "string" and backup ~= "" then
			data = util.JSONToTable(backup)
		end
	end

	data = normalizeLoadedData(data)
	ply.HGLoadoutsData = data
	return data
end

local function savePlayerData(ply, data)
	local path = getDataPath(ply)
	if not path or type(data) ~= "table" then
		return false
	end

	if not file.Exists(L.DataDir, "DATA") then
		file.CreateDir(L.DataDir)
	end

	-- Keep the last good file so a partial/corrupt write can be recovered.
	local previous = file.Read(path, "DATA")
	if type(previous) == "string" and previous ~= "" then
		file.Write(path .. ".bak", previous)
	end

	local ok, json = pcall(util.TableToJSON, data, true)
	if not ok or type(json) ~= "string" or json == "" then
		print("[Loadouts] Failed to encode preset data for " .. tostring(ply:Nick()))
		return false
	end

	local written = file.Write(path, json)
	if written == false then
		print("[Loadouts] Failed to write preset data for " .. tostring(ply:Nick()))
		return false
	end

	return true
end

local function collectInventoryAttachments(ply)
	local inv = ply:GetNetVar("Inventory", {})
	local out = {}
	if type(inv) ~= "table" or type(inv.Attachments) ~= "table" then
		return out
	end

	for _, attachment in ipairs(inv.Attachments) do
		if #out >= L.MaxInventoryAttachments then
			break
		end
		if type(attachment) == "string" and attachment ~= "" and #attachment <= 64 then
			out[#out + 1] = attachment
		end
	end

	return out
end

local function collectAccessories(ply)
	local inv = ply:GetNetVar("Inventory", {})
	local out = {}
	if type(inv) ~= "table" or type(inv.Weapons) ~= "table" then
		return out
	end

	for key in pairs(L.AccessoryKeys) do
		if inv.Weapons[key] then
			out[#out + 1] = key
		end
	end
	table.sort(out)
	return out
end

local function collectAmmo(ply)
	local out = {}
	local ammo = ply:GetAmmo()
	if type(ammo) ~= "table" then
		return out
	end

	for ammoId, count in pairs(ammo) do
		if #out >= L.MaxAmmo then
			break
		end

		if type(ammoId) == "number" and type(count) == "number" and count > 0 then
			local name = game.GetAmmoName(ammoId)
			-- HL2 grenade reserve is converted to a grenade weapon by the fork.
			if type(name) == "string" and name ~= "" and name ~= "Grenade" then
				out[#out + 1] = {
					id = ammoId,
					name = name,
					count = clampInteger(count, 1, MAX_AMMO),
				}
			end
		end
	end

	table.sort(out, function(a, b)
		return tostring(a.name) < tostring(b.name)
	end)
	return out
end

local baseGetInfo
local baseGetInfoChecked = false

local function getBaseGetInfo()
	if baseGetInfoChecked then
		return baseGetInfo
	end
	baseGetInfoChecked = true

	local candidates = { "weapon_ak74", "weapon_glock17", "weapon_ar15" }
	for _, class in ipairs(candidates) do
		local weaponTable = weapons.Get(class)
		if type(weaponTable) == "table" and type(weaponTable.GetInfo) == "function" then
			baseGetInfo = weaponTable.GetInfo
			return baseGetInfo
		end
	end

	return nil
end

local function collectWeapons(ply)
	local out = {}
	local list = ply:GetWeapons()
	if type(list) ~= "table" then
		return out
	end

	for _, wep in ipairs(list) do
		if #out >= L.MaxWeapons then
			break
		end
		if IsValid(wep) then
			local class = wep:GetClass()
			if not L.ProtectedWeapons[class] and weapons.Get(class) then
				local data = {
					class = class,
				}

				local clip1 = wep:Clip1()
				if type(clip1) == "number" and clip1 >= 0 then
					data.clip1 = clampInteger(clip1, 0, MAX_CLIP)
				end

				local clip2 = wep:Clip2()
				if type(clip2) == "number" and clip2 >= 0 then
					data.clip2 = clampInteger(clip2, 0, MAX_CLIP)
				end

				if type(wep.count) == "number" then
					data.count = clampInteger(wep.count, 0, MAX_COUNT)
				end

				if type(wep.AmmoTypes) == "table" then
					local ammoType = wep.newammotype
					local rawName = wep.RealAmmoType
					if type(ammoType) ~= "number" or not wep.AmmoTypes[ammoType] then
						ammoType = L.ResolveAmmoType(wep.AmmoTypes, nil, rawName)
					end
					if type(ammoType) == "number" and ammoType >= 1 and ammoType <= 7 then
						data.ammoType = ammoType
						local entry = wep.AmmoTypes[ammoType]
						if type(rawName) ~= "string" and type(entry) == "table" then
							rawName = entry[1]
						end
						if type(rawName) == "string" and rawName ~= "" and #rawName <= 64 then
							data.ammoName = rawName
						end
					end
				end

				local attachments = wep.attachments
				if type(attachments) ~= "table" and wep.GetNetVar then
					attachments = wep:GetNetVar("attachments")
				end
				data.attachments = L.EncodeAttachments(attachments)
				if type(attachments) == "table" then
					-- Keep the complete per-slot tables as well. Not every
					-- attachment is declared in availableAttachments (for
					-- example the RPG and Taser build their underbarrel laser
					-- in InitializePost), so an ID-only save cannot restore
					-- those entries.
					data.attachmentData = L.EncodeValue(attachments)
				end

				if type(wep.lasertoggle) == "number" then
					data.laserToggle = clampInteger(wep.lasertoggle, 0, 3)
				end

				local infoFunction = wep.GetInfo
				local isBaseInfo = type(infoFunction) == "function"
					and type(getBaseGetInfo()) == "function"
					and infoFunction == getBaseGetInfo()

				if type(infoFunction) == "function" and not isBaseInfo and not L.SkipInfoClasses[class] then
					local ok, info = pcall(infoFunction, wep)
					if ok and info ~= nil then
						data.info = L.EncodeValue(info)
					end
				end

				out[#out + 1] = data
			end
		end
	end

	return out
end

local function collectEquipment(ply)
	local out = {}
	local list = ply:GetNetVar("zc_equipment", {})
	if type(list) ~= "table" then
		return out
	end

	for _, index in ipairs(list) do
		if #out >= L.MaxEquipment then
			break
		end

		local ent = Entity(index)
		if IsValid(ent) then
			local class = ent:GetClass()
			if L.IsAllowedEquipmentClass(class) then
				local data = {
					class = class,
				}

				if type(ent.Durability) == "number" then
					data.durability = clampInteger(ent.Durability, 0, 999999)
				end

				if type(ent.PlatesLinks) == "table" then
					local plates = {}
					local seen = {}
					for _, plateName in pairs(ent.PlatesLinks) do
						if type(plateName) == "string" and not seen[plateName] then
							seen[plateName] = true
							local plate = ent[plateName]
							if type(plate) == "table" and type(plate.Durability) == "number" then
								plates[plateName] = clampInteger(plate.Durability, 0, 999999)
							end
						end
					end
					if next(plates) then
						data.plates = plates
					end
				end

				if type(ent.GetEnabled) == "function" then
					local ok, enabled = pcall(ent.GetEnabled, ent)
					if ok and type(enabled) == "boolean" then
						data.enabled = enabled
					end
				end

				out[#out + 1] = data
			end
		end
	end

	return out
end

local function collectSnapshot(ply)
	local activeWeapon = ""
	local active = ply:GetActiveWeapon()
	if IsValid(active) and not L.ProtectedWeapons[active:GetClass()] then
		activeWeapon = active:GetClass()
	end

	local armor = {}
	local wornArmor = ply:GetNetVar("Armor", {})
	if type(wornArmor) == "table" then
		for placement, name in pairs(wornArmor) do
			if type(placement) == "string" and type(name) == "string" and name ~= "__zc_new_nvg__" then
				armor[placement] = string.sub(name, 1, 64)
			end
		end
	end

	return {
		version = L.Version,
		meta = {
			savedAt = os.time(),
		},
		weapons = collectWeapons(ply),
		activeWeapon = activeWeapon,
		armor = armor,
		equipment = collectEquipment(ply),
		ammo = collectAmmo(ply),
		inventoryAttachments = collectInventoryAttachments(ply),
		accessories = collectAccessories(ply),
	}
end

local function normalizeWeaponRecord(record)
	if type(record) ~= "table" or type(record.class) ~= "string" or #record.class > 64 then
		return nil
	end

	local class = record.class
	if L.ProtectedWeapons[class] or not weapons.Get(class) then
		return nil
	end

	local out = {
		class = class,
	}

	out.clip1 = clampInteger(record.clip1, 0, MAX_CLIP)
	out.clip2 = clampInteger(record.clip2, 0, MAX_CLIP)
	out.count = clampInteger(record.count, 0, MAX_COUNT)

	if type(record.ammoType) == "number" and record.ammoType >= 1 and record.ammoType <= 7 then
		out.ammoType = math.floor(record.ammoType)
	end
	if type(record.ammoName) == "string" and record.ammoName ~= "" and #record.ammoName <= 64 then
		out.ammoName = record.ammoName
	end

	out.attachments = L.SanitizeAttachments(record.attachments)
	if type(record.attachmentData) == "table" then
		out.attachmentData = record.attachmentData
	end
	out.laserToggle = clampInteger(record.laserToggle, 0, 3)

	if type(record.info) == "table" then
		out.info = record.info
	end

	return out
end

local function normalizeEquipmentRecord(record)
	if type(record) ~= "table" or not L.IsAllowedEquipmentClass(record.class) then
		return nil
	end

	local out = {
		class = record.class,
	}

	out.durability = clampInteger(record.durability, 0, 999999)
	if type(record.enabled) == "boolean" then
		out.enabled = record.enabled
	end

	if type(record.plates) == "table" then
		local plates = {}
		local count = 0
		for plateName, durability in pairs(record.plates) do
			if count >= 32 then
				break
			end
			if type(plateName) == "string" and #plateName <= 64 then
				local value = clampInteger(durability, 0, 999999)
				if value then
					plates[plateName] = value
					count = count + 1
				end
			end
		end
		if next(plates) then
			out.plates = plates
		end
	end

	return out
end

local function normalizePreset(preset)
	if type(preset) ~= "table" then
		return {
			weapons = {},
			equipment = {},
			armor = {},
			ammo = {},
			accessories = {},
			inventoryAttachments = {},
		}
	end

	local out = {
		weapons = {},
		equipment = {},
		armor = {},
		ammo = {},
		accessories = {},
		inventoryAttachments = {},
	}

	if type(preset.weapons) == "table" then
		for _, record in ipairs(preset.weapons) do
			if #out.weapons >= L.MaxWeapons then
				break
			end
			local clean = normalizeWeaponRecord(record)
			if clean then
				out.weapons[#out.weapons + 1] = clean
			end
		end
	end

	if type(preset.equipment) == "table" then
		for _, record in ipairs(preset.equipment) do
			if #out.equipment >= L.MaxEquipment then
				break
			end
			local clean = normalizeEquipmentRecord(record)
			if clean then
				out.equipment[#out.equipment + 1] = clean
			end
		end
	end

	if type(preset.armor) == "table" then
		for placement, name in pairs(preset.armor) do
			if type(placement) == "string" and #placement <= 32 and type(name) == "string" and name ~= "__zc_new_nvg__" then
				out.armor[placement] = string.sub(name, 1, 64)
			end
		end
	end

	if type(preset.ammo) == "table" then
		local seenAmmo = {}
		for _, record in ipairs(preset.ammo) do
			if #out.ammo >= L.MaxAmmo then
				break
			end
			if type(record) == "table" and type(record.name) == "string" and record.name ~= "" and #record.name <= 64 then
				local count = clampInteger(record.count, 1, MAX_AMMO)
				if count and not seenAmmo[record.name] then
					local ammoId = game.GetAmmoID(record.name)
					if type(ammoId) == "number" and ammoId >= 0 then
						seenAmmo[record.name] = true
						out.ammo[#out.ammo + 1] = {
							name = record.name,
							count = count,
						}
					end
				end
			end
		end
	end

	if type(preset.inventoryAttachments) == "table" then
		for _, attachment in ipairs(preset.inventoryAttachments) do
			if #out.inventoryAttachments >= L.MaxInventoryAttachments then
				break
			end
			if type(attachment) == "string" and attachment ~= "" and #attachment <= 64 then
				out.inventoryAttachments[#out.inventoryAttachments + 1] = attachment
			end
		end
	end

	if type(preset.accessories) == "table" then
		for _, key in ipairs(preset.accessories) do
			if L.AccessoryKeys[key] then
				out.accessories[#out.accessories + 1] = key
			end
		end
	end

	if type(preset.activeWeapon) == "string" and #preset.activeWeapon <= 64 then
		out.activeWeapon = preset.activeWeapon
	end

	return out
end

local function clearNewEquipment(ply)
	local list = ply:GetNetVar("zc_equipment", {})
	if type(list) == "table" then
		for i = #list, 1, -1 do
			local ent = Entity(list[i])
			if IsValid(ent) and type(ent.Unwear) == "function" then
				-- Keep the drop disabled, but restore the player model materials
				-- that hidden-by-gear parts changed when the item was worn.
				pcall(ent.Unwear, ent, ply, false, true)
			end
			if IsValid(ent) then
				ent:Remove()
			end
		end
	end

	ply:SetNetVar("zc_equipment", {})
	ply:SetNetVar("zc_equipment_by_hitbox", {})
end

local function clearOldArmor(ply)
	ply.armors = {}
	if type(ply.SyncArmor) == "function" then
		pcall(ply.SyncArmor, ply)
	else
		ply:SetNetVar("Armor", {})
	end
	ply:SetNetVar("Armor", {})
	ply:SetNetVar("zableval_masku", false)
end

local function applyOldArmor(ply, armor)
	if type(armor) ~= "table" or type(hg.AddArmor) ~= "function" then
		return
	end

	local entries = {}
	for placement, name in pairs(armor) do
		if type(name) == "string" and name ~= "__zc_new_nvg__" then
			entries[#entries + 1] = {
				placement = placement,
				name = name,
			}
		end
	end
	table.sort(entries, function(a, b)
		return tostring(a.placement) < tostring(b.placement)
	end)

	for _, entry in ipairs(entries) do
		local valid = true
		if type(hg.GetArmorPlacement) == "function" then
			valid = hg.GetArmorPlacement(entry.name) ~= nil
		end
		if valid then
			pcall(hg.AddArmor, ply, entry.name)
		end
	end
end

local function applyEquipmentState(ent, record)
	if not IsValid(ent) then
		return
	end

	local durability = clampInteger(record.durability, 0, 999999)
	if durability then
		if type(ent.DurabilityMax) == "number" then
			durability = math.min(durability, math.max(0, ent.DurabilityMax))
		end
		ent.Durability = durability
	end

	if type(record.plates) == "table" then
		for plateName, storedDurability in pairs(record.plates) do
			local plate = ent[plateName]
			if type(plate) == "table" then
				local value = clampInteger(storedDurability, 0, 999999)
				if value then
					if type(plate.DurabilityMax) == "number" then
						value = math.min(value, math.max(0, plate.DurabilityMax))
					end
					plate.Durability = value
				end
			end
		end
	end

	if type(record.enabled) == "boolean" and type(ent.SetEnabled) == "function" then
		pcall(ent.SetEnabled, ent, record.enabled)
	end
end

local function finalizeAttachments(wep)
	if type(wep.attachments) ~= "table" then
		return
	end

	local changed = false
	for slot, entry in pairs(wep.attachments) do
		if type(entry) == "string" then
			-- hg.RestoreAttachmentPresets leaves an ID untouched when the
			-- weapon no longer defines that attachment. Never keep a bare
			-- string where the weapon code expects an attachment entry.
			local available = wep.availableAttachments
			local list = type(available) == "table" and available[slot] or nil
			local fallback = type(list) == "table" and list["empty"] or nil
			wep.attachments[slot] = type(fallback) == "table" and fallback or {}
			changed = true
		end
	end

	if changed and type(wep.SetNetVar) == "function" then
		wep:SetNetVar("attachments", wep.attachments)
	end
end

local function applyEquipmentRecord(ply, record)
	local ent = ents.Create(record.class)
	if not IsValid(ent) then
		return false
	end

	ent:SetPos(ply:GetPos())
	ent:SetAngles(ply:GetAngles())
	ent:Spawn()
	if not IsValid(ent) then
		return false
	end

	local before = {}
	local existing = ply:GetNetVar("zc_equipment", {})
	if type(existing) == "table" then
		for _, index in ipairs(existing) do
			before[index] = true
		end
	end

	local ok, err = pcall(ent.Use, ent, ply)
	if not ok then
		ErrorNoHalt("[Loadouts] Failed to wear " .. tostring(record.class) .. ": " .. tostring(err) .. "\n")
	end

	local worn
	local after = ply:GetNetVar("zc_equipment", {})
	if type(after) == "table" then
		for i = #after, 1, -1 do
			local candidate = Entity(after[i])
			if IsValid(candidate) and not before[after[i]] and candidate:GetClass() == record.class then
				worn = candidate
				break
			end
		end
	end

	-- Some equipment implementations keep the same entity instead of replacing
	-- it in Wear(). Use that entity when the netvar scan did not find it.
	if not IsValid(worn) and IsValid(ent) and ent.WearOwner == ply then
		worn = ent
	end

	if not IsValid(worn) then
		if IsValid(ent) then
			SafeRemoveEntity(ent)
		end
		return false
	end

	applyEquipmentState(worn, record)
	return true
end

local function restoreWeaponState(wep, record)
	if not IsValid(wep) then
		return
	end

	local info = nil
	if type(record.info) == "table" then
		info = L.DecodeValue(record.info)
	end

	local savedAttachments = nil
	if type(record.attachmentData) == "table" then
		savedAttachments = L.DecodeValue(record.attachmentData)
	end

	if type(info) == "table" and type(wep.SetInfo) == "function" then
		local ok, err = pcall(wep.SetInfo, wep, info)
		if not ok then
			ErrorNoHalt("[Loadouts] SetInfo failed for " .. tostring(record.class) .. ": " .. tostring(err) .. "\n")
		end
		finalizeAttachments(wep)
	elseif type(savedAttachments) == "table" and type(wep.SetInfo) == "function" then
		local clip = record.clip1
		if type(clip) ~= "number" then
			clip = wep:GetMaxClip1()
		end
		local ok, err = pcall(wep.SetInfo, wep, { clip, savedAttachments })
		if not ok then
			ErrorNoHalt("[Loadouts] Attachment restore failed for " .. tostring(record.class) .. ": " .. tostring(err) .. "\n")
		end
		finalizeAttachments(wep)
	elseif type(record.attachments) == "table" and type(wep.SetInfo) == "function" then
		local clip = record.clip1
		if type(clip) ~= "number" then
			clip = wep:GetMaxClip1()
		end
		local ok, err = pcall(wep.SetInfo, wep, { clip, record.attachments })
		if not ok then
			ErrorNoHalt("[Loadouts] Attachment restore failed for " .. tostring(record.class) .. ": " .. tostring(err) .. "\n")
		end
		finalizeAttachments(wep)
	end

	if type(wep.ApplyAmmoChanges) == "function" then
		local ammoType = L.ResolveAmmoType(wep.AmmoTypes, record.ammoType, record.ammoName)
		if ammoType then
			local ok, err = pcall(wep.ApplyAmmoChanges, wep, ammoType)
			if not ok then
				ErrorNoHalt("[Loadouts] Ammo type restore failed for " .. tostring(record.class) .. ": " .. tostring(err) .. "\n")
			end
		end
	end

	if type(record.clip1) == "number" and type(wep.SetClip1) == "function" then
		pcall(wep.SetClip1, wep, clampInteger(record.clip1, 0, MAX_CLIP))
	end
	if type(record.clip2) == "number" and type(wep.SetClip2) == "function" then
		pcall(wep.SetClip2, wep, clampInteger(record.clip2, 0, MAX_CLIP))
	end
	if type(record.count) == "number" then
		wep.count = clampInteger(record.count, 0, MAX_COUNT)
	end

	if type(record.laserToggle) == "number" then
		wep.lasertoggle = clampInteger(record.laserToggle, 0, 3)
		-- The value is normally sent by hmcd_togglelaser. Reuse that message
		-- so clients do not keep a stale laser/flashlight state after loading.
		net.Start("hmcd_togglelaser")
		net.WriteEntity(wep)
		net.WriteInt(wep.lasertoggle, 5)
		net.Broadcast()
	end
end

local ADMIN_WEAPON_FALLBACK = {
	["glide_homing_launcher"] = true,
	["weapon_ags_30_handheld"] = true,
	["weapon_ash12"] = true,
	["weapon_fury13"] = true,
	["weapon_fury16"] = true,
	["weapon_hg_rebelrpg"] = true,
	["weapon_hg_rpg"] = true,
	["weapon_ptrd_fun_auto"] = true,
	["weapon_remington870_roullet"] = true,
	["weapon_tpik_base"] = true,
	["weapon_tpik1_base"] = true,
	-- AdminOnly weapons from common mounted custom-firearm content.
	["weapon_aasg12labs"] = true,
	["weapon_arm231ad"] = true,
	["weapon_icf_rgn"] = true,
	["weapon_icf_rgo"] = true,
}

local adminWeaponCache

local function getAdminWeaponCache()
	if adminWeaponCache then
		return adminWeaponCache
	end

	adminWeaponCache = {}
	if type(weapons.GetList) == "function" then
		local list = weapons.GetList()
		if type(list) == "table" then
			for _, weaponTable in ipairs(list) do
				if type(weaponTable) == "table" and weaponTable.AdminOnly == true then
					local class = weaponTable.ClassName or weaponTable.Class
					if type(class) == "string" then
						adminWeaponCache[class] = true
					end
				end
			end
		end
	end

	return adminWeaponCache
end

local function isAdminOnlyWeapon(class)
	if type(class) ~= "string" then
		return false
	end
	if ADMIN_WEAPON_FALLBACK[class] then
		return true
	end

	local weaponTable = weapons.Get(class)
	if type(weaponTable) == "table" and weaponTable.AdminOnly == true then
		return true
	end

	return getAdminWeaponCache()[class] == true
end

hook.Add("InitPostEntity", "HGLoadouts_RefreshAdminWeaponCache", function()
	adminWeaponCache = nil
end)

local function isAdminLoadoutUser(ply)
	if not IsValid(ply) or not ply:IsPlayer() then
		return false
	end
	return game.SinglePlayer() or ply:IsAdmin()
end

local function applyPreset(ply, preset)
	if not IsValid(ply) or not ply:IsPlayer() then
		return false, "target_invalid"
	end
	if not ply:Alive() then
		return false, "not_alive"
	end

	local clean = normalizePreset(preset)

	if not cvAdminWeapons:GetBool() and not isAdminLoadoutUser(ply) then
		local allowedWeapons = {}
		for _, record in ipairs(clean.weapons) do
			if not isAdminOnlyWeapon(record.class) then
				allowedWeapons[#allowedWeapons + 1] = record
			end
		end
		clean.weapons = allowedWeapons
	end

	ply.HGLoadoutsApplySerial = (ply.HGLoadoutsApplySerial or 0) + 1
	local serial = ply.HGLoadoutsApplySerial

	clearNewEquipment(ply)
	clearOldArmor(ply)

	for _, wep in ipairs(ply:GetWeapons()) do
		if IsValid(wep) then
			local class = wep:GetClass()
			if not L.ProtectedWeapons[class] then
				pcall(ply.StripWeapon, ply, class)
			end
		end
	end
	pcall(ply.StripAmmo, ply)
	ply:SetNetVar("flashlight", false)

	local inv = {
		Weapons = {},
		Ammo = {},
		Attachments = {},
	}
	ply.inventory = inv
	ply:SetNetVar("Inventory", inv)

	applyOldArmor(ply, clean.armor)

	for _, record in ipairs(clean.weapons) do
		if not ply:HasWeapon(record.class) then
			pcall(ply.Give, ply, record.class)
		end
	end

	if not ply:HasWeapon("weapon_hands_sh") then
		pcall(ply.Give, ply, "weapon_hands_sh")
	end

	for _, record in ipairs(clean.ammo) do
		pcall(ply.GiveAmmo, ply, record.count, record.name, true)
	end

	inv = ply.inventory or inv
	inv.Weapons = inv.Weapons or {}
	for _, key in ipairs(clean.accessories) do
		if L.AccessoryKeys[key] then
			inv.Weapons[key] = true
		end
	end
	inv.Attachments = clean.inventoryAttachments
	ply.inventory = inv
	ply:SetNetVar("Inventory", inv)

	for _, record in ipairs(clean.equipment) do
		applyEquipmentRecord(ply, record)
	end

	if type(hg.RenewInv) == "function" then
		pcall(hg.RenewInv, ply)
	else
		inv = ply.inventory or inv
		inv.Weapons = inv.Weapons or {}
		inv.Ammo = ply:GetAmmo()
		ply.inventory = inv
		ply:SetNetVar("Inventory", inv)
	end

	if type(clean.activeWeapon) == "string" and clean.activeWeapon ~= "" and ply:HasWeapon(clean.activeWeapon) then
		pcall(ply.SelectWeapon, ply, clean.activeWeapon)
	end

	timer.Simple(APPLY_RESTORE_DELAY, function()
		if not IsValid(ply) or not ply:Alive() or ply.HGLoadoutsApplySerial ~= serial then
			return
		end

		for _, record in ipairs(clean.weapons) do
			local wep = ply:GetWeapon(record.class)
			if IsValid(wep) and wep:GetOwner() == ply then
				restoreWeaponState(wep, record)
			end
		end
	end)

	return true
end

local function canManageLoadouts(ply)
	return isAdminLoadoutUser(ply)
end

local function canGiveLoadouts(ply)
	if not IsValid(ply) or not ply:IsPlayer() then
		return false
	end
	return canManageLoadouts(ply) or cvPlayerGive:GetBool()
end

local function buildSummaryList(data)
	local out = {}
	local names = table.GetKeys(data.presets or {})
	table.sort(names, function(a, b)
		return string.lower(tostring(a)) < string.lower(tostring(b))
	end)

	for _, name in ipairs(names) do
		local preset = data.presets[name]
		if type(preset) == "table" then
			local weapons = type(preset.weapons) == "table" and #preset.weapons or 0
			local armor = type(preset.armor) == "table" and table.Count(preset.armor) or 0
			local equipment = type(preset.equipment) == "table" and #preset.equipment or 0
			local ammo = type(preset.ammo) == "table" and #preset.ammo or 0
			local accessories = type(preset.accessories) == "table" and #preset.accessories or 0

			out[#out + 1] = {
				name = tostring(name),
				weapons = weapons,
				armor = armor,
				equipment = equipment,
				ammo = ammo,
				accessories = accessories,
			}
		end
	end

	return out
end

local function sendSync(ply)
	if not IsValid(ply) then
		return
	end

	local data = getPlayerData(ply) or {
		presets = {},
	}
	local summary = buildSummaryList(data)

	net.Start("hg_loadouts_sync")
	net.WriteTable(summary)
	net.WriteString(data.autospawn or "")
	net.WriteBool(canManageLoadouts(ply))
	net.WriteBool(canGiveLoadouts(ply))
	net.WriteBool(cvPlayerGive:GetBool())
	net.WriteBool(cvAdminWeapons:GetBool())
	net.Send(ply)
end

local function broadcastLoadoutSettings()
	for _, target in ipairs(player.GetAll()) do
		sendSync(target)
	end
end

cvars.AddChangeCallback("hg_loadouts_playergive", broadcastLoadoutSettings, "HGLoadouts_PlayerGive")
cvars.AddChangeCallback("hg_loadouts_adminweapons", broadcastLoadoutSettings, "HGLoadouts_AdminWeapons")

local function getPresetByName(data, name)
	if not data or type(name) ~= "string" or name == "" then
		return nil
	end
	local preset = data.presets and data.presets[name] or nil
	if preset == nil then
		local numericName = tonumber(name)
		if numericName and data.presets then
			preset = data.presets[numericName]
		end
	end
	return preset
end

-- Exported for server-side integrations and for the offline regression tests.
L.CapturePreset = collectSnapshot
L.ApplyPreset = applyPreset
L.NormalizePreset = normalizePreset
L.CanGiveLoadouts = canGiveLoadouts
L.CanManageLoadouts = canManageLoadouts
L.IsAdminOnlyWeapon = isAdminOnlyWeapon

net.Receive("hg_loadouts_action", function(_, ply)
	if not IsValid(ply) or not ply:IsPlayer() then
		return
	end

	local action = net.ReadString()
	local rawName = net.ReadString() or ""
	local target
	if action == "give" then
		target = net.ReadEntity()
	end

	if action == "list" then
		sendSync(ply)
		return
	end

	local data = getPlayerData(ply)
	if not data then
		notify(ply, "data_error")
		return
	end

	local name = L.CleanPresetName(rawName)

	if action == "autospawn" then
		if string.Trim(rawName) == "" then
			data.autospawn = nil
			if not savePlayerData(ply, data) then
				notify(ply, "data_error")
			else
				notify(ply, "auto_disabled")
			end
			sendSync(ply)
			return
		end

		if not name then
			notify(ply, "invalid_name")
			return
		end
		if not data.presets[name] then
			notify(ply, "not_found")
			return
		end

		data.autospawn = name
		if not savePlayerData(ply, data) then
			notify(ply, "data_error")
		else
			notify(ply, "auto_enabled", name)
		end
		sendSync(ply)
		return
	end

	if not name then
		notify(ply, "invalid_name")
		return
	end

	if action == "create" or action == "update" then
		if action == "update" and not data.presets[name] then
			notify(ply, "not_found")
			return
		end
		if not data.presets[name] and table.Count(data.presets) >= L.MaxPresets then
			notify(ply, "limit_reached")
			return
		end
		if not ply:Alive() then
			notify(ply, "not_alive")
			return
		end

		local existed = data.presets[name] ~= nil
		local preset = collectSnapshot(ply)
		local previous = data.presets[name]
		preset.createdAt = type(previous) == "table" and previous.createdAt or os.time()
		preset.updatedAt = os.time()
		data.presets[name] = preset

		if not savePlayerData(ply, data) then
			notify(ply, "data_error")
		else
			notify(ply, existed and "updated" or "saved")
		end
		sendSync(ply)
		return
	end

	if action == "delete" then
		if not data.presets[name] then
			notify(ply, "not_found")
			return
		end
		data.presets[name] = nil
		if data.autospawn == name then
			data.autospawn = nil
		end
		if not savePlayerData(ply, data) then
			notify(ply, "data_error")
		else
			notify(ply, "deleted")
		end
		sendSync(ply)
		return
	end

	if action == "load" then
		local preset = getPresetByName(data, name)
		if not preset then
			notify(ply, "not_found")
			return
		end

		local ok, reason = applyPreset(ply, preset)
		if ok then
			notify(ply, "loaded")
		else
			notify(ply, reason or "error_generic")
		end
		return
	end

	if action == "give" then
		if not canGiveLoadouts(ply) then
			notify(ply, "give_no_perm")
			return
		end
		if (ply.HGLoadoutsNextGive or 0) > CurTime() then
			notify(ply, "give_cooldown")
			return
		end
		if not IsValid(target) or not target:IsPlayer() or not target:Alive() then
			notify(ply, "target_invalid")
			return
		end

		local preset = getPresetByName(data, name)
		if not preset then
			notify(ply, "not_found")
			return
		end

		ply.HGLoadoutsNextGive = CurTime() + GIVE_COOLDOWN
		local ok, reason = applyPreset(target, preset)
		if not ok then
			notify(ply, reason or "target_invalid")
			return
		end

		notify(ply, "given", target:Nick())
		if target ~= ply then
			notify(target, "received", ply:Nick())
		end
		return
	end

	notify(ply, "error_generic")
end)

net.Receive("hg_loadouts_admin_set", function(_, ply)
	if not canManageLoadouts(ply) then
		return
	end

	local setting = net.ReadString()
	local value = net.ReadBool()
	local convar

	if setting == "playergive" then
		convar = cvPlayerGive
	elseif setting == "adminweapons" then
		convar = cvAdminWeapons
	end

	if convar then
		convar:SetInt(value and 1 or 0)
	end
end)

hook.Add("PlayerSpawn", "HGLoadouts_Spawn", function(ply)
	if not IsValid(ply) then
		return
	end

	-- The fake-ragdoll get-up path calls Player:Spawn() with OverrideSpawn
	-- set. It is not a real respawn and must not re-open the preset.
	if OverrideSpawn then
		return
	end

	local data = getPlayerData(ply)
	if not data then
		return
	end

	ply.HGLoadoutsSpawnSerial = (ply.HGLoadoutsSpawnSerial or 0) + 1
	local spawnSerial = ply.HGLoadoutsSpawnSerial

	timer.Simple(0.15, function()
		if IsValid(ply) then
			sendSync(ply)
		end
	end)

	if not data.autospawn then
		return
	end

	timer.Simple(0.45, function()
		if not IsValid(ply) or not ply:Alive() or ply.HGLoadoutsSpawnSerial ~= spawnSerial then
			return
		end
		if ply:InVehicle() or (ply.IsFake and ply:IsFake()) then
			return
		end
		if IsValid(ply.FakeRagdoll) or (ply.LastFakeUp and (CurTime() - ply.LastFakeUp) < 1) then
			return
		end

		local current = getPlayerData(ply)
		local preset = current and current.autospawn and current.presets[current.autospawn]
		if not preset then
			return
		end

		local ok = applyPreset(ply, preset)
		if ok then
			notify(ply, "loaded")
		end
	end)
end)

hook.Add("PlayerDisconnected", "HGLoadouts_ClearCache", function(ply)
	if IsValid(ply) then
		ply.HGLoadoutsData = nil
	end
end)
