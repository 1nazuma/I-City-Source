hg = hg or {}
hg.Keybinds = hg.Keybinds or {}

local K = hg.Keybinds

K.DataFile = "icity_keybinds_v1.json"
K.ExportFormat = "icity_keybind_preset_v1"
K.MaxNameLength = 36

K.Categories = {
    {Id = "core", TitleKey = "keybinds.cat.core"},
    {Id = "movement", TitleKey = "keybinds.cat.movement"},
    {Id = "weapons", TitleKey = "keybinds.cat.weapons"},
    {Id = "utility", TitleKey = "keybinds.cat.utility"}
}

K.Actions = {
    -- Core interactions & menus
    {
        Id = "use",
        Category = "core",
        TitleKey = "keybinds.act.use",
        DescKey = "keybinds.desc.use",
        Kind = "bit",
        Bit = IN_USE,
        EngineBind = "+use"
    },
    {
        Id = "radial_menu",
        Category = "core",
        TitleKey = "keybinds.act.radial_menu",
        DescKey = "keybinds.desc.radial_menu",
        Kind = "func_press",
        SupportsMode = true,
        DefaultMode = "toggle",
        EngineBind = "+menu"
    },
    {
        Id = "loot",
        Category = "core",
        TitleKey = "keybinds.act.loot",
        DescKey = "keybinds.desc.loot",
        Kind = "cmd_press",
        Cmd = "hg_loot",
        EngineBind = "hg_loot"
    },
    {
        Id = "phrase",
        Category = "core",
        TitleKey = "keybinds.act.phrase",
        DescKey = "keybinds.desc.phrase",
        Kind = "cmd_press",
        Cmd = "hg_phrase",
        EngineBind = "hg_phrase"
    },
    {
        Id = "toggle_nvg",
        Category = "core",
        TitleKey = "keybinds.act.toggle_nvg",
        DescKey = "keybinds.desc.toggle_nvg",
        Kind = "cmd_press",
        Cmd = "hg_enable_nvg",
        EngineBind = "hg_enable_nvg"
    },
    {
        Id = "toggle_faceshield",
        Category = "core",
        TitleKey = "keybinds.act.toggle_faceshield",
        DescKey = "keybinds.desc.toggle_faceshield",
        Kind = "cmd_press",
        Cmd = "hg_toggle_faceshield",
        EngineBind = "hg_toggle_faceshield"
    },
    {
        Id = "flashlight",
        Category = "core",
        TitleKey = "keybinds.act.flashlight",
        DescKey = "keybinds.desc.flashlight",
        Kind = "cmd_press",
        Cmd = "impulse",
        Args = {"100"},
        EngineBind = "impulse 100"
    },
    {
        Id = "freelook",
        Category = "core",
        TitleKey = "keybinds.act.freelook",
        DescKey = "keybinds.desc.freelook",
        Kind = "cmd_hold",
        SupportsMode = true,
        DefaultMode = "hold",
        CmdDown = "+altlook",
        CmdUp = "-altlook",
        EngineBind = "+altlook"
    },
    {
        Id = "zoom",
        Category = "core",
        TitleKey = "keybinds.act.zoom",
        DescKey = "keybinds.desc.zoom",
        Kind = "cmd_hold",
        SupportsMode = true,
        DefaultMode = "hold",
        CmdDown = "+hg_zoom",
        CmdUp = "-hg_zoom",
        EngineBind = "+hg_zoom"
    },
    {
        Id = "preset_menu",
        Category = "core",
        TitleKey = "keybinds.act.preset_menu",
        DescKey = "keybinds.desc.preset_menu",
        Kind = "func_press",
        EngineBind = "zclp_menu"
    },

    -- Movement & stance
    {
        Id = "lean_left",
        Category = "movement",
        TitleKey = "keybinds.act.lean_left",
        DescKey = "keybinds.desc.lean_left",
        Kind = "bit",
        SupportsMode = true,
        DefaultMode = "hold",
        Bit = IN_ALT1,
        EngineBind = "+alt1"
    },
    {
        Id = "lean_right",
        Category = "movement",
        TitleKey = "keybinds.act.lean_right",
        DescKey = "keybinds.desc.lean_right",
        Kind = "bit",
        SupportsMode = true,
        DefaultMode = "hold",
        Bit = IN_ALT2,
        EngineBind = "+alt2"
    },
    {
        Id = "ragdoll_fake",
        Category = "movement",
        TitleKey = "keybinds.act.ragdoll_fake",
        DescKey = "keybinds.desc.ragdoll_fake",
        Kind = "cmd_press",
        Cmd = "fake",
        EngineBind = "fake"
    },
    {
        Id = "hold_breath",
        Category = "movement",
        TitleKey = "keybinds.act.hold_breath",
        DescKey = "keybinds.desc.hold_breath",
        Kind = "cmd_hold",
        SupportsMode = true,
        DefaultMode = "hold",
        CmdDown = "+hmcd_holdbreath",
        CmdUp = "-hmcd_holdbreath",
        EngineBind = "+hmcd_holdbreath"
    },
    {
        Id = "kick",
        Category = "movement",
        TitleKey = "keybinds.act.kick",
        DescKey = "keybinds.desc.kick",
        Kind = "cmd_press",
        Cmd = "hg_kick",
        EngineBind = "hg_kick"
    },

    -- Weapons & tactics
    {
        Id = "quick_hands",
        Category = "weapons",
        TitleKey = "keybinds.act.quick_hands",
        DescKey = "keybinds.desc.quick_hands",
        Kind = "cmd_press",
        Cmd = "hg_hands",
        EngineBind = "hg_hands"
    },
    {
        Id = "firemode",
        Category = "weapons",
        TitleKey = "keybinds.act.firemode",
        DescKey = "keybinds.desc.firemode",
        Kind = "cmd_press",
        Cmd = "hg_firemode",
        EngineBind = "hg_firemode"
    },
    {
        Id = "check_ammo",
        Category = "weapons",
        TitleKey = "keybinds.act.check_ammo",
        DescKey = "keybinds.desc.check_ammo",
        Kind = "cmd_press",
        Cmd = "hg_check_ammo",
        EngineBind = "hg_check_ammo"
    },
    {
        Id = "unload_ammo",
        Category = "weapons",
        TitleKey = "keybinds.act.unload_ammo",
        DescKey = "keybinds.desc.unload_ammo",
        Kind = "cmd_press",
        Cmd = "hg_unload_ammo",
        EngineBind = "hg_unload_ammo"
    },
    {
        Id = "toggle_laser",
        Category = "weapons",
        TitleKey = "keybinds.act.toggle_laser",
        DescKey = "keybinds.desc.toggle_laser",
        Kind = "cmd_press",
        Cmd = "hmcd_togglelaser",
        EngineBind = "hmcd_togglelaser"
    },
    {
        Id = "td_flashlight_mode",
        Category = "weapons",
        TitleKey = "keybinds.act.td_flashlight_mode",
        DescKey = "keybinds.desc.td_flashlight_mode",
        Kind = "cmd_press",
        Cmd = "hg_td_toggleflashlightmode",
        EngineBind = "hg_td_toggleflashlightmode"
    },
    {
        Id = "td_laser_mode",
        Category = "weapons",
        TitleKey = "keybinds.act.td_laser_mode",
        DescKey = "keybinds.desc.td_laser_mode",
        Kind = "cmd_press",
        Cmd = "hg_td_togglelasermode",
        EngineBind = "hg_td_togglelasermode"
    },
    {
        Id = "posture_cycle",
        Category = "weapons",
        TitleKey = "keybinds.act.posture_cycle",
        DescKey = "keybinds.desc.posture_cycle",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        EngineBind = "hg_change_posture"
    },
    {
        Id = "shoulder_swap",
        Category = "weapons",
        TitleKey = "keybinds.act.shoulder_swap",
        DescKey = "keybinds.desc.shoulder_swap",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"2"},
        EngineBind = "hg_change_posture 2"
    },
    {
        Id = "posture_reset",
        Category = "weapons",
        TitleKey = "keybinds.act.posture_reset",
        DescKey = "keybinds.desc.posture_reset",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"0"},
        EngineBind = "hg_change_posture 0"
    },
    {
        Id = "posture_point",
        Category = "weapons",
        TitleKey = "keybinds.act.posture_point",
        DescKey = "keybinds.desc.posture_point",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"5"},
        SkipComboWhenADS = true,
        EngineBind = "hg_change_posture 5"
    },
    {
        Id = "blindfire_overhead",
        Category = "weapons",
        TitleKey = "keybinds.act.blindfire_overhead",
        DescKey = "keybinds.desc.blindfire_overhead",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"9"},
        SkipComboWhenADS = true,
        EngineBind = "hg_change_posture 9"
    },
    {
        Id = "blindfire_side",
        Category = "weapons",
        TitleKey = "keybinds.act.blindfire_side",
        DescKey = "keybinds.desc.blindfire_side",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"6"},
        SkipComboWhenADS = true,
        EngineBind = "hg_change_posture 6"
    },
    {
        Id = "posture_high",
        Category = "weapons",
        TitleKey = "keybinds.act.posture_high",
        DescKey = "keybinds.desc.posture_high",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"3"},
        SkipComboWhenADS = true,
        EngineBind = "hg_change_posture 3"
    },
    {
        Id = "posture_low",
        Category = "weapons",
        TitleKey = "keybinds.act.posture_low",
        DescKey = "keybinds.desc.posture_low",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"4"},
        SkipComboWhenADS = true,
        EngineBind = "hg_change_posture 4"
    },
    {
        Id = "inspect_weapon",
        Category = "weapons",
        TitleKey = "keybinds.act.inspect_weapon",
        DescKey = "keybinds.desc.inspect_weapon",
        Kind = "cmd_press",
        Cmd = "hg_inspect",
        EngineBind = "hg_inspect"
    },
    {
        Id = "reload_floor",
        Category = "weapons",
        TitleKey = "keybinds.act.reload_floor",
        DescKey = "keybinds.desc.reload_floor",
        Kind = "cmd_press",
        Cmd = "hg_reloadfloorweapon",
        EngineBind = "hg_reloadfloorweapon"
    },
    {
        Id = "place_bipod",
        Category = "weapons",
        TitleKey = "keybinds.act.place_bipod",
        DescKey = "keybinds.desc.place_bipod",
        Kind = "cmd_press",
        Cmd = "hg_place_bipod",
        EngineBind = "hg_place_bipod"
    },
    {
        Id = "drop_weapon",
        Category = "weapons",
        TitleKey = "keybinds.act.drop_weapon",
        DescKey = "keybinds.desc.drop_weapon",
        Kind = "cmd_press",
        Cmd = "drop",
        EngineBind = "drop"
    },

    -- Utility & sandbox
    {
        Id = "ammo_menu",
        Category = "utility",
        TitleKey = "keybinds.act.ammo_menu",
        DescKey = "keybinds.desc.ammo_menu",
        Kind = "cmd_press",
        Cmd = "hg_ammomenu",
        EngineBind = "hg_ammomenu"
    },
    {
        Id = "attachments_menu",
        Category = "utility",
        TitleKey = "keybinds.act.attachments_menu",
        DescKey = "keybinds.desc.attachments_menu",
        Kind = "cmd_press",
        Cmd = "hg_get_attachments",
        EngineBind = "hg_get_attachments"
    },
    {
        Id = "equipment_menu",
        Category = "utility",
        TitleKey = "keybinds.act.equipment_menu",
        DescKey = "keybinds.desc.equipment_menu",
        Kind = "cmd_press",
        Cmd = "hg_get_equipment",
        EngineBind = "hg_get_equipment"
    },
    {
        Id = "monologues_menu",
        Category = "utility",
        TitleKey = "keybinds.act.monologues_menu",
        DescKey = "keybinds.desc.monologues_menu",
        Kind = "cmd_press",
        Cmd = "hg_monologues_menu",
        EngineBind = "hg_monologues_menu"
    },
    {
        Id = "voicepacks_menu",
        Category = "utility",
        TitleKey = "keybinds.act.voicepacks_menu",
        DescKey = "keybinds.desc.voicepacks_menu",
        Kind = "cmd_press",
        Cmd = "hg_voicepacks",
        EngineBind = "hg_voicepacks"
    },
    {
        Id = "body_inspect",
        Category = "utility",
        TitleKey = "keybinds.act.body_inspect",
        DescKey = "keybinds.desc.body_inspect",
        Kind = "cmd_hold",
        SupportsMode = true,
        DefaultMode = "hold",
        CmdDown = "+hg_body_inspect",
        CmdUp = "-hg_body_inspect",
        CmdToggle = "hg_body_inspect_toggle",
        EngineBind = "+hg_body_inspect"
    },
    {
        Id = "suicide",
        Category = "utility",
        TitleKey = "keybinds.act.suicide",
        DescKey = "keybinds.desc.suicide",
        Kind = "cmd_press",
        Cmd = "suicide",
        EngineBind = "suicide"
    },
    {
        Id = "toggle_thirdperson",
        Category = "utility",
        TitleKey = "keybinds.act.toggle_thirdperson",
        DescKey = "keybinds.desc.toggle_thirdperson",
        Kind = "func_press",
        EngineBind = "toggle hg_thirdperson 1 0"
    },
    {
        Id = "ai_disable",
        Category = "utility",
        TitleKey = "keybinds.act.ai_disable",
        DescKey = "keybinds.desc.ai_disable",
        Kind = "cmd_press",
        Cmd = "ai_disabled",
        Args = {"1"},
        EngineBind = "ai_disabled 1"
    },
    {
        Id = "ai_enable",
        Category = "utility",
        TitleKey = "keybinds.act.ai_enable",
        DescKey = "keybinds.desc.ai_enable",
        Kind = "cmd_press",
        Cmd = "ai_disabled",
        Args = {"0"},
        EngineBind = "ai_disabled 0"
    },
    {
        Id = "ai_ignore_on",
        Category = "utility",
        TitleKey = "keybinds.act.ai_ignore_on",
        DescKey = "keybinds.desc.ai_ignore_on",
        Kind = "cmd_press",
        Cmd = "ai_ignoreplayers",
        Args = {"1"},
        EngineBind = "ai_ignoreplayers 1"
    },
    {
        Id = "ai_ignore_off",
        Category = "utility",
        TitleKey = "keybinds.act.ai_ignore_off",
        DescKey = "keybinds.desc.ai_ignore_off",
        Kind = "cmd_press",
        Cmd = "ai_ignoreplayers",
        Args = {"0"},
        EngineBind = "ai_ignoreplayers 0"
    }
}

K.ActionById = {}
K.EngineBindToActionId = {}
K.BitActions = {}
K.PollActions = {}

for _, act in ipairs(K.Actions) do
    K.ActionById[act.Id] = act

    if act.EngineBind then
        K.EngineBindToActionId[string.lower(act.EngineBind)] = act.Id
    end

    if act.Kind == "bit" then
        K.BitActions[#K.BitActions + 1] = act
    else
        K.PollActions[#K.PollActions + 1] = act
    end
end

local KEY_LALT_C = KEY_LALT or 81
local KEY_RALT_C = KEY_RALT or 82
local KEY_LCTRL_C = KEY_LCONTROL or 83
local KEY_RCTRL_C = KEY_RCONTROL or 84
local KEY_LSHIFT_C = KEY_LSHIFT or 79
local KEY_RSHIFT_C = KEY_RSHIFT or 80
local KEY_DELETE_C = KEY_DELETE or 73

K.ModifierButtons = {
    [KEY_LALT_C] = true,
    [KEY_RALT_C] = true,
    [KEY_LCTRL_C] = true,
    [KEY_RCTRL_C] = true,
    [KEY_LSHIFT_C] = true,
    [KEY_RSHIFT_C] = true
}

function K.IsModifierButton(code)
    return isnumber(code) and K.ModifierButtons[code] == true
end

K.BuiltinOrder = {"zcity_default", "1nazuma", "eft"}

K.BuiltinPresets = {
    ["zcity_default"] = {
        Id = "zcity_default",
        IsBuiltin = true,
        IsPassive = true,
        NameKey = "keybinds.preset.zcity_default",
        DescKey = "keybinds.preset.zcity_default_desc",
        Binds = {}
    },
    ["1nazuma"] = {
        Id = "1nazuma",
        IsBuiltin = true,
        IsPassive = false,
        NameKey = "keybinds.preset.1nazuma",
        DescKey = "keybinds.preset.1nazuma_desc",
        Binds = {
            use = KEY_F or 0,
            radial_menu = KEY_7 or 0,
            flashlight = KEY_T or 0,
            freelook = MOUSE_MIDDLE or 0,
            zoom = KEY_X or 0,
            preset_menu = KEY_I or 0,

            lean_left = KEY_Q or 0,
            lean_right = KEY_E or 0,
            ragdoll_fake = KEY_G or 0,
            hold_breath = KEY_H or 0,
            kick = KEY_B or 0,

            toggle_laser = KEY_N or 0,
            posture_cycle = KEY_M or 0,
            shoulder_swap = MOUSE_5 or 0,
            posture_reset = 0,
            posture_point = 0,
            blindfire_overhead = 0,
            blindfire_side = 0,
            posture_high = 0,
            posture_low = KEY_COMMA or 0,
            inspect_weapon = 0,
            reload_floor = KEY_O or 0,
            place_bipod = KEY_P or 0,
            drop_weapon = KEY_PERIOD or 0,

            suicide = KEY_K or 0,
            toggle_thirdperson = KEY_U or 0,
            ai_disable = KEY_LBRACKET or 0,
            ai_enable = KEY_RBRACKET or 0,
            ai_ignore_on = KEY_MINUS or 0,
            ai_ignore_off = KEY_EQUAL or 0,
            quick_hands = 0,
            firemode = 0,
            check_ammo = 0,
            unload_ammo = 0,
            td_flashlight_mode = 0,
            td_laser_mode = 0,
            loot = 0,
            phrase = 0,
            toggle_nvg = 0,
            toggle_faceshield = 0,
            ammo_menu = 0,
            attachments_menu = 0,
            equipment_menu = 0,
            monologues_menu = 0,
            voicepacks_menu = 0
        }
    },
    ["eft"] = {
        Id = "eft",
        IsBuiltin = true,
        IsPassive = false,
        NameKey = "keybinds.preset.eft",
        DescKey = "keybinds.preset.eft_desc",
        Modes = {
            radial_menu = "hold",
            freelook = "hold",
            zoom = "hold",
            lean_left = "hold",
            lean_right = "hold",
            hold_breath = "hold"
        },
        Binds = {
            use = KEY_F or 0,
            loot = {Mod = KEY_LALT_C, Key = KEY_F or 0},
            phrase = KEY_F1 or 0,
            radial_menu = KEY_Z or 0,
            toggle_nvg = KEY_N or 0,
            toggle_faceshield = {Mod = KEY_LALT_C, Key = KEY_N or 0},
            flashlight = KEY_T or 0,
            freelook = MOUSE_MIDDLE or 0,
            zoom = {Mod = KEY_LALT_C, Key = MOUSE_MIDDLE or 0},
            preset_menu = KEY_I or 0,

            lean_left = KEY_Q or 0,
            lean_right = KEY_E or 0,
            hold_breath = KEY_LALT_C,
            ragdoll_fake = KEY_X or 0,
            kick = KEY_G or 0,

            quick_hands = KEY_V or 0,
            firemode = KEY_B or 0,
            check_ammo = {Mod = KEY_LALT_C, Key = KEY_T or 0},
            unload_ammo = {Mod = KEY_LALT_C, Key = KEY_R or 0},
            reload_floor = {Mod = KEY_LCTRL_C, Key = KEY_R or 0},
            toggle_laser = {Mod = KEY_LCTRL_C, Key = KEY_T or 0},
            td_laser_mode = {Mod = KEY_LSHIFT_C, Key = KEY_T or 0},
            td_flashlight_mode = {Mod = KEY_LSHIFT_C, Key = KEY_F or 0},
            shoulder_swap = MOUSE_4 or 0,
            posture_cycle = MOUSE_5 or 0,
            posture_reset = {Mod = KEY_LALT_C, Key = KEY_X or 0},
            blindfire_overhead = {Mod = KEY_LALT_C, Key = KEY_W or 0},
            blindfire_side = {Mod = KEY_LALT_C, Key = KEY_D or 0},
            posture_point = {Mod = KEY_LALT_C, Key = KEY_Q or 0},
            posture_low = {Mod = KEY_LALT_C, Key = KEY_S or 0},
            posture_high = 0,
            inspect_weapon = KEY_L or 0,
            place_bipod = {Mod = KEY_LALT_C, Key = KEY_V or 0},
            drop_weapon = KEY_DELETE_C,

            attachments_menu = {Mod = KEY_LALT_C, Key = KEY_M or 0},
            ammo_menu = KEY_O or 0,
            equipment_menu = {Mod = KEY_LALT_C, Key = KEY_O or 0},
            monologues_menu = 0,
            voicepacks_menu = 0,
            suicide = KEY_K or 0,
            toggle_thirdperson = 0,
            ai_disable = 0,
            ai_enable = 0,
            ai_ignore_on = 0,
            ai_ignore_off = 0
        }
    }
}

local FORBIDDEN_BUTTONS = {
    [MOUSE_LEFT or 107] = true,
    [KEY_ESCAPE or 70] = true,
    [MOUSE_WHEEL_UP or 112] = true,
    [MOUSE_WHEEL_DOWN or 113] = true
}

function K.IsValidButtonCode(code)
    if not isnumber(code) then
        return false
    end

    if code ~= math.floor(code) then
        return false
    end

    local maxCode = BUTTON_CODE_LAST or 171
    if code < 0 or code > maxCode then
        return false
    end

    if FORBIDDEN_BUTTONS[code] then
        return false
    end

    return true
end

function K.MakeBindSignature(modCode, keyCode)
    local k = isnumber(keyCode) and math.floor(keyCode) or 0
    if k <= 0 then
        return nil
    end

    local m = isnumber(modCode) and math.floor(modCode) or 0
    if m <= 0 or m == k or not K.IsModifierButton(m) then
        return "0:" .. tostring(k)
    end

    return tostring(m) .. ":" .. tostring(k)
end

function K.EncodeBindSpec(modCode, keyCode)
    local k = isnumber(keyCode) and math.floor(keyCode) or 0
    if k <= 0 or not K.IsValidButtonCode(k) then
        return 0
    end

    local m = isnumber(modCode) and math.floor(modCode) or 0
    if m > 0 and m ~= k and K.IsModifierButton(m) and K.IsValidButtonCode(m) then
        return {Mod = m, Key = k}
    end

    return k
end

function K.NormalizeBindSpec(rawVal)
    local modCode = 0
    local keyCode = 0

    if istable(rawVal) then
        if isstring(rawVal.ModName) and rawVal.ModName ~= "" and input then
            modCode = input.GetKeyCode(rawVal.ModName) or 0
        end

        if (not modCode or modCode <= 0) and isnumber(rawVal.Mod) then
            modCode = math.floor(rawVal.Mod)
        end

        if isstring(rawVal.KeyName) and rawVal.KeyName ~= "" and input then
            keyCode = input.GetKeyCode(rawVal.KeyName) or 0
        end

        if (not keyCode or keyCode <= 0) and isnumber(rawVal.Key) then
            keyCode = math.floor(rawVal.Key)
        end

        if (not keyCode or keyCode <= 0) and isnumber(rawVal.Code) then
            keyCode = math.floor(rawVal.Code)
        end
    elseif isnumber(rawVal) then
        keyCode = math.floor(rawVal)
    elseif isstring(rawVal) and rawVal ~= "" then
        local trimmed = string.Trim(rawVal)
        local plusPos = string.find(trimmed, "+", 1, true)
        if plusPos and input then
            local modStr = string.Trim(string.sub(trimmed, 1, plusPos - 1))
            local keyStr = string.Trim(string.sub(trimmed, plusPos + 1))
            modCode = input.GetKeyCode(modStr) or 0
            keyCode = input.GetKeyCode(keyStr) or 0
        elseif input then
            keyCode = input.GetKeyCode(trimmed) or 0
        end
    end

    if keyCode <= 0 or not K.IsValidButtonCode(keyCode) then
        return 0, 0
    end

    if modCode <= 0 or modCode == keyCode or not K.IsModifierButton(modCode) or not K.IsValidButtonCode(modCode) then
        modCode = 0
    end

    return modCode, keyCode
end
