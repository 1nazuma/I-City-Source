hg.settings = hg.settings or {}
hg.settings.tbl = hg.settings.tbl or {}
hg.settings.order = hg.settings.order or {}
hg.settings.itemOrder = hg.settings.itemOrder or {}

function hg.settings:AddOpt( strCategory, strConVar, strTitle, bDecimals, bString, category, choices )
    if not self.tbl[strCategory] then
        self.tbl[strCategory] = {}
        self.itemOrder[strCategory] = {}
        table.insert(self.order, strCategory)
    end

    if not self.tbl[strCategory][strConVar] then
        table.insert(self.itemOrder[strCategory], strConVar)
    end

    self.tbl[strCategory][strConVar] = { strCategory, strConVar, strTitle, bDecimals or false, bString or false, category, choices }
end
local hg_firstperson_death = CreateClientConVar("hg_firstperson_death", "0", true, false, "Toggle first-person death camera view", 0, 1)
local hg_font = CreateClientConVar("hg_font", "Bahnschrift", true, false, "change every text font to selected because ui customization is cool")
local hg_attachment_draw_distance = CreateClientConVar("hg_attachment_draw_distance", 0, true, nil, "distance to draw attachments", 0, 4096)
local hg_flashlight_distance = CreateClientConVar("hg_flashlight_distance", 2048, true, false, "Do not render other players' flashlight projectors beyond this distance. 0 = unlimited.", 0, 8192)
local hg_flashlight_shadows = CreateClientConVar("hg_flashlight_shadows", 1, true, false, "Render shadows from flashlight projected textures. Disabling can improve performance.", 0, 1)
local hg_scope_always_render = CreateClientConVar("hg_scope_always_render", 0, true, false, "Render the magnified scope view even when not aiming (legacy behavior).", 0, 1)
local hg_physbullets = CreateClientConVar("hg_physbullets", "0", false, false, "Use physical bullets on the server (server admin only).", 0, 1)

local physBulletsServerValue = false

cvars.AddChangeCallback("hg_physbullets", function()
	local enabled = hg_physbullets:GetBool()
	if enabled == physBulletsServerValue then return end
	net.Start("hg_physbullets_set")
	net.WriteBool(enabled)
	net.SendToServer()
end, "hg_physbullets_menu_request")

net.Receive("hg_physbullets_state", function()
	local enabled = net.ReadBool()
	physBulletsServerValue = enabled
	SetGlobalBool("PhysBullets_ReplaceDefault", enabled)
	RunConsoleCommand("hg_physbullets", enabled and "1" or "0")
end)

hook.Add("InitPostEntity", "hg_physbullets_menu_sync", function()
	net.Start("hg_physbullets_get")
	net.SendToServer()
end)

xbars = 17
ybars = 30

gradient_l = Material("vgui/gradient-l")

local blur = Material("pp/blurscreen")
local blur2 = Material("effects/shaders/zb_blur" )
local sw, sh = ScrW(), ScrH()

local font = function() -- hg_coolvetica:GetBool() and "Coolvetica" or "Bahnschrift"
    local usefont = "Bahnschrift"

    if hg_font:GetString() ~= "" then
        usefont = hg_font:GetString()
    end

    return usefont
end

local function CreateSettingsFonts()
	local scaled = hg.ScaledFontSize or ScreenScale

	surface.CreateFont("ZCity_setiings_tiny", {
		font = font(),
		size = scaled(7),
		weight = 100,
		extended = true
	})

	surface.CreateFont("ZCity_setiings_fine", {
		font = font(),
		size = scaled(10),
		weight = 100,
		extended = true
	})

	surface.CreateFont("ZCity_setiings_category", {
		font = font(),
		size = scaled(15),
		weight = 100,
		extended = true
	})
end

CreateSettingsFonts()
hook.Add("OnScreenSizeChanged", "ZC_Settings_Fonts", CreateSettingsFonts)
hook.Add("HG_FontChanged", "ZC_Settings_Fonts", CreateSettingsFonts)


hg.settings:AddOpt("UI", "hg_language", "settings.opt.hg_language", false, false, "combo", hg.Lang and hg.Lang.Choices or {{"auto", "lang.auto"}, {"en", "English"}, {"zh-CN", "简体中文"}, {"ru", "Русский"}})
hg.settings:AddOpt("UI", "hg_font", "settings.opt.hg_font", false, true)
hg.settings:AddOpt("UI", "zchat_fontsize", "settings.opt.zchat_fontsize")
hg.settings:AddOpt("UI", "zchat_showtextboxinactive", "settings.opt.zchat_showtextboxinactive")
hg.settings:AddOpt("UI", "hg_tactical_inspect_hud", "settings.opt.hg_tactical_inspect_hud", nil, nil, "bool")
hg.settings:AddOpt("UI", "hg_tactical_inspect_theme", "settings.opt.hg_tactical_inspect_theme", false, false, "combo", {
	{"0", "settings.ti_theme.bone"},
	{"1", "settings.ti_theme.olive"},
	{"2", "settings.ti_theme.sand"},
	{"3", "settings.ti_theme.rust"},
	{"4", "settings.ti_theme.slate"},
	{"5", "settings.ti_theme.white"}
})
hg.settings:AddOpt("UI", "hg_tactical_inspect_anim", "settings.opt.hg_tactical_inspect_anim", nil, nil, "bool")
hg.settings:AddOpt("UI", "hg_tactical_inspect_ecg", "settings.opt.hg_tactical_inspect_ecg", nil, nil, "bool")
hg.settings:AddOpt("UI", "hg_tactical_lookdown_ammo", "settings.opt.hg_tactical_lookdown_ammo", nil, nil, "bool")

hg.settings:AddOpt("Gameplay","hg_old_notificate", "settings.opt.hg_old_notificate")
hg.settings:AddOpt("Gameplay","hg_cheats", "settings.opt.hg_cheats")
hg.settings:AddOpt("Gameplay","hg_physbullets", "settings.opt.hg_physbullets", nil, nil, "bool")
hg.settings:AddOpt("Gameplay","hg_showthoughts", "settings.opt.hg_showthoughts")
hg.settings:AddOpt("Gameplay","hg_hints", "settings.opt.hg_hints")
hg.settings:AddOpt("Gameplay","hg_gary", "settings.opt.hg_gary")
hg.settings:AddOpt("Gameplay","hg_deathfadeout", "settings.opt.hg_deathfadeout")
hg.settings:AddOpt("Gameplay","hg_appearance_force_random", "settings.opt.hg_appearance_force_random")
--hg_gary
--hg_deathfadeout
if not game.IsDedicated() then
	hg.settings:AddOpt("Server-side settings","hg_toughnpcs", "settings.opt.hg_toughnpcs")
	hg.settings:AddOpt("Server-side settings","hg_thirdperson", "settings.opt.hg_thirdperson")
	hg.settings:AddOpt("Server-side settings","hg_legacycam", "settings.opt.hg_legacycam")
	hg.settings:AddOpt("Server-side settings","hg_ragdollcombat", "settings.opt.hg_ragdollcombat")
	hg.settings:AddOpt("Server-side settings","hg_movement_stamina_debuff", "settings.opt.hg_movement_stamina_debuff")
	hg.settings:AddOpt("Server-side settings","hg_appearance_access_for_all", "settings.opt.hg_appearance_access_for_all", nil, nil, "bool")
	hg.settings:AddOpt("Server-side settings","hg_appearance_custom_model_mode", "settings.opt.hg_appearance_custom_model_mode", nil, nil, "combo", {
		{"0", "settings.custom_mdl.0"},
		{"1", "settings.custom_mdl.1"},
		{"2", "settings.custom_mdl.2"},
		{"3", "settings.custom_mdl.3"}
	})
	hg.settings:AddOpt("Server-side settings","hg_appearance_custom_model_gore", "settings.opt.hg_appearance_custom_model_gore", nil, nil, "bool")
	hg.settings:AddOpt("Server-side settings","hg_voicepack_enable", "settings.opt.hg_voicepack_enable", nil, nil, "bool")
	hg.settings:AddOpt("Server-side settings","hg_voicepack_allow_builtin_tactical", "settings.opt.hg_voicepack_allow_builtin_tactical", nil, nil, "bool")
	hg.settings:AddOpt("Server-side settings","hg_voicepack_override_human_classes", "settings.opt.hg_voicepack_override_human_classes", nil, nil, "bool")
	hg.settings:AddOpt("Server-side settings","hg_nvg_fov_scale", "settings.opt.hg_nvg_fov_scale", true, nil, "int")
	hg.settings:AddOpt("Server-side settings","hg_nvg_thermal_fusion", "settings.opt.hg_nvg_thermal_fusion", false, false, "combo", {
		{"1", "settings.nvg_fusion_policy.modern"},
		{"2", "settings.nvg_fusion_policy.custom"},
		{"0", "settings.nvg_fusion_policy.off"}
	})
	hg.settings:AddOpt("Server-side settings","hg_legacyfake", "settings.opt.hg_legacyfake", true, false, "bool")
    hg.settings:AddOpt("Server-side settings","hg_healanims", "settings.opt.hg_healanims")
	hg.settings:AddOpt("Server-side settings","hg_aimtoshoot", "settings.opt.hg_aimtoshoot", nil, nil, "int")
	hg.settings:AddOpt("Server-side settings","hg_slings", "settings.opt.hg_slings")
	hg.settings:AddOpt("Server-side settings","hg_allow_gopro", "settings.opt.hg_allow_gopro")
	hg.settings:AddOpt("Server-side settings","hg_allow_gopro_pos", "settings.opt.hg_allow_gopro_pos")
	hg.settings:AddOpt("Server-side settings","hg_giveammomul", "settings.opt.hg_giveammomul")
	hg.settings:AddOpt("Server-side settings","hg_ixanims", "settings.opt.hg_ixanims")
	hg.settings:AddOpt("Server-side settings","hg_loadcontent", "settings.opt.hg_loadcontent")
    hg.settings:AddOpt("Server-side settings","homicide_traitoramount", "settings.opt.homicide_traitoramount", nil, nil, "int")
end
--hg_appearance_access_for_all
--hg_legacycam
--hg_toughnpcs

hg.settings:AddOpt("Debug","hg_show_hitposmuzzle", "settings.opt.hg_show_hitposmuzzle")
hg.settings:AddOpt("Debug","hg_setzoompos", "settings.opt.hg_setzoompos")
hg.settings:AddOpt("Debug","hg_show_hitbox", "settings.opt.hg_show_hitbox")

hg.settings:AddOpt("Optimization","hg_potatopc", "settings.opt.hg_potatopc")
hg.settings:AddOpt("Optimization","hg_anims_draw_distance", "settings.opt.hg_anims_draw_distance", true, nil, "int")
hg.settings:AddOpt("Optimization","hg_anim_fps", "settings.opt.hg_anim_fps", nil, nil, "int")
hg.settings:AddOpt("Optimization","hg_attachment_draw_distance", "settings.opt.hg_attachment_draw_distance", true, nil, "int")
hg.settings:AddOpt("Optimization","hg_maxsmoketrails", "settings.opt.hg_maxsmoketrails", nil, nil, "int")
hg.settings:AddOpt("Optimization","hg_tpik_distance", "settings.opt.hg_tpik_distance", true, nil, "int")
hg.settings:AddOpt("Optimization","hg_tpik_min_pixels", "settings.opt.hg_tpik_min_pixels", true, nil, "int")
hg.settings:AddOpt("Optimization","hg_flashlight_distance", "settings.opt.hg_flashlight_distance", true, nil, "int")
hg.settings:AddOpt("Optimization","hg_flashlight_shadows", "settings.opt.hg_flashlight_shadows", nil, nil, "bool")
hg.settings:AddOpt("Optimization","hg_scope_always_render", "settings.opt.hg_scope_always_render", nil, nil, "bool")
hg.settings:AddOpt("Optimization","hg_nvg_fast_postfx", "settings.opt.hg_nvg_fast_postfx", nil, nil, "bool")

hg.settings:AddOpt("Blood","hg_blood_draw_distance", "settings.opt.hg_blood_draw_distance")
hg.settings:AddOpt("Blood","hg_blood_fps", "settings.opt.hg_blood_fps")
hg.settings:AddOpt("Blood","hg_blood_sprites", "settings.opt.hg_blood_sprites")
hg.settings:AddOpt("Blood","hg_old_blood", "settings.opt.hg_old_blood")

hg.settings:AddOpt("Weapons","hg_weaponshotblur_enable", "settings.opt.hg_weaponshotblur_enable")
hg.settings:AddOpt("Weapons","hg_weaponshotblur_mul", "settings.opt.hg_weaponshotblur_mul", true, nil, "int")
hg.settings:AddOpt("Weapons","hg_dynamic_mags", "settings.opt.hg_dynamic_mags")
hg.settings:AddOpt("Weapons","hg_zoomsensitivity", "settings.opt.hg_zoomsensitivity")
hg.settings:AddOpt("Weapons","hg_highpitchgunfire", "settings.opt.hg_highpitchgunfire")

hg.settings:AddOpt("View","hg_firstperson_death", "settings.opt.hg_firstperson_death")
hg.settings:AddOpt("View","hg_fov", "settings.opt.hg_fov")
hg.settings:AddOpt("View","hg_newspectate", "settings.opt.hg_newspectate")
hg.settings:AddOpt("View","hg_cshs_fake", "settings.opt.hg_cshs_fake")
hg.settings:AddOpt("View","hg_gun_cam", "settings.opt.hg_gun_cam")
hg.settings:AddOpt("View","hg_nofovzoom", "settings.opt.hg_nofovzoom")
hg.settings:AddOpt("View","hg_realismcam", "settings.opt.hg_realismcam")
hg.settings:AddOpt("View","hg_gopro", "settings.opt.hg_gopro")
hg.settings:AddOpt("View","hg_newfakecam", "settings.opt.hg_newfakecam")
hg.settings:AddOpt("View","hg_leancam_mul", "settings.opt.hg_leancam_mul", true, nil, "int")
hg.settings:AddOpt("NVG","hg_nvg_monocular_mode", "settings.opt.hg_nvg_monocular_mode", false, false, "combo", {
	{"dual", "settings.nvg_mono.dual"},
	{"classic", "settings.nvg_mono.classic"}
})
hg.settings:AddOpt("NVG","hg_nvg_fov_mode", "settings.opt.hg_nvg_fov_mode", false, false, "combo", {
	{"tube", "settings.nvg_fov_mode.tube"},
	{"global", "settings.nvg_fov_mode.global"}
})
hg.settings:AddOpt("NVG","hg_nvg_monocular_eye", "settings.opt.hg_nvg_monocular_eye", false, false, "combo", {
	{"right", "settings.nvg_eye.right"},
	{"left", "settings.nvg_eye.left"},
	{"center", "settings.nvg_eye.center"}
})
hg.settings:AddOpt("NVG","hg_nvg_phosphor", "settings.opt.hg_nvg_phosphor", false, false, "combo", {
	{"device", "settings.nvg_phosphor.device"},
	{"white", "settings.nvg_phosphor.white"},
	{"green", "settings.nvg_phosphor.green"},
	{"amber", "settings.nvg_phosphor.amber"}
})
hg.settings:AddOpt("NVG","hg_nvg_autogate", "settings.opt.hg_nvg_autogate", nil, nil, "bool")
hg.settings:AddOpt("NVG","hg_nvg_per_tube_autogate", "settings.opt.hg_nvg_per_tube_autogate", nil, nil, "bool")
hg.settings:AddOpt("NVG","hg_nvg_ir_isolation", "settings.opt.hg_nvg_ir_isolation", false, false, "combo", {
	{"1", "settings.nvg_ir_iso.full"},
	{"2", "settings.nvg_ir_iso.half"},
	{"0", "settings.nvg_ir_iso.off"}
})
hg.settings:AddOpt("NVG","hg_nvg_ir_brightness", "settings.opt.hg_nvg_ir_brightness", true, nil, "int")
hg.settings:AddOpt("NVG","hg_nvg_fusion_enabled", "settings.opt.hg_nvg_fusion_enabled", nil, nil, "bool")
hg.settings:AddOpt("NVG","hg_nvg_fusion_mode", "settings.opt.hg_nvg_fusion_mode", false, false, "combo", {
	{"outline", "settings.nvg_fusion_mode.outline"},
	{"highlight", "settings.nvg_fusion_mode.highlight"},
	{"full", "settings.nvg_fusion_mode.full"}
})
hg.settings:AddOpt("NVG","hg_nvg_fusion_palette", "settings.opt.hg_nvg_fusion_palette", false, false, "combo", {
	{"amber", "settings.nvg_fusion_pal.amber"},
	{"white", "settings.nvg_fusion_pal.white"},
	{"red", "settings.nvg_fusion_pal.red"}
})
hg.settings:AddOpt("NVG","hg_nvg_fusion_intensity", "settings.opt.hg_nvg_fusion_intensity", true, nil, "int")
hg.settings:AddOpt("NVG","hg_nvg_fusion_eye", "settings.opt.hg_nvg_fusion_eye", false, false, "combo", {
	{"right", "settings.nvg_fusion_eye.right"},
	{"left", "settings.nvg_fusion_eye.left"},
	{"right_fixed", "settings.nvg_fusion_eye.right_fixed"},
	{"left_fixed", "settings.nvg_fusion_eye.left_fixed"},
	{"center", "settings.nvg_fusion_eye.center"},
	{"full", "settings.nvg_fusion_eye.full"}
})
hg.settings:AddOpt("NVG","hg_nvg_fusion_radius", "settings.opt.hg_nvg_fusion_radius", true, nil, "int")
hg.settings:AddOpt("NVG","hg_nvg_fusion_ring", "settings.opt.hg_nvg_fusion_ring", false, false, "combo", {
	{"reticle", "settings.nvg_fusion_ring.reticle"},
	{"thin", "settings.nvg_fusion_ring.thin"},
	{"off", "settings.nvg_fusion_ring.off"}
})
--hg_hints
--hg_leancam_mul
  --hg_newfakecam
hg.settings:AddOpt("Sound","hg_dmusic", "settings.opt.hg_dmusic")
hg.settings:AddOpt("Sound","hg_quietshots", "settings.opt.hg_quietshots")
hg.settings:AddOpt("Sound","hg_gunshotvolume", "settings.opt.hg_gunshotvolume", true, nil, "int")
hg.settings:AddOpt("Sound","hg_distortedsounds", "settings.opt.hg_distortedsounds")


function hg.CreateCategory(ctgName, ParentPanel, yPos)
    local catH = math.max(math.floor(ParentPanel:GetTall() * 0.07), ((hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_setiings_category")) or 30) + 14)
    local contentW = math.max(240, ParentPanel:GetWide() - 26)
    local pppanel = vgui.Create('DPanel', ParentPanel)
    pppanel:SetSize(contentW, catH)
    pppanel:SetPos(6, yPos)
    local catKey = "settings.cat." .. ctgName
    pppanel.Paint = function(self,w,h)
        surface.SetDrawColor(60,60,60,145)
        surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(42, 42, 42, 184)
		surface.DrawRect(0, h-5, w, 5)
    
        local label = (hg.Lang and hg.Lang.Exists(catKey)) and hg.L(catKey) or ctgName
        draw.SimpleText(label, 'ZCity_setiings_category', w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    return pppanel
end

function hg.GetConVarType(convar)
    local stringv = convar:GetString()
    local floatVal = convar:GetFloat()
    local intVal = convar:GetInt()
    local boolVal = convar:GetBool()

    if (stringv == '0' and not boolVal) or (stringv == '1' and boolVal) then
        return 'bool'
    end

    if tonumber(stringv) and math.floor(stringv) == floatVal then
        if intVal == floatVal then
            return "int"
        end
    end

    return "string"
end

local function SetConVarValue(convar, value)
    if not convar then
        return
    end

    local name = convar.GetName and convar:GetName()
    if not name or name == "" then
        return
    end

    if isbool(value) then
        RunConsoleCommand(name, value and "1" or "0")
        return
    end

    RunConsoleCommand(name, tostring(value))
end

local clr_1 = Color(255,255,255,104)
local clr_2 = Color(122,122,122,104)
local clr_3 = Color(28,28,28)
local clr_4 = Color(0, 0, 0, 30)
local clr_5 = Color(30, 29, 29, 30)
local clr_6 = Color(255, 255, 255, 100)
local clr_7 = Color(255, 255, 255, 200)
local clr_8 = Color(70, 130, 180)
local function parseBoolValue(v)
    if isbool(v) then return v end
    local num = tonumber(v)
    if num ~= nil then
        return num ~= 0
    end
    return string.lower(tostring(v or "")) == "true"
end

function hg.CreateButton(buttonData, convarName, ParentPanel, yPos)
    local convar = GetConVar(convarName)

    if not convar then 
        return 
    end
    local fineH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_setiings_fine")) or 22
    local subH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_setiings_tiny")) or 16
    local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20
    local rowH = math.max(math.floor(ParentPanel:GetTall() / 15), fineH + subH + 16)
    local contentW = math.max(240, ParentPanel:GetWide() - 26)

    local pppanel = vgui.Create('DPanel', ParentPanel)
    pppanel:SetSize(contentW, rowH)
    pppanel:SetPos(6, yPos)

    local pw, ph = pppanel:GetWide(), pppanel:GetTall()
    local rSize = math.max(22, math.floor(subH + 4))
    local rightEdge = pw - rSize - 12

    local titleKey = buttonData[3]
    local helpKey = "settings.help." .. convarName
    local convarType = buttonData[6] or hg.GetConVarType(convar)
    pppanel.Paint = function(self,w,h)
        surface.SetDrawColor(43, 43, 43,145)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(47, 47, 47,145)
        surface.DrawRect(0, h-3, w, 3)

        local titleText = (hg.Lang and hg.Lang.Exists(titleKey)) and hg.L(titleKey) or titleKey
        local helpText = (hg.Lang and hg.Lang.Exists(helpKey)) and hg.L(helpKey) or convar:GetHelpText()
        draw.SimpleText(titleText, 'ZCity_setiings_fine', 18, math.floor(h * 0.5 - subH * 0.52), clr_1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(helpText, 'ZCity_setiings_tiny', 18, math.floor(h * 0.5 + fineH * 0.46), clr_2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local syncControl = nil

    local resetBtn = vgui.Create("DButton", pppanel)
    resetBtn:SetSize(rSize, rSize)
    resetBtn:SetPos(pw - rSize - 4, math.floor(ph * 0.5 - rSize * 0.5))
    resetBtn:SetText("")
    resetBtn:SetTooltip((hg.Lang and hg.Lang.Exists("settings.reset_default")) and hg.L("settings.reset_default") or "Reset default")
    resetBtn.Paint = function(self, w, h)
        surface.SetDrawColor(self:IsHovered() and Color(130, 35, 35, 225) or Color(50, 50, 54, 180))
        surface.DrawRect(0, 0, w, h)
        draw.SimpleText("↺", "ZCity_Tiny", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    resetBtn.DoClick = function()
        if not convar then return end
        local defVal = convar:GetDefault()
        if defVal == nil then return end
        RunConsoleCommand(convarName, defVal)
        if syncControl then
            syncControl(defVal)
        end
        surface.PlaySound("shitty/tap-resonant.wav")
    end

    if convarType == 'bool' then
        local toggleW = math.max(54, math.floor(pw / 18))
        local toggleH = math.max(26, math.floor(ph * 0.5))
        local toggle = vgui.Create('DButton', pppanel)
        toggle:SetSize(toggleW, toggleH)
        toggle:SetPos(rightEdge - toggleW, math.floor(ph * 0.5 - toggleH * 0.5))
        toggle:SetText('')
        
        local animProgress = convar:GetBool() and 1 or 0
        local targetProgress = animProgress
        local pendingBool = nil
        local pendingUntil = 0

        syncControl = function(val)
            local b = parseBoolValue(val)
            targetProgress = b and 1 or 0
            pendingBool = b
            pendingUntil = CurTime() + 0.15
        end
        
        function toggle:Paint(w, h)
            if convar then
                local actual = convar:GetBool()
                if pendingBool ~= nil and (actual == pendingBool or CurTime() >= pendingUntil) then
                    pendingBool = nil
                end
                if pendingBool == nil then
                    targetProgress = actual and 1 or 0
                end
            end

            if math.abs(animProgress - targetProgress) < 0.005 then
                animProgress = targetProgress
            elseif animProgress ~= targetProgress then
                animProgress = Lerp(FrameTime() * 8, animProgress, targetProgress)
            end
            
            local bgColor = Color(
                Lerp(animProgress, 180, 80),  
                Lerp(animProgress, 30, 120),  
                Lerp(animProgress, 30, 50)   
            )
            
            local shadowColor = Color(0, 0, 0, Lerp(animProgress, 150, 40))
            surface.SetDrawColor(clr_3)
            draw.RoundedBox(0, 0, 0, w, h, clr_3)
            
            surface.SetDrawColor(clr_5)
            draw.RoundedBox(0, 2, 2, w - 4, h - 4, clr_4)
            
            local slsize = h - 12
            local slPos = Lerp(animProgress, 6, w - slsize - 6)
            surface.SetDrawColor(bgColor)
            draw.RoundedBox(0, slPos, 6, slsize, slsize, bgColor)
            surface.SetDrawColor(shadowColor)
            surface.DrawRect(slPos, slsize+4, slsize, 3)
    
            surface.SetDrawColor(clr_6)
        end
        
        function toggle:DoClick()
            if convar then
                local newValue = not convar:GetBool()
                SetConVarValue(convar, newValue)

                surface.PlaySound('glide/headlights_on.wav')
                targetProgress = newValue and 1 or 0
                pendingBool = newValue
                pendingUntil = CurTime() + 0.15
            end
        end
        
    elseif convarType == 'int' then
        local sliderW = math.Clamp(math.floor(pw * 0.24), 165, 320)
        local sliderH = math.max(30, subH + 8)
        local slider = vgui.Create('DNumSlider', pppanel)
        slider:SetSize(sliderW, sliderH)
        slider:SetPos(rightEdge - sliderW, math.floor(ph * 0.5 - sliderH * 0.5))
        slider:SetText('')
        
        local min = convar:GetMin() or 0
        local max = convar:GetMax() or 100
        local decimals = buttonData[4] and 2 or 0
        local syncing = false
        local pendingVal = nil
        local pendingUntil = 0
        
        slider:SetMin(min)
        slider:SetMax(max)
        slider:SetDecimals(decimals)
        slider:SetValue(decimals > 0 and convar:GetFloat() or convar:GetInt())
        
        local function formatVal()
            if decimals > 0 then
                return tostring(math.Round(convar:GetFloat(), decimals))
            end

            return tostring(convar:GetInt())
        end

        local valW = math.max(54, ScreenScale(24))
        local valH = math.max(22, subH + 4)
        local valueLabel = vgui.Create('DLabel', pppanel)
        valueLabel:SetPos(rightEdge - sliderW - valW - 6, math.floor(ph * 0.5 - valH * 0.5))
        valueLabel:SetSize(valW, valH)
        valueLabel:SetContentAlignment(6)
        valueLabel:SetText(formatVal())
        valueLabel:SetTextColor(clr_7)
        valueLabel:SetFont('ZCity_setiings_tiny')

        function slider:OnValueChanged(val)
            if syncing then return end
            if convar then
                local rounded = decimals > 0 and math.Round(val, decimals) or math.Round(val)
                SetConVarValue(convar, rounded)
                pendingVal = rounded
                pendingUntil = CurTime() + 0.15
                valueLabel:SetText(tostring(rounded))
            end
        end

        syncControl = function(val)
            local num = tonumber(val)
            if num == nil then
                num = decimals > 0 and convar:GetFloat() or convar:GetInt()
            end
            local rounded = decimals > 0 and math.Round(num, decimals) or math.Round(num)
            syncing = true
            slider:SetValue(num)
            syncing = false
            valueLabel:SetText(tostring(rounded))
            pendingVal = rounded
            pendingUntil = CurTime() + 0.15
        end
        
        slider.Think = function()
            if not convar then return end
            local isEditing = slider.IsEditing and slider:IsEditing()
            if isEditing then return end

            local actual = decimals > 0 and math.Round(convar:GetFloat(), decimals) or convar:GetInt()
            if pendingVal ~= nil and (actual == pendingVal or CurTime() >= pendingUntil) then
                pendingVal = nil
            end

            if pendingVal == nil then
                valueLabel:SetText(formatVal())
                local tol = decimals > 0 and 0.005 or 0.5
                if math.abs(slider:GetValue() - actual) > tol then
                    syncing = true
                    slider:SetValue(actual)
                    syncing = false
                end
            end
        end
        
    elseif convarType == 'combo' then
        local comboW = math.Clamp(math.floor(pw * 0.22), 145, 240)
        local comboH = math.max(math.floor(ph * 0.52), tinyH + 6)
        local combo = vgui.Create('DComboBox', pppanel)
        combo:SetSize(comboW, comboH)
        combo:SetPos(rightEdge - comboW, math.floor(ph * 0.5 - comboH * 0.5))
        combo:SetSortItems(false)
        combo:SetFont('ZCity_Tiny')
        combo:SetTextColor(color_white)

        local choices = buttonData[7] or {}
        local syncing = false
        local lastSyncedVal = nil
        local pendingVal = nil
        local pendingUntil = 0

        local function selectChoiceByValue(targetVal)
            local targetStr = tostring(targetVal or "")
            local targetLower = string.lower(targetStr)
            local selectedIdx = 1
            local matched = false

            for idx, entry in ipairs(choices) do
                local valStr = tostring(entry[1] or "")
                if valStr == targetStr then
                    selectedIdx = idx
                    matched = true
                    break
                end
            end

            if not matched then
                for idx, entry in ipairs(choices) do
                    local valStr = tostring(entry[1] or "")
                    if string.lower(valStr) == targetLower then
                        selectedIdx = idx
                        break
                    end
                end
            end

            syncing = true
            combo:ChooseOptionID(selectedIdx)
            syncing = false
            lastSyncedVal = targetStr
        end

        local function populateChoices(overrideVal)
            combo:Clear()
            local currentVal = overrideVal ~= nil and tostring(overrideVal) or convar:GetString()

            for _, entry in ipairs(choices) do
                local val = entry[1]
                local label = (hg.Lang and hg.Lang.Exists(entry[2])) and hg.L(entry[2]) or entry[2]
                combo:AddChoice(label, val, tostring(val or "") == currentVal)
            end

            selectChoiceByValue(currentVal)
        end

        combo.Paint = function(self, w, h)
            surface.SetDrawColor(30, 30, 30, 255)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(60, 60, 60, 255)
            surface.DrawOutlinedRect(0, 0, w, h)
        end

        syncControl = function(val)
            local str = tostring(val or "")
            selectChoiceByValue(str)
            pendingVal = str
            pendingUntil = CurTime() + 0.15
        end

        function combo:OnSelect(_, _, data)
            if syncing then return end

            if convar and data ~= nil then
                local str = tostring(data)
                lastSyncedVal = str
                pendingVal = str
                pendingUntil = CurTime() + 0.15
                SetConVarValue(convar, data)
                surface.PlaySound('glide/headlights_on.wav')
            end
        end

        combo.Think = function()
            if not convar or combo:IsMenuOpen() then return end
            local actual = convar:GetString()
            if pendingVal ~= nil and (actual == pendingVal or CurTime() >= pendingUntil) then
                pendingVal = nil
            end
            if pendingVal == nil and actual ~= lastSyncedVal then
                selectChoiceByValue(actual)
            end
        end

        populateChoices()

        hook.Add("HG_LanguageChanged", combo, function(pnl)
            if not IsValid(pnl) then return end
            populateChoices(pendingVal)
        end)

    elseif convarType == 'string' then
        local entryW = math.max(140, math.floor(pw / 8))
        local entryH = math.max(math.floor(ph * 0.52), tinyH + 6)
        local textEntry = vgui.Create('DTextEntry', pppanel)
        textEntry:SetSize(entryW, entryH)
        textEntry:SetPos(rightEdge - entryW, math.floor(ph * 0.5 - entryH * 0.5))
        textEntry:SetText(convar:GetString())
        textEntry:SetUpdateOnType(true) 
        textEntry:SetFont('ZCity_Tiny')
        local syncing = false
    
        textEntry.Paint = function(self, w, h)
            surface.SetDrawColor(30, 30, 30, 255)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(60, 60, 60, 255)
            surface.DrawOutlinedRect(0, 0, w, h)
            
            self:DrawTextEntryText(color_white, clr_8, color_white)
        end

        syncControl = function(val)
            syncing = true
            textEntry:SetText(tostring(val or ""))
            syncing = false
        end
        
        function textEntry:OnValueChange(val)
            if syncing then return end
            if convar then
                SetConVarValue(convar, val)
            end
        end
    end
    
    return pppanel
end

function hg.DrawSettings(ParentPanel)
    ParentPanel:SetAlpha(0)
    ParentPanel.Paint = function(self,w,h)
        local curW, curH = ScrW(), ScrH()

        surface.SetDrawColor(28,28,28,255)
        surface.DrawRect(0, 0, w, h)

        surface.SetDrawColor(107, 107, 107,20)

        for i = 1, (ybars + 1) do
            surface.DrawRect((curW / ybars) * i - (CurTime() * 30 % (curW / ybars)), 0, ScreenScale(1), curH)
        end

        for i = 1, (xbars + 1) do
            surface.DrawRect(0, (curH / xbars) * (i - 1) + (CurTime() * 30 % (curH / xbars)), curW, ScreenScale(1))
        end

        local border_size = ScreenScale(2)

        surface.SetDrawColor(0, 0, 0)
        surface.SetMaterial(gradient_l)
        surface.DrawTexturedRect(0, 0, border_size, curH)
		surface.SetMaterial(blur)
        surface.SetDrawColor(28,28,28,208)
        surface.DrawRect(0, 0, w, h)
    end
    hg.DrawBlur(ParentPanel, 5)
    ParentPanel:AlphaTo(255,0.15,0)
    local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20
    local searchH = math.max(tinyH + 8, ScreenScaleH(15), 28)
    local searchBar = vgui.Create('DTextEntry', ParentPanel)
    searchBar:SetSize(ParentPanel:GetWide() - 20, searchH)
    searchBar:SetPos(10, 10)
    searchBar:SetFont('ZCity_Tiny')
    searchBar:SetPlaceholderText((hg.Lang and hg.Lang.Exists("settings.search_placeholder")) and hg.L("settings.search_placeholder") or "Search settings or ConVar...")
    searchBar:SetUpdateOnType(true)
    searchBar.Paint = function(self, w, h)
        surface.SetDrawColor(28, 28, 32, 235)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(self:HasFocus() and Color(180, 35, 35, 235) or Color(70, 70, 75, 210))
        surface.DrawOutlinedRect(0, 0, w, h)
        self:DrawTextEntryText(color_white, clr_8, color_white)
    end

    local bodyY = searchH + 18
    local bodyH = math.max(120, ParentPanel:GetTall() - bodyY - 8)
    local navW = math.Clamp(math.floor(ParentPanel:GetWide() * 0.19), 155, 225)
    local listX = 10 + navW + 10
    local listW = math.max(300, ParentPanel:GetWide() - listX - 8)

    local navPanel = vgui.Create('DScrollPanel', ParentPanel)
    navPanel:SetPos(10, bodyY)
    navPanel:SetSize(navW, bodyH)
    navPanel.Paint = function(self, w, h)
        surface.SetDrawColor(22, 22, 26, 195)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(75, 75, 82, 160)
        surface.DrawRect(w - 1, 0, 1, h)
    end
    local navVBar = navPanel:GetVBar()
    if IsValid(navVBar) then
        navVBar:SetWide(6)
    end

    local pppanel3 = vgui.Create('DScrollPanel', ParentPanel)
    pppanel3:SetPos(listX, bodyY)
    pppanel3:SetSize(listW, bodyH)
    pppanel3.Paint = function() end

    local categoryAnchors = {}
    local activeCategory = nil
    local scrollTargetY = nil
    local scrollLockCategory = nil

    local origMouseWheeled = pppanel3.OnMouseWheeled
    pppanel3.OnMouseWheeled = function(self, dlta)
        scrollTargetY = nil
        scrollLockCategory = nil
        if origMouseWheeled then
            return origMouseWheeled(self, dlta)
        end
    end

    local clrNavActiveBg = Color(72, 30, 34, 215)
    local clrNavHoverBg = Color(52, 52, 58, 190)
    local clrNavDefaultBg = Color(34, 34, 38, 140)
    local clrNavAccent = Color(205, 45, 45, 255)
    local clrNavCountDim = Color(150, 150, 158, 190)
    local clrNavCountActive = Color(235, 215, 215, 235)
    local clrNavTextIdle = Color(215, 215, 222, 225)

    local function PopulateSettings(filter)
        pppanel3:Clear()
        navPanel:Clear()
        categoryAnchors = {}
        activeCategory = nil
        scrollTargetY = nil
        scrollLockCategory = nil

        local vbar = pppanel3:GetVBar()
        if IsValid(vbar) then
            vbar:SetScroll(0)
        end

        local q = string.lower(string.Trim(filter or ""))
        local yOffset = pppanel3:GetTall() / 100
        local catList = (hg.settings.order and #hg.settings.order > 0) and hg.settings.order or table.GetKeys(hg.settings.tbl)

        for _, categoryName in ipairs(catList) do
            local categoryTable = hg.settings.tbl[categoryName]
            if not categoryTable then continue end

            local catKey = "settings.cat." .. categoryName
            local catLabel = (hg.Lang and hg.Lang.Exists(catKey)) and hg.L(catKey) or categoryName
            local keys = (hg.settings.itemOrder and hg.settings.itemOrder[categoryName]) or table.GetKeys(categoryTable)
            local matchedKeys = {}
            for _, convarName in ipairs(keys) do
                local settingData = categoryTable[convarName]
                if not settingData then continue end
                if q ~= "" then
                    local titleKey = settingData[3]
                    local titleText = (hg.Lang and hg.Lang.Exists(titleKey)) and hg.L(titleKey) or titleKey
                    local hay = string.lower(titleText .. " " .. convarName .. " " .. categoryName .. " " .. catLabel)
                    if not string.find(hay, q, 1, true) then continue end
                end
                matchedKeys[#matchedKeys + 1] = convarName
            end

            if #matchedKeys == 0 then continue end

            categoryAnchors[#categoryAnchors + 1] = {
                name = categoryName,
                y = yOffset,
                count = #matchedKeys,
            }

            local category = hg.CreateCategory(categoryName, pppanel3, yOffset)
            yOffset = yOffset + category:GetTall() + 12

            for _, convarName in ipairs(matchedKeys) do
                local settingData = categoryTable[convarName]
                local vbv = hg.CreateButton(settingData, convarName, pppanel3, yOffset)
                if not vbv then continue end

                yOffset = yOffset + (vbv:GetTall()) + 12
            end
        end

        local navBtnH = math.max(tinyH + 14, 32)
        local navBtnW = math.max(100, navPanel:GetWide() - 14)
        local navY = 6
        for _, entry in ipairs(categoryAnchors) do
            local btn = vgui.Create("DButton", navPanel)
            btn:SetPos(6, navY)
            btn:SetSize(navBtnW, navBtnH)
            btn:SetText("")
            btn.Paint = function(self, w, h)
                local isActive = (activeCategory == entry.name)
                if isActive then
                    surface.SetDrawColor(clrNavActiveBg)
                    surface.DrawRect(0, 0, w, h)
                    surface.SetDrawColor(clrNavAccent)
                    surface.DrawRect(0, 0, 3, h)
                elseif self:IsHovered() then
                    surface.SetDrawColor(clrNavHoverBg)
                    surface.DrawRect(0, 0, w, h)
                else
                    surface.SetDrawColor(clrNavDefaultBg)
                    surface.DrawRect(0, 0, w, h)
                end

                local labelKey = "settings.cat." .. entry.name
                local labelText = (hg.Lang and hg.Lang.Exists(labelKey)) and hg.L(labelKey) or entry.name
                draw.SimpleText(labelText, "ZCity_Tiny", 12, h * 0.5, isActive and color_white or clrNavTextIdle, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(tostring(entry.count), "ZCity_Tiny", w - 8, h * 0.5, isActive and clrNavCountActive or clrNavCountDim, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            btn.DoClick = function()
                activeCategory = entry.name
                scrollLockCategory = entry.name
                scrollTargetY = math.max(0, entry.y - 6)
                surface.PlaySound("shitty/tap-resonant.wav")
            end
            navY = navY + navBtnH + 4
        end

        activeCategory = categoryAnchors[1] and categoryAnchors[1].name or nil

        local pppanel23 = vgui.Create('DPanel', pppanel3)
        pppanel23:SetSize(0, 0)
        pppanel23:SetPos(0, yOffset + 12)
    end

    pppanel3.Think = function()
        local vbar = pppanel3:GetVBar()
        if not IsValid(vbar) then return end

        if vbar.Dragging then
            scrollTargetY = nil
            scrollLockCategory = nil
        end

        local curScroll = vbar:GetScroll()
        local maxScroll = math.max(0, vbar.CanvasSize or 0)

        if scrollTargetY ~= nil then
            local clampedTarget = math.Clamp(scrollTargetY, 0, maxScroll)
            local nextScroll = LerpFT(0.28, curScroll, clampedTarget)
            if math.abs(nextScroll - clampedTarget) <= 1.5 then
                vbar:SetScroll(clampedTarget)
                curScroll = clampedTarget
                scrollTargetY = nil
                scrollLockCategory = nil
            else
                vbar:SetScroll(nextScroll)
                curScroll = nextScroll
            end
        end

        if scrollLockCategory == nil and #categoryAnchors > 0 then
            local found = categoryAnchors[1].name
            for i = 1, #categoryAnchors do
                if categoryAnchors[i].y <= curScroll + 28 then
                    found = categoryAnchors[i].name
                else
                    break
                end
            end
            if maxScroll > 0 and curScroll >= maxScroll - 6 then
                found = categoryAnchors[#categoryAnchors].name
            end
            activeCategory = found
        end
    end

    searchBar.OnValueChange = function(_, val)
        PopulateSettings(val)
    end

    PopulateSettings("")
end
