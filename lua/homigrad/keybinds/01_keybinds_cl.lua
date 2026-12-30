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
local virtualLeanLeft = false
local virtualLeanRight = false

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

    KB.Config.version = KB.VERSION

    local json = util.TableToJSON(KB.Config, true)

    if isstring(json) then
        file.Write(KB.DATA_PATH, json)
    end

    RebuildBoundKeySet()
end

function KB.Load()
    local cfg = CloneDefaultConfig("icity")
    local needsSave = false

    if file.Exists(KB.DATA_PATH, "DATA") then
        local raw = file.Read(KB.DATA_PATH, "DATA")
        local decoded = isstring(raw) and util.JSONToTable(raw) or nil

        if istable(decoded) then
            local savedVersion = tonumber(decoded.version) or 0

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

            -- Auto-migrate saved non-custom presets when the preset schema is bumped.
            if savedVersion < KB.VERSION and KB.Presets[cfg.preset] then
                local preset = KB.Presets[cfg.preset]
                cfg.version = KB.VERSION
                cfg.ads_qe_lean = preset.ads_qe_lean == true
                cfg.lean_toggle = preset.lean_toggle == true

                for _, act in ipairs(KB.Actions) do
                    cfg.binds[act.Id] = preset.binds[act.Id] or KEY_NONE
                end

                needsSave = true
            elseif savedVersion < KB.VERSION then
                cfg.version = KB.VERSION
                needsSave = true
            end
        end
    end

    KB.Config = cfg
    RebuildBoundKeySet()

    if needsSave then
        KB.Save()
    end
end

function KB.ApplyPreset(presetId, skipSave)
    local preset = KB.Presets[presetId]

    if not preset then
        return false
    end

    KB.Config = KB.Config or CloneDefaultConfig(presetId)
    KB.Config.version = KB.VERSION
    KB.Config.preset = presetId
    KB.Config.ads_qe_lean = preset.ads_qe_lean == true
    KB.Config.lean_toggle = preset.lean_toggle == true

    for _, act in ipairs(KB.Actions) do
        KB.Config.binds[act.Id] = preset.binds[act.Id] or KEY_NONE
    end

    leanToggleState = 0
    virtualLeanLeft = false
    virtualLeanRight = false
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
    virtualLeanLeft = false
    virtualLeanRight = false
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

-- Detects aiming for ALL weapons (iron sights, red-dot, holo, pistols, and scopes),
-- not just magnified PiP optics like hg.IsAiming().
function KB.IsPlayerAiming()
    local ply = LocalPlayer()

    if not IsValid(ply) or not ply:Alive() or ply:InVehicle() then
        return false
    end

    if ply.organism and ply.organism.otrub then
        return false
    end

    if hg.IsAimingNoScope and hg.IsAimingNoScope(ply) then
        return true
    end

    if hg.IsAiming and hg.IsAiming(ply) then
        return true
    end

    if ply:KeyDown(IN_ATTACK2) or input.IsMouseDown(MOUSE_RIGHT) then
        return true
    end

    return false
end

function KB.IsAdsQELeanActive()
    if not KB.Config or not KB.Config.enabled or not KB.Config.ads_qe_lean then
        return false
    end

    return KB.IsPlayerAiming()
end

function KB.IsVirtualBitDown(bitFlag)
    if not KB.CanProcessKeybinds() then
        return false
    end

    if bitFlag == IN_ALT2 then
        return virtualLeanLeft
    end

    if bitFlag == IN_ALT1 then
        return virtualLeanRight
    end

    return false
end

local function IsAltPassthroughActive(code)
    return code ~= KEY_LALT and input.IsKeyDown(KEY_LALT)
end

local function IsActionBoundToCode(actionId, code)
    return boundKeySet[code] ~= nil and boundKeySet[code][actionId] == true
end

local function HasNativePassthroughBind(code)
    if code <= KEY_NONE then
        return false
    end

    local bound = string.lower(string.Trim(input.LookupKeyBinding(code) or ""))

    if bound == "" then
        return false
    end

    if KB.BlockedDefaultBinds[bound] then
        return true
    end

    return false
end

local function DispatchSmartFixDislocation(ply)
    local org = ply.organism

    if org then
        if org.llegdislocation or org.rlegdislocation then
            RunConsoleCommand("hg_fixdislocation", "1", "0")

            return
        end

        if org.larmdislocation or org.rarmdislocation then
            RunConsoleCommand("hg_fixdislocation", "2", "0")

            return
        end

        if org.jawdislocation then
            RunConsoleCommand("hg_fixdislocation", "3", "0")

            return
        end
    end

    if hg.eyeTrace then
        local tr = hg.eyeTrace(ply, 75)
        local ent = tr and tr.Entity or nil

        if IsValid(ent) and ent.organism then
            local targetOrg = ent.organism

            if targetOrg.llegdislocation or targetOrg.rlegdislocation then
                RunConsoleCommand("hg_fixdislocation", "1", "1")

                return
            end

            if targetOrg.larmdislocation or targetOrg.rarmdislocation then
                RunConsoleCommand("hg_fixdislocation", "2", "1")

                return
            end

            if targetOrg.jawdislocation then
                RunConsoleCommand("hg_fixdislocation", "3", "1")

                return
            end
        end
    end

    RunConsoleCommand("hg_fixdislocation")
end

local function DispatchSmartWalkie(ply)
    local wep = ply:GetActiveWeapon()

    if IsValid(wep) and wep:GetClass() == "weapon_walkie_talkie" and wep.PrimaryAttack then
        wep:PrimaryAttack()

        return
    end

    if ply:HasWeapon("weapon_walkie_talkie") then
        local radio = ply:GetWeapon("weapon_walkie_talkie")

        if IsValid(radio) then
            input.SelectWeapon(radio)
        end
    end
end

local function IsSharedWithSprint(code)
    if code == KEY_LSHIFT then
        return true
    end

    local bound = string.lower(string.Trim(input.LookupKeyBinding(code) or ""))

    return bound == "+speed"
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

    virtualLeanLeft = false
    virtualLeanRight = false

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

    -- Hold LAlt + Q to temporarily pass through native GMod spawnmenu / default +menu.
    if input.IsKeyDown(KEY_LALT) then
        return nil
    end

    -- In Sandbox, only intercept bare Q when Q is actually bound to an I-City action or ADS lean is active.
    if engine.ActiveGamemode() == "sandbox" then
        local qMenuKey = input.LookupBinding("+menu")
        local qCode = qMenuKey and input.GetKeyCode(qMenuKey) or KEY_NONE

        if not KB.IsAdsQELeanActive() and (qCode <= KEY_NONE or not boundKeySet[qCode]) then
            return nil
        end
    end

    if KB.IsAdsQELeanActive() then
        return true
    end

    -- Own radial menu dispatch directly when enabled so rebound keys never double-fire or leak Q.
    return true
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

        local rawDown = input.IsButtonDown(code)
        local passThroughAlt = IsAltPassthroughActive(code) and HasNativePassthroughBind(code)
        local isDown = rawDown and not passThroughAlt

        if act.Id == "hold_breath" and IsSharedWithSprint(code) then
            isDown = isDown and KB.IsPlayerAiming()
        end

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
            if act.Id == "fix_dislocation" then
                DispatchSmartFixDislocation(ply)
            elseif act.Id == "walkie_freq" then
                DispatchSmartWalkie(ply)
            else
                RunConsoleCommand(act.Cmd)
            end
        end
    end
end)

hook.Add("CreateMove", "HG_Keybinds_CreateMove", function(cmd)
    if not KB.CanProcessKeybinds() then
        virtualLeanLeft = false
        virtualLeanRight = false

        return
    end

    local ply = LocalPlayer()

    if not IsValid(ply) or not ply:Alive() then
        virtualLeanLeft = false
        virtualLeanRight = false

        return
    end

    if ply.organism and ply.organism.otrub then
        leanToggleState = 0
        virtualLeanLeft = false
        virtualLeanRight = false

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

        if leftKey > KEY_NONE and input.IsButtonDown(leftKey) and not (IsAltPassthroughActive(leftKey) and HasNativePassthroughBind(leftKey)) then
            wantLeft = true
        end

        if rightKey > KEY_NONE and input.IsButtonDown(rightKey) and not (IsAltPassthroughActive(rightKey) and HasNativePassthroughBind(rightKey)) then
            wantRight = true
        end
    end

    local stripUse = false

    if KB.IsAdsQELeanActive() then
        if input.IsKeyDown(KEY_Q) and not input.IsKeyDown(KEY_LALT) then
            wantLeft = true
        end

        if input.IsKeyDown(KEY_E) and not input.IsKeyDown(KEY_LALT) then
            wantRight = true
            stripUse = true
        end
    end

    virtualLeanLeft = wantLeft and not wantRight
    virtualLeanRight = wantRight and not wantLeft

    local btns = cmd:GetButtons()

    if stripUse then
        btns = bit.band(btns, bit.bnot(IN_USE))
    end

    if virtualLeanLeft then
        btns = bit.bor(btns, IN_ALT2)
    elseif virtualLeanRight then
        btns = bit.bor(btns, IN_ALT1)
    end

    cmd:SetButtons(btns)
end)

hook.Add("PlayerBindPress", "HG_Keybinds_BlockConflicts", function(ply, bind, pressed)
    if not KB.CanProcessKeybinds() then
        return
    end

    local lowerBind = string.lower(string.Trim(bind or ""))

    if KB.AllowedCriticalBinds[lowerBind] then
        return
    end

    -- Holding LAlt temporarily passes through native GMod binds (noclip, undo, spawnmenu, context menu).
    if input.IsKeyDown(KEY_LALT) then
        return
    end

    if KB.IsAdsQELeanActive() then
        if lowerBind == "+menu" or lowerBind == "+use" then
            return true
        end
    end

    if not KB.Config.block_conflicts then
        return
    end

    if not KB.BlockedDefaultBinds[lowerBind] then
        return
    end

    for code in pairs(boundKeySet) do
        local keyBind = string.lower(string.Trim(input.LookupKeyBinding(code) or ""))

        if keyBind == lowerBind and input.IsButtonDown(code) then
            if lowerBind == "+menu" and IsActionBoundToCode("radial_menu", code) then
                return
            end

            return true
        end
    end

    local keyName = input.LookupBinding(bind)
    local code = keyName and input.GetKeyCode(keyName) or KEY_NONE

    if code > KEY_NONE and boundKeySet[code] then
        if lowerBind == "+menu" and IsActionBoundToCode("radial_menu", code) then
            return
        end

        return true
    end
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
        virtualLeanLeft = false
        virtualLeanRight = false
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
