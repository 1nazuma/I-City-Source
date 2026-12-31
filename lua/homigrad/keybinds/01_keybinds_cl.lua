if not CLIENT then
    return
end

hg = hg or {}
hg.Keybinds = hg.Keybinds or {}

local K = hg.Keybinds

local band = bit.band
local bor = bit.bor
local bnot = bit.bnot

K.IsCapturingKey = false

K.State = K.State or {
    Version = 1,
    ActivePresetId = "zcity_default",
    NextCustomIndex = 1,
    CustomPresets = {}
}

local activePreset = K.BuiltinPresets["zcity_default"]
local isPassive = true
local activeBinds = {}
local activeModes = {}
local keyToActionId = {}
local managedEngineBinds = {}
local wasDown = {}
local bitWasDown = {}
local toggledBits = {}
local activeHolds = {}
local activeRadialHold = false
local engineBitKeyCache = {}
local nextEngineBitRefresh = 0
local wasInputBlocked = true

local SPECIAL_KEY_NAMES = {
    [MOUSE_MIDDLE or 109] = "MOUSE3",
    [MOUSE_4 or 110] = "MOUSE4",
    [MOUSE_5 or 111] = "MOUSE5",
    [MOUSE_RIGHT or 108] = "RMB",
    [KEY_LBRACKET or 53] = "[",
    [KEY_RBRACKET or 54] = "]",
    [KEY_COMMA or 58] = ",",
    [KEY_PERIOD or 59] = ".",
    [KEY_MINUS or 62] = "-",
    [KEY_EQUAL or 63] = "=",
    [KEY_SEMICOLON or 55] = ";",
    [KEY_APOSTROPHE or 56] = "'",
    [KEY_SLASH or 60] = "/",
    [KEY_BACKSLASH or 61] = "\\",
    [KEY_BACKQUOTE or 57] = "`"
}

local function L(key, fallback)
    if hg.Lang and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end

    return fallback or key
end

local function SanitizeText(raw, maxLen)
    if not isstring(raw) then
        return ""
    end

    local cleaned = string.Trim(string.gsub(raw, "[%c]", " "))
    local limit = maxLen or K.MaxNameLength

    if utf8 and utf8.len and utf8.sub then
        local len = utf8.len(cleaned)
        if len and len > limit then
            cleaned = utf8.sub(cleaned, 1, limit)
        end
    elseif #cleaned > limit then
        cleaned = string.sub(cleaned, 1, limit)
    end

    return cleaned
end

local function SanitizeBindsTable(rawBinds)
    local out = {}
    local usedKeys = {}

    for _, act in ipairs(K.Actions) do
        out[act.Id] = 0
    end

    if not istable(rawBinds) then
        return out
    end

    for _, act in ipairs(K.Actions) do
        local rawVal = rawBinds[act.Id]
        local code = 0

        if istable(rawVal) then
            if isstring(rawVal.KeyName) and rawVal.KeyName ~= "" then
                code = input.GetKeyCode(rawVal.KeyName) or 0
            end

            if (not code or code <= 0) and isnumber(rawVal.Code) then
                code = math.floor(rawVal.Code)
            end
        elseif isnumber(rawVal) then
            code = math.floor(rawVal)
        elseif isstring(rawVal) and rawVal ~= "" then
            code = input.GetKeyCode(rawVal) or 0
        end

        if code > 0 and K.IsValidButtonCode(code) and not usedKeys[code] then
            out[act.Id] = code
            usedKeys[code] = true
        end
    end

    return out
end

local function FindCustomPresetById(presetId)
    for idx, preset in ipairs(K.State.CustomPresets) do
        if preset.Id == presetId then
            return preset, idx
        end
    end

    return nil, nil
end

local function FindPresetById(presetId)
    if K.BuiltinPresets[presetId] then
        return K.BuiltinPresets[presetId]
    end

    local custom = FindCustomPresetById(presetId)
    return custom
end

local function SanitizeModesTable(rawModes)
    local out = {}
    if not istable(rawModes) then
        return out
    end

    for _, act in ipairs(K.Actions) do
        if act.SupportsMode then
            local m = rawModes[act.Id]
            if m == "hold" or m == "toggle" then
                out[act.Id] = m
            end
        end
    end

    return out
end

function K.GetActionMode(actionId, presetId)
    local act = K.ActionById[actionId]
    if not act or not act.SupportsMode then
        return "hold"
    end

    local target = FindPresetById(presetId or K.GetActivePresetId()) or activePreset
    local saved = target and target.Modes and target.Modes[actionId]
    if saved == "hold" or saved == "toggle" then
        return saved
    end

    return act.DefaultMode or "hold"
end

local function ReleaseAllHolds()
    for actionId in pairs(activeHolds) do
        local act = K.ActionById[actionId]
        if act and act.CmdUp then
            RunConsoleCommand(act.CmdUp)
        end

        activeHolds[actionId] = nil
    end

    table.Empty(wasDown)
    table.Empty(bitWasDown)
    table.Empty(toggledBits)
    activeRadialHold = false
end

local function RefreshEngineBitKeyCache(force)
    local now = RealTime()
    if not force and now < nextEngineBitRefresh then
        return
    end

    nextEngineBitRefresh = now + 2
    table.Empty(engineBitKeyCache)

    for _, act in ipairs(K.BitActions) do
        if act.EngineBind then
            local boundName = input.LookupBinding(act.EngineBind, true)
            if isstring(boundName) and boundName ~= "" then
                local code = input.GetKeyCode(boundName)
                if isnumber(code) and code > 0 then
                    engineBitKeyCache[act.Id] = code
                end
            end
        end
    end
end

local function CanProcessInput()
    if isPassive then
        return false
    end

    if K.IsCapturingKey then
        return false
    end

    if gui.IsGameUIVisible() or gui.IsConsoleVisible() then
        return false
    end

    if IsValid(vgui.GetKeyboardFocus()) then
        return false
    end

    return true
end

function K.SaveData()
    local payload = {
        Version = 1,
        ActivePresetId = K.State.ActivePresetId,
        NextCustomIndex = K.State.NextCustomIndex,
        CustomPresets = K.State.CustomPresets
    }

    local json = util.TableToJSON(payload, false)
    if isstring(json) then
        file.Write(K.DataFile, json)
    end
end

function K.RebuildRuntimeCache()
    if next(activeHolds) then
        ReleaseAllHolds()
    end

    table.Empty(wasDown)
    table.Empty(bitWasDown)
    table.Empty(toggledBits)
    activeRadialHold = false
    table.Empty(activeBinds)
    table.Empty(activeModes)
    table.Empty(keyToActionId)
    table.Empty(managedEngineBinds)

    local found = FindPresetById(K.State.ActivePresetId)
    if not found then
        found = K.BuiltinPresets["zcity_default"]
        K.State.ActivePresetId = "zcity_default"
    end

    activePreset = found
    isPassive = found.IsPassive == true

    if not isPassive then
        for _, act in ipairs(K.Actions) do
            local code = found.Binds and found.Binds[act.Id] or 0
            if not isnumber(code) or not K.IsValidButtonCode(code) then
                code = 0
            end

            activeBinds[act.Id] = code

            if act.SupportsMode then
                local m = found.Modes and found.Modes[act.Id]
                activeModes[act.Id] = (m == "hold" or m == "toggle") and m or (act.DefaultMode or "hold")
            end

            if code > 0 then
                keyToActionId[code] = act.Id

                if act.EngineBind then
                    managedEngineBinds[string.lower(act.EngineBind)] = true
                end
            end
        end

        RefreshEngineBitKeyCache(true)
    end

    wasInputBlocked = true
    hook.Run("HG_KeybindsChanged", activePreset.Id)
end

function K.LoadData()
    K.State = {
        Version = 1,
        ActivePresetId = "zcity_default",
        NextCustomIndex = 1,
        CustomPresets = {}
    }

    if file.Exists(K.DataFile, "DATA") then
        local raw = file.Read(K.DataFile, "DATA")
        local parsed = isstring(raw) and util.JSONToTable(raw) or nil

        if istable(parsed) then
            if isnumber(parsed.NextCustomIndex) and parsed.NextCustomIndex >= 1 then
                K.State.NextCustomIndex = math.floor(parsed.NextCustomIndex)
            end

            local seenIds = {}
            if istable(parsed.CustomPresets) then
                for _, entry in ipairs(parsed.CustomPresets) do
                    if not istable(entry) then continue end

                    local pid = isstring(entry.Id) and string.Trim(entry.Id) or ""
                    if pid == "" or K.BuiltinPresets[pid] or seenIds[pid] then continue end

                    local name = SanitizeText(entry.Name, K.MaxNameLength)
                    if name == "" then
                        name = pid
                    end

                    seenIds[pid] = true
                    K.State.CustomPresets[#K.State.CustomPresets + 1] = {
                        Id = pid,
                        Name = name,
                        Binds = SanitizeBindsTable(entry.Binds),
                        Modes = SanitizeModesTable(entry.Modes)
                    }
                end
            end

            if isstring(parsed.ActivePresetId) and FindPresetById(parsed.ActivePresetId) then
                K.State.ActivePresetId = parsed.ActivePresetId
            end
        end
    end

    K.RebuildRuntimeCache()
end

function K.GetPresetList()
    local list = {}

    for _, pid in ipairs(K.BuiltinOrder) do
        local preset = K.BuiltinPresets[pid]
        if preset then
            list[#list + 1] = preset
        end
    end

    for _, preset in ipairs(K.State.CustomPresets) do
        list[#list + 1] = preset
    end

    return list
end

function K.GetActivePreset()
    return activePreset
end

function K.GetActivePresetId()
    return activePreset and activePreset.Id or "zcity_default"
end

function K.GetPresetDisplayName(preset)
    if not preset then
        return ""
    end

    if preset.IsBuiltin and preset.NameKey then
        return L(preset.NameKey, preset.Id)
    end

    return preset.Name or preset.Id
end

function K.IsActive()
    return not isPassive
end

function K.SelectPreset(presetId)
    local target = FindPresetById(presetId)
    if not target then
        return false
    end

    K.State.ActivePresetId = target.Id
    K.SaveData()
    K.RebuildRuntimeCache()

    return true
end

function K.SnapshotEngineBinds()
    local out = {}
    local usedKeys = {}

    for _, act in ipairs(K.Actions) do
        out[act.Id] = 0

        if act.EngineBind then
            local boundName = input.LookupBinding(act.EngineBind, true)
            if isstring(boundName) and boundName ~= "" then
                local code = input.GetKeyCode(boundName)
                if isnumber(code) and code > 0 and K.IsValidButtonCode(code) and not usedKeys[code] then
                    out[act.Id] = code
                    usedKeys[code] = true
                end
            end
        end
    end

    return out
end

function K.CreateCustomPreset(basePresetId, customName)
    local base = FindPresetById(basePresetId or K.GetActivePresetId())
    local bindsCopy

    if not base or base.IsPassive then
        bindsCopy = K.SnapshotEngineBinds()
    else
        bindsCopy = SanitizeBindsTable(base.Binds)
    end

    local idx = K.State.NextCustomIndex or 1
    K.State.NextCustomIndex = idx + 1

    local newId = "custom_" .. tostring(os.time()) .. "_" .. tostring(idx)
    while FindPresetById(newId) do
        idx = idx + 1
        K.State.NextCustomIndex = idx + 1
        newId = "custom_" .. tostring(os.time()) .. "_" .. tostring(idx)
    end

    local name = SanitizeText(customName, K.MaxNameLength)
    if name == "" then
        name = string.Replace(L("keybinds.custom_default_name", "Custom Preset {1}"), "{1}", tostring(idx))
    end

    local newPreset = {
        Id = newId,
        Name = name,
        Binds = bindsCopy,
        Modes = (base and base.Modes) and SanitizeModesTable(base.Modes) or {}
    }

    K.State.CustomPresets[#K.State.CustomPresets + 1] = newPreset
    K.State.ActivePresetId = newId
    K.SaveData()
    K.RebuildRuntimeCache()

    return newId, newPreset
end

function K.SetActionKey(actionId, buttonCode)
    if not K.ActionById[actionId] then
        return false, false, nil
    end

    if not K.IsValidButtonCode(buttonCode) then
        return false, false, nil
    end

    local forkedNew = false
    local target = activePreset

    if not target or target.IsBuiltin then
        local _, created = K.CreateCustomPreset(target and target.Id or "zcity_default")
        target = created
        forkedNew = true
    end

    target.Binds = target.Binds or {}

    local replacedActionId = nil
    if buttonCode > 0 then
        for _, act in ipairs(K.Actions) do
            if act.Id ~= actionId and target.Binds[act.Id] == buttonCode then
                target.Binds[act.Id] = 0
                replacedActionId = act.Id
            end
        end
    end

    target.Binds[actionId] = buttonCode
    K.SaveData()
    K.RebuildRuntimeCache()

    return true, forkedNew, replacedActionId
end

function K.SetActionMode(actionId, mode)
    local act = K.ActionById[actionId]
    if not act or not act.SupportsMode then
        return false, false
    end

    if mode ~= "hold" and mode ~= "toggle" then
        return false, false
    end

    local forkedNew = false
    local target = activePreset
    if not target or target.IsBuiltin then
        local _, created = K.CreateCustomPreset(target and target.Id or "zcity_default")
        target = created
        forkedNew = true
    end

    target.Modes = target.Modes or {}
    target.Modes[actionId] = mode
    K.SaveData()
    K.RebuildRuntimeCache()

    return true, forkedNew
end

function K.ResetActionToDefault(actionId)
    if not K.ActionById[actionId] then
        return false
    end

    local ref = K.BuiltinPresets["1nazuma"]
    local code = ref and ref.Binds and ref.Binds[actionId] or 0
    local ok = K.SetActionKey(actionId, code)
    local act = K.ActionById[actionId]
    if act and act.SupportsMode then
        K.SetActionMode(actionId, act.DefaultMode or "hold")
    end

    return ok
end

function K.RenameCustomPreset(presetId, newName)
    local target = FindCustomPresetById(presetId)
    if not target then
        return false, "keybinds.err.builtin_readonly"
    end

    local cleaned = SanitizeText(newName, K.MaxNameLength)
    if cleaned == "" then
        return false, "keybinds.err.empty_name"
    end

    target.Name = cleaned
    K.SaveData()
    hook.Run("HG_KeybindsChanged", activePreset.Id)

    return true, nil
end

function K.DeleteCustomPreset(presetId)
    local target, idx = FindCustomPresetById(presetId)
    if not target or not idx then
        return false
    end

    table.remove(K.State.CustomPresets, idx)

    if K.State.ActivePresetId == presetId then
        K.State.ActivePresetId = "zcity_default"
    end

    K.SaveData()
    K.RebuildRuntimeCache()

    return true
end

function K.ExportPresetJSON(presetId)
    local target = FindPresetById(presetId or K.GetActivePresetId())
    if not target then
        return ""
    end

    local srcBinds = target.IsPassive and K.SnapshotEngineBinds() or (target.Binds or {})
    local exportBinds = {}

    for _, act in ipairs(K.Actions) do
        local code = srcBinds[act.Id] or 0
        if isnumber(code) and code > 0 then
            exportBinds[act.Id] = {
                Code = code,
                KeyName = input.GetKeyName(code) or ""
            }
        else
            exportBinds[act.Id] = 0
        end
    end

    local payload = {
        Format = K.ExportFormat,
        Name = K.GetPresetDisplayName(target),
        Binds = exportBinds,
        Modes = target.Modes and SanitizeModesTable(target.Modes) or {}
    }

    return util.TableToJSON(payload, false) or ""
end

function K.ImportPresetJSON(jsonText)
    if not isstring(jsonText) then
        return false, "keybinds.err.bad_json"
    end

    local trimmed = string.Trim(jsonText)
    if trimmed == "" then
        return false, "keybinds.err.bad_json"
    end

    local parsed = util.JSONToTable(trimmed)
    if not istable(parsed) or parsed.Format ~= K.ExportFormat or not istable(parsed.Binds) then
        return false, "keybinds.err.bad_json"
    end

    local sanitizedBinds = SanitizeBindsTable(parsed.Binds)
    local idx = K.State.NextCustomIndex or 1
    K.State.NextCustomIndex = idx + 1

    local newId = "custom_" .. tostring(os.time()) .. "_" .. tostring(idx)
    while FindPresetById(newId) do
        idx = idx + 1
        K.State.NextCustomIndex = idx + 1
        newId = "custom_" .. tostring(os.time()) .. "_" .. tostring(idx)
    end

    local name = SanitizeText(parsed.Name, K.MaxNameLength)
    if name == "" then
        name = string.Replace(L("keybinds.custom_default_name", "Custom Preset {1}"), "{1}", tostring(idx))
    end

    local newPreset = {
        Id = newId,
        Name = name,
        Binds = sanitizedBinds,
        Modes = SanitizeModesTable(parsed.Modes)
    }

    K.State.CustomPresets[#K.State.CustomPresets + 1] = newPreset
    K.State.ActivePresetId = newId
    K.SaveData()
    K.RebuildRuntimeCache()

    return true, newId
end

function K.GetButtonDisplayName(code)
    if not isnumber(code) or code <= 0 then
        return L("keybinds.unbound", "Unbound")
    end

    if SPECIAL_KEY_NAMES[code] then
        return SPECIAL_KEY_NAMES[code]
    end

    local keyName = input.GetKeyName(code)
    if isstring(keyName) and keyName ~= "" then
        return string.upper(keyName)
    end

    return "KEY_" .. tostring(code)
end

function K.GetActionDisplayText(actionId, presetId)
    local act = K.ActionById[actionId]
    if not act then
        return L("keybinds.unbound", "Unbound"), false
    end

    local target = FindPresetById(presetId or K.GetActivePresetId()) or activePreset
    if target and target.IsPassive then
        if act.EngineBind then
            local boundName = input.LookupBinding(act.EngineBind, true)
            if isstring(boundName) and boundName ~= "" then
                return string.upper(boundName), true
            end
        end

        return L("keybinds.unbound", "Unbound"), false
    end

    local code = target and target.Binds and target.Binds[actionId] or 0
    return K.GetButtonDisplayName(code), false
end

function K.GetActionKeyCode(actionId, presetId)
    local target = FindPresetById(presetId or K.GetActivePresetId()) or activePreset
    if not target or target.IsPassive then
        return 0
    end

    return target.Binds and target.Binds[actionId] or 0
end

function K.GetUseKeyDisplay()
    if isPassive then
        return nil
    end

    local code = activeBinds["use"] or 0
    if code <= 0 then
        return nil
    end

    return K.GetButtonDisplayName(code)
end

function K.IsActionDown(actionId)
    if not CanProcessInput() then
        return false
    end

    local code = activeBinds[actionId] or 0
    return code > 0 and input.IsButtonDown(code) or false
end

function K.ShouldSuppressEngineBind(bind, buttonCode)
    if K._dispatchingSyntheticBind then
        return false
    end

    if not CanProcessInput() then
        return false
    end

    if not isstring(bind) or bind == "" then
        return false
    end

    local norm = string.Trim(string.lower(bind))
    if norm == "cancelselect" or norm == "toggleconsole" then
        return false
    end

    if isnumber(buttonCode) and buttonCode > 0 and keyToActionId[buttonCode] ~= nil then
        return true
    end

    local boundKey = input.LookupBinding(norm, true)
    if isstring(boundKey) and boundKey ~= "" then
        local resolved = input.GetKeyCode(boundKey)
        if isnumber(resolved) and resolved > 0 and keyToActionId[resolved] ~= nil then
            return true
        end
    end

    if managedEngineBinds[norm] then
        return true
    end

    if string.find(norm, ";", 1, true) then
        for _, seg in ipairs(string.Explode(";", norm, false)) do
            local part = string.Trim(seg)
            if part ~= "" and managedEngineBinds[part] then
                return true
            end
        end
    end

    return false
end

local function ExecuteActionPress(act, buttonCode)
    if act.Kind == "cmd_press" then
        if act.Cmd == "impulse" or act.EngineBind == "impulse 100" then
            RunConsoleCommand("impulse", "100")
        elseif act.Args then
            RunConsoleCommand(act.Cmd, unpack(act.Args))
        elseif act.Cmd then
            RunConsoleCommand(act.Cmd)
        end

        return
    end

    if act.Kind == "cmd_hold" then
        local mode = activeModes[act.Id] or act.DefaultMode or "hold"
        if mode == "toggle" then
            if activeHolds[act.Id] then
                activeHolds[act.Id] = nil
                if act.CmdUp then
                    RunConsoleCommand(act.CmdUp)
                end
            else
                activeHolds[act.Id] = true
                if act.CmdDown then
                    RunConsoleCommand(act.CmdDown)
                end
            end
        else
            activeHolds[act.Id] = true
            if act.CmdDown then
                RunConsoleCommand(act.CmdDown)
            end
        end

        return
    end

    if act.Kind == "func_press" then
        if act.Id == "radial_menu" then
            local mode = activeModes[act.Id] or act.DefaultMode or "toggle"
            if mode == "hold" then
                activeRadialHold = true
                if hg.OpenRadialMenu then
                    hg.OpenRadialMenu(buttonCode)
                elseif hg.ToggleRadialMenu then
                    hg.ToggleRadialMenu(buttonCode)
                end
            elseif hg.ToggleRadialMenu then
                hg.ToggleRadialMenu(buttonCode)
            end
        elseif act.Id == "preset_menu" then
            local cmds = concommand.GetTable()
            if cmds and cmds["zclp_menu"] then
                RunConsoleCommand("zclp_menu")
            else
                RunConsoleCommand("hg_appearance_menu")
            end
        elseif act.Id == "toggle_thirdperson" then
            local cv = GetConVar("hg_thirdperson")
            if cv then
                RunConsoleCommand("hg_thirdperson", cv:GetBool() and "0" or "1")
            end
        end
    end
end

local function OnPlayerBindPress(ply, bind, pressed, code)
    if K.ShouldSuppressEngineBind(bind, code) then
        return true
    end
end

local function InstallBindPressHooks()
    hook.Remove("PlayerBindPress", "HG_Keybinds_BindPress")

    local highPriority = isnumber(HOOK_HIGH) and HOOK_HIGH or -1
    hook.Add("PlayerBindPress", "!00_HG_Keybinds_BindPress", OnPlayerBindPress, highPriority)

    if isfunction(hook.Call) and hook.Call ~= hook._icityKeybindCallWrapper then
        local prevHookCall = hook.Call

        local function wrapper(eventName, gm, ...)
            if eventName == "PlayerBindPress" then
                local kb = hg and hg.Keybinds
                if kb and kb.ShouldSuppressEngineBind then
                    local _, bind, _, code = ...
                    if kb.ShouldSuppressEngineBind(bind, code) then
                        return true
                    end
                end
            end

            return prevHookCall(eventName, gm, ...)
        end

        hook._icityKeybindCallWrapper = wrapper
        hook.Call = wrapper
    end
end

InstallBindPressHooks()
hook.Add("OnGamemodeLoaded", "!00_HG_Keybinds_InstallBindHooks", InstallBindPressHooks)
hook.Add("Initialize", "!00_HG_Keybinds_InstallBindHooks", InstallBindPressHooks)
hook.Add("InitPostEntity", "!00_HG_Keybinds_InstallBindHooks", InstallBindPressHooks)

hook.Add("CreateMove", "HG_Keybinds_CreateMove", function(cmd)
    if isPassive then
        return
    end

    if not CanProcessInput() then
        return
    end

    RefreshEngineBitKeyCache(false)

    local btns = cmd:GetButtons()
    local changed = false
    local isSprinting = band(btns, IN_SPEED) ~= 0

    for _, act in ipairs(K.BitActions) do
        local code = activeBinds[act.Id] or 0
        if code > 0 then
            local mode = activeModes[act.Id] or act.DefaultMode or "hold"
            local isDown = input.IsButtonDown(code)
            btns = band(btns, bnot(act.Bit))

            if mode == "toggle" then
                local was = bitWasDown[act.Id] or false
                if isDown and not was then
                    local nextState = not toggledBits[act.Id]
                    toggledBits[act.Id] = nextState

                    if nextState and act.Id == "lean_left" then
                        toggledBits["lean_right"] = false
                    elseif nextState and act.Id == "lean_right" then
                        toggledBits["lean_left"] = false
                    end
                end
                bitWasDown[act.Id] = isDown

                if isSprinting and (act.Id == "lean_left" or act.Id == "lean_right") then
                    toggledBits[act.Id] = false
                end

                if toggledBits[act.Id] then
                    btns = bor(btns, act.Bit)
                end
            else
                if isDown then
                    btns = bor(btns, act.Bit)
                end
            end

            changed = true
        else
            local engCode = engineBitKeyCache[act.Id]
            if engCode and keyToActionId[engCode] ~= nil then
                btns = band(btns, bnot(act.Bit))
                changed = true
            end
        end
    end

    if changed then
        cmd:SetButtons(btns)
    end
end)

hook.Add("Think", "HG_Keybinds_Poll", function()
    if isPassive then
        if next(activeHolds) then
            ReleaseAllHolds()
        end

        wasInputBlocked = true
        return
    end

    if not CanProcessInput() then
        if next(activeHolds) then
            ReleaseAllHolds()
        end

        wasInputBlocked = true
        return
    end

    if wasInputBlocked then
        wasInputBlocked = false
        table.Empty(wasDown)

        for _, act in ipairs(K.PollActions) do
            local code = activeBinds[act.Id] or 0
            if code > 0 and input.IsButtonDown(code) then
                wasDown[act.Id] = true
            end
        end

        return
    end

    for _, act in ipairs(K.PollActions) do
        local code = activeBinds[act.Id] or 0
        if code > 0 then
            local down = input.IsButtonDown(code)
            local prev = wasDown[act.Id] or false

            if down and not prev then
                wasDown[act.Id] = true
                ExecuteActionPress(act, code)
            elseif not down and prev then
                wasDown[act.Id] = false

                local mode = activeModes[act.Id] or act.DefaultMode or "hold"
                if act.Kind == "cmd_hold" and mode == "hold" and activeHolds[act.Id] then
                    activeHolds[act.Id] = nil
                    if act.CmdUp then
                        RunConsoleCommand(act.CmdUp)
                    end
                elseif act.Id == "radial_menu" and mode == "hold" and activeRadialHold then
                    activeRadialHold = false
                    if hg.CloseOrSelectRadialMenu then
                        hg.CloseOrSelectRadialMenu(code)
                    end
                end
            end
        end
    end
end)

hook.Add("ShutDown", "HG_Keybinds_ReleaseOnExit", function()
    ReleaseAllHolds()
end)

K.LoadData()
