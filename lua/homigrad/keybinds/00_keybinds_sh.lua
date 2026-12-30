hg = hg or {}
hg.Keybinds = hg.Keybinds or {}

local KB = hg.Keybinds

KB.VERSION = 2
KB.DATA_PATH = "icity_keybinds.json"

KB.Categories = {
    {Id = "tactical", TitleKey = "keybinds.cat.tactical"},
    {Id = "weapon", TitleKey = "keybinds.cat.weapon"},
    {Id = "ui", TitleKey = "keybinds.cat.ui"}
}

-- Note: in lua/weapons/homigrad_base/sh_anim.lua, left lean maps to IN_ALT2 and right lean maps to IN_ALT1.
KB.Actions = {
    {Id = "lean_left", Category = "tactical", Type = "lean", Bit = IN_ALT2, TitleKey = "keybinds.act.lean_left", DescKey = "keybinds.desc.lean_left"},
    {Id = "lean_right", Category = "tactical", Type = "lean", Bit = IN_ALT1, TitleKey = "keybinds.act.lean_right", DescKey = "keybinds.desc.lean_right"},
    {Id = "ragdoll_fake", Category = "tactical", Type = "press", Cmd = "fake", TitleKey = "keybinds.act.ragdoll_fake", DescKey = "keybinds.desc.ragdoll_fake"},
    {Id = "leg_kick", Category = "tactical", Type = "press", Cmd = "hg_kick", TitleKey = "keybinds.act.leg_kick", DescKey = "keybinds.desc.leg_kick"},
    {Id = "hold_breath", Category = "tactical", Type = "hold", CmdDown = "+hmcd_holdbreath", CmdUp = "-hmcd_holdbreath", TitleKey = "keybinds.act.hold_breath", DescKey = "keybinds.desc.hold_breath"},
    {Id = "free_look", Category = "tactical", Type = "hold", CmdDown = "+altlook", CmdUp = "-altlook", TitleKey = "keybinds.act.free_look", DescKey = "keybinds.desc.free_look"},
    {Id = "fix_dislocation", Category = "tactical", Type = "press", Cmd = "hg_fixdislocation", TitleKey = "keybinds.act.fix_dislocation", DescKey = "keybinds.desc.fix_dislocation"},
    {Id = "toggle_nvg", Category = "tactical", Type = "press", Cmd = "hg_enable_nvg", TitleKey = "keybinds.act.toggle_nvg", DescKey = "keybinds.desc.toggle_nvg"},

    {Id = "drop_weapon", Category = "weapon", Type = "press", Cmd = "drop", TitleKey = "keybinds.act.drop_weapon", DescKey = "keybinds.desc.drop_weapon"},
    {Id = "toggle_laser", Category = "weapon", Type = "press", Cmd = "hmcd_togglelaser", TitleKey = "keybinds.act.toggle_laser", DescKey = "keybinds.desc.toggle_laser"},
    {Id = "change_posture", Category = "weapon", Type = "press", Cmd = "hg_change_posture", TitleKey = "keybinds.act.change_posture", DescKey = "keybinds.desc.change_posture"},
    {Id = "inspect_weapon", Category = "weapon", Type = "press", Cmd = "hg_inspect", TitleKey = "keybinds.act.inspect_weapon", DescKey = "keybinds.desc.inspect_weapon"},
    {Id = "place_bipod", Category = "weapon", Type = "press", Cmd = "hg_place_bipod", TitleKey = "keybinds.act.place_bipod", DescKey = "keybinds.desc.place_bipod"},
    {Id = "unload_ammo", Category = "weapon", Type = "press", Cmd = "hg_unload_ammo", TitleKey = "keybinds.act.unload_ammo", DescKey = "keybinds.desc.unload_ammo"},
    {Id = "change_ammotype", Category = "weapon", Type = "press", Cmd = "hg_change_ammotype", TitleKey = "keybinds.act.change_ammotype", DescKey = "keybinds.desc.change_ammotype"},

    {Id = "radial_menu", Category = "ui", Type = "radial", TitleKey = "keybinds.act.radial_menu", DescKey = "keybinds.desc.radial_menu"},
    {Id = "walkie_freq", Category = "ui", Type = "press", Cmd = "hg_walkietalkie_adjust", TitleKey = "keybinds.act.walkie_freq", DescKey = "keybinds.desc.walkie_freq"},
    {Id = "guilt_menu", Category = "ui", Type = "press", Cmd = "hg_guilt_menu", TitleKey = "keybinds.act.guilt_menu", DescKey = "keybinds.desc.guilt_menu"}
}

KB.ActionById = {}

for _, act in ipairs(KB.Actions) do
    KB.ActionById[act.Id] = act
end

KB.PresetOrder = {"icity", "cod", "apex", "bf"}

KB.Presets = {
    icity = {
        TitleKey = "keybinds.preset.icity",
        DescKey = "keybinds.preset.icity.desc",
        ads_qe_lean = false,
        lean_toggle = false,
        binds = {
            radial_menu = KEY_Q,
            lean_left = KEY_Z,
            lean_right = KEY_C,
            ragdoll_fake = KEY_X,
            leg_kick = KEY_V,
            drop_weapon = KEY_G,
            toggle_laser = KEY_T,
            change_posture = KEY_B,
            inspect_weapon = KEY_I,
            place_bipod = KEY_Y,
            unload_ammo = KEY_U,
            change_ammotype = KEY_O,
            hold_breath = KEY_LSHIFT,
            free_look = MOUSE_4,
            fix_dislocation = KEY_H,
            toggle_nvg = KEY_N,
            walkie_freq = KEY_K,
            guilt_menu = KEY_F2
        }
    },
    cod = {
        TitleKey = "keybinds.preset.cod",
        DescKey = "keybinds.preset.cod.desc",
        ads_qe_lean = true,
        lean_toggle = false,
        binds = {
            radial_menu = MOUSE_4,
            lean_left = KEY_Q,
            lean_right = KEY_NONE,
            ragdoll_fake = KEY_Z,
            leg_kick = KEY_V,
            place_bipod = MOUSE_5,
            free_look = KEY_LALT,
            drop_weapon = KEY_G,
            toggle_laser = KEY_T,
            change_posture = KEY_B,
            inspect_weapon = KEY_I,
            hold_breath = KEY_LSHIFT,
            unload_ammo = KEY_U,
            change_ammotype = KEY_O,
            fix_dislocation = KEY_H,
            toggle_nvg = KEY_N,
            walkie_freq = KEY_K,
            guilt_menu = KEY_F2
        }
    },
    apex = {
        TitleKey = "keybinds.preset.apex",
        DescKey = "keybinds.preset.apex.desc",
        ads_qe_lean = false,
        lean_toggle = false,
        binds = {
            radial_menu = MOUSE_4,
            leg_kick = KEY_V,
            toggle_laser = KEY_H,
            inspect_weapon = KEY_N,
            change_posture = KEY_B,
            lean_left = KEY_Z,
            lean_right = KEY_C,
            ragdoll_fake = KEY_X,
            place_bipod = MOUSE_5,
            drop_weapon = KEY_G,
            hold_breath = KEY_LSHIFT,
            free_look = KEY_LALT,
            unload_ammo = KEY_U,
            change_ammotype = KEY_O,
            fix_dislocation = KEY_J,
            toggle_nvg = KEY_M,
            walkie_freq = KEY_K,
            guilt_menu = KEY_F2
        }
    },
    bf = {
        TitleKey = "keybinds.preset.bf",
        DescKey = "keybinds.preset.bf.desc",
        ads_qe_lean = true,
        lean_toggle = false,
        binds = {
            radial_menu = MOUSE_4,
            leg_kick = KEY_F,
            ragdoll_fake = KEY_Z,
            toggle_laser = KEY_T,
            change_posture = KEY_V,
            place_bipod = KEY_B,
            inspect_weapon = KEY_I,
            drop_weapon = KEY_G,
            hold_breath = KEY_LSHIFT,
            free_look = KEY_LALT,
            lean_left = KEY_Q,
            lean_right = KEY_NONE,
            unload_ammo = KEY_U,
            change_ammotype = KEY_O,
            fix_dislocation = KEY_H,
            toggle_nvg = KEY_N,
            walkie_freq = KEY_K,
            guilt_menu = KEY_F2
        }
    }
}

KB.BlockedDefaultBinds = {
    ["+menu"] = true,
    ["+menu_context"] = true,
    ["gmod_undo"] = true,
    ["undo"] = true,
    ["impulse 100"] = true,
    ["noclip"] = true
}

KB.AllowedCriticalBinds = {
    ["+forward"] = true,
    ["+back"] = true,
    ["+moveleft"] = true,
    ["+moveright"] = true,
    ["+jump"] = true,
    ["+duck"] = true,
    ["+speed"] = true,
    ["+walk"] = true,
    ["+attack"] = true,
    ["+attack2"] = true,
    ["+reload"] = true,
    ["+voicerecord"] = true,
    ["messagemode"] = true,
    ["messagemode2"] = true,
    ["cancelselect"] = true,
    ["toggleconsole"] = true,
    ["invnext"] = true,
    ["invprev"] = true,
    ["lastinv"] = true,
    ["slot1"] = true,
    ["slot2"] = true,
    ["slot3"] = true,
    ["slot4"] = true,
    ["slot5"] = true,
    ["slot6"] = true,
    ["slot7"] = true,
    ["slot8"] = true,
    ["slot9"] = true,
    ["slot0"] = true
}

if CLIENT then
    local SPECIAL_KEY_NAMES = {
        [KEY_NONE] = "NONE",
        [MOUSE_LEFT] = "LMB",
        [MOUSE_RIGHT] = "RMB",
        [MOUSE_MIDDLE] = "MMB",
        [MOUSE_4] = "Mouse4",
        [MOUSE_5] = "Mouse5",
        [KEY_LSHIFT] = "LShift",
        [KEY_RSHIFT] = "RShift",
        [KEY_LCONTROL] = "LCtrl",
        [KEY_RCONTROL] = "RCtrl",
        [KEY_LALT] = "LAlt",
        [KEY_RALT] = "RAlt",
        [KEY_SPACE] = "Space",
        [KEY_TAB] = "Tab",
        [KEY_CAPSLOCK] = "CapsLock"
    }

    function KB.GetKeyName(code)
        code = tonumber(code) or KEY_NONE

        if code == KEY_NONE then
            return (hg.Lang and hg.Lang.Get("keybinds.unbound")) or "Unbound"
        end

        if SPECIAL_KEY_NAMES[code] then
            return SPECIAL_KEY_NAMES[code]
        end

        local raw = input.GetKeyName(code)

        if isstring(raw) and raw ~= "" then
            return string.upper(raw)
        end

        return "KEY_" .. tostring(code)
    end
end
