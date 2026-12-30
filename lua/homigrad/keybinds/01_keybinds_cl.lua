if not CLIENT then
    return
end

hg = hg or {}
hg.Keybinds = hg.Keybinds or {}

local KB = hg.Keybinds

KB.IsCapturingKey = false

local prevDown = {}
local heldActions = {}
local leanToggleState = 0
local radialOpenedByUs = false
local boundKeySet = {}

local function CloneDefaultConfig(presetId)
    local preset = KB.Presets[presetId] or KB.Presets.icity
    local binds = {}

    for _, act in ipairs(KB.Actions) do
        binds[act.Id] = preset.binds[act.Id] or KEY_NONE
    end

    return {
        version = KB.VERSION,
        enabled = true,
        preset = presetId or "icity",
        ads_qe_lean = preset.ads_qe_lean == true,
        lean_toggle = preset.lean_toggle == true,
        block_conflicts = true,
        hint_shown = false,
        binds = binds
    }
end

local function RebuildBoundKeySet()
    table.Empty(boundKeySet)

    if not KB.Config or not KB.Config.binds then
        return
    end

    for actionId, code in pairs(KB.Config.binds) do
        if isnumber(code) and code > KEY_NONE then
            boundKeySet[code] = boundKeySet[code] or {}
            boundKeySet[code][actionId] = true
        end
    end
end

function KB.Save()
    if not KB.Config then
        return
    end

    local json = util.TableToJSON(KB.Config, true)

    if isstring(json) then
        file.Write(KB.DATA_PATH, json)
    end

    RebuildBoundKeySet()
end

function KB.Load()
    local cfg = CloneDefaultConfig("icity")

    if file.Exists(KB.DATA_PATH, "DATA") then
        local raw = file.Read(KB.DATA_PATH, "DATA")
        local decoded = isstring(raw) and util.JSONToTable(raw) or nil

        if istable(decoded) then
            if isbool(decoded.enabled) then
                cfg.enabled = decoded.enabled
            end

            if isstring(decoded.preset) and (KB.Presets[decoded.preset] or decoded.preset == "custom") then
                cfg.preset = decoded.preset
            end

            if isbool(decoded.ads_qe_lean) then
                cfg.ads_qe_lean = decoded.ads_qe_lean
            end

            if isbool(decoded.lean_toggle) then
                cfg.lean_toggle = decoded.lean_toggle
            end

            if isbool(decoded.block_conflicts) then
                cfg.block_conflicts = decoded.block_conflicts
            end

            if isbool(decoded.hint_shown) then
                cfg.hint_shown = decoded.hint_shown
            end

            if istable(decoded.binds) then
                for _, act in ipairs(KB.Actions) do
                    local code = decoded.binds[act.Id]

                    if isnumber(code) and code >= KEY_NONE then
                        cfg.binds[act.Id] = math.floor(code)
                    end
                end
            end
        end
    end

    KB.Config = cfg
    RebuildBoundKeySet()
end

function KB.ApplyPreset(presetId, skipSave)
    local preset = KB.Presets[presetId]

    if not preset then
        return false
    end

    KB.Config = KB.Config or CloneDefaultConfig(presetId)
    KB.Config.preset = presetId
    KB.Config.ads_qe_lean = preset.ads_qe_lean == true
    KB.Config.lean_toggle = preset.lean_toggle == true

    for _, act in ipairs(KB.Actions) do
        KB.Config.binds[act.Id] = preset.binds[act.Id] or KEY_NONE
    end

    leanToggleState = 0
    KB.ReleaseAllHeld()

    if not skipSave then
        KB.Save()
    else
        RebuildBoundKeySet()
    end

    hook.Run("HG_KeybindsChanged", KB.Config)

    return true
end

function KB.SetBind(actionId, keyCode)
    if not KB.ActionById[actionId] then
        return false
    end

    KB.Config = KB.Config or CloneDefaultConfig("icity")
    KB.Config.binds[actionId] = math.max(math.floor(tonumber(keyCode) or KEY_NONE), KEY_NONE)
    KB.Config.preset = "custom"
    leanToggleState = 0
    KB.Save()
    hook.Run("HG_KeybindsChanged", KB.Config)

    return true
end

function KB.GetBind(actionId)
    if not KB.Config or not KB.Config.binds then
        return KEY_NONE
    end

    return KB.Config.binds[actionId] or KEY_NONE
end

function KB.CanProcessKeybinds()
    if not KB.Config or not KB.Config.enabled then
        return false
    end

    if KB.IsCapturingKey then
        return false
    end

    if gui.IsGameUIVisible() or gui.IsConsoleVisible() then
        return false
    end

    if IsValid(vgui.GetKeyboardFocus()) then
        return false
    end

    if IsValid(MainMenu) then
        return false
    end

    local ply = LocalPlayer()

    if not IsValid(ply) then
        return false
    end

    if ply.IsTyping and ply:IsTyping() then
        return false
    end

    return true
end

function KB.IsAdsQELeanActive()
    if not KB.Config or not KB.Config.enabled or not KB.Config.ads_qe_lean then
        return false
    end

    local ply = LocalPlayer()

    if not IsValid(ply) or not ply:Alive() then
        return false
    end

    if hg.IsAiming and hg.IsAiming(ply) then
        return true
    end

    return false
end

function KB.ReleaseAllHeld()
    for actionId, isHeld in pairs(heldActions) do
        if isHeld then
            local act = KB.ActionById[actionId]

            if act and act.CmdUp then
                RunConsoleCommand(act.CmdUp)
            end

            heldActions[actionId] = false
        end
    end

    if radialOpenedByUs then
        radialOpenedByUs = false

        if hg.PressRadialMenu then
            hg.PressRadialMenu(1)
        end
    end

    table.Empty(prevDown)
end

function KB.ShouldInterceptMenuBind(bind, pressed)
    if not KB.Config or not KB.Config.enabled then
        return nil
    end

    if bind ~= "+menu" then
        return nil
    end

    if KB.IsAdsQELeanActive() then
        return true
    end

    -- Own radial menu dispatch directly when enabled so rebound keys never double-fire or leak Q.
    return true
end

local function IsActionBoundToCode(actionId, code)
    return boundKeySet[code] and boundKeySet[code][actionId] == true
end

hook.Add("Think", "HG_Keybinds_Poll", function()
    if not KB.CanProcessKeybinds() then
        KB.ReleaseAllHeld()

        return
    end

    local ply = LocalPlayer()

    if not ply:Alive() then
        KB.ReleaseAllHeld()

        return
    end

    local otrub = ply.organism and ply.organism.otrub
    local adsLean = KB.IsAdsQELeanActive()

    for _, act in ipairs(KB.Actions) do
        local code = KB.Config.binds[act.Id] or KEY_NONE

        if code <= KEY_NONE then
            prevDown[act.Id] = false
            continue
        end

        local isDown = input.IsButtonDown(code)
        local wasDown = prevDown[act.Id] == true
        prevDown[act.Id] = isDown

        if act.Type == "lean" then
            if isDown and not wasDown and KB.Config.lean_toggle and not otrub then
                local dir = act.Id == "lean_left" and -1 or 1
                leanToggleState = (leanToggleState == dir) and 0 or dir
            end

            continue
        end

        if act.Type == "radial" then
            local blockedByAdsQ = adsLean and code == KEY_Q

            if isDown and not wasDown and not blockedByAdsQ and not otrub then
                if hg.CreateRadialMenu and not IsValid(MENUPANELHUYHUY) then
                    radialOpenedByUs = true
                    hg.CreateRadialMenu()
                end
            elseif not isDown and wasDown and radialOpenedByUs then
                radialOpenedByUs = false

                if hg.PressRadialMenu then
                    hg.PressRadialMenu(1)
                end
            end

            continue
        end

        if act.Type == "hold" then
            if isDown and not wasDown then
                heldActions[act.Id] = true
                RunConsoleCommand(act.CmdDown)
            elseif not isDown and wasDown and heldActions[act.Id] then
                heldActions[act.Id] = false
                RunConsoleCommand(act.CmdUp)
            end

            continue
        end

        if act.Type == "press" and isDown and not wasDown then
            RunConsoleCommand(act.Cmd)
        end
    end
end)

hook.Add("CreateMove", "HG_Keybinds_CreateMove", function(cmd)
    if not KB.CanProcessKeybinds() then
        return
    end

    local ply = LocalPlayer()

    if not IsValid(ply) or not ply:Alive() then
        return
    end

    if ply.organism and ply.organism.otrub then
        leanToggleState = 0

        return
    end

    local wantLeft = false
    local wantRight = false

    if KB.Config.lean_toggle then
        if leanToggleState == -1 then
            wantLeft = true
        elseif leanToggleState == 1 then
            wantRight = true
        end
    else
        local leftKey = KB.Config.binds.lean_left or KEY_NONE
        local rightKey = KB.Config.binds.lean_right or KEY_NONE

        if leftKey > KEY_NONE and input.IsButtonDown(leftKey) then
            wantLeft = true
        end

        if rightKey > KEY_NONE and input.IsButtonDown(rightKey) then
            wantRight = true
        end
    end

    if KB.IsAdsQELeanActive() then
        if input.IsKeyDown(KEY_Q) then
            wantLeft = true
        end

        if input.IsKeyDown(KEY_E) then
            wantRight = true
            cmd:RemoveKey(IN_USE)
        end
    end

    if wantLeft and not wantRight then
        cmd:AddKey(IN_ALT2)
    elseif wantRight and not wantLeft then
        cmd:AddKey(IN_ALT1)
    end
end)

hook.Add("PlayerBindPress", "HG_Keybinds_BlockConflicts", function(ply, bind, pressed)
    if not KB.CanProcessKeybinds() then
        return
    end

    local lowerBind = string.lower(string.Trim(bind or ""))

    if KB.AllowedCriticalBinds[lowerBind] then
        return
    end

    if KB.IsAdsQELeanActive() then
        if lowerBind == "+menu" or lowerBind == "+use" then
            return true
        end
    end

    if engine.ActiveGamemode() == "sandbox" then
        return
    end

    if not KB.Config.block_conflicts then
        return
    end

    if lowerBind == "noclip" and not ply:IsAdmin() then
        local keyName = input.LookupBinding(bind)
        local code = keyName and input.GetKeyCode(keyName) or KEY_NONE

        if code > KEY_NONE and boundKeySet[code] then
            return true
        end

        return
    end

    if not KB.BlockedDefaultBinds[lowerBind] then
        return
    end

    local keyName = input.LookupBinding(bind)
    local code = keyName and input.GetKeyCode(keyName) or KEY_NONE

    if code <= KEY_NONE or not boundKeySet[code] then
        return
    end

    if lowerBind == "+menu" and IsActionBoundToCode("radial_menu", code) then
        return
    end

    return true
end)

hook.Add("OnShowZCityPause", "HG_Keybinds_CaptureCancel", function()
    if KB.IsCapturingKey then
        KB.IsCapturingKey = false

        if KB.OnCaptureCancelled then
            KB.OnCaptureCancelled()
        end

        return false
    end
end)

hook.Add("HG_OnOtrub", "HG_Keybinds_ResetLean", function(ply)
    if ply == LocalPlayer() then
        leanToggleState = 0
        KB.ReleaseAllHeld()
    end
end)

KB.Load()

hook.Add("InitPostEntity", "HG_Keybinds_WelcomeHint", function()
    if not KB.Config or KB.Config.hint_shown then
        return
    end

    timer.Simple(6, function()
        if not KB.Config or KB.Config.hint_shown then
            return
        end

        KB.Config.hint_shown = true
        KB.Save()

        if hg.Lang and hg.Lang.Get then
            chat.AddText(Color(215, 130, 55), "[I-City] ", color_white, hg.Lang.Get("keybinds.chat_welcome"))
        end
    end)
end)
