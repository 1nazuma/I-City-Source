if not CLIENT then
    return
end

hg = hg or {}
hg.Monologues = hg.Monologues or {}

local M = hg.Monologues

local VALID_MODES = {
    mix = true,
    replace = true,
    official = true
}

local function SanitizePhrase(raw)
    if not isstring(raw) then
        return nil
    end

    local cleaned = string.Trim(string.gsub(raw, "[\r\n\t]+", " "))

    if cleaned == "" then
        return nil
    end

    cleaned = utf8.force(cleaned)

    local len = utf8.len(cleaned) or #cleaned

    if len > M.MAX_PHRASE_LEN then
        cleaned = utf8.sub(cleaned, 1, M.MAX_PHRASE_LEN)
    end

    return cleaned
end

local function CreateDefaultConfig()
    return {
        version = M.VERSION,
        mode = "mix",
        categories = {}
    }
end

function M.Save()
    if not M.Config then
        return
    end

    local json = util.TableToJSON(M.Config, true)

    if isstring(json) then
        file.Write(M.DATA_PATH, json)
    end
end

function M.Load()
    local cfg = CreateDefaultConfig()

    if file.Exists(M.DATA_PATH, "DATA") then
        local raw = file.Read(M.DATA_PATH, "DATA")
        local decoded = isstring(raw) and util.JSONToTable(raw) or nil

        if istable(decoded) then
            if isstring(decoded.mode) and VALID_MODES[decoded.mode] then
                cfg.mode = decoded.mode
            end

            if istable(decoded.categories) then
                for catId, list in pairs(decoded.categories) do
                    if M.CategoryById[catId] and istable(list) then
                        local cleanList = {}

                        for _, phrase in ipairs(list) do
                            if #cleanList >= M.MAX_PHRASES_PER_CAT then
                                break
                            end

                            local sanitized = SanitizePhrase(phrase)

                            if sanitized then
                                cleanList[#cleanList + 1] = sanitized
                            end
                        end

                        if #cleanList > 0 then
                            cfg.categories[catId] = cleanList
                        end
                    end
                end
            end
        end
    end

    M.Config = cfg
end

function M.SetMode(mode)
    if not VALID_MODES[mode] then
        return false
    end

    M.Config = M.Config or CreateDefaultConfig()
    M.Config.mode = mode
    M.Save()

    return true
end

function M.GetMode()
    return (M.Config and M.Config.mode) or "mix"
end

function M.GetCustomList(catId)
    if not M.Config or not M.Config.categories then
        return {}
    end

    return M.Config.categories[catId] or {}
end

function M.AddCustomPhrase(catId, rawText)
    if not M.CategoryById[catId] then
        return false, "monologues.err.invalid_cat"
    end

    local phrase = SanitizePhrase(rawText)

    if not phrase then
        return false, "monologues.err.empty"
    end

    M.Config = M.Config or CreateDefaultConfig()
    M.Config.categories[catId] = M.Config.categories[catId] or {}
    local list = M.Config.categories[catId]

    if #list >= M.MAX_PHRASES_PER_CAT then
        return false, "monologues.err.limit"
    end

    list[#list + 1] = phrase
    M.Save()

    return true, phrase
end

function M.RemoveCustomPhrase(catId, index)
    if not M.Config or not M.Config.categories[catId] then
        return false
    end

    local list = M.Config.categories[catId]

    if not list[index] then
        return false
    end

    table.remove(list, index)

    if #list == 0 then
        M.Config.categories[catId] = nil
    end

    M.Save()

    return true
end

function M.ClearCategory(catId)
    if not M.Config or not M.Config.categories then
        return
    end

    M.Config.categories[catId] = nil
    M.Save()
end

function M.GetOfficialExamples(catId)
    local cat = M.CategoryById[catId]

    if not cat then
        return {}
    end

    local out = {}

    for i = 1, cat.DefaultCount do
        local key = "mono." .. catId .. "." .. tostring(i)

        if hg.Lang and hg.Lang.Exists(key) then
            out[#out + 1] = hg.Lang.Get(key)
        end
    end

    return out
end

function M.GetExtraPhrases(catId)
    local pool = M.ExtraPhrases[catId]

    if not pool then
        return {}
    end

    local out = {}
    local lang = (hg.Lang and hg.Lang.GetActive()) or "en"

    if istable(pool["*"]) then
        for _, p in ipairs(pool["*"]) do
            out[#out + 1] = p
        end
    end

    if istable(pool[lang]) then
        for _, p in ipairs(pool[lang]) do
            out[#out + 1] = p
        end
    end

    return out
end

function M.PickPhrase(catId, preferredIndex)
    local cat = M.CategoryById[catId]

    if not cat then
        return ""
    end

    local mode = M.GetMode()
    local custom = M.GetCustomList(catId)
    local extra = M.GetExtraPhrases(catId)

    if mode == "replace" and #custom > 0 then
        return custom[math.random(#custom)]
    end

    local official = {}

    for i = 1, cat.DefaultCount do
        local key = "mono." .. catId .. "." .. tostring(i)

        if hg.Lang and hg.Lang.Exists(key) then
            official[#official + 1] = hg.Lang.Get(key)
        end
    end

    for _, p in ipairs(extra) do
        official[#official + 1] = p
    end

    if mode == "mix" and #custom > 0 then
        local total = #official + #custom
        local pick = math.random(total)

        if pick <= #custom then
            return custom[pick]
        end

        return official[pick - #custom]
    end

    if preferredIndex and preferredIndex >= 1 and preferredIndex <= cat.DefaultCount then
        local key = "mono." .. catId .. "." .. tostring(preferredIndex)

        if hg.Lang and hg.Lang.Exists(key) then
            return hg.Lang.Get(key)
        end
    end

    if #official > 0 then
        return official[math.random(#official)]
    end

    return ""
end

function M.ResolveIncoming(rawMsg)
    if not isstring(rawMsg) or rawMsg == "" then
        return rawMsg, nil
    end

    local catId, idx = M.ParseToken(rawMsg)

    if not catId then
        local translated = (hg.Lang and hg.Lang.TranslateRaw(rawMsg)) or rawMsg

        return translated, nil
    end

    local resolved = M.PickPhrase(catId, idx)

    return resolved, catId
end

function M.ExportJSON()
    M.Config = M.Config or CreateDefaultConfig()

    return util.TableToJSON({
        version = M.VERSION,
        mode = M.Config.mode,
        categories = M.Config.categories
    }, true)
end

function M.ImportJSON(jsonStr, mergeMode)
    if not isstring(jsonStr) or string.Trim(jsonStr) == "" then
        return false, "monologues.err.bad_json"
    end

    local decoded = util.JSONToTable(jsonStr)

    if not istable(decoded) or not istable(decoded.categories) then
        return false, "monologues.err.bad_json"
    end

    M.Config = M.Config or CreateDefaultConfig()

    if not mergeMode then
        M.Config.categories = {}
    end

    if isstring(decoded.mode) and VALID_MODES[decoded.mode] then
        M.Config.mode = decoded.mode
    end

    local importedCount = 0

    for catId, list in pairs(decoded.categories) do
        if M.CategoryById[catId] and istable(list) then
            M.Config.categories[catId] = M.Config.categories[catId] or {}
            local dst = M.Config.categories[catId]
            local existing = {}

            for _, s in ipairs(dst) do
                existing[s] = true
            end

            for _, rawPhrase in ipairs(list) do
                if #dst >= M.MAX_PHRASES_PER_CAT then
                    break
                end

                local clean = SanitizePhrase(rawPhrase)

                if clean and not existing[clean] then
                    dst[#dst + 1] = clean
                    existing[clean] = true
                    importedCount = importedCount + 1
                end
            end

            if #dst == 0 then
                M.Config.categories[catId] = nil
            end
        end
    end

    M.Save()

    return true, importedCount
end

M.Load()
