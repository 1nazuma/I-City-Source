hg = hg or {}
hg.VoicePacks = hg.VoicePacks or {}

local VP = hg.VoicePacks

VP.VERSION = 1
VP.MAX_ID_LEN = 64
VP.MIN_PITCH = 85
VP.MAX_PITCH = 115

VP.ScanRoots = {
    "icity_voicepacks",
    "zcity_voicepacks"
}

VP.ValidExtensions = {
    wav = true,
    mp3 = true,
    ogg = true
}

local cvarFlags = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY)

VP.ConVars = VP.ConVars or {}
VP.ConVars.Enable = ConVarExists("hg_voicepack_enable") and GetConVar("hg_voicepack_enable")
    or CreateConVar("hg_voicepack_enable", "1", cvarFlags, "Enable custom player voice packs.", 0, 1)
VP.ConVars.AllowBuiltinTactical = ConVarExists("hg_voicepack_allow_builtin_tactical") and GetConVar("hg_voicepack_allow_builtin_tactical")
    or CreateConVar("hg_voicepack_allow_builtin_tactical", "1", cvarFlags, "Allow non-admin players to equip built-in tactical/faction voice packs.", 0, 1)
VP.ConVars.OverrideHumanClasses = ConVarExists("hg_voicepack_override_human_classes") and GetConVar("hg_voicepack_override_human_classes")
    or CreateConVar("hg_voicepack_override_human_classes", "0", cvarFlags, "Allow custom voice packs to override human faction class voices (SWAT, NG, Terrorist, Gangs).", 0, 1)

VP.Groups = {
    {Id = "chatter", TitleKey = "voicepacks.group.chatter"},
    {Id = "emotion", TitleKey = "voicepacks.group.emotion"},
    {Id = "tactical", TitleKey = "voicepacks.group.tactical"},
    {Id = "trauma", TitleKey = "voicepacks.group.trauma"},
    {Id = "organism", TitleKey = "voicepacks.group.organism"}
}

VP.Slots = {
    {Id = "idle", Group = "chatter", TitleKey = "voicepacks.slot.idle", DescKey = "voicepacks.slot_desc.idle", Aliases = {"normal", "chatter", "phrase", "talk"}},

    {Id = "scared", Group = "emotion", ContextKey = "Scared", TitleKey = "voicepacks.slot.scared", DescKey = "voicepacks.slot_desc.scared", Aliases = {}},
    {Id = "yell", Group = "emotion", ContextKey = "Yell", TitleKey = "voicepacks.slot.yell", DescKey = "voicepacks.slot_desc.yell", Aliases = {}},
    {Id = "cheer", Group = "emotion", ContextKey = "Cheer", TitleKey = "voicepacks.slot.cheer", DescKey = "voicepacks.slot_desc.cheer", Aliases = {}},
    {Id = "satisfied", Group = "emotion", ContextKey = "Satisfied", TitleKey = "voicepacks.slot.satisfied", DescKey = "voicepacks.slot_desc.satisfied", Aliases = {}},
    {Id = "help", Group = "emotion", ContextKey = "Yell for help", TitleKey = "voicepacks.slot.help", DescKey = "voicepacks.slot_desc.help", Aliases = {"yell_for_help", "need_help"}},
    {Id = "someone_died", Group = "emotion", ContextKey = "Someone died", TitleKey = "voicepacks.slot.someone_died", DescKey = "voicepacks.slot_desc.someone_died", Aliases = {"man_down", "someonedied"}},
    {Id = "die", Group = "emotion", ContextKey = "Die!", TitleKey = "voicepacks.slot.die", DescKey = "voicepacks.slot_desc.die", Aliases = {"taunt", "attack"}},

    {Id = "kill", Group = "tactical", TitleKey = "voicepacks.slot.kill", DescKey = "voicepacks.slot_desc.kill", Aliases = {"enemy_down", "frag"}},
    {Id = "teammate_death", Group = "tactical", TitleKey = "voicepacks.slot.teammate_death", DescKey = "voicepacks.slot_desc.teammate_death", Aliases = {"ally_down", "friendly_down", "mandown"}},
    {Id = "reload", Group = "tactical", TitleKey = "voicepacks.slot.reload", DescKey = "voicepacks.slot_desc.reload", Aliases = {"reloading"}},
    {Id = "grenade_throw", Group = "tactical", TitleKey = "voicepacks.slot.grenade_throw", DescKey = "voicepacks.slot_desc.grenade_throw", Aliases = {"grenade", "frag_out", "fire_in_the_hole"}},

    {Id = "pain_mid", Group = "trauma", TitleKey = "voicepacks.slot.pain_mid", DescKey = "voicepacks.slot_desc.pain_mid", Aliases = {"pain", "hurt", "big_pain"}},
    {Id = "pain_heavy", Group = "trauma", TitleKey = "voicepacks.slot.pain_heavy", DescKey = "voicepacks.slot_desc.pain_heavy", Aliases = {"moan", "agony", "severe_pain"}},
    {Id = "burn", Group = "trauma", TitleKey = "voicepacks.slot.burn", DescKey = "voicepacks.slot_desc.burn", Aliases = {"fire", "burn_scream"}},
    {Id = "laugh", Group = "trauma", TitleKey = "voicepacks.slot.laugh", DescKey = "voicepacks.slot_desc.laugh", Aliases = {"berserk", "insane_laugh"}},
    {Id = "mumble", Group = "trauma", TitleKey = "voicepacks.slot.mumble", DescKey = "voicepacks.slot_desc.mumble", Aliases = {"braindead", "concussion", "slurred"}},

    {Id = "breath", Group = "organism", TitleKey = "voicepacks.slot.breath", DescKey = "voicepacks.slot_desc.breath", Aliases = {"breathing", "pant", "breath_loop"}},
    {Id = "inhale", Group = "organism", TitleKey = "voicepacks.slot.inhale", DescKey = "voicepacks.slot_desc.inhale", Aliases = {"breath_in", "hold_breath"}},
    {Id = "exhale", Group = "organism", TitleKey = "voicepacks.slot.exhale", DescKey = "voicepacks.slot_desc.exhale", Aliases = {"breath_out", "release_breath"}},
    {Id = "cough", Group = "organism", TitleKey = "voicepacks.slot.cough", DescKey = "voicepacks.slot_desc.cough", Aliases = {"coughing"}},
    {Id = "cough_blood", Group = "organism", TitleKey = "voicepacks.slot.cough_blood", DescKey = "voicepacks.slot_desc.cough_blood", Aliases = {"blood_cough", "choke_blood"}},
    {Id = "sneeze", Group = "organism", TitleKey = "voicepacks.slot.sneeze", DescKey = "voicepacks.slot_desc.sneeze", Aliases = {"sneezing"}},
    {Id = "wheeze", Group = "organism", TitleKey = "voicepacks.slot.wheeze", DescKey = "voicepacks.slot_desc.wheeze", Aliases = {"hypoxia_wheeze", "gasp"}},
    {Id = "drown", Group = "organism", TitleKey = "voicepacks.slot.drown", DescKey = "voicepacks.slot_desc.drown", Aliases = {"drowning", "underwater_choke"}},
    {Id = "freezing", Group = "organism", TitleKey = "voicepacks.slot.freezing", DescKey = "voicepacks.slot_desc.freezing", Aliases = {"shiver", "cold_shiver"}}
}

VP.SlotById = {}
VP.ContextToSlot = {}
VP.FolderAliasToSlot = {}
VP.GroupTotals = {chatter = 0, emotion = 0, tactical = 0, trauma = 0, organism = 0}

for _, slot in ipairs(VP.Slots) do
    VP.SlotById[slot.Id] = slot
    VP.FolderAliasToSlot[slot.Id] = slot.Id
    VP.GroupTotals[slot.Group] = (VP.GroupTotals[slot.Group] or 0) + 1

    if slot.ContextKey then
        VP.ContextToSlot[slot.ContextKey] = slot.Id
    end

    if slot.Aliases then
        for _, alias in ipairs(slot.Aliases) do
            VP.FolderAliasToSlot[string.lower(alias)] = slot.Id
        end
    end
end

VP.LoreLockedClasses = {
    ["Gordon"] = true,
    ["headcrabzombie"] = true,
    ["Combine"] = true,
    ["Metrocop"] = true
}

VP.HumanFactionClasses = {
    ["swat"] = true,
    ["nationalguard"] = true,
    ["commanderforces"] = true,
    ["terrorist"] = true,
    ["bloodz"] = true,
    ["groove"] = true
}

VP.CitizenPackIds = {
    ["default"] = true,
    ["citizen_male"] = true,
    ["citizen_female"] = true
}

VP.Packs = VP.Packs or {}

function VP.SanitizePackId(rawId)
    if not isstring(rawId) then
        return ""
    end

    local id = string.lower(string.Trim(rawId))
    if id == "" or #id > VP.MAX_ID_LEN then
        return ""
    end

    if not string.match(id, "^[%w_%-]+$") then
        return ""
    end

    return id
end

local function NormalizeSoundPath(path)
    if not isstring(path) then
        return nil
    end

    local cleaned = string.Trim(string.gsub(path, "\\", "/"))
    cleaned = string.gsub(cleaned, "^/+", "")

    if string.StartWith(string.lower(cleaned), "sound/") then
        cleaned = string.sub(cleaned, 7)
    end

    if cleaned == "" or string.find(cleaned, "..", 1, true) then
        return nil
    end

    local ext = string.lower(string.GetExtensionFromFilename(cleaned) or "")
    if not VP.ValidExtensions[ext] then
        return nil
    end

    return cleaned
end

local function MergeSoundList(targetList, sourceList)
    local seen = {}

    for _, existing in ipairs(targetList) do
        seen[string.lower(existing)] = true
    end

    for _, raw in ipairs(sourceList) do
        local norm = NormalizeSoundPath(raw)
        if norm then
            local key = string.lower(norm)
            if not seen[key] then
                seen[key] = true
                targetList[#targetList + 1] = norm
            end
        end
    end
end

local function CollectDirectoryAudio(soundDirRel)
    local dirNorm = string.Trim(string.gsub(soundDirRel or "", "\\", "/"))
    dirNorm = string.gsub(dirNorm, "^/+", "")
    dirNorm = string.gsub(dirNorm, "/+$", "")

    if string.StartWith(string.lower(dirNorm), "sound/") then
        dirNorm = string.sub(dirNorm, 7)
    end

    if dirNorm == "" then
        return {}
    end

    local out = {}
    local files = file.Find("sound/" .. dirNorm .. "/*", "GAME")

    if files then
        table.sort(files)

        for _, fname in ipairs(files) do
            local ext = string.lower(string.GetExtensionFromFilename(fname) or "")
            if VP.ValidExtensions[ext] then
                out[#out + 1] = dirNorm .. "/" .. fname
            end
        end
    end

    return out
end

local function RecomputePackStats(pack)
    local total = 0
    local groupCounts = {chatter = 0, emotion = 0, tactical = 0, trauma = 0, organism = 0}

    for _, slot in ipairs(VP.Slots) do
        local list = pack.Slots[slot.Id]
        if list and #list > 0 then
            total = total + #list
            groupCounts[slot.Group] = (groupCounts[slot.Group] or 0) + 1
        end
    end

    pack.TotalCount = total
    pack.GroupCounts = groupCounts
end

function VP.Register(rawId, def)
    local id = VP.SanitizePackId(rawId)
    if id == "" or not istable(def) then
        return false
    end

    local pack = VP.Packs[id]
    if not pack then
        pack = {
            Id = id,
            Slots = {}
        }
        VP.Packs[id] = pack
    end

    if def.Name ~= nil then pack.Name = tostring(def.Name) end
    if def.NameKey ~= nil then pack.NameKey = tostring(def.NameKey) end
    if def.Desc ~= nil then pack.Desc = tostring(def.Desc) end
    if def.DescKey ~= nil then pack.DescKey = tostring(def.DescKey) end
    if def.Author ~= nil then pack.Author = tostring(def.Author) end
    if def.Source ~= nil then pack.Source = tostring(def.Source) end
    if def.Order ~= nil then pack.Order = tonumber(def.Order) or 100 end
    if def.IsBuiltin ~= nil then pack.IsBuiltin = def.IsBuiltin == true end
    if def.IsTacticalBuiltin ~= nil then pack.IsTacticalBuiltin = def.IsTacticalBuiltin == true end
    if def.IsDynamicGender ~= nil then pack.IsDynamicGender = def.IsDynamicGender == true end
    if def.LockPitch ~= nil then pack.LockPitch = def.LockPitch == true end
    if def.DefaultPitch ~= nil then pack.DefaultPitch = math.Clamp(math.Round(tonumber(def.DefaultPitch) or 100), VP.MIN_PITCH, VP.MAX_PITCH) end

    pack.Name = pack.Name or string.NiceName(id)
    pack.Author = pack.Author or ""
    pack.Source = pack.Source or (pack.IsBuiltin and "builtin" or "lua")
    pack.Order = pack.Order or (pack.IsBuiltin and 10 or 100)
    pack.DefaultPitch = pack.DefaultPitch or 100

    pack.Slots = pack.Slots or {}

    if istable(def.Slots) then
        for rawSlotKey, list in pairs(def.Slots) do
            local canonical = VP.FolderAliasToSlot[string.lower(tostring(rawSlotKey))]
            if canonical and istable(list) then
                pack.Slots[canonical] = pack.Slots[canonical] or {}
                MergeSoundList(pack.Slots[canonical], list)
            end
        end
    end

    if isstring(def.BaseDirectory) and def.BaseDirectory ~= "" then
        local baseNorm = string.Trim(string.gsub(def.BaseDirectory, "\\", "/"))
        baseNorm = string.gsub(baseNorm, "^/+", "")
        baseNorm = string.gsub(baseNorm, "/+$", "")

        if string.StartWith(string.lower(baseNorm), "sound/") then
            baseNorm = string.sub(baseNorm, 7)
        end

        local rootFiles = CollectDirectoryAudio(baseNorm)
        if #rootFiles > 0 then
            pack.Slots.idle = pack.Slots.idle or {}
            MergeSoundList(pack.Slots.idle, rootFiles)
        end

        local _, subDirs = file.Find("sound/" .. baseNorm .. "/*", "GAME")
        if subDirs then
            table.sort(subDirs)

            for _, sub in ipairs(subDirs) do
                local slotId = VP.FolderAliasToSlot[string.lower(sub)]
                if slotId then
                    local sounds = CollectDirectoryAudio(baseNorm .. "/" .. sub)
                    if #sounds > 0 then
                        pack.Slots[slotId] = pack.Slots[slotId] or {}
                        MergeSoundList(pack.Slots[slotId], sounds)
                    end
                end
            end
        end
    end

    RecomputePackStats(pack)

    return pack
end

function VP.ScanRootDirectory(rootRelPath)
    local _, packDirs = file.Find("sound/" .. rootRelPath .. "/*", "GAME")
    if not packDirs then
        return 0
    end

    table.sort(packDirs)
    local found = 0

    for _, dirName in ipairs(packDirs) do
        local packId = VP.SanitizePackId(dirName)
        if packId == "" then continue end

        local existing = VP.Packs[packId]
        local packDef = {
            BaseDirectory = rootRelPath .. "/" .. dirName,
            Source = existing and existing.Source or "workshop",
            Order = existing and existing.Order or 100
        }

        if not existing then
            packDef.Name = string.NiceName(dirName)
            packDef.Desc = "sound/" .. rootRelPath .. "/" .. dirName .. "/"
        end

        local registered = VP.Register(packId, packDef)
        if registered and registered.TotalCount > 0 then
            found = found + 1
        elseif registered and not existing and registered.TotalCount == 0 then
            VP.Packs[packId] = nil
        end
    end

    return found
end

function VP.ScanAllDirectories()
    local total = 0

    for _, root in ipairs(VP.ScanRoots) do
        total = total + VP.ScanRootDirectory(root)
    end

    return total
end

function VP.LoadExternalLuaPacks()
    local luaFiles = file.Find("icity_voicepacks/*.lua", "LUA")
    if not luaFiles then
        return 0
    end

    table.sort(luaFiles)
    local count = 0

    for _, fname in ipairs(luaFiles) do
        local fullPath = "icity_voicepacks/" .. fname
        if SERVER and not hg._initialize_completed then
            AddCSLuaFile(fullPath)
        end

        local ok, err = pcall(include, fullPath)
        if ok then
            count = count + 1
        else
            ErrorNoHalt("[VoicePacks] Failed to load " .. fullPath .. ": " .. tostring(err) .. "\n")
        end
    end

    return count
end

local function ExpandPatternList(patternTbl)
    local out = {}
    if not istable(patternTbl) then
        return out
    end

    for _, entry in ipairs(patternTbl) do
        local prefix, suffix, minIdx, maxIdx = entry[1], entry[2], entry[3], entry[4]
        if isstring(prefix) and isstring(suffix) and isnumber(minIdx) and isnumber(maxIdx) then
            for i = minIdx, maxIdx do
                local pad = (i < 10) and "0" or ""
                out[#out + 1] = prefix .. pad .. i .. suffix
            end
        end
    end

    return out
end

local function BuildRangeList(prefix, suffix, minIdx, maxIdx)
    local out = {}

    for i = minIdx, maxIdx do
        out[#out + 1] = prefix .. i .. suffix
    end

    return out
end

local function CopyStringArray(src)
    local out = {}
    if not istable(src) then
        return out
    end

    for _, v in ipairs(src) do
        if isstring(v) then
            out[#out + 1] = v
        end
    end

    return out
end

local function RegisterBuiltinPacks()
    local citPhrases = hg.DefaultCitizenPhrases or {}
    local citCtx = hg.DefaultContextPhrases or {}

    VP.Register("default", {
        NameKey = "voicepacks.pack.default",
        DescKey = "voicepacks.pack.default_desc",
        Author = "I-City / Valve",
        Source = "builtin",
        Order = 1,
        IsBuiltin = true,
        IsDynamicGender = true,
        Slots = {}
    })

    local maleSlots = {
        idle = ExpandPatternList(citPhrases[1]),
        scared = CopyStringArray(citCtx[1] and citCtx[1]["Scared"]),
        yell = CopyStringArray(citCtx[1] and citCtx[1]["Yell"]),
        cheer = CopyStringArray(citCtx[1] and citCtx[1]["Cheer"]),
        satisfied = CopyStringArray(citCtx[1] and citCtx[1]["Satisfied"]),
        help = CopyStringArray(citCtx[1] and citCtx[1]["Yell for help"]),
        someone_died = CopyStringArray(citCtx[1] and citCtx[1]["Someone died"]),
        die = CopyStringArray(citCtx[1] and citCtx[1]["Die!"]),
        reload = {
            "vo/npc/male01/coverwhilereload01.wav",
            "vo/npc/male01/coverwhilereload02.wav"
        },
        pain_mid = {
            "vo/npc/male01/pain07.wav",
            "vo/npc/male01/pain08.wav",
            "vo/npc/male01/pain09.wav"
        },
        pain_heavy = BuildRangeList("vo/npc/male01/moan0", ".wav", 1, 5),
        burn = BuildRangeList("zcitysnd/male/burn/death_burn", ".mp3", 1, 14),
        laugh = BuildRangeList("zbattle/laugh/laugh", ".ogg", 1, 7),
        mumble = {
            "vo/episode_1/npc/male01/cit_behindyousfx01.wav",
            "vo/episode_1/npc/male01/cit_behindyousfx02.wav"
        },
        breath = BuildRangeList("snds_jack_hmcd_breathing/m", ".wav", 1, 4),
        inhale = BuildRangeList("breathing/inhale/male/inhale_0", ".wav", 1, 4),
        exhale = BuildRangeList("breathing/exhale/male/exhale_0", ".wav", 1, 5),
        cough = BuildRangeList("zcitysnd/male/cough_", ".mp3", 1, 6),
        cough_blood = BuildRangeList("zcitysnd/real_sonar/male_cough", ".mp3", 1, 4),
        sneeze = BuildRangeList("zcitysnd/male/sneez_", ".mp3", 1, 4),
        wheeze = BuildRangeList("zcitysnd/real_sonar/male_wheeze", ".mp3", 1, 5),
        drown = BuildRangeList("zcitysnd/real_sonar/male_drown", ".mp3", 1, 5),
        freezing = BuildRangeList("zcitysnd/male/freezing_", ".mp3", 1, 8)
    }
    MergeSoundList(maleSlots.pain_heavy, BuildRangeList("zcitysnd/male/pain_", ".mp3", 1, 8))

    VP.Register("citizen_male", {
        NameKey = "voicepacks.pack.citizen_male",
        DescKey = "voicepacks.pack.citizen_male_desc",
        Author = "I-City / Valve",
        Source = "builtin",
        Order = 2,
        IsBuiltin = true,
        Slots = maleSlots
    })

    local femaleSlots = {
        idle = ExpandPatternList(citPhrases[2]),
        scared = CopyStringArray(citCtx[2] and citCtx[2]["Scared"]),
        yell = CopyStringArray(citCtx[2] and citCtx[2]["Yell"]),
        cheer = CopyStringArray(citCtx[2] and citCtx[2]["Cheer"]),
        satisfied = CopyStringArray(citCtx[2] and citCtx[2]["Satisfied"]),
        help = CopyStringArray(citCtx[2] and citCtx[2]["Yell for help"]),
        someone_died = CopyStringArray(citCtx[2] and citCtx[2]["Someone died"]),
        die = CopyStringArray(citCtx[2] and citCtx[2]["Die!"]),
        reload = {
            "vo/npc/female01/coverwhilereload01.wav",
            "vo/npc/female01/coverwhilereload02.wav"
        },
        pain_mid = {
            "vo/npc/female01/pain06.wav",
            "vo/npc/female01/pain09.wav",
            "vo/npc/female01/ow02.wav"
        },
        pain_heavy = BuildRangeList("vo/npc/female01/moan0", ".wav", 1, 5),
        burn = BuildRangeList("zcitysnd/female/burn/death_burn", ".mp3", 1, 10),
        laugh = BuildRangeList("zbattle/laugh/f_laugh", ".ogg", 1, 6),
        mumble = {
            "vo/episode_1/npc/female01/cit_behindyousfx01.wav",
            "vo/episode_1/npc/female01/cit_behindyousfx02.wav"
        },
        breath = BuildRangeList("snds_jack_hmcd_breathing/f", ".wav", 1, 4),
        inhale = BuildRangeList("breathing/inhale/female/inhale_0", ".wav", 1, 5),
        exhale = BuildRangeList("breathing/exhale/female/exhale_0", ".wav", 1, 5),
        cough = BuildRangeList("zcitysnd/female/cough_", ".mp3", 1, 6),
        cough_blood = BuildRangeList("zcitysnd/real_sonar/female_cough", ".mp3", 1, 4),
        sneeze = BuildRangeList("zcitysnd/female/sneez_", ".mp3", 1, 4),
        wheeze = BuildRangeList("zcitysnd/real_sonar/female_wheeze", ".mp3", 1, 5),
        drown = BuildRangeList("zcitysnd/real_sonar/female_drown", ".mp3", 1, 5),
        freezing = BuildRangeList("zcitysnd/female/freezing_", ".mp3", 1, 8)
    }
    MergeSoundList(femaleSlots.pain_heavy, BuildRangeList("zcitysnd/female/pain_", ".mp3", 1, 8))

    VP.Register("citizen_female", {
        NameKey = "voicepacks.pack.citizen_female",
        DescKey = "voicepacks.pack.citizen_female_desc",
        Author = "I-City / Valve",
        Source = "builtin",
        Order = 3,
        IsBuiltin = true,
        Slots = femaleSlots
    })

    local swatIdle = BuildRangeList("specops/moving", ".mp3", 1, 6)
    MergeSoundList(swatIdle, BuildRangeList("specops/intimidate", ".mp3", 1, 5))
    local swatKill = BuildRangeList("specops/kill", ".mp3", 1, 8)
    MergeSoundList(swatKill, BuildRangeList("specops/killswear", ".mp3", 1, 2))

    VP.Register("zcity_swat", {
        NameKey = "voicepacks.pack.zcity_swat",
        DescKey = "voicepacks.pack.zcity_swat_desc",
        Author = "Z-City",
        Source = "builtin",
        Order = 10,
        IsBuiltin = true,
        IsTacticalBuiltin = true,
        Slots = {
            idle = swatIdle,
            kill = swatKill,
            teammate_death = BuildRangeList("specops/mandown", ".mp3", 1, 7),
            grenade_throw = BuildRangeList("specops/fragout", ".mp3", 1, 17),
            reload = BuildRangeList("specops/reloading", ".mp3", 1, 15)
        }
    })

    VP.Register("zcity_nationalguard", {
        NameKey = "voicepacks.pack.zcity_nationalguard",
        DescKey = "voicepacks.pack.zcity_nationalguard_desc",
        Author = "Z-City",
        Source = "builtin",
        Order = 11,
        IsBuiltin = true,
        IsTacticalBuiltin = true,
        Slots = {
            idle = {
                "national_guard/ng_nationalguard_1.mp3",
                "national_guard/ng_nationalguard_2.mp3",
                "national_guard/ng_readytofight_1.mp3",
                "national_guard/ng_readytofight_2.mp3"
            },
            kill = {
                "national_guard/ng_getsome_1.mp3",
                "national_guard/ng_getsome_2.mp3"
            },
            teammate_death = {
                "national_guard/ng_mandown_1.mp3",
                "national_guard/ng_mandown_2.mp3"
            },
            grenade_throw = {
                "national_guard/ng_fireinthehole_1.mp3",
                "national_guard/ng_fireinthehole_2.mp3"
            },
            reload = {
                "national_guard/ng_reloading_1.mp3",
                "national_guard/ng_reloading_2.mp3"
            }
        }
    })

    local specopsIdle = {"n51/spot/spot.ogg"}
    MergeSoundList(specopsIdle, BuildRangeList("n51/spot/spot", ".ogg", 1, 8))
    local specopsKill = {"n51/kill/kill.ogg"}
    MergeSoundList(specopsKill, BuildRangeList("n51/kill/kill", ".ogg", 1, 4))

    VP.Register("zcity_specops", {
        NameKey = "voicepacks.pack.zcity_specops",
        DescKey = "voicepacks.pack.zcity_specops_desc",
        Author = "Z-City",
        Source = "builtin",
        Order = 12,
        IsBuiltin = true,
        IsTacticalBuiltin = true,
        Slots = {
            idle = specopsIdle,
            kill = specopsKill
        }
    })

    local mercIdle = BuildRangeList("mercenary/moving", ".mp3", 1, 6)
    MergeSoundList(mercIdle, BuildRangeList("mercenary/intimidate", ".mp3", 1, 5))
    local mercKill = BuildRangeList("mercenary/kill", ".mp3", 1, 8)
    MergeSoundList(mercKill, BuildRangeList("mercenary/killswear", ".mp3", 1, 2))

    VP.Register("zcity_terrorist", {
        NameKey = "voicepacks.pack.zcity_terrorist",
        DescKey = "voicepacks.pack.zcity_terrorist_desc",
        Author = "Z-City",
        Source = "builtin",
        Order = 13,
        IsBuiltin = true,
        IsTacticalBuiltin = true,
        Slots = {
            idle = mercIdle,
            kill = mercKill,
            teammate_death = BuildRangeList("mercenary/mandown", ".mp3", 1, 7),
            grenade_throw = BuildRangeList("mercenary/fragout", ".mp3", 1, 17),
            reload = BuildRangeList("mercenary/reloading", ".mp3", 1, 15)
        }
    })

    local ghettoIdle = {}
    MergeSoundList(ghettoIdle, BuildRangeList("ground_control/radio/ghetto/move", ".mp3", 1, 6))
    MergeSoundList(ghettoIdle, BuildRangeList("ground_control/radio/ghetto/negative", ".mp3", 1, 6))
    MergeSoundList(ghettoIdle, BuildRangeList("ground_control/radio/ghetto/wait", ".mp3", 1, 4))
    MergeSoundList(ghettoIdle, BuildRangeList("ground_control/radio/ghetto/affirmative", ".mp3", 1, 6))
    MergeSoundList(ghettoIdle, BuildRangeList("ground_control/radio/ghetto/suppress", ".mp3", 1, 4))
    MergeSoundList(ghettoIdle, BuildRangeList("ground_control/radio/ghetto/thanks", ".mp3", 1, 5))

    VP.Register("zcity_ghetto", {
        NameKey = "voicepacks.pack.zcity_ghetto",
        DescKey = "voicepacks.pack.zcity_ghetto_desc",
        Author = "Z-City",
        Source = "builtin",
        Order = 14,
        IsBuiltin = true,
        IsTacticalBuiltin = true,
        Slots = {
            idle = ghettoIdle
        }
    })
end

function VP.GetPack(packId)
    local id = VP.SanitizePackId(packId)
    if id == "" then
        return VP.Packs["default"]
    end

    return VP.Packs[id]
end

function VP.GetPackDisplayName(pack)
    if not istable(pack) then
        return "Default"
    end

    if pack.NameKey and hg.Lang and hg.Lang.Exists(pack.NameKey) then
        return hg.Lang.Get(pack.NameKey)
    end

    return pack.Name or pack.Id or "Unknown"
end

function VP.GetPackDisplayDesc(pack)
    if not istable(pack) then
        return ""
    end

    if pack.DescKey and hg.Lang and hg.Lang.Exists(pack.DescKey) then
        return hg.Lang.Get(pack.DescKey)
    end

    return pack.Desc or ""
end

function VP.GetOrderedPacks()
    local list = {}

    for _, pack in pairs(VP.Packs) do
        list[#list + 1] = pack
    end

    table.sort(list, function(a, b)
        local oa = a.Order or 100
        local ob = b.Order or 100
        if oa ~= ob then
            return oa < ob
        end

        return tostring(a.Id or "") < tostring(b.Id or "")
    end)

    return list
end

function VP.IsLoreLockedClass(ply)
    if not IsValid(ply) then
        return false
    end

    return VP.LoreLockedClasses[ply.PlayerClassName or ""] == true
end

function VP.IsHumanFactionClass(ply)
    if not IsValid(ply) then
        return false
    end

    return VP.HumanFactionClasses[ply.PlayerClassName or ""] == true
end

function VP.ShouldClassOverridePlayerPack(ply)
    if not IsValid(ply) then
        return false
    end

    if VP.IsLoreLockedClass(ply) then
        return true
    end

    if VP.IsHumanFactionClass(ply) then
        return not (VP.ConVars.OverrideHumanClasses and VP.ConVars.OverrideHumanClasses:GetBool())
    end

    return false
end

function VP.CanPlayerUsePack(ply, packId)
    local id = VP.SanitizePackId(packId)
    if id == "" or id == "default" then
        return true
    end

    local pack = VP.Packs[id]
    if not pack then
        return false
    end

    if pack.IsTacticalBuiltin and VP.ConVars.AllowBuiltinTactical and not VP.ConVars.AllowBuiltinTactical:GetBool() then
        if IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin()) then
            return true
        end

        return false
    end

    return true
end

function VP.GetEffectivePackId(ply)
    if not IsValid(ply) then
        return "default"
    end

    if VP.ConVars.Enable and not VP.ConVars.Enable:GetBool() then
        return "default"
    end

    if VP.ShouldClassOverridePlayerPack(ply) then
        return "default"
    end

    local requested = ""
    if SERVER then
        local appVoice = ply.CurAppearance and ply.CurAppearance.AVoicePack
        if isstring(appVoice) and appVoice ~= "" then
            requested = VP.SanitizePackId(appVoice)
        end

        if requested == "" then
            requested = VP.SanitizePackId(ply._icityRequestedPackId or "")
        end
    else
        local nwRaw = ply:GetNWString("ICityVoicePack", "")
        if nwRaw ~= "" then
            requested = VP.SanitizePackId(nwRaw)
        elseif ply == LocalPlayer() then
            local cvar = GetConVar("hg_voicepack_selected")
            if cvar then
                requested = VP.SanitizePackId(cvar:GetString())
            end
        end
    end

    if requested == "" or requested == "default" then
        return "default"
    end

    if not VP.Packs[requested] or not VP.CanPlayerUsePack(ply, requested) then
        return "default"
    end

    return requested
end

function VP.HasActiveCustomPack(ply)
    local id = VP.GetEffectivePackId(ply)

    return id ~= "default" and VP.Packs[id] ~= nil
end

function VP.GetEffectiveOrgFallbackId(ply)
    if not IsValid(ply) then
        return "auto"
    end

    local raw = ""
    if SERVER then
        raw = ply._icityOrgFallbackPackId or "auto"
    else
        raw = ply:GetNWString("ICityVoiceOrgFallback", "")
        if raw == "" and ply == LocalPlayer() then
            local cvar = GetConVar("hg_voicepack_organism_fallback")
            if cvar then
                raw = cvar:GetString() or "auto"
            end
        end
    end

    local id = VP.SanitizePackId(raw)
    if id == "" or id == "auto" or id == "default" then
        return "auto"
    end

    if not VP.Packs[id] or not VP.CanPlayerUsePack(ply, id) then
        return "auto"
    end

    return id
end

function VP.ResolveOrganismSound(plyOrNil, entOrNil, slotId, defaultSound)
    local ply = nil
    if IsValid(plyOrNil) and plyOrNil:IsPlayer() then
        ply = plyOrNil
    elseif IsValid(entOrNil) then
        if entOrNil:IsPlayer() then
            ply = entOrNil
        elseif hg.RagdollOwner then
            local owner = hg.RagdollOwner(entOrNil)
            if IsValid(owner) and owner:IsPlayer() then
                ply = owner
            end
        end
    end

    local targetEnt = IsValid(entOrNil) and entOrNil or ply

    if VP.ConVars.Enable and not VP.ConVars.Enable:GetBool() then
        return defaultSound
    end

    if IsValid(ply) and VP.IsLoreLockedClass(ply) then
        return defaultSound
    end

    if IsValid(ply) then
        local activeId = VP.GetEffectivePackId(ply)
        if activeId ~= "default" and VP.Packs[activeId] and VP.Packs[activeId].Slots then
            local slots = VP.Packs[activeId].Slots
            local list = slots[slotId]
            if (not list or #list == 0) and slotId == "cough_blood" then
                list = slots["cough"]
            end

            if list and #list > 0 then
                return list[math.random(#list)]
            end
        end

        local fbId = VP.GetEffectiveOrgFallbackId(ply)
        if fbId == "auto" then
            fbId = (IsValid(targetEnt) and ThatPlyIsFemale and ThatPlyIsFemale(targetEnt)) and "citizen_female" or "citizen_male"
        end

        local fbPack = VP.Packs[fbId]
        if fbPack and fbPack.Slots then
            local fbList = fbPack.Slots[slotId]
            if (not fbList or #fbList == 0) and slotId == "cough_blood" then
                fbList = fbPack.Slots["cough"]
            end

            if fbList and #fbList > 0 then
                return fbList[math.random(#fbList)]
            end
        end
    end

    return defaultSound
end

function VP.GetPreviewSlots(packId, isFemale)
    local id = VP.SanitizePackId(packId)
    if id == "" or id == "default" then
        id = isFemale and "citizen_female" or "citizen_male"
    end

    local pack = VP.Packs[id]

    return pack and pack.Slots or {}
end

function VP.GetClientSupportedContexts(ply)
    if not IsValid(ply) then
        return nil
    end

    if not VP.HasActiveCustomPack(ply) then
        return nil
    end

    local pack = VP.Packs[VP.GetEffectivePackId(ply)]
    if not pack or not pack.Slots then
        return {}
    end

    local out = {}
    local order = hg.PhraseContextOrder or {}

    for _, ctxName in ipairs(order) do
        local slotId = VP.ContextToSlot[ctxName]
        local list = slotId and pack.Slots[slotId]
        if list and #list > 0 then
            out[#out + 1] = ctxName
        end
    end

    return out
end

RegisterBuiltinPacks()
VP.LoadExternalLuaPacks()
VP.ScanAllDirectories()

hook.Add("HomigradRun", "ICity_VoicePacks_Refresh", function()
    RegisterBuiltinPacks()
    VP.ScanAllDirectories()
end)

hook.Add("InitPostEntity", "ICity_VoicePacks_Rescan", function()
    VP.ScanAllDirectories()
end)
