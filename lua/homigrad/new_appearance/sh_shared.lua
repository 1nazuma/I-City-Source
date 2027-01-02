hg.Appearance = hg.Appearance or {}
hg.PointShop = hg.PointShop or {}
local PLUGIN = hg.PointShop
PLUGIN.Items = PLUGIN.Items or {}
-- Validate function for custom name (ASCII, Cyrillic, CJK, digits, basic punctuation)
local function IsAllowedNameCodepoint(cp)
	-- Space, '-', '_', '.', '\''
	if cp == 0x20 or cp == 0x2D or cp == 0x5F or cp == 0x2E or cp == 0x27 then
		return true
	end

	-- ASCII digits 0-9, uppercase A-Z, lowercase a-z
	if (cp >= 0x30 and cp <= 0x39) or (cp >= 0x41 and cp <= 0x5A) or (cp >= 0x61 and cp <= 0x7A) then
		return true
	end

	-- Cyrillic (Russian etc.)
	if cp >= 0x0400 and cp <= 0x04FF then
		return true
	end

	-- CJK Unified Ideographs + Extension A + Compatibility Ideographs
	if (cp >= 0x3400 and cp <= 0x9FFF) or (cp >= 0xF900 and cp <= 0xFAFF) then
		return true
	end

	return false
end

local function IsInvalidName(name)
	if not isstring(name) then return true end

	local trimmedName = string.Trim(name)
	if trimmedName == "" then return true end

	local charLen = utf8.len(trimmedName)
	if not charLen or charLen < 2 or charLen > 25 then return true end

	local prevSpace = false
	for _, cp in utf8.codes(trimmedName) do
		if cp < 0x20 or not IsAllowedNameCodepoint(cp) then
			return true
		end

		if cp == 0x20 then
			if prevSpace then return true end
			prevSpace = true
		else
			prevSpace = false
		end
	end

	local ret = hook.Run("ZB_IsInvalidName", name)
	if ret ~= nil then return ret end

	return false
end

hg.Appearance.IsInvalidName = IsInvalidName
-- Random name generator
-- in misc/sh_names.lua
local function GenerateRandomName(iSex)
	local sex = iSex or math.random(1, 2)
	local randomName = hg.Appearance.RandomNames[sex][math.random(1, #hg.Appearance.RandomNames[sex])]
	return randomName
end

hg.Appearance.GenerateRandomName = GenerateRandomName
-- Check access to all
local access = {}
--["STEAM_0:1:163575696"] = true -- distac our custom model creator
local hg_appearance_access_for_all = ConVarExists("hg_appearance_access_for_all") and GetConVar("hg_appearance_access_for_all") or CreateConVar("hg_appearance_access_for_all", 1, {FCVAR_REPLICATED, FCVAR_NEVER_AS_STRING, FCVAR_ARCHIVE}, "Toggle free items in appearance for everyone", 0, 1)
local hg_appearance_custom_model_mode = ConVarExists("hg_appearance_custom_model_mode") and GetConVar("hg_appearance_custom_model_mode") or CreateConVar("hg_appearance_custom_model_mode", "1", bit.bor(FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_NOTIFY), "Custom playermodel policy: 0=Off, 1=Sandbox only, 2=Sandbox+rounds, 3=All human modes", 0, 3)
local hg_appearance_custom_model_gore = ConVarExists("hg_appearance_custom_model_gore") and GetConVar("hg_appearance_custom_model_gore") or CreateConVar("hg_appearance_custom_model_gore", "1", bit.bor(FCVAR_REPLICATED, FCVAR_ARCHIVE, FCVAR_NOTIFY), "Allow head/limb dismemberment visuals on custom playermodels", 0, 1)

hg.Appearance.CustomModelModeConVar = hg_appearance_custom_model_mode
hg.Appearance.CustomModelGoreConVar = hg_appearance_custom_model_gore

function hg.Appearance.IsZCityCitizenModel(mdlPath)
	if not isstring(mdlPath) or mdlPath == "" then return false end
	local fym = hg.Appearance.FuckYouModels
	if not istable(fym) then return false end
	if (fym[1] and fym[1][mdlPath]) or (fym[2] and fym[2][mdlPath]) then
		return true
	end
	local lower = string.lower(mdlPath)
	if (fym[1] and fym[1][lower]) or (fym[2] and fym[2][lower]) then
		return true
	end
	return false
end

function hg.Appearance.ShouldDismemberEntity(ent)
	if not IsValid(ent) then return true end
	if hg_appearance_custom_model_gore and hg_appearance_custom_model_gore:GetBool() then
		return true
	end

	local isCustom = ent.GetNWBool and ent:GetNWBool("ICityCustomModel", false) or false
	if not isCustom and ent.IsRagdoll and ent:IsRagdoll() and hg.RagdollOwner then
		local ow = hg.RagdollOwner(ent)
		if IsValid(ow) and ow.GetNWBool and ow:GetNWBool("ICityCustomModel", false) then
			isCustom = true
		end
	end

	return not isCustom
end

hg.Appearance.CustomModelBlacklist = hg.Appearance.CustomModelBlacklist or {
	["models/player/skeleton.mdl"] = true,
	["models/player/charple.mdl"] = true,
	["models/player/corpse1.mdl"] = true,
	["models/player/zombie_classic.mdl"] = true,
	["models/player/zombie_fast.mdl"] = true,
	["models/player/zombie_soldier.mdl"] = true,
	["models/player/soldier_stripped.mdl"] = true
}
hg.Appearance.ExtraAllowedCustomModels = hg.Appearance.ExtraAllowedCustomModels or {}
hg.Appearance.WhitelistOnlyCustomModels = hg.Appearance.WhitelistOnlyCustomModels or false

local function NormalizeModelPath(mdlPath)
	if not isstring(mdlPath) then return "" end
	return string.lower(string.Trim(string.gsub(mdlPath, "\\", "/")))
end

function hg.Appearance.BlockCustomModel(mdlPath)
	local norm = NormalizeModelPath(mdlPath)
	if norm == "" then return false end
	hg.Appearance.CustomModelBlacklist[norm] = true
	return true
end

function hg.Appearance.AllowCustomModel(mdlPath, displayName)
	local norm = NormalizeModelPath(mdlPath)
	if norm == "" then return false end
	hg.Appearance.CustomModelBlacklist[norm] = nil
	hg.Appearance.ExtraAllowedCustomModels[norm] = displayName or string.StripExtension(string.GetFileFromFilename(norm) or norm)
	return true
end

if SERVER then
	local cfgPath = "zcity/custom_models_config.json"
	if file.Exists(cfgPath, "DATA") then
		local raw = util.JSONToTable(file.Read(cfgPath, "DATA") or "")
		if istable(raw) then
			if isbool(raw.whitelist_only) then
				hg.Appearance.WhitelistOnlyCustomModels = raw.whitelist_only
			end
			if istable(raw.blacklist) then
				for _, m in ipairs(raw.blacklist) do
					hg.Appearance.BlockCustomModel(m)
				end
			end
			if istable(raw.whitelist) then
				for _, m in ipairs(raw.whitelist) do
					hg.Appearance.AllowCustomModel(m)
				end
			end
		end
	end
end

local FEMALE_ANM_TOKENS = {
	"f_anm",
	"female_shared",
	"female_gestures",
	"female_postures",
	"female_ss",
	"alyx_animations"
}

local FEMALE_BONE_TOKENS = {
	"breast",
	"boob",
	"oppai",
	"j_bust",
	"j_sec_bust",
	"bust_l",
	"bust_r",
	"l_bust",
	"r_bust",
	"cf_j_bust",
	"skirt",
	"panty",
	"twintail",
	"胸",
	"スカート"
}

local MALE_TEXT_TOKENS = {
	"kleiner",
	"barney",
	"breen",
	"gman",
	"eli",
	"monk",
	"grigori",
	"odessa",
	"magnusson",
	"combine_soldier",
	"metrocop",
	"/male",
	"_male",
	"male_"
}

local FEMALE_TEXT_TOKENS = {
	"female",
	"woman",
	"girl",
	"alyx",
	"mossman",
	"chell",
	"zoey",
	"rochelle",
	"/f/",
	"_fem",
	"fem_",
	"skirt",
	"stocking",
	"thighhigh",
	"panties",
	"panty",
	"bikini",
	"bra_",
	"/bra",
	"maid",
	"miku",
	"tda_",
	"/tda/",
	"vroid",
	"blue_archive",
	"bluearchive",
	"genshin",
	"arknights",
	"nikke",
	"hololive",
	"touhou",
	"umamusume",
	"girls_frontline",
	"gfl_",
	"kancolle",
	"azur_lane",
	"azurlane",
	"honkai",
	"starrail",
	"wuwa",
	"zenless"
}

local modelAutoSexCache = {}

local function TextContainsAny(hay, tokens)
	for i = 1, #tokens do
		if string.find(hay, tokens[i], 1, true) then
			return true
		end
	end

	return false
end

local function CheckKeywordsFemale(hay)
	if hay == "" then
		return nil
	end

	if TextContainsAny(hay, FEMALE_TEXT_TOKENS) then
		return true
	end

	local stripped = string.Replace(hay, "female", "")
	if TextContainsAny(stripped, MALE_TEXT_TOKENS) then
		return false
	end

	return nil
end

function hg.Appearance.GuessModelFemale(mdlPath)
	local norm = NormalizeModelPath(mdlPath)
	if norm == "" then return false end

	local hay = norm
	if player_manager and player_manager.TranslateToPlayerModelName then
		local pmName = player_manager.TranslateToPlayerModelName(norm)
		if isstring(pmName) and pmName ~= "" then
			hay = hay .. " " .. string.lower(pmName)
		end
	end

	return CheckKeywordsFemale(hay) == true
end

function hg.Appearance.DetectEntityFemale(ent, mdlPathOverride)
	local validEnt = IsValid(ent)
	local rawMdl = (isstring(mdlPathOverride) and mdlPathOverride ~= "") and mdlPathOverride or (validEnt and ent:GetModel() or "")
	local normMdl = NormalizeModelPath(rawMdl)
	local hasBones = validEnt and ((ent:GetBoneCount() or 0) > 1) or false

	if normMdl ~= "" and modelAutoSexCache[normMdl] ~= nil then
		return modelAutoSexCache[normMdl]
	end

	local isCitizen = normMdl ~= "" and hg.Appearance.IsZCityCitizenModel(normMdl)

	-- 1. Native Z-City citizen models preserve exact m_anm/f_anm submodel check
	if isCitizen then
		if validEnt and ent.GetSubModels then
			local tSubModels = ent:GetSubModels()
			if tSubModels then
				for i = 1, #tSubModels do
					local name = string.lower(tSubModels[i]["name"] or "")
					if name == "models/m_anm.mdl" then
						if hasBones then modelAutoSexCache[normMdl] = false end
						return false
					end
					if name == "models/f_anm.mdl" then
						if hasBones then modelAutoSexCache[normMdl] = true end
						return true
					end
				end
			end
		end

		local guess = hg.Appearance.GuessModelFemale(normMdl)
		if hasBones then modelAutoSexCache[normMdl] = guess end
		return guess
	end

	-- 2. Custom model female animation submodels (m_anm.mdl is neutral due to proportion-trick)
	if validEnt and ent.GetSubModels then
		local tSubModels = ent:GetSubModels()
		if tSubModels then
			for i = 1, #tSubModels do
				local name = string.lower(tSubModels[i]["name"] or "")
				if name ~= "" and TextContainsAny(name, FEMALE_ANM_TOKENS) then
					if hasBones then modelAutoSexCache[normMdl] = true end
					return true
				end
			end
		end
	end

	-- 3. Skeleton & jigglebone signatures (breast/bust/skirt/twintail/MMD bone names)
	if hasBones and ent.GetBoneName then
		local boneCount = ent:GetBoneCount() or 0
		for i = 0, boneCount - 1 do
			local bName = ent:GetBoneName(i)
			if isstring(bName) and bName ~= "" then
				local low = string.lower(bName)
				if TextContainsAny(low, FEMALE_BONE_TOKENS) then
					modelAutoSexCache[normMdl] = true
					return true
				end
			end
		end
	end

	-- 4. Path + TranslateToPlayerModelName + Material paths
	local hay = normMdl
	if normMdl ~= "" and player_manager and player_manager.TranslateToPlayerModelName then
		local pmName = player_manager.TranslateToPlayerModelName(normMdl)
		if isstring(pmName) and pmName ~= "" then
			hay = hay .. " " .. string.lower(pmName)
		end
	end

	if validEnt and ent.GetMaterials then
		local mats = ent:GetMaterials()
		if istable(mats) then
			local limit = math.min(#mats, 48)
			for i = 1, limit do
				local m = mats[i]
				if isstring(m) and m ~= "" then
					hay = hay .. " " .. string.lower(m)
				end
			end
		end
	end

	local kw = CheckKeywordsFemale(hay)
	local result = (kw == true)
	if hasBones and normMdl ~= "" then
		modelAutoSexCache[normMdl] = result
	end

	return result
end

function hg.Appearance.IsCustomModelFileAvailable(mdlPath)
	local norm = NormalizeModelPath(mdlPath)
	if norm == "" or #norm > 160 or not string.EndsWith(norm, ".mdl") then
		return false
	end
	if string.find(norm, "..", 1, true) then
		return false
	end
	if file.Exists(mdlPath, "GAME") or file.Exists(norm, "GAME") then
		return true
	end
	return util.IsValidModel(mdlPath) or util.IsValidModel(norm)
end

function hg.Appearance.IsAllowedCustomModel(mdlPath)
	local norm = NormalizeModelPath(mdlPath)
	if norm == "" or #norm > 160 or not string.EndsWith(norm, ".mdl") then
		return false
	end
	if string.find(norm, "..", 1, true) then
		return false
	end
	if hg.Appearance.CustomModelBlacklist[norm] then
		return false
	end

	local inExtra = hg.Appearance.ExtraAllowedCustomModels[norm] ~= nil
	if hg.Appearance.WhitelistOnlyCustomModels and not inExtra then
		return false
	end

	local inPlayerManager = false
	if not inExtra and player_manager and player_manager.AllValidModels then
		for _, v in pairs(player_manager.AllValidModels()) do
			if NormalizeModelPath(v) == norm then
				inPlayerManager = true
				break
			end
		end
	end

	if not inExtra and not inPlayerManager then
		return false
	end

	if not hg.Appearance.IsCustomModelFileAvailable(mdlPath) then
		return false
	end

	return true
end

function hg.Appearance.GetValidCustomModels()
	local out = {}
	local seen = {}

	if CLIENT and istable(hg.Appearance.ServerCustomModels) and #hg.Appearance.ServerCustomModels > 0 then
		for _, entry in ipairs(hg.Appearance.ServerCustomModels) do
			local norm = entry.Norm or NormalizeModelPath(entry.Model)
			if norm == "" or seen[norm] or hg.Appearance.CustomModelBlacklist[norm] then continue end
			if not hg.Appearance.IsCustomModelFileAvailable(entry.Model) then continue end

			seen[norm] = true
			out[#out + 1] = {
				Name = tostring(entry.Name),
				Model = entry.Model,
				Norm = norm
			}
		end

		if #out > 0 then
			return out
		end
	end

	if not hg.Appearance.WhitelistOnlyCustomModels and player_manager and player_manager.AllValidModels then
		for name, mdlPath in pairs(player_manager.AllValidModels()) do
			local norm = NormalizeModelPath(mdlPath)
			if norm == "" or seen[norm] then continue end
			if hg.Appearance.CustomModelBlacklist[norm] then continue end
			if not hg.Appearance.IsCustomModelFileAvailable(mdlPath) then continue end

			seen[norm] = true
			out[#out + 1] = {
				Name = tostring(name),
				Model = mdlPath,
				Norm = norm
			}
		end
	end

	for norm, disp in pairs(hg.Appearance.ExtraAllowedCustomModels) do
		if seen[norm] or hg.Appearance.CustomModelBlacklist[norm] then continue end
		if not hg.Appearance.IsCustomModelFileAvailable(norm) then continue end

		seen[norm] = true
		out[#out + 1] = {
			Name = tostring(disp),
			Model = norm,
			Norm = norm
		}
	end

	table.sort(out, function(a, b)
		return string.lower(a.Name) < string.lower(b.Name)
	end)

	return out
end

if CLIENT then
	hg.Appearance.ServerCustomModels = hg.Appearance.ServerCustomModels or nil
	local nextSyncRequestTime = 0
	local syncChunks = {}
	local syncExpectedTotal = 0

	function hg.Appearance.RequestServerCustomModels()
		local now = CurTime()
		if now < nextSyncRequestTime then return end
		nextSyncRequestTime = now + 2

		net.Start("ICity_CustomModels_Sync")
		net.SendToServer()
	end

	net.Receive("ICity_CustomModels_Sync", function()
		local chunkIdx = net.ReadUInt(8)
		local chunkTotal = net.ReadUInt(8)
		local len = net.ReadUInt(16)
		local data = net.ReadData(len)
		if chunkTotal == 0 or chunkIdx < 1 or chunkIdx > chunkTotal then return end

		if syncExpectedTotal ~= chunkTotal then
			syncChunks = {}
			syncExpectedTotal = chunkTotal
		end

		syncChunks[chunkIdx] = data
		for i = 1, chunkTotal do
			if syncChunks[i] == nil then
				return
			end
		end

		local combined = table.concat(syncChunks)
		syncChunks = {}
		syncExpectedTotal = 0

		local rawJson = util.Decompress(combined)
		if not isstring(rawJson) or rawJson == "" then return end

		local decoded = util.JSONToTable(rawJson)
		if not istable(decoded) then return end

		local list = {}
		local seen = {}
		for _, item in ipairs(decoded) do
			if not istable(item) or not isstring(item.m) then continue end
			local norm = NormalizeModelPath(item.m)
			if norm == "" or seen[norm] then continue end
			seen[norm] = true
			list[#list + 1] = {
				Name = tostring(item.n or norm),
				Model = item.m,
				Norm = norm
			}
		end

		table.sort(list, function(a, b)
			return string.lower(a.Name) < string.lower(b.Name)
		end)

		hg.Appearance.ServerCustomModels = list
		hook.Run("ICity_CustomModelsSynced")
	end)
end

local CUSTOM_MODEL_LORE_LOCKED = {
	["Gordon"] = true,
	["headcrabzombie"] = true,
	["Combine"] = true,
	["Metrocop"] = true
}

function hg.Appearance.GetCustomModelPolicyMode()
	return hg_appearance_custom_model_mode and hg_appearance_custom_model_mode:GetInt() or 1
end

function hg.Appearance.CanUseCustomModelNow(ply, isFactionContext)
	local mode = hg.Appearance.GetCustomModelPolicyMode()
	if mode <= 0 then
		return false
	end

	if IsValid(ply) and CUSTOM_MODEL_LORE_LOCKED[ply.PlayerClassName or ""] then
		return false
	end

	local gm = engine.ActiveGamemode()
	if gm == "sandbox" then
		return true
	end

	if mode == 1 then
		return false
	end

	local hasFaction = isFactionContext == true
	if not hasFaction and IsValid(ply) and ply.PlayerClassName and ply.PlayerClassName ~= "" and ply.PlayerClassName ~= "none" and ply.PlayerClassName ~= "default" then
		hasFaction = true
	end

	if mode == 2 then
		return not hasFaction
	end

	return true
end
if SERVER then
	cvars.AddChangeCallback("hg_appearance_access_for_all", function(convar_name, value_old, value_new) SetGlobalBool("hg_appearance_access_for_all", hg_appearance_access_for_all:GetBool()) end)
	SetGlobalBool("hg_appearance_access_for_all", hg_appearance_access_for_all:GetBool())
end

local function GetAccessToAll(ply)
	return GetGlobalBool("hg_appearance_access_for_all") or ply:IsSuperAdmin() or ply:IsAdmin() or access[ply:SteamID()]
end

hg.Appearance.GetAccessToAll = GetAccessToAll
-- Appearance models
local PlayerModels = {
	[1] = {},
	[2] = {}
}

local function AppAddModel(strName, strMdl, bFemale, tSubmaterialSlots)
	PlayerModels[bFemale and 2 or 1][strName] = {
		mdl = strMdl,
		submatSlots = tSubmaterialSlots,
		sex = bFemale
	}
end

AppAddModel("Male 01", "models/zcity/m/male_01.mdl", false, {
	main = "models/humans/male/group01/players_sheet", -- сделал бы автоматом если бы слоты не отличались...
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 02", "models/zcity/m/male_02.mdl", false, {
	main = "models/humans/male/group01/players_sheet", -- забудьте я просто шизик, сделал более удобную штуку
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 03", "models/zcity/m/male_03.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 04", "models/zcity/m/male_04.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 05", "models/zcity/m/male_05.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 06", "models/zcity/m/male_06.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 07", "models/zcity/m/male_07.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 08", "models/zcity/m/male_08.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Male 09", "models/zcity/m/male_09.mdl", false, {
	main = "models/humans/male/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Female 01", "models/zcity/f/female_01.mdl", true, {
	main = "models/humans/female/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Female 02", "models/zcity/f/female_02.mdl", true, {
	main = "models/humans/female/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Female 03", "models/zcity/f/female_03.mdl", true, {
	main = "models/humans/female/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Female 04", "models/zcity/f/female_04.mdl", true, {
	main = "models/humans/female/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Female 05", "models/zcity/f/female_07.mdl", true, {
	main = "models/humans/female/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

AppAddModel("Female 06", "models/zcity/f/female_06.mdl", true, {
	main = "models/humans/female/group01/players_sheet",
	pants = "distac/gloves/pants",
	boots = "distac/gloves/cross",
	hands = "distac/gloves/hands"
})

hg.Appearance.PlayerModels = PlayerModels
hg.Appearance.FuckYouModels = {{}, {}}
for name, tbl in pairs(hg.Appearance.PlayerModels[1]) do
	hg.Appearance.FuckYouModels[1][tbl.mdl] = tbl
end

for name, tbl in pairs(hg.Appearance.PlayerModels[2]) do
	hg.Appearance.FuckYouModels[2][tbl.mdl] = tbl
end

--fuck you
hg.Appearance.Clothes = {}
hg.Appearance.Clothes[1] = {
	normal = "models/humans/male/group01/normal",
	formal = "models/humans/male/group01/formal",
	plaid = "models/humans/male/group01/plaid",
	striped = "models/humans/male/group01/striped",
	young = "models/humans/male/group01/young",
	cold = "models/humans/male/group01/cold",
	casual = "models/humans/male/group01/casual",
	sweater_xmas = "models/humans/male/group01/sweater",
	worker = "models/humans/male/group01/worker",
}

hg.Appearance.Clothes[2] = {
	normal = "models/humans/female/group01/normal",
	formal = "models/humans/female/group01/formal",
	plaid = "models/humans/female/group01/plaid",
	striped = "models/humans/female/group01/striped",
	young = "models/humans/female/group01/young",
	cold = "models/humans/female/group01/cold",
	casual = "models/humans/female/group01/casual",
	sweater_xmas = "models/humans/female/group01/sweater",
}

hg.Appearance.ClothesDesc = {
	normal = {
		desc = "Garry's Mod default citizen outfit"
	},
	formal = {
		desc = "from orignial Jack's Homicide gamemode.\nForever."
	},
	plaid = {
		desc = "from orignial Jack's Homicide gamemode.\nForever."
	},
	striped = {
		desc = "from orignial Jack's Homicide gamemode.\nForever."
	},
	young = {
		desc = "from orignial Jack's Homicide gamemode.\nForever."
	},
	cold = {
		desc = "from orignial Jack's Homicide gamemode.\nForever."
	},
	casual = {
		desc = "from orignial Jack's Homicide gamemode.\nForever."
	},
	sweater_xmas = {
		desc = "by Wontairr from steam workshop\nRMB to open link",
		link = "https://steamcommunity.com/sharedfiles/filedetails/?id=3621630161"
	},
	worker = {
		desc = "by Chervo93 from steam workshop\nRMB to open link",
		link = "https://steamcommunity.com/sharedfiles/filedetails/?id=3540506879"
	},
}

-- Facemaps
hg.Appearance.FacemapsSlots = hg.Appearance.FacemapsSlots or {}
--["matname"] = {
--     ["facemapname"] = "facemap-material"
--     ["facemapname2"] = "facemap-material2"
--}
hg.Appearance.FacemapsModels = hg.Appearance.FacemapsModels or {}
local function AddFacemap(matOverride, strName, matMaterial, model)
	hg.Appearance.FacemapsSlots[matOverride] = hg.Appearance.FacemapsSlots[matOverride] or {}
	local tbl = hg.Appearance.FacemapsSlots[matOverride]
	tbl[strName] = matMaterial
	if model then hg.Appearance.FacemapsModels[model] = matOverride end
end

-----------------------------------Female------------------------------------------------
local female01facemap = "models/humans/female/group01/joey_facemap"
AddFacemap(female01facemap, "Default", "", "models/zcity/f/female_01.mdl") -- female 01
AddFacemap(female01facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/joey_facemap")
for i = 2, 6 do
	AddFacemap(female01facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/joey_facemap" .. i)
end

local female02facemap = "models/humans/female/group01/kanisha_cylmap"
AddFacemap(female02facemap, "Default", "", "models/zcity/f/female_02.mdl") -- female 02
AddFacemap(female02facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/kanisha_cylmap")
for i = 2, 6 do
	AddFacemap(female02facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/kanisha_cylmap" .. i)
end

local female03facemap = "models/humans/female/group01/kim_facemap"
AddFacemap(female03facemap, "Default", "", "models/zcity/f/female_03.mdl") -- female 03
AddFacemap(female03facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/kim_facemap")
AddFacemap(female03facemap, "Face " .. 5, "models/bloo_ltcom_zel/citizens/facemaps/kim_facemap" .. 6)
for i = 2, 4 do
	AddFacemap(female03facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/kim_facemap" .. i)
end

local female04facemap = "models/humans/female/group01/chau_facemap"
AddFacemap(female04facemap, "Default", "", "models/zcity/f/female_04.mdl") -- female 04
AddFacemap(female04facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/chau_facemap")
for i = 2, 5 do
	AddFacemap(female04facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/chau_facemap" .. i)
end

local female05facemap = "models/humans/female/group01/naomi_facemap"
AddFacemap(female05facemap, "Default", "", "models/zcity/f/female_07.mdl") -- female 05 -- why it's female 07... idk dude
AddFacemap(female05facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/naomi_facemap")
for i = 2, 6 do
	AddFacemap(female05facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/naomi_facemap" .. i)
end

local female06facemap = "models/humans/female/group01/lakeetra_facemap"
AddFacemap(female06facemap, "Default", "", "models/zcity/f/female_06.mdl") -- female 06
AddFacemap(female06facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/lakeetra_facemap")
for i = 2, 5 do
	AddFacemap(female06facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/lakeetra_facemap" .. i)
end

-----------------------------------Male--------------------------------------------------
local male01facemap = "models/humans/male/group01/van_facemap"
AddFacemap(male01facemap, "Default", "", "models/zcity/m/male_01.mdl") -- male 01
AddFacemap(male01facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/van_facemap")
for i = 2, 8 do
	AddFacemap(male01facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/van_facemap" .. i)
end

local male02facemap = "models/humans/male/group01/ted_facemap"
AddFacemap(male02facemap, "Default", "", "models/zcity/m/male_02.mdl") -- male 02
AddFacemap(male02facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/ted_facemap")
for i = 2, 10 do
	AddFacemap(male02facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/ted_facemap" .. i)
end

local male03facemap = "models/humans/male/group01/joe_facemap"
AddFacemap(male03facemap, "Default", "", "models/zcity/m/male_03.mdl") -- male 03
AddFacemap(male03facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/joe_facemap")
for i = 2, 9 do
	AddFacemap(male03facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/joe_facemap" .. i)
end

local male04facemap = "models/humans/male/group01/eric_facemap"
AddFacemap(male04facemap, "Default", "", "models/zcity/m/male_04.mdl") -- male 04
AddFacemap(male04facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/eric_facemap")
for i = 2, 9 do
	AddFacemap(male04facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/eric_facemap" .. i)
end

local male05facemap = "models/humans/male/group01/art_facemap"
AddFacemap(male05facemap, "Default", "", "models/zcity/m/male_05.mdl") -- male 05
AddFacemap(male05facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/art_facemap")
for i = 2, 9 do
	AddFacemap(male05facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/art_facemap" .. i)
end

local male06facemap = "models/humans/male/group01/sandro_facemap"
AddFacemap(male06facemap, "Default", "", "models/zcity/m/male_06.mdl") -- male 06
AddFacemap(male06facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/sandro_facemap")
for i = 2, 10 do
	AddFacemap(male06facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/sandro_facemap" .. i)
end

local male07facemap = "models/humans/male/group01/mike_facemap"
AddFacemap(male07facemap, "Default", "", "models/zcity/m/male_07.mdl") -- male 07
AddFacemap(male07facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/mike_facemap")
for i = 2, 8 do
	AddFacemap(male07facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/mike_facemap" .. i)
end

local male08facemap = "models/humans/male/group01/vance_facemap"
AddFacemap(male08facemap, "Default", "", "models/zcity/m/male_08.mdl") -- male 08
AddFacemap(male08facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/vance_facemap")
for i = 2, 9 do
	AddFacemap(male08facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/vance_facemap" .. i)
end

local male09facemap = "models/humans/male/group01/erdim_cylmap"
AddFacemap(male09facemap, "Default", "", "models/zcity/m/male_09.mdl") -- male 09
AddFacemap(male09facemap, "Face 1", "models/bloo_ltcom_zel/citizens/facemaps/erdim_facemap")
for i = 2, 11 do
	AddFacemap(male09facemap, "Face " .. i, "models/bloo_ltcom_zel/citizens/facemaps/erdim_facemap" .. i)
end

-- Bodygroups
hg.Appearance.Bodygroups = hg.Appearance.Bodygroups or {
	HANDS = {
		[1] = {
			["None"] = {"hands", false},
		},
		[2] = {
			["None"] = {"hands", false},
		},
	}
}

--lua_run Player(682):PS_AddItem("Standard_BodyGroups_Wool fingerless")
local function AppAddBodygroup(strBodyGroup, strName, strStringID, bFemale, bPointShop, bDonateOnly, fCost, psModel, psBodygroups, psSubmats, psStrNameOveride)
	local pointShopID = "Standard_BodyGroups_" .. (psStrNameOveride or strName)
	hg.Appearance.Bodygroups[strBodyGroup] = hg.Appearance.Bodygroups[strBodyGroup] or {}
	hg.Appearance.Bodygroups[strBodyGroup][bFemale and 2 or 1] = hg.Appearance.Bodygroups[strBodyGroup][bFemale and 2 or 1] or {}
	hg.Appearance.Bodygroups[strBodyGroup][bFemale and 2 or 1][strName] = {
		strStringID,
		bPointShop,
		ID = pointShopID
	}

	PLUGIN:CreateItem(pointShopID, string.NiceName(strName), psModel or "models/zcity/gloves/degloves.mdl", psBodygroups, 0, Vector(0, 0, 0), fCost, bDonateOnly, psSubmats or {})
end

local function AddBodygroupsFunc()
	AppAddBodygroup("HANDS", "Gloves", "reggloves_FIN_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 0)
	AppAddBodygroup("HANDS", "Gloves", "reggloves_FIN_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 0)
	AppAddBodygroup("HANDS", "Gloves fingerless", "reggloves_outFIN_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 1)
	AppAddBodygroup("HANDS", "Gloves fingerless", "reggloves_outFIN_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 1)
	AppAddBodygroup("HANDS", "Skilet", "sceletgloves_FIN_M", false, true, true, 399, "models/zcity/gloves/degloves.mdl", 0, {
		[0] = "distac/gloves/sceletgloves"
	})

	AppAddBodygroup("HANDS", "Skilet", "sceletgloves_FIN_F", true, true, true, 399, "models/zcity/gloves/degloves.mdl", 0, {
		[0] = "distac/gloves/sceletgloves"
	})

	AppAddBodygroup("HANDS", "Skilet fingerless", "sceletgloves_outFIN_M", false, true, true, 399, "models/zcity/gloves/degloves.mdl", 1, {
		[0] = "distac/gloves/sceletgloves"
	})

	AppAddBodygroup("HANDS", "Skilet fingerless", "sceletgloves_outFIN_F", true, true, true, 399, "models/zcity/gloves/degloves.mdl", 1, {
		[0] = "distac/gloves/sceletgloves"
	})

	AppAddBodygroup("HANDS", "Winter", "wingloves_FIN_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 2, nil, "Bikers")
	AppAddBodygroup("HANDS", "Winter", "wingloves_FIN_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 2, nil, "Bikers")
	AppAddBodygroup("HANDS", "Winter fingerless", "wingloves_outFIN_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 3, nil, "Bikers fingerless")
	AppAddBodygroup("HANDS", "Winter fingerless", "wingloves_outFIN_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 3, nil, "Bikers fingerless")
	AppAddBodygroup("HANDS", "Bikers gloves", "biker_gloves_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 5)
	AppAddBodygroup("HANDS", "Bikers gloves", "biker_gloves_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 5)
	AppAddBodygroup("HANDS", "Bikers wool", "bikerwool_gloves_M", false, true, true, 399, "models/zcity/gloves/degloves.mdl", 6, nil)
	AppAddBodygroup("HANDS", "Bikers wool", "bikerwool_gloves_F", true, true, true, 399, "models/zcity/gloves/degloves.mdl", 6, nil)
	AppAddBodygroup("HANDS", "Wool fingerless", "wool_glove_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 7, nil)
	AppAddBodygroup("HANDS", "Wool fingerless", "wool_gloves_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 7, nil)
	AppAddBodygroup("HANDS", "Mitten wool", "mittenwool_M", false, true, true, 300, "models/zcity/gloves/degloves.mdl", 8, nil)
	AppAddBodygroup("HANDS", "Mitten wool", "mittenwool_F", true, true, true, 300, "models/zcity/gloves/degloves.mdl", 8, nil)
end

hook.Add("ZPointshopLoaded", "AddBodygroups", AddBodygroupsFunc)
-- SkeletonTable
hg.Appearance.SkeletonAppearanceTable = {
	AModel = "Male 07",
	AClothes = {
		main = "normal"
	},
	AName = "John Z-City", -- JOHN GMOD
	AColor = Color(180, 0, 0),
	AAttachments = {},
	ABodygroups = {},
	AFacemap = "Default"
}

-- GetRandomAppearance
function hg.Appearance.GetRandomAppearance()
	local randomAppearance = table.Copy(hg.Appearance.SkeletonAppearanceTable)
	local iSex = math.random(1, 2)
	local tMdl, str = table.Random(PlayerModels[iSex])
	randomAppearance.AModel = str
	_, str = table.Random(hg.Appearance.Clothes[iSex])
	randomAppearance.AClothes = {
		main = str,
		pants = str,
		boots = str
	}

	randomAppearance.AName = GenerateRandomName(iSex)
	randomAppearance.AColor = ColorRand(false)
	for i = 1, 1 do
		local data, k = table.Random(hg.Accessories)
		for ii, name in ipairs(randomAppearance.AAttachments) do
			if hg.Accessories[name].placement == data.placement then k = "none" end
		end

		if data.disallowinappearance then k = "none" end
		randomAppearance.AAttachments[i] = k
	end

	local _, facemap = table.Random(hg.Appearance.FacemapsSlots[hg.Appearance.FacemapsModels[tMdl.mdl]])
	randomAppearance.AFacemap = facemap
	randomAppearance.AVoicePack = ""
	randomAppearance.AUseCustomModel = false
	randomAppearance.ACustomModel = ""
	randomAppearance.ACustomSkin = 0
	randomAppearance.ACustomBodygroups = ""
	randomAppearance.ACustomSex = 0
	randomAppearance.ACustomAccessories = false
	return randomAppearance
end

-- Validator
hg.Appearance.ValidateFunctions = {
	AModel = function(str)
		if not isstring(str) then return false end
		if not PlayerModels[1][str] and not PlayerModels[2][str] then return false end
		return true
	end,
	AClothes = function(tbl)
		if not istable(tbl) then return false end
		if table.Count(tbl) > 3 then return false end
		--for k, v in ipairs(tbl) do
		--    if !hg.Appearance.Clothes[1][v] and !hg.Appearance.Clothes[2][v] then return false end
		--end
		return true
	end,
	AName = function(str)
		if not isstring(str) then return false end
		return not IsInvalidName(str)
	end,
	AColor = function(clr)
		--if !IsColor(clr) then return false end
		return true
	end,
	AAttachments = function(tbl)
		if not istable(tbl) then return false end
		if table.Count(tbl) > 3 then return false, "Too many" end
		local occupatedSlots = {}
		--local removeReasons = ""
		for k, v in ipairs(tbl) do
			if not hg.Accessories[v] then
				--removeReasons = removeReasons + v + " - invalid accsesory\n" or "\n"  tbl[k] = ""
				continue
			end

			if occupatedSlots[hg.Accessories[v].placement] then
				tbl[k] = ""
				--removeReasons = removeReasons + v + " - removed occupeated slot accsesory\n" or "\n"
				continue
			end

			if hg.Accessories[v].placement then occupatedSlots[hg.Accessories[v].placement] = true end
		end
		return true --, removeReasons
	end,
	ABodygroups = function(tbl)
		if not istable(tbl) then return false end
		if table.Count(tbl) > 3 then return false end
		return true
	end,
	AFacemap = function(str) if not isstring(str) then return false end end
}

local function AppearanceValidater(tblAppearance)
	local VaildFuncs = hg.Appearance.ValidateFunctions
	local bValidAModel = VaildFuncs.AModel(tblAppearance.AModel)
	local bValidAClothes = VaildFuncs.AClothes(tblAppearance.AClothes)
	local bValidAName = VaildFuncs.AName(tblAppearance.AName)
	local bValidAColor = VaildFuncs.AColor(tblAppearance.AColor)
	local bValidAAttachments = VaildFuncs.AAttachments(tblAppearance.AAttachments)
	-- Legacy appearance JSON files may omit AVoicePack; sanitize without rejecting them
	if tblAppearance.AVoicePack ~= nil then
		if not isstring(tblAppearance.AVoicePack) or #tblAppearance.AVoicePack > 64 then
			tblAppearance.AVoicePack = ""
		elseif hg.VoicePacks and hg.VoicePacks.SanitizePackId then
			tblAppearance.AVoicePack = hg.VoicePacks.SanitizePackId(tblAppearance.AVoicePack)
		end
	end
	-- Legacy appearance JSON files may omit custom model fields; sanitize safely
	if tblAppearance.AUseCustomModel ~= nil then
		tblAppearance.AUseCustomModel = tblAppearance.AUseCustomModel == true
	end
	if tblAppearance.ACustomModel ~= nil then
		if not isstring(tblAppearance.ACustomModel) or #tblAppearance.ACustomModel > 160 then
			tblAppearance.ACustomModel = ""
		end
	end
	if tblAppearance.ACustomSkin ~= nil then
		tblAppearance.ACustomSkin = math.Clamp(math.floor(tonumber(tblAppearance.ACustomSkin) or 0), 0, 64)
	end
	if tblAppearance.ACustomBodygroups ~= nil then
		if not isstring(tblAppearance.ACustomBodygroups) or #tblAppearance.ACustomBodygroups > 32 then
			tblAppearance.ACustomBodygroups = ""
		end
	end
	if tblAppearance.ACustomSex ~= nil then
		local sx = math.floor(tonumber(tblAppearance.ACustomSex) or 0)
		tblAppearance.ACustomSex = (sx == 1 or sx == 2) and sx or 0
	end
	if tblAppearance.ACustomAccessories ~= nil then
		tblAppearance.ACustomAccessories = tblAppearance.ACustomAccessories == true
	end
	--print(bValidAModel,bValidAClothes,bValidAName,bValidAColor,bValidAAttachments)
	if bValidAModel and bValidAClothes and bValidAName and bValidAColor and bValidAAttachments then return true end
	return false
end

hg.Appearance.AppearanceValidater = AppearanceValidater
function ThatPlyIsFemale(ply)
	if not IsValid(ply) then return false end

	local sexOv = 0
	if ply.GetNWInt then
		sexOv = ply:GetNWInt("ICitySexOverride", 0)
	end

	if sexOv == 0 and ply.IsRagdoll and ply:IsRagdoll() and hg.RagdollOwner then
		local owner = hg.RagdollOwner(ply)
		if IsValid(owner) and owner.GetNWInt then
			sexOv = owner:GetNWInt("ICitySexOverride", 0)
		end
	end

	if sexOv == 2 then
		ply.bSex = true
		return true
	elseif sexOv == 1 then
		ply.bSex = false
		return false
	end

	local mdl = ply:GetModel() or ""
	local cacheKey = mdl .. "#" .. tostring(sexOv)
	local hasBones = (ply:GetBoneCount() or 0) > 1
	if hasBones and ply._icitySexCacheKey == cacheKey and ply.bSex ~= nil then
		return ply.bSex
	end

	local detected = hg.Appearance and hg.Appearance.DetectEntityFemale and hg.Appearance.DetectEntityFemale(ply, mdl) or false
	if hasBones then
		ply._icitySexCacheKey = cacheKey
		ply.CahceModel = mdl
		ply.bSex = detected
	end

	return detected
end

local plymeta = FindMetaTable("Player")
function plymeta:GetSubMaterialSlots()
	local tMdl = hg.Appearance.FuckYouModels[1][self:GetModel()] or hg.Appearance.FuckYouModels[2][self:GetModel()]
	local mats = self:GetMaterials()
	local slots = {}
	if istable(tMdl) then
		for k, v in pairs(tMdl.submatSlots) do
			local slot = 1
			for i = 1, #mats do
				if mats[i] == v then
					slot = i - 1
					break
				end
			end

			slots[#slots + 1] = slot
		end
	end
	return slots
end

local entmeta = FindMetaTable("Entity")

function entmeta:GetSubMaterialIdByName(strName)
	local mats = self:GetMaterials()
	local id = false
	for i = 1, #mats do
		if mats[i] == strName then
			id = i - 1
			break
		end
	end
	return id
end

-- function plymeta:GetFacemapSlot()
-- end