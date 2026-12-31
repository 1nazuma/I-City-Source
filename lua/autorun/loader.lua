hg = hg or {}
hg.Version = "Open Beta 0.75"
hg.GitHub_ReposOwner = "1nazuma"
hg.GitHub_ReposName = "I-City-Source" -- please add your real git fork!
hg.WorkshopBuild = false

local hg_loadcontent = CreateConVar("hg_loadcontent", 1, {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Toggle loading content to clients using 'resource.AddWorkshop' (need server restart to apply)")
local hg_enable_sandbox = CreateConVar("hg_enable_sandbox", 1, {FCVAR_ARCHIVE, FCVAR_NOTIFY, FCVAR_REPLICATED}, "Enable loading I-City / Homigrad systems in Sandbox gamemode")

local function IsSupportedGamemode()
    local gm = engine.ActiveGamemode()

    if gm == "zcity" then
        return true
    end

    if gm == "sandbox" and hg_enable_sandbox:GetBool() then
        return true
    end

    return false
end

if not IsSupportedGamemode() then
    return
end

if hg._icity_bootstrapped and not hg._initpost_loaded then
    return
end

hg._icity_bootstrapped = true

if SERVER and hg_loadcontent:GetBool() then
    resource.AddWorkshop("3657897364") -- main content addon
    resource.AddWorkshop("3257937532") -- distac content
end

local sides = {
    ["sv_"] = "sv_",
    ["sh_"] = "sh_",
    ["cl_"] = "cl_",
    ["_sv"] = "sv_",
    ["_sh"] = "sh_",
    ["_cl"] = "cl_",
}

local function GetFileSide(fileName)
    local fileSide = string.lower(string.Left(fileName, 3))
    local fileSide2 = string.lower(string.Right(string.sub(fileName, 1, -5), 3))

    return sides[fileSide] or sides[fileSide2]
end

local function AddFile(fileName, dir)
    local side = GetFileSide(fileName)
    local fullPath = dir .. fileName

    if side == "sv_" then
        if SERVER then
            include(fullPath)
        end
    elseif side == "cl_" then
        if SERVER then
            AddCSLuaFile(fullPath)
        else
            include(fullPath)
        end
    else
        if SERVER then
            AddCSLuaFile(fullPath)
        end

        include(fullPath)
    end
end

local function PreRegisterCSFiles(dir)
    if not SERVER then
        return
    end

    dir = dir .. "/"
    local files, directories = file.Find(dir .. "*", "LUA")

    if files then
        table.sort(files)

        for _, v in ipairs(files) do
            if not string.EndsWith(v, ".lua") then continue end

            local side = GetFileSide(v)
            if side ~= "sv_" then
                AddCSLuaFile(dir .. v)
            end
        end
    end

    if directories then
        table.sort(directories)

        for _, v in ipairs(directories) do
            PreRegisterCSFiles(dir .. v)
        end
    end
end

local function IncludeDir(dir)
    dir = dir .. "/"
    local files, directories = file.Find(dir .. "*", "LUA")

    if files then
        table.sort(files)

        for _, v in ipairs(files) do
            if string.EndsWith(v, ".lua") then
                AddFile(v, dir)
            end
        end
    end

    if directories then
        table.sort(directories)

        for _, v in ipairs(directories) do
            IncludeDir(dir .. v)
        end
    end
end

local function Run()
    local time = SysTime()
    print("Loading zcity...")
    hg.loaded = false

    AddFile("sh_lang.lua", "homigrad/lang/")
    AddFile("en.lua", "homigrad/lang/")
    AddFile("zh_cn.lua", "homigrad/lang/")
    AddFile("ru.lua", "homigrad/lang/")
    AddFile("weps_en.lua", "homigrad/lang/")
    AddFile("weps_zh_cn.lua", "homigrad/lang/")
    AddFile("weps_ru.lua", "homigrad/lang/")
    AddFile("monologues_en.lua", "homigrad/lang/")
    AddFile("monologues_zh_cn.lua", "homigrad/lang/")
    AddFile("monologues_ru.lua", "homigrad/lang/")

    -- Load core Derma skin, atlases, and ZFrame base panel before homigrad & early net handlers
    AddFile("cl_derma_skin.lua", "initpost/")
    AddFile("cl_atlases.lua", "initpost/")
    AddFile("cl_frame.lua", "initpost/menu-n-derma/derma/")

    IncludeDir("homigrad")

    AddFile("cl_menu_options.lua", "initpost/menu-n-derma/derma/")
    AddFile("cl_menu_panel.lua", "initpost/menu-n-derma/derma/")

    hg.loaded = true
    print("Loaded zcity, " .. tostring(math.Round(SysTime() - time, 5)) .. " seconds needed")
    hook.Run("HomigradRun")
end

hook.Add("Initialize", "~zz_ICity_InitSentinel", function()
    hg._initialize_completed = true
end)

local function RescueSkippedInitializeHooks()
    if hg._initialize_completed then
        return
    end

    hg._initialize_completed = true

    local hookTbl = hook.GetTable and hook.GetTable()
    local initHooks = hookTbl and hookTbl["Initialize"]

    if not istable(initHooks) then
        return
    end

    local rescued = false

    for name, fn in pairs(initHooks) do
        if isstring(name) and isfunction(fn) then
            if string.StartWith(name, "ZCity_")
                or string.StartWith(name, "init-")
                or string.StartWith(name, "Init")
                or string.StartWith(name, "ZB_")
                or name == "SetupPixVis"
                or name == "LoadMapPoints" then
                local ok, err = pcall(fn)

                if not ok then
                    ErrorNoHalt("[I-City] Initialize rescue error in '" .. name .. "': " .. tostring(err) .. "\n")
                else
                    rescued = true
                end
            end
        end
    end

    if CLIENT and rescued and IsValid(g_SpawnMenu) and not g_SpawnMenu:IsVisible() then
        RunConsoleCommand("spawnmenu_reload")
    end
end

local function RunInitPost(force)
    RescueSkippedInitializeHooks()

    if hg._initpost_ran and not force then
        return
    end

    hg._initpost_ran = true
    hg._initpost_loaded = true
    print("Loading initpost...")
    AddFile("sh_initpost.lua", "initpost/")
    AddFile("sv_initpost.lua", "initpost/")
end

-- Register client initpost & lang files before clients connect instead of waiting
PreRegisterCSFiles("homigrad/lang")
PreRegisterCSFiles("initpost")

hook.Add("InitPostEntity", "!AA_ICity_InitPost", function()
    RunInitPost(false)
end)

Run()

if CLIENT then
    hook.Add("Think", "!AA_ICity_InitPostFallback", function()
        if not IsValid(LocalPlayer()) then
            return
        end

        hook.Remove("Think", "!AA_ICity_InitPostFallback")
        RunInitPost(false)
    end)
end

if hg._initpost_loaded then
    RunInitPost(true)
end

if SERVER and engine.ActiveGamemode() == "zcity" then
    timer.Simple(5, function()
        if not istable(ulx) then
            MsgC(Color(255, 165, 0), "NOTICE: ULX & ULib not detected; falling back to native ban/admin checks where supported.\n")
        end
    end)
end
