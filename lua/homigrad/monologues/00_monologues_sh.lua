hg = hg or {}
hg.Monologues = hg.Monologues or {}

local M = hg.Monologues

M.VERSION = 1
M.DATA_PATH = "icity_custom_monologues.json"
M.MAX_PHRASES_PER_CAT = 64
M.MAX_PHRASE_LEN = 160

M.Groups = {
    {Id = "pain", TitleKey = "monologues.group.pain"},
    {Id = "mind", TitleKey = "monologues.group.mind"},
    {Id = "survival", TitleKey = "monologues.group.survival"},
    {Id = "environment", TitleKey = "monologues.group.environment"},
    {Id = "brain", TitleKey = "monologues.group.brain"}
}

M.Categories = {
    {Id = "audible_pain", Group = "pain", DefaultCount = 14, TitleKey = "monologues.cat.audible_pain", DescKey = "monologues.desc.audible_pain"},
    {Id = "sharp_pain", Group = "pain", DefaultCount = 32, TitleKey = "monologues.cat.sharp_pain", DescKey = "monologues.desc.sharp_pain"},
    {Id = "broken_limb", Group = "pain", DefaultCount = 7, TitleKey = "monologues.cat.broken_limb", DescKey = "monologues.desc.broken_limb"},
    {Id = "dislocated_limb", Group = "pain", DefaultCount = 5, TitleKey = "monologues.cat.dislocated_limb", DescKey = "monologues.desc.dislocated_limb"},

    {Id = "random_phrase", Group = "mind", DefaultCount = 25, TitleKey = "monologues.cat.random_phrase", DescKey = "monologues.desc.random_phrase"},
    {Id = "fear_phrases", Group = "mind", DefaultCount = 19, TitleKey = "monologues.cat.fear_phrases", DescKey = "monologues.desc.fear_phrases"},
    {Id = "fear_hurt_ironic", Group = "mind", DefaultCount = 13, TitleKey = "monologues.cat.fear_hurt_ironic", DescKey = "monologues.desc.fear_hurt_ironic"},
    {Id = "is_aimed_at", Group = "mind", DefaultCount = 13, TitleKey = "monologues.cat.is_aimed_at", DescKey = "monologues.desc.is_aimed_at"},

    {Id = "near_death_poetic", Group = "survival", DefaultCount = 11, TitleKey = "monologues.cat.near_death_poetic", DescKey = "monologues.desc.near_death_poetic"},
    {Id = "near_death_positive", Group = "survival", DefaultCount = 14, TitleKey = "monologues.cat.near_death_positive", DescKey = "monologues.desc.near_death_positive"},
    {Id = "after_unconscious", Group = "survival", DefaultCount = 11, TitleKey = "monologues.cat.after_unconscious", DescKey = "monologues.desc.after_unconscious"},
    {Id = "hungry_a_bit", Group = "survival", DefaultCount = 4, TitleKey = "monologues.cat.hungry_a_bit", DescKey = "monologues.desc.hungry_a_bit"},
    {Id = "very_hungry", Group = "survival", DefaultCount = 3, TitleKey = "monologues.cat.very_hungry", DescKey = "monologues.desc.very_hungry"},

    {Id = "cold", Group = "environment", DefaultCount = 7, TitleKey = "monologues.cat.cold", DescKey = "monologues.desc.cold"},
    {Id = "freezing", Group = "environment", DefaultCount = 6, TitleKey = "monologues.cat.freezing", DescKey = "monologues.desc.freezing"},
    {Id = "numb", Group = "environment", DefaultCount = 6, TitleKey = "monologues.cat.numb", DescKey = "monologues.desc.numb"},
    {Id = "hot", Group = "environment", DefaultCount = 7, TitleKey = "monologues.cat.hot", DescKey = "monologues.desc.hot"},
    {Id = "heatstroke", Group = "environment", DefaultCount = 5, TitleKey = "monologues.cat.heatstroke", DescKey = "monologues.desc.heatstroke"},
    {Id = "heatvomit", Group = "environment", DefaultCount = 3, TitleKey = "monologues.cat.heatvomit", DescKey = "monologues.desc.heatvomit"},

    {Id = "slight_braindamage", Group = "brain", DefaultCount = 8, TitleKey = "monologues.cat.slight_braindamage", DescKey = "monologues.desc.slight_braindamage"},
    {Id = "braindamage", Group = "brain", DefaultCount = 11, TitleKey = "monologues.cat.braindamage", DescKey = "monologues.desc.braindamage"},

    {Id = "hypoxia", Group = "survival", DefaultCount = 8, TitleKey = "monologues.cat.hypoxia", DescKey = "monologues.desc.hypoxia"},
    {Id = "mask_clogged", Group = "survival", DefaultCount = 5, TitleKey = "monologues.cat.mask_clogged", DescKey = "monologues.desc.mask_clogged"},
    {Id = "pneumothorax", Group = "pain", DefaultCount = 3, TitleKey = "monologues.cat.pneumothorax", DescKey = "monologues.desc.pneumothorax"},
    {Id = "blood_vomit", Group = "pain", DefaultCount = 7, TitleKey = "monologues.cat.blood_vomit", DescKey = "monologues.desc.blood_vomit"},
    {Id = "neck_artery", Group = "pain", DefaultCount = 3, TitleKey = "monologues.cat.neck_artery", DescKey = "monologues.desc.neck_artery"},
    {Id = "acute_dislocation", Group = "pain", DefaultCount = 8, TitleKey = "monologues.cat.acute_dislocation", DescKey = "monologues.desc.acute_dislocation"},
    {Id = "jaw_pain", Group = "pain", DefaultCount = 1, TitleKey = "monologues.cat.jaw_pain", DescKey = "monologues.desc.jaw_pain"}
}

M.CategoryById = {}

for _, cat in ipairs(M.Categories) do
    M.CategoryById[cat.Id] = cat
end

function M.NotifyAcute(ply, category, indexOrNil, delay, notifyKey, callback, color)
    if not IsValid(ply) or not ply:IsPlayer() or not ply.Notify then
        return false
    end

    if ply:GetInfoNum("hg_showthoughts", 1) == 0 then
        return false
    end

    local cat = M.CategoryById[category]
    if not cat then
        return false
    end

    local idx = (isnumber(indexOrNil) and indexOrNil >= 1 and indexOrNil <= cat.DefaultCount) and indexOrNil or math.random(cat.DefaultCount)
    ply:Notify(M.MakeToken(category, idx), delay, notifyKey, 0, callback, color)

    return true
end

-- Developer / server-addon extension pool:
-- ExtraPhrases[categoryId][langCodeOrStar] = { "line1", ... }
M.ExtraPhrases = M.ExtraPhrases or {}

function M.RegisterPhrase(category, langOrAll, text)
    if not M.CategoryById[category] or not isstring(text) then
        return false
    end

    local trimmed = string.Trim(text)

    if trimmed == "" then
        return false
    end

    local langKey = (isstring(langOrAll) and langOrAll ~= "") and langOrAll or "*"
    M.ExtraPhrases[category] = M.ExtraPhrases[category] or {}
    M.ExtraPhrases[category][langKey] = M.ExtraPhrases[category][langKey] or {}
    table.insert(M.ExtraPhrases[category][langKey], trimmed)

    return true
end

function M.RegisterPack(packTbl)
    if not istable(packTbl) then
        return 0
    end

    local added = 0

    for category, langMap in pairs(packTbl) do
        if M.CategoryById[category] and istable(langMap) then
            for langKey, list in pairs(langMap) do
                if istable(list) then
                    for _, phrase in ipairs(list) do
                        if M.RegisterPhrase(category, langKey, phrase) then
                            added = added + 1
                        end
                    end
                elseif isstring(list) then
                    if M.RegisterPhrase(category, langKey, list) then
                        added = added + 1
                    end
                end
            end
        end
    end

    return added
end

function M.MakeToken(category, index)
    return "@mono:" .. tostring(category) .. ":" .. tostring(index or 0)
end

function M.ParseToken(str)
    if not isstring(str) or not string.StartWith(str, "@mono:") then
        return nil, nil
    end

    local cat, idxStr = string.match(str, "^@mono:([%w_]+):(%d+)$")

    if not cat or not M.CategoryById[cat] then
        return nil, nil
    end

    return cat, tonumber(idxStr)
end

local PRESERVE_CODEPOINTS = {
    [0x20] = true,   -- space
    [0x21] = true,   -- !
    [0x2C] = true,   -- ,
    [0x2D] = true,   -- -
    [0x2E] = true,   -- .
    [0x3F] = true,   -- ?
    [0x2026] = true, -- …
    [0x3001] = true, -- 、
    [0x3002] = true, -- 。
    [0xFF01] = true, -- ！
    [0xFF0C] = true, -- ，
    [0xFF1F] = true  -- ？
}

local CJK_SLURS = {"唔", "呃", "…", "嘶"}
local CYR_SLURS = {"м", "б"}
local LAT_SLURS = {"m", "b"}

function M.GarbleUTF8(text, brainLevel)
    if not isstring(text) or text == "" then
        return text
    end

    local safe = utf8.force(text)
    local chance = math.Clamp((tonumber(brainLevel) or 0.15) * 1.5, 0.2, 0.65)
    local out = {}
    local idx = 0

    for _, code in utf8.codes(safe) do
        idx = idx + 1

        if PRESERVE_CODEPOINTS[code] or math.random() > chance then
            out[idx] = utf8.char(code)
        elseif code >= 0x2E80 then
            out[idx] = CJK_SLURS[math.random(#CJK_SLURS)]
        elseif code >= 0x0400 and code <= 0x04FF then
            out[idx] = CYR_SLURS[math.random(#CYR_SLURS)]
        else
            out[idx] = LAT_SLURS[math.random(#LAT_SLURS)]
        end
    end

    return table.concat(out)
end
