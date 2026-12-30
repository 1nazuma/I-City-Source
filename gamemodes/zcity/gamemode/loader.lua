local function IncluderFunc(fileName)
    local base = string.lower(string.GetFileFromFilename(fileName) or fileName)

    if string.StartWith(base, "sv_") or base == "init.lua" then
        if SERVER then
            include(fileName)
        end
    elseif string.StartWith(base, "cl_") or base == "cl_init.lua" then
        if SERVER then
            AddCSLuaFile(fileName)
        else
            include(fileName)
        end
    elseif string.StartWith(base, "sh_") or base == "shared.lua" then
        if SERVER then
            AddCSLuaFile(fileName)
        end

        include(fileName)
    end
end

-- Files inside subdirectories load before sibling files
local function LoadFromDir(directory)
    local files, folders = file.Find(directory .. "/*", "LUA")

    if folders then
        table.sort(folders)

        for _, v in ipairs(folders) do
            LoadFromDir(directory .. "/" .. v)
        end
    end

    if files then
        table.sort(files)

        for _, v in ipairs(files) do
            if string.EndsWith(v, ".lua") then
                IncluderFunc(directory .. "/" .. v)
            end
        end
    end
end

LoadFromDir("zcity/gamemode/libraries")

zb.modesHooks = {}
zb.modes = zb.modes or {}

local function addModeHook(mode, hookName, func)
    zb.modesHooks[mode.name] = zb.modesHooks[mode.name] or {}
    zb.modesHooks[mode.name][hookName] = func

    hook.Add(hookName, "zb_modehook_" .. hookName, function(...)
        local current = zb.CROUND_MAIN or zb.CROUND or "tdm"
        local modeHooks = zb.modesHooks[current]

        if modeHooks and modeHooks[hookName] then
            local modeTable = zb.modes[current]
            local a, b, c, d, e, f = modeHooks[hookName](modeTable, ...)

            if a ~= nil then
                return a, b, c, d, e, f
            end
        end
    end)
end

local function InitMode(mode, rawModes, initialized, visiting)
    if not mode or table.IsEmpty(mode) or not mode.name then
        return
    end

    local name = mode.name

    if initialized[name] then
        return
    end

    if visiting[name] then
        ErrorNoHalt("[ZCity] Circular mode inheritance detected for mode '" .. tostring(name) .. "'!\n")

        return
    end

    visiting[name] = true

    if mode.base then
        local baseMode = rawModes[mode.base] or zb.modes[mode.base]

        if baseMode then
            if rawModes[mode.base] and not initialized[mode.base] then
                InitMode(baseMode, rawModes, initialized, visiting)
            end

            local resolvedBase = zb.modes[mode.base] or baseMode
            table.Inherit(mode, resolvedBase)

            for k, v in pairs(mode) do
                if istable(v) and istable(resolvedBase[k]) then
                    local tbl2 = {}
                    table.CopyFromTo(v, tbl2)
                    mode[k] = tbl2
                end
            end

            if mode.AfterBaseInheritance then
                mode:AfterBaseInheritance()
            end
        else
            ErrorNoHalt("[ZCity] Mode '" .. tostring(name) .. "' references missing base '" .. tostring(mode.base) .. "'!\n")
        end
    end

    local saved = zb.modes[name] and zb.modes[name].saved or {}
    zb.modes[name] = mode
    zb.modes[name].saved = saved

    if SERVER then
        if mode.SetupChances then
            mode:SetupChances()
        else
            zb.ModesChances[name] = zb.ModesChances[name] or mode.Chance
        end
    end

    for k, v2 in pairs(mode) do
        if isfunction(v2) then
            addModeHook(mode, k, v2)
        end
    end

    visiting[name] = nil
    initialized[name] = true
end

local chancesfile = "zbattle/modeschances.json"

if SERVER then
    hook.Add("ShutDown", "savechances", function()
        file.Write(chancesfile, util.TableToJSON(zb.ModesChances or {}, true))
    end)

    concommand.Add("zb_getmodeschances", function(ply)
        if not ply:IsAdmin() then return end

        ply:zChatPrint(util.TableToJSON(zb.ModesChances, true))
    end)

    concommand.Add("zb_setmodechance", function(ply, _, args)
        if not ply:IsAdmin() then return end

        local mode = args[1]
        local chance = tonumber(args[2])

        if not zb.ModesChances[mode] or not chance then return end

        zb.ModesChances[mode] = chance
    end)

    concommand.Add("zb_savemodeschances", function(ply)
        if not ply:IsAdmin() then return end

        file.Write(chancesfile, util.TableToJSON(zb.ModesChances or {}, true))
    end)
end

local function LoadModes()
    local directory = "zcity/gamemode/modes"
    local files, folders = file.Find(directory .. "/*", "LUA")

    if SERVER then
        zb.ModesChances = util.JSONToTable(file.Read(chancesfile, "DATA") or "") or {}
    end

    local rawModes = {}
    local loadOrder = {}

    if files then
        table.sort(files)

        for _, v in ipairs(files) do
            if not string.EndsWith(v, ".lua") then continue end

            MODE = {}
            IncluderFunc(directory .. "/" .. v)

            if not table.IsEmpty(MODE) and MODE.name then
                rawModes[MODE.name] = MODE
                loadOrder[#loadOrder + 1] = MODE.name
            end

            MODE = nil
        end
    end

    if folders then
        table.sort(folders)

        for _, v in ipairs(folders) do
            MODE = {}
            LoadFromDir(directory .. "/" .. v)

            if not table.IsEmpty(MODE) and MODE.name then
                rawModes[MODE.name] = MODE
                loadOrder[#loadOrder + 1] = MODE.name
            end

            MODE = nil
        end
    end

    local initialized = {}
    local visiting = {}

    for _, modeName in ipairs(loadOrder) do
        InitMode(rawModes[modeName], rawModes, initialized, visiting)
    end

    if SERVER and not file.Exists(chancesfile, "DATA") then
        file.Write(chancesfile, util.TableToJSON(zb.ModesChances, true))
    end
end

LoadModes()

print("Z-City modes loaded!")
