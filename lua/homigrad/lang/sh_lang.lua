hg = hg or {}

if hg.Lang and hg.Lang.Initialized then
    return
end

hg.Lang = hg.Lang or {}
hg.Lang.Initialized = true
hg.Lang.Phrases = hg.Lang.Phrases or {
    en = {},
    ["zh-CN"] = {},
    ru = {}
}
hg.Lang.ReverseRaw = hg.Lang.ReverseRaw or {}
hg.Lang.EngineSyncKeys = hg.Lang.EngineSyncKeys or {}
hg.Lang._loadedDicts = hg.Lang._loadedDicts or {}
hg.Lang.Choices = {
    {"auto", "lang.auto"},
    {"en", "English"},
    {"zh-CN", "简体中文"},
    {"ru", "Русский"}
}

local MSG_CHAT = 1
local MSG_CENTER = 2
local MSG_NOTIFY = 3

local SUPPORTED_LANGS = {
    en = "en",
    ["zh-cn"] = "zh-CN",
    zh_cn = "zh-CN",
    ["zh-tw"] = "zh-CN",
    zh = "zh-CN",
    ru = "ru"
}

local ICON_FONTS = {
    fontello = true,
    marlett = true,
    csd = true,
    hl2mp = true,
    halflife2 = true,
    hl2cross = true
}

local CJK_REMAP_FONTS = {
    bahnschrift = true,
    coolvetica = true,
    roboto = true,
    ["roboto light"] = true,
    ethnocentric = true,
    ["who asks satan"] = true,
    ["ari-w9500"] = true,
    arial = true,
    budgetlabel = true,
    defaultfixeddropshadow = true
}

local cv_hg_language

if CLIENT then
    cv_hg_language = ConVarExists("hg_language") and GetConVar("hg_language") or CreateClientConVar("hg_language", "auto", true, false, "Interface language (auto, en, zh-CN, ru)")
end

local function ResolveLanguage()
    if SERVER then
        return "en"
    end

    local raw = cv_hg_language and string.lower(string.Trim(cv_hg_language:GetString())) or "auto"

    if raw ~= "" and raw ~= "auto" then
        return SUPPORTED_LANGS[raw] or "en"
    end

    local gmodLang = GetConVar("gmod_language")
    local code = gmodLang and string.lower(string.Trim(gmodLang:GetString())) or ""

    if string.StartWith(code, "zh") then
        return "zh-CN"
    end

    if string.StartWith(code, "ru") then
        return "ru"
    end

    return "en"
end

local active_lang = ResolveLanguage()

function hg.Lang.GetActive()
    return active_lang
end

function hg.Lang.Register(langCode, entries)
    if not isstring(langCode) or not istable(entries) then return end

    local target = hg.Lang.Phrases[langCode]

    if not target then
        target = {}
        hg.Lang.Phrases[langCode] = target
    end

    local recordReverse = (langCode == "en" or langCode == "ru")

    for k, v in pairs(entries) do
        target[k] = v

        if recordReverse and isstring(v) and v ~= "" then
            if not string.find(v, "{1}", 1, true) and not string.find(v, "%", 1, true) then
                hg.Lang.ReverseRaw[v] = k
            end
        end
    end
end

function hg.Lang.RegisterEngineKeys(keys)
    if not istable(keys) then return end

    for k, v in pairs(keys) do
        if isstring(k) and isstring(v) then
            hg.Lang.EngineSyncKeys[k] = v
        elseif isstring(v) then
            hg.Lang.EngineSyncKeys[v] = v
        end
    end
end

function hg.Lang.Format(template, ...)
    if not isstring(template) then
        return tostring(template or "")
    end

    local argc = select("#", ...)

    if argc == 0 then
        return template
    end

    if string.find(template, "{%d+}") then
        local args = {...}

        return (string.gsub(template, "{(%d+)}", function(idx)
            local n = tonumber(idx)
            local val = n and args[n]

            if val == nil then
                return ""
            end

            return tostring(val)
        end))
    end

    if string.find(template, "%", 1, true) then
        local ok, res = pcall(string.format, template, ...)

        if ok then
            return res
        end
    end

    return template
end

function hg.Lang.Get(key, ...)
    if not isstring(key) then
        return tostring(key or "")
    end

    local langTbl = hg.Lang.Phrases[active_lang]
    local raw = (langTbl and langTbl[key]) or hg.Lang.Phrases.en[key] or key

    if select("#", ...) == 0 then
        return raw
    end

    return hg.Lang.Format(raw, ...)
end

function hg.Lang.Exists(key)
    if not isstring(key) then
        return false
    end

    local langTbl = hg.Lang.Phrases[active_lang]

    return (hg.Lang.Phrases.en[key] ~= nil) or (langTbl and langTbl[key] ~= nil) or false
end

function hg.Lang.TranslateRaw(text)
    if not isstring(text) or text == "" then
        return text
    end

    local key = hg.Lang.ReverseRaw[text]

    if key then
        return hg.Lang.Get(key)
    end

    return text
end

hg.L = hg.Lang.Get

if CLIENT then
    hg._oldSurfaceCreateFont = hg._oldSurfaceCreateFont or surface.CreateFont
    hg.Lang.FontRegistry = hg.Lang.FontRegistry or {}

    local function BuildResolvedFontData(origFont, baseData)
        local copy = table.Copy(baseData)
        copy._hgOrigFont = nil

        local lowerFont = string.lower(tostring(origFont or ""))

        if ICON_FONTS[lowerFont] then
            return copy
        end

        copy.extended = true

        local cvar = GetConVar("hg_font")
        local customFont = cvar and string.Trim(cvar:GetString()) or ""
        local hasCustomFont = customFont ~= "" and string.lower(customFont) ~= "bahnschrift"

        if active_lang == "zh-CN" then
            if hasCustomFont and lowerFont == "bahnschrift" then
                copy.font = customFont
            elseif CJK_REMAP_FONTS[lowerFont] then
                copy.font = "Microsoft YaHei"
            else
                copy.font = origFont
            end
        else
            if hasCustomFont and lowerFont == "bahnschrift" then
                copy.font = customFont
            else
                copy.font = origFont
            end
        end

        return copy
    end

    surface.CreateFont = function(name, fontData)
        if isstring(name) and istable(fontData) then
            local origFont = fontData._hgOrigFont or fontData.font
            local saved = table.Copy(fontData)
            saved._hgOrigFont = origFont
            hg.Lang.FontRegistry[name] = {
                origFont = origFont,
                data = saved
            }

            return hg._oldSurfaceCreateFont(name, BuildResolvedFontData(origFont, fontData))
        end

        return hg._oldSurfaceCreateFont(name, fontData)
    end

    function hg.Lang.RebuildAllFonts()
        for name, entry in pairs(hg.Lang.FontRegistry) do
            hg._oldSurfaceCreateFont(name, BuildResolvedFontData(entry.origFont, entry.data))
        end
    end

    function hg.Lang.GetItemName(classOrKey)
        if not isstring(classOrKey) or classOrKey == "" then
            return tostring(classOrKey or "")
        end

        if hg.Lang.Exists("wep." .. classOrKey .. ".name") then
            return hg.Lang.Get("wep." .. classOrKey .. ".name")
        end

        if hg.Lang.Exists("att." .. classOrKey) then
            return hg.Lang.Get("att." .. classOrKey)
        end

        if hg.Lang.Exists("armor." .. classOrKey) then
            return hg.Lang.Get("armor." .. classOrKey)
        end

        if hg.Lang.Exists("ammo." .. classOrKey) then
            return hg.Lang.Get("ammo." .. classOrKey)
        end

        if string.StartWith(classOrKey, "ent_att_") then
            local k = string.sub(classOrKey, 9)

            if hg.Lang.Exists("att." .. k) then
                return hg.Lang.Get("att." .. k)
            end
        elseif string.StartWith(classOrKey, "ent_armor_") then
            local k = string.sub(classOrKey, 11)

            if hg.Lang.Exists("armor." .. k) then
                return hg.Lang.Get("armor." .. k)
            end
        elseif string.StartWith(classOrKey, "ent_ammo_") then
            local k = string.sub(classOrKey, 10)

            if hg.Lang.Exists("ammo." .. k) then
                return hg.Lang.Get("ammo." .. k)
            end
        end

        local mappedAmmoKey = hg.Lang.AmmoNameMap and hg.Lang.AmmoNameMap[classOrKey]

        if mappedAmmoKey and hg.Lang.Exists(mappedAmmoKey) then
            return hg.Lang.Get(mappedAmmoKey)
        end

        return language.GetPhrase(classOrKey)
    end

    function hg.Lang.SyncWeaponsAndItems(isLiveSwitch)
        if not language or not language.Add then return end

        hg.Lang.AmmoNameMap = hg.Lang.AmmoNameMap or {}

        local spawnableEnts = list.GetForEdit and list.GetForEdit("SpawnableEntities") or nil
        local catIcons = list.Get and list.Get("ContentCategoryIcons") or nil

        local function SyncCategoryIcon(origCat, locCat)
            if not isstring(origCat) or not isstring(locCat) or origCat == locCat then return end

            local icon = catIcons and catIcons[origCat]

            if isstring(icon) and icon ~= "" then
                list.Set("ContentCategoryIcons", locCat, icon)
            end
        end

        local function SyncSpawnableEnt(entClass, sentTbl, locName)
            if not sentTbl then return end

            sentTbl._hgOrigCategory = sentTbl._hgOrigCategory or sentTbl.Category
            local origCat = sentTbl._hgOrigCategory
            local locCat = (isstring(origCat) and hg.Lang.Exists("wepcat." .. origCat)) and hg.Lang.Get("wepcat." .. origCat) or nil

            if locName then
                sentTbl.PrintName = locName
            end

            if locCat then
                sentTbl.Category = locCat
                SyncCategoryIcon(origCat, locCat)
            end

            local listEntry = spawnableEnts and spawnableEnts[entClass]

            if istable(listEntry) then
                if locName then
                    listEntry.PrintName = locName
                end

                if locCat then
                    listEntry.Category = locCat
                end
            end
        end

        -- Sync registered SWEPs
        if weapons and weapons.GetList then
            for _, wep in ipairs(weapons.GetList()) do
                local cls = wep and wep.ClassName
                if not cls then continue end

                local stored = weapons.GetStored(cls) or wep
                stored._hgOrigPrintName = stored._hgOrigPrintName or stored.PrintName
                stored._hgOrigCategory = stored._hgOrigCategory or stored.Category

                if hg.Lang.Exists("wep." .. cls .. ".name") then
                    local loc = hg.Lang.Get("wep." .. cls .. ".name")
                    language.Add(cls, loc)
                    stored.PrintName = loc
                end

                if stored._hgOrigCategory and hg.Lang.Exists("wepcat." .. stored._hgOrigCategory) then
                    stored.Category = hg.Lang.Get("wepcat." .. stored._hgOrigCategory)
                    SyncCategoryIcon(stored._hgOrigCategory, stored.Category)
                end
            end
        end

        -- Invalidate held weapon info markups and update PrintName
        local ply = LocalPlayer()

        if IsValid(ply) and ply.GetWeapons then
            for _, wep in ipairs(ply:GetWeapons()) do
                if not IsValid(wep) then continue end

                local cls = wep:GetClass()
                wep.InfoMarkup = nil
                wep._infoMarkupLang = nil
                wep._infoMarkupUses = nil

                if hg.Lang.Exists("wep." .. cls .. ".name") then
                    wep.PrintName = hg.Lang.Get("wep." .. cls .. ".name")
                end
            end
        end

        -- Sync Attachments
        if hg.attachments and scripted_ents and scripted_ents.GetStored then
            for _, attList in pairs(hg.attachments) do
                if not istable(attList) then continue end

                for attKey in pairs(attList) do
                    local loc = hg.Lang.Exists("att." .. attKey) and hg.Lang.Get("att." .. attKey) or nil

                    if loc then
                        language.Add(attKey, loc)
                    end

                    local sent = scripted_ents.GetStored("ent_att_" .. attKey)
                    SyncSpawnableEnt("ent_att_" .. attKey, sent and sent.t, loc)
                end
            end
        end

        -- Sync Armors
        if hg.armor and scripted_ents and scripted_ents.GetStored then
            for _, armorList in pairs(hg.armor) do
                if not istable(armorList) then continue end

                for armorKey in pairs(armorList) do
                    local loc = hg.Lang.Exists("armor." .. armorKey) and hg.Lang.Get("armor." .. armorKey) or nil

                    if loc then
                        language.Add(armorKey, loc)
                    end

                    local sent = scripted_ents.GetStored("ent_armor_" .. armorKey)
                    SyncSpawnableEnt("ent_armor_" .. armorKey, sent and sent.t, loc)
                end
            end
        end

        -- Sync Ammo Types
        if hg.ammotypes and scripted_ents and scripted_ents.GetStored then
            for ammoKey, tbl in pairs(hg.ammotypes) do
                if not istable(tbl) or not isstring(tbl.name) then continue end

                hg.Lang.AmmoNameMap[tbl.name] = "ammo." .. ammoKey
                local loc = hg.Lang.Exists("ammo." .. ammoKey) and hg.Lang.Get("ammo." .. ammoKey) or nil

                if loc then
                    language.Add(tbl.name .. "_ammo", loc)
                    language.Add(tbl.name, loc)
                end

                local sent = scripted_ents.GetStored("ent_ammo_" .. ammoKey)
                SyncSpawnableEnt("ent_ammo_" .. ammoKey, sent and sent.t, loc)
            end
        end

        if isLiveSwitch and IsValid(g_SpawnMenu) then
            timer.Create("HG_Lang_SpawnMenuReload", 0.15, 1, function()
                if IsValid(g_SpawnMenu) then
                    RunConsoleCommand("spawnmenu_reload")
                end
            end)
        end
    end

    function hg.Lang.SyncEnginePhrases(isLiveSwitch)
        if not language or not language.Add then return end

        for engineKey, langKey in pairs(hg.Lang.EngineSyncKeys) do
            language.Add(engineKey, hg.Lang.Get(langKey))
        end

        hg.Lang.SyncWeaponsAndItems(isLiveSwitch == true)
    end

    function hg.Lang.Refresh()
        local newLang = ResolveLanguage()
        active_lang = newLang

        hg.Lang.RebuildAllFonts()
        hg.Lang.SyncEnginePhrases(true)
        hook.Run("HG_LanguageChanged", newLang)
    end

    cvars.AddChangeCallback("hg_language", function()
        hg.Lang.Refresh()
    end, "HG_Lang_Watcher")

    cvars.AddChangeCallback("gmod_language", function()
        hg.Lang.Refresh()
    end, "HG_Lang_GModWatcher")

    hook.Add("InitPostEntity", "HG_Lang_InitPost", function()
        if ConVarExists("hg_font") then
            cvars.AddChangeCallback("hg_font", function()
                hg.Lang.RebuildAllFonts()
            end, "HG_Lang_FontWatcher")
        end

        timer.Simple(0, function()
            if ConVarExists("hg_font") then
                cvars.RemoveChangeCallback("hg_font", "HG_Lang_FontWatcher")
                cvars.AddChangeCallback("hg_font", function()
                    hg.Lang.RebuildAllFonts()
                end, "HG_Lang_FontWatcher")
            end

            hg.Lang.RebuildAllFonts()
            hg.Lang.SyncEnginePhrases()
        end)
    end)

    net.Receive("HG_LangMsg", function()
        local msgType = net.ReadUInt(3)
        local hasClr = net.ReadBool()
        local clr = hasClr and net.ReadColor(true) or nil
        local showTimer = msgType == MSG_NOTIFY and net.ReadFloat() or nil
        local key = net.ReadString()
        local argc = net.ReadUInt(4)
        local args = {}

        for i = 1, argc do
            args[i] = net.ReadString()
        end

        local text = hg.Lang.Get(key, unpack(args, 1, argc))

        if msgType == MSG_CHAT then
            if hasClr then
                chat.AddText(clr, text)
            else
                chat.AddText(color_white, text)
            end
        elseif msgType == MSG_CENTER then
            local ply = LocalPlayer()

            if IsValid(ply) then
                ply:PrintMessage(HUD_PRINTCENTER, text)
            end
        elseif msgType == MSG_NOTIFY then
            if hg.CreateNotification then
                hg.CreateNotification(text, showTimer, clr)
            else
                chat.AddText(clr or color_white, text)
            end
        end
    end)
else
    util.AddNetworkString("HG_LangMsg")

    local function WriteAndSend(targets, msgType, clr, showTimer, key, ...)
        local argc = math.min(select("#", ...), 8)
        local hasClr = IsColor(clr)

        net.Start("HG_LangMsg")
        net.WriteUInt(msgType, 3)
        net.WriteBool(hasClr)

        if hasClr then
            net.WriteColor(Color(clr.r, clr.g, clr.b, clr.a or 255), true)
        end

        if msgType == MSG_NOTIFY then
            net.WriteFloat(tonumber(showTimer) or 3)
        end

        net.WriteString(tostring(key or ""))
        net.WriteUInt(argc, 4)

        for i = 1, argc do
            net.WriteString(tostring(select(i, ...) or ""))
        end

        if targets == nil then
            net.Broadcast()
        else
            net.Send(targets)
        end
    end

    function hg.Lang.SendChat(targets, key, ...)
        WriteAndSend(targets, MSG_CHAT, nil, nil, key, ...)
    end

    function hg.Lang.SendChatColored(targets, clr, key, ...)
        WriteAndSend(targets, MSG_CHAT, clr, nil, key, ...)
    end

    function hg.Lang.SendCenter(targets, key, ...)
        WriteAndSend(targets, MSG_CENTER, nil, nil, key, ...)
    end

    function hg.Lang.SendNotify(targets, key, showTimer, clr, ...)
        WriteAndSend(targets, MSG_NOTIFY, clr, showTimer, key, ...)
    end
end
