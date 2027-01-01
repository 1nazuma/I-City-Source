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
local hg_attachment_draw_distance = CreateClientConVar("hg_attachment_draw_distance", 1200, true, nil, "distance to draw attachments", 0, 4096)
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
hg.settings:AddOpt("Optimization","hg_dream_screenshots", "settings.opt.hg_dream_screenshots", nil, nil, "bool")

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
hg.settings:AddOpt("View","hg_nvg_monocular_mode", "settings.opt.hg_nvg_monocular_mode", false, false, "combo", {
	{"dual", "settings.nvg_mono.dual"},
	{"classic", "settings.nvg_mono.classic"}
})
hg.settings:AddOpt("View","hg_nvg_fov_mode", "settings.opt.hg_nvg_fov_mode", false, false, "combo", {
	{"tube", "settings.nvg_fov_mode.tube"},
	{"global", "settings.nvg_fov_mode.global"}
})
hg.settings:AddOpt("View","hg_nvg_monocular_eye", "settings.opt.hg_nvg_monocular_eye", false, false, "combo", {
	{"right", "settings.nvg_eye.right"},
	{"left", "settings.nvg_eye.left"},
	{"center", "settings.nvg_eye.center"}
})
hg.settings:AddOpt("View","hg_nvg_phosphor", "settings.opt.hg_nvg_phosphor", false, false, "combo", {
	{"device", "settings.nvg_phosphor.device"},
	{"white", "settings.nvg_phosphor.white"},
	{"green", "settings.nvg_phosphor.green"},
	{"amber", "settings.nvg_phosphor.amber"}
})
hg.settings:AddOpt("View","hg_nvg_autogate", "settings.opt.hg_nvg_autogate", nil, nil, "bool")
hg.settings:AddOpt("View","hg_nvg_ir_isolation", "settings.opt.hg_nvg_ir_isolation", false, false, "combo", {
	{"1", "settings.nvg_ir_iso.full"},
	{"2", "settings.nvg_ir_iso.half"},
	{"0", "settings.nvg_ir_iso.off"}
})
hg.settings:AddOpt("View","hg_nvg_ir_brightness", "settings.opt.hg_nvg_ir_brightness", true, nil, "int")
hg.settings:AddOpt("View","hg_nvg_fusion_enabled", "settings.opt.hg_nvg_fusion_enabled", nil, nil, "bool")
hg.settings:AddOpt("View","hg_nvg_fusion_mode", "settings.opt.hg_nvg_fusion_mode", false, false, "combo", {
	{"outline", "settings.nvg_fusion_mode.outline"},
	{"highlight", "settings.nvg_fusion_mode.highlight"},
	{"full", "settings.nvg_fusion_mode.full"}
})
hg.settings:AddOpt("View","hg_nvg_fusion_palette", "settings.opt.hg_nvg_fusion_palette", false, false, "combo", {
	{"amber", "settings.nvg_fusion_pal.amber"},
	{"white", "settings.nvg_fusion_pal.white"},
	{"red", "settings.nvg_fusion_pal.red"}
})
hg.settings:AddOpt("View","hg_nvg_fusion_intensity", "settings.opt.hg_nvg_fusion_intensity", true, nil, "int")
hg.settings:AddOpt("View","hg_nvg_fusion_eye", "settings.opt.hg_nvg_fusion_eye", false, false, "combo", {
	{"right", "settings.nvg_fusion_eye.right"},
	{"left", "settings.nvg_fusion_eye.left"},
	{"right_fixed", "settings.nvg_fusion_eye.right_fixed"},
	{"left_fixed", "settings.nvg_fusion_eye.left_fixed"},
	{"center", "settings.nvg_fusion_eye.center"},
	{"full", "settings.nvg_fusion_eye.full"}
})
hg.settings:AddOpt("View","hg_nvg_fusion_radius", "settings.opt.hg_nvg_fusion_radius", true, nil, "int")
hg.settings:AddOpt("View","hg_nvg_fusion_ring", "settings.opt.hg_nvg_fusion_ring", false, false, "combo", {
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
    local pppanel = vgui.Create('DPanel', ParentPanel)
    pppanel:SetSize(ParentPanel:GetWide() / 1.05, catH)
    pppanel:SetPos(ParentPanel:GetWide() / 2 - pppanel:GetWide() / 2, yPos)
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
function hg.CreateButton(buttonData, convarName, ParentPanel, yPos)
    local convar = GetConVar(convarName)

    if not convar then 
        return 
    end
    local fineH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_setiings_fine")) or 22
    local subH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_setiings_tiny")) or 16
    local tinyH = (hg.MeasureFontHeight and hg.MeasureFontHeight("ZCity_Tiny")) or 20
    local rowH = math.max(math.floor(ParentPanel:GetTall() / 15), fineH + subH + 16)

    local pppanel = vgui.Create('DPanel', ParentPanel)
    pppanel:SetSize(ParentPanel:GetWide() / 1.05, rowH)
    pppanel:SetPos(ParentPanel:GetWide() / 2 - pppanel:GetWide() / 2, yPos)

    local pw, ph = pppanel:GetWide(), pppanel:GetTall()
    local rSize = math.max(22, math.floor(subH + 4))
    local rightEdge = pw - rSize - 12

    local titleKey = buttonData[3]
    local helpKey = "settings.help." .. convarName
    convarType = buttonData[6] or hg.GetConVarType(convar)
    pppanel.Paint = function(self,w,h)
        surface.SetDrawColor(43, 43, 43,145)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(47, 47, 47,145)
        surface.DrawRect(0, h-3, w, 3)

        local titleText = (hg.Lang and hg.Lang.Exists(titleKey)) and hg.L(titleKey) or titleKey
        local helpText = (hg.Lang and hg.Lang.Exists(helpKey)) and hg.L(helpKey) or convar:GetHelpText()
        draw.SimpleText(titleText, 'ZCity_setiings_fine', 30, math.floor(h * 0.5 - subH * 0.52), clr_1, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(helpText, 'ZCity_setiings_tiny', 30, math.floor(h * 0.5 + fineH * 0.46), clr_2, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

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
        if convar and convar:GetDefault() then
            RunConsoleCommand(convarName, convar:GetDefault())
            surface.PlaySound("shitty/tap-resonant.wav")
        end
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
        
        function toggle:Paint(w, h)
            if animProgress ~= targetProgress then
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
            end
        end
        
    elseif convarType == 'int' then
        local sliderW = math.Clamp(math.floor(pw * 0.24), 200, 360)
        local sliderH = math.max(30, subH + 8)
        local slider = vgui.Create('DNumSlider', pppanel)
        slider:SetSize(sliderW, sliderH)
        slider:SetPos(rightEdge - sliderW, math.floor(ph * 0.5 - sliderH * 0.5))
        slider:SetText('')
        
        local min = convar:GetMin() or 0
        local max = convar:GetMax() or 100
        local decimals = buttonData[4] and 2 or 0
        
        slider:SetMin(min)
        slider:SetMax(max)
        slider:SetDecimals(decimals)
        slider:SetValue(decimals > 0 and convar:GetFloat() or convar:GetInt())
        
        function slider:OnValueChanged(val)
            if convar then
                SetConVarValue(convar, decimals > 0 and math.Round(val, decimals) or math.Round(val))
            end
        end
        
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
        
        slider.Think = function()
            if convar then
                valueLabel:SetText(formatVal())
            end
        end
        
    elseif convarType == 'combo' then
        local comboW = math.max(150, math.floor(pw / 5.5))
        local comboH = math.max(math.floor(ph * 0.52), tinyH + 6)
        local combo = vgui.Create('DComboBox', pppanel)
        combo:SetSize(comboW, comboH)
        combo:SetPos(rightEdge - comboW, math.floor(ph * 0.5 - comboH * 0.5))
        combo:SetSortItems(false)
        combo:SetFont('ZCity_Tiny')
        combo:SetTextColor(color_white)

        local choices = buttonData[7] or {}

        local function populateChoices()
            combo:Clear()
            local currentVal = convar:GetString()
            local selectedIdx = 1

            for idx, entry in ipairs(choices) do
                local val = entry[1]
                local label = (hg.Lang and hg.Lang.Exists(entry[2])) and hg.L(entry[2]) or entry[2]
                combo:AddChoice(label, val, val == currentVal)

                if val == currentVal then
                    selectedIdx = idx
                end
            end

            combo:ChooseOptionID(selectedIdx)
        end

        combo.Paint = function(self, w, h)
            surface.SetDrawColor(30, 30, 30, 255)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(60, 60, 60, 255)
            surface.DrawOutlinedRect(0, 0, w, h)
        end

        local syncing = false

        function combo:OnSelect(_, _, data)
            if syncing then return end

            if convar and data ~= nil then
                SetConVarValue(convar, data)
                surface.PlaySound('glide/headlights_on.wav')
            end
        end

        syncing = true
        populateChoices()
        syncing = false

        hook.Add("HG_LanguageChanged", combo, function(pnl)
            if not IsValid(pnl) then return end

            syncing = true
            populateChoices()
            syncing = false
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
        
    
        textEntry.Paint = function(self, w, h)
            surface.SetDrawColor(30, 30, 30, 255)
            surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(60, 60, 60, 255)
            surface.DrawOutlinedRect(0, 0, w, h)
            
            self:DrawTextEntryText(color_white, clr_8, color_white)
        end
        
        function textEntry:OnValueChange(val)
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
    searchBar:SetSize(ParentPanel:GetWide() / 1.05, searchH)
    searchBar:SetPos(ParentPanel:GetWide() / 2 - searchBar:GetWide() / 2, 10)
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

    local pppanel3 = vgui.Create('DScrollPanel', ParentPanel)
    pppanel3:SetSize(ParentPanel:GetWide(), ParentPanel:GetTall() - (searchH + 20))
    pppanel3:SetPos(0, searchH + 16)
    pppanel3.Paint = function()end

    local function PopulateSettings(filter)
        pppanel3:Clear()
        local q = string.lower(string.Trim(filter or ""))
        local yOffset = pppanel3:GetTall() / 100
        local catList = (hg.settings.order and #hg.settings.order > 0) and hg.settings.order or table.GetKeys(hg.settings.tbl)

        for _, categoryName in ipairs(catList) do
            local categoryTable = hg.settings.tbl[categoryName]
            if not categoryTable then continue end

            local keys = (hg.settings.itemOrder and hg.settings.itemOrder[categoryName]) or table.GetKeys(categoryTable)
            local matchedKeys = {}
            for _, convarName in ipairs(keys) do
                local settingData = categoryTable[convarName]
                if not settingData then continue end
                if q ~= "" then
                    local titleKey = settingData[3]
                    local titleText = (hg.Lang and hg.Lang.Exists(titleKey)) and hg.L(titleKey) or titleKey
                    local hay = string.lower(titleText .. " " .. convarName .. " " .. categoryName)
                    if not string.find(hay, q, 1, true) then continue end
                end
                matchedKeys[#matchedKeys + 1] = convarName
            end

            if #matchedKeys == 0 then continue end

            local category = hg.CreateCategory(categoryName, pppanel3, yOffset)
            yOffset = yOffset + category:GetTall() + 12

            for _, convarName in ipairs(matchedKeys) do
                local settingData = categoryTable[convarName]
                local vbv = hg.CreateButton(settingData, convarName, pppanel3, yOffset)
                if not vbv then continue end

                yOffset = yOffset + (vbv:GetTall()) + 12
            end
        end

        local pppanel23 = vgui.Create('DPanel', pppanel3)
        pppanel23:SetSize(0, 0)
        pppanel23:SetPos(0, yOffset + 12)
    end

    searchBar.OnValueChange = function(_, val)
        PopulateSettings(val)
    end

    PopulateSettings("")
end
