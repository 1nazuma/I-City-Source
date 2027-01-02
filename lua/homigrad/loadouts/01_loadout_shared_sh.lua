hg = hg or {}
hg.Loadouts = hg.Loadouts or {}

local L = hg.Loadouts

L.Version = 1
L.DataVersion = 1
L.DataDir = "i_city_source_loadouts"

L.MaxPresets = 40
L.MaxNameLength = 48
L.MaxWeapons = 64
L.MaxEquipment = 24
L.MaxAmmo = 128
L.MaxInventoryAttachments = 64

L.ProtectedWeapons = {
	["weapon_hands_sh"] = true,
	["weapon_zombclaws"] = true,
}

L.AccessoryKeys = {
	["hg_sling"] = true,
	["hg_flashlight"] = true,
	["hg_brassknuckles"] = true,
}

-- GetInfo on these weapons can contain a live entity or deployed-state data
-- that is not useful on a fresh loadout weapon.
L.SkipInfoClasses = {
	["weapon_claymore"] = true,
}

L.Phrases = {
	en = {
		title = "I-City Presets",
		category = "Loadout Presets",
		menu_help = "Save the weapons, ammunition and new-equipment pieces you are currently wearing. Loaded ammo types and real grenade counts are preserved.",
		open_menu = "Open loadout presets",
		name_hint = "Preset name...",
		col_preset = "Preset",
		col_weapons = "Weapons",
		col_gear = "Gear",
		col_ammo = "Ammo",
		col_auto = "Auto",
		save_current = "Create Preset",
		update_selected = "Update Preset",
		load_selected = "Load Preset",
		delete_selected = "Delete Preset",
		refresh = "Refresh",
		autospawn = "Spawn with preset",
		give_player = "Give to Player",
		select_player = "Select a player",
		no_players = "No other players found.",
		no_selection = "Select a preset first.",
		invalid_name = "Enter a valid preset name (up to 48 characters).",
		limit_reached = "Preset limit reached.",
		not_found = "Preset not found.",
		saved = "Preset saved.",
		updated = "Preset updated.",
		loaded = "Preset loaded.",
		deleted = "Preset deleted.",
		confirm_delete = 'Delete preset "%s"?',
		delete_yes = "Delete",
		delete_no = "Cancel",
		auto_enabled = 'Auto-spawn set to "%s".',
		auto_disabled = "Auto-spawn disabled.",
		not_alive = "You must be alive.",
		give_no_perm = "You do not have permission to give loadouts.",
		give_cooldown = "Wait a moment before giving again.",
		target_invalid = "The target is invalid or dead.",
		given = "Loadout given to %s.",
		received = "%s gave you a loadout.",
		error_generic = "Loadout request failed.",
		data_error = "Could not read or write your loadout data.",
		preview_weapons = "Weapons",
		preview_armor = "Armor",
		preview_equipment = "New equipment",
		preview_ammo = "Ammo types",
		preview_accessories = "Accessories",
		admin_tab = "Admin Settings",
		admin_playergive = "Players can give presets to others",
		admin_adminweapons = "Allow players to use admin weapons in presets",
		admin_note = "Changes apply to the whole server immediately. Requires admin rights; the server verifies every change. Admins always bypass the admin-weapon restriction.",
	},
	["zh-CN"] = {
		title = "I-City 装备预设",
		category = "装备预设",
		menu_help = "保存当前武器、弹药和新装备系统的穿戴状态；会保留已装填的弹种与手榴弹实际数量。",
		open_menu = "打开装备预设",
		name_hint = "预设名称（最多 48 字）...",
		col_preset = "预设",
		col_weapons = "武器",
		col_gear = "装备",
		col_ammo = "弹药",
		col_auto = "自动",
		save_current = "创建预设",
		update_selected = "更新预设",
		load_selected = "读取预设",
		delete_selected = "删除预设",
		refresh = "刷新",
		autospawn = "使用此预设出生",
		give_player = "给予玩家",
		select_player = "选择玩家",
		no_players = "没有其他玩家。",
		no_selection = "请先选择一个预设。",
		invalid_name = "请输入有效的预设名称（最多 48 个字符）。",
		limit_reached = "预设数量已达到上限。",
		not_found = "找不到该预设。",
		saved = "预设已保存。",
		updated = "预设已更新。",
		loaded = "预设已读取。",
		deleted = "预设已删除。",
		confirm_delete = "确定删除预设“%s”吗？",
		delete_yes = "删除",
		delete_no = "取消",
		auto_enabled = "已将“%s”设为自动出生装备。",
		auto_disabled = "已关闭自动出生装备。",
		not_alive = "你必须处于存活状态。",
		give_no_perm = "你没有给予装备预设的权限。",
		give_cooldown = "操作太快，请稍后再试。",
		target_invalid = "目标无效或未存活。",
		given = "已将预设给予 %s。",
		received = "%s 给了你一套装备预设。",
		error_generic = "预设请求失败。",
		data_error = "无法读取或写入你的预设数据。",
		preview_weapons = "武器",
		preview_armor = "旧护甲",
		preview_equipment = "新装备",
		preview_ammo = "备用弹种",
		preview_accessories = "附加物品",
		admin_tab = "管理员设置",
		admin_playergive = "玩家可以将预设给予其他玩家",
		admin_adminweapons = "允许玩家通过预设使用管理员武器",
		admin_note = "更改会立即应用到整个服务器。需要管理员权限，服务端会再次验证每次修改。管理员始终可以绕过管理员武器限制。",
	},
}

local function rawPhrase(lang, key)
	local bucket = L.Phrases[lang]
	if bucket and bucket[key] then
		return bucket[key]
	end
	bucket = L.Phrases.en
	return bucket and bucket[key] or key
end

local function nameLength(name)
	if utf8 and utf8.len then
		return utf8.len(name) or #name
	end
	return #name
end

function L.GetPhrase(key, ...)
	local lang = "en"
	if CLIENT and hg.Lang and hg.Lang.GetActive then
		lang = hg.Lang.GetActive() or "en"
	end

	local text = rawPhrase(lang, key)
	if select("#", ...) == 0 then
		return text
	end

	local ok, formatted = pcall(string.format, text, ...)
	return ok and formatted or text
end

function L.CleanPresetName(name)
	if type(name) ~= "string" then
		return nil
	end

	name = string.Trim(name)
	name = string.gsub(name, "%c", " ")
	name = string.gsub(name, "%s+", " ")
	name = string.Trim(name)

	if name == "" or nameLength(name) > L.MaxNameLength then
		return nil
	end

	return name
end

function L.IsValidPresetName(name)
	return type(name) == "string" and name ~= "" and nameLength(name) <= L.MaxNameLength
end

-- The server sends summaries as an array, while the list UI needs
-- name -> summary lookup. Accept both shapes and always use the actual
-- preset name, never the array index.
function L.NormalizeSummaryMap(source)
	local map = {}
	if type(source) ~= "table" then
		return map
	end

	for key, row in pairs(source) do
		if type(row) == "table" then
			local name = row.name
			if type(name) ~= "string" then
				if type(key) == "string" then
					name = key
				elseif name ~= nil then
					name = tostring(name)
				end
			end

			if type(name) == "string" and name ~= "" then
				row.name = name
				map[name] = row
			end
		end
	end

	return map
end

local function encodeTable(value, depth, seen)
	if depth > 8 then
		return nil
	end
	if seen[value] then
		return nil
	end

	seen[value] = true

	local entries = {}
	for key, child in pairs(value) do
		if #entries >= 128 then
			break
		end

		local keyType = type(key)
		if keyType == "number" or keyType == "string" then
			local encoded = L.EncodeValue(child, depth + 1, seen)
			if encoded ~= nil then
				entries[#entries + 1] = {
					k = key,
					v = encoded,
				}
			end
		end
	end

	seen[value] = nil

	return {
		__hg_type = "table",
		entries = entries,
	}
end

function L.EncodeValue(value, depth, seen)
	depth = depth or 0
	seen = seen or {}

	if depth > 8 then
		return nil
	end

	local valueType = type(value)

	if valueType == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return nil
		end
		return value
	elseif valueType == "string" or valueType == "boolean" then
		return value
	elseif valueType == "Vector" then
		return {
			__hg_type = "Vector",
			x = value.x,
			y = value.y,
			z = value.z,
		}
	elseif valueType == "Angle" then
		return {
			__hg_type = "Angle",
			x = value.x,
			y = value.y,
			z = value.z,
		}
	elseif valueType == "table" then
		return encodeTable(value, depth, seen)
	end

	return nil
end

function L.DecodeValue(value, depth)
	depth = depth or 0

	if depth > 8 or type(value) ~= "table" then
		return value
	end

	local marker = value.__hg_type

	if marker == "Vector" then
		if type(value.x) == "number" and type(value.y) == "number" and type(value.z) == "number" then
			return Vector(value.x, value.y, value.z)
		end
		return nil
	elseif marker == "Angle" then
		if type(value.x) == "number" and type(value.y) == "number" and type(value.z) == "number" then
			return Angle(value.x, value.y, value.z)
		end
		return nil
	elseif marker == "table" and type(value.entries) == "table" then
		local out = {}
		local count = 0

		for _, entry in pairs(value.entries) do
			count = count + 1
			if count > 128 then
				break
			end

			if type(entry) == "table" then
				local keyType = type(entry.k)
				if keyType == "number" or keyType == "string" then
					local decoded = L.DecodeValue(entry.v, depth + 1)
					if decoded ~= nil then
						out[entry.k] = decoded
					end
				end
			end
		end

		return out
	end

	return value
end

-- Compact the live attachment table to slot -> attachment id. The full preset
-- (including Vector offsets) is restored by hg.RestoreAttachmentPresets().
function L.SanitizeAttachments(attachments)
	if type(attachments) ~= "table" then
		return nil
	end

	local out = {}
	local count = 0

	for slot, entry in pairs(attachments) do
		if count >= 32 then
			break
		end

		local slotType = type(slot)
		if slotType == "string" or slotType == "number" then
			local id = entry
			if type(entry) == "table" then
				id = entry[1] or entry["1"]
			end

			if type(id) == "string" and id ~= "" and #id <= 64 then
				out[tostring(slot)] = id
				count = count + 1
			end
		end
	end

	return next(out) and out or nil
end

L.EncodeAttachments = L.SanitizeAttachments

function L.ResolveAmmoType(ammoTypes, savedType, ammoName)
	if type(ammoTypes) ~= "table" then
		return nil
	end

	if type(savedType) == "number" and ammoTypes[savedType] then
		local entry = ammoTypes[savedType]
		if type(ammoName) ~= "string" or (type(entry) == "table" and entry[1] == ammoName) then
			return savedType
		end
	end

	if type(ammoName) == "string" then
		for index, entry in ipairs(ammoTypes) do
			if type(entry) == "table" and entry[1] == ammoName then
				return index
			end
		end
	end

	return nil
end

function L.IsAllowedEquipmentClass(class)
	if type(class) ~= "string" or #class > 64 then
		return false
	end
	if string.sub(class, 1, 14) ~= "ent_new_armor_" then
		return false
	end
	if not scripted_ents or not scripted_ents.GetStored then
		return false
	end

	local stored = scripted_ents.GetStored(class)
	if type(stored) ~= "table" or type(stored.t) ~= "table" then
		return false
	end

	return type(stored.t.SlotOccupation) == "table"
end
