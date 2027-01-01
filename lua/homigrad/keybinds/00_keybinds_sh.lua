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
        Id = "posture_high",
        Category = "weapons",
        TitleKey = "keybinds.act.posture_high",
        DescKey = "keybinds.desc.posture_high",
        Kind = "cmd_press",
        Cmd = "hg_change_posture",
        Args = {"3"},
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

K.BuiltinOrder = {"zcity_default", "1nazuma"}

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
            unload_ammo = 0,
            td_flashlight_mode = 0,
            td_laser_mode = 0,
            loot = 0,
            phrase = 0,
            toggle_nvg = 0,
            ammo_menu = 0,
            attachments_menu = 0,
            equipment_menu = 0,
            monologues_menu = 0,
            voicepacks_menu = 0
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
