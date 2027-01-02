hg = hg or {}
hg.NVG = hg.NVG or {}

local NVG = hg.NVG
local SLOT_EYES = ZC_ARMOR_SLOT_EYES or 6
local NVG_SENTINEL = "__zc_new_nvg__"
NVG.RemoteIRLamps = NVG.RemoteIRLamps or {}

local hg_nvg_fov_scale = ConVarExists("hg_nvg_fov_scale") and GetConVar("hg_nvg_fov_scale")
    or CreateConVar("hg_nvg_fov_scale", "1", bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED), "Scale per-NVG FOV reduction when active (0 = disabled, 1 = default).", 0, 1.5)
local hg_nvg_thermal_fusion = ConVarExists("hg_nvg_thermal_fusion") and GetConVar("hg_nvg_thermal_fusion")
    or CreateConVar("hg_nvg_thermal_fusion", "1", bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY), "COTI Thermal Fusion policy (0 = disabled, 1 = modern NVGs + custom entities, 2 = custom ENT.NVGThermalFusion entities only).", 0, 2)

NVG.DeviceProfiles = {
    ent_new_armor_nvg_tatm_pvs14 = {
        fovPenalty = 5,
        aperture = "mono",
        monocular = true,
        autoGate = 1.0,
        peripheralDim = 0.0,
        tubeRadius = 0.345,
        irFarZ = 2400,
        supportsFusion = true,
        overlay = "overlays/narrow.png",
        overlayFlags = "mips",
        aspectOverlay = true,
        sourceW = 1920,
        sourceH = 1080,
        addg = 0.20,
        addb = 0.05,
        blurDensity = 0.02,
        blurAlpha = 55,
        bloomDarken = 0.42,
        bloomMul = 0.92,
        grainAlpha = 24,
    },
    ent_new_armor_nvg_pvs31a = {
        fovPenalty = 15,
        aperture = "bino",
        monocular = false,
        autoGate = 1.0,
        peripheralDim = 0.24,
        tubeRadius = 0.402,
        tubeSep = 0.232,
        irFarZ = 2600,
        supportsFusion = true,
        overlay = "overlays/custom_lens.png",
        addg = 0.10,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 58,
        bloomDarken = 0.42,
        bloomMul = 0.92,
        grainAlpha = 24,
    },
    ent_new_armor_nvg_tatm_n15 = {
        fovPenalty = 17,
        aperture = "bino",
        monocular = false,
        autoGate = 0.95,
        peripheralDim = 0.28,
        tubeRadius = 0.388,
        tubeSep = 0.222,
        irFarZ = 2400,
        overlay = "overlays/custom_lens2.png",
        overlayFlags = "smooth",
        addg = 0.10,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 60,
        bloomDarken = 0.42,
        bloomMul = 0.95,
        grainAlpha = 25,
    },
    ent_new_armor_nvg_gpnvg18_blk = {
        fovPenalty = 12,
        aperture = "quad",
        monocular = false,
        autoGate = 1.0,
        peripheralDim = 0.32,
        innerRadius = 0.392,
        innerSep = 0.195,
        outerRadius = 0.362,
        outerSep = 0.502,
        outerDrop = 0.012,
        irFarZ = 2800,
        supportsFusion = true,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 58,
        bloomDarken = 0.42,
        bloomMul = 0.92,
        grainAlpha = 24,
    },
    ent_new_armor_nvg_gpnvg18_tan = {
        fovPenalty = 12,
        aperture = "quad",
        monocular = false,
        autoGate = 1.0,
        peripheralDim = 0.32,
        innerRadius = 0.392,
        innerSep = 0.195,
        outerRadius = 0.362,
        outerSep = 0.502,
        outerDrop = 0.012,
        irFarZ = 2800,
        supportsFusion = true,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 58,
        bloomDarken = 0.42,
        bloomMul = 0.92,
        grainAlpha = 24,
    },
    ent_new_nvg_base = {
        fovPenalty = 12,
        aperture = "quad",
        monocular = false,
        autoGate = 1.0,
        peripheralDim = 0.32,
        innerRadius = 0.392,
        innerSep = 0.195,
        outerRadius = 0.362,
        outerSep = 0.502,
        outerDrop = 0.012,
        irFarZ = 2200,
        passiveBrightness = 0.20,
        supportsFusion = true,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        drawClosedHelmet = true,
        passiveLamp = true,
        blurDensity = 0.02,
        blurAlpha = 58,
        bloomDarken = 0.42,
        bloomMul = 0.92,
        grainAlpha = 24,
    },
    nightvision1 = {
        fovPenalty = 12,
        aperture = "quad",
        monocular = false,
        autoGate = 1.0,
        peripheralDim = 0.32,
        innerRadius = 0.392,
        innerSep = 0.195,
        outerRadius = 0.362,
        outerSep = 0.502,
        outerDrop = 0.012,
        irFarZ = 2600,
        passiveBrightness = 0.22,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        blurDensity = 0.16,
        blurAlpha = 58,
        bloomDarken = 0.42,
        bloomMul = 0.92,
        grainAlpha = 24,
    },
    ent_new_armor_thermal_tatm_spit7 = {
        fovPenalty = 18,
        monocular = false,
        thermal = true,
    },
    ent_new_armor_nvg_tatm_pnv10t = {
        fovPenalty = 20,
        aperture = "sealed",
        monocular = false,
        autoGate = 0.28,
        irFarZ = 2200,
        overlay = "overlays/binocular.png",
        overlayFlags = "mips",
        aspectOverlay = true,
        sourceW = 1920,
        sourceH = 1080,
        addg = 0.20,
        addb = 0.00,
        blurDensity = 0.03,
        blurAlpha = 68,
        bloomDarken = 0.38,
        bloomMul = 1.08,
        grainAlpha = 30,
    },
}

local DEFAULT_PROFILE = {
    fovPenalty = 14,
    aperture = "bino",
    monocular = false,
    autoGate = 0.9,
    peripheralDim = 0.26,
    tubeRadius = 0.402,
    tubeSep = 0.232,
    irFarZ = 2400,
    overlay = "overlays/nvg_scene_opticf2.png",
    addg = 0.15,
    addb = 0.17,
    blurDensity = 0.02,
    blurAlpha = 60,
    bloomDarken = 0.42,
    bloomMul = 0.95,
    grainAlpha = 24,
}

local WRAPPABLE_CLASSES = {
    "ent_new_armor_nvg_tatm_pvs14",
    "ent_new_armor_nvg_gpnvg18_blk",
    "ent_new_armor_nvg_gpnvg18_tan",
    "ent_new_armor_nvg_pvs31a",
    "ent_new_armor_nvg_tatm_n15",
    "ent_new_armor_nvg_tatm_pnv10t",
}

local function ResolveEntityProfile(ent, cls)
    local base = NVG.DeviceProfiles[cls] or DEFAULT_PROFILE
    if IsValid(ent) and (ent.NVGFOVPenalty ~= nil or ent.NVGMonocular ~= nil or ent.NVGAperture ~= nil) then
        local custom = table.Copy(base)
        if ent.NVGFOVPenalty ~= nil then
            custom.fovPenalty = tonumber(ent.NVGFOVPenalty) or base.fovPenalty
        end
        if ent.NVGMonocular ~= nil then
            custom.monocular = ent.NVGMonocular == true
            if custom.monocular then
                custom.aperture = "mono"
            end
        end
        if isstring(ent.NVGAperture) then
            custom.aperture = ent.NVGAperture
        end
        return custom
    end
    return base
end

function NVG.GetActiveDevice(ply)
    if not IsValid(ply) or not ply:Alive() then
        return nil, nil, nil
    end

    if isfunction(hg.GetToggleableNewNVG) then
        local nvg = hg.GetToggleableNewNVG(ply)
        if IsValid(nvg) and isfunction(nvg.GetEnabled) and nvg:GetEnabled() then
            local cls = nvg:GetClass()
            return nvg, ResolveEntityProfile(nvg, cls), cls
        end
    elseif ply.GetEquipmentBySlot then
        local eyes = ply:GetEquipmentBySlot(SLOT_EYES)
        if IsValid(eyes) and isfunction(eyes.GetEnabled) and eyes:GetEnabled() then
            local cls = eyes:GetClass()
            return eyes, ResolveEntityProfile(eyes, cls), cls
        end
    end

    if ply.GetNetVar then
        local rawArmors = ply:GetNetVar("Armor", {})
        local face = istable(rawArmors) and rawArmors["face"]
        if face and face ~= NVG_SENTINEL and ply:GetNWBool("NVG_Enabled", false) then
            local faceData = hg.armor and hg.armor.face and hg.armor.face[face]
            if faceData and faceData.NVGRender then
                return nil, NVG.DeviceProfiles[face] or DEFAULT_PROFILE, face
            end
        end
    end

    return nil, nil, nil
end

local hgThirdPersonCvar

function NVG.IsActiveForIR(ply)
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then
        return false
    end
    if ply.organism and ply.organism.otrub then
        return false
    end

    if CLIENT then
        local lp = LocalPlayer()
        if ply == lp then
            if GetViewEntity() ~= ply then
                return false
            end
            hgThirdPersonCvar = hgThirdPersonCvar or GetConVar("hg_thirdperson")
            if hgThirdPersonCvar and hgThirdPersonCvar:GetBool() then
                return false
            end
        end
    end

    local nvgEnt, profile, cls = NVG.GetActiveDevice(ply)
    if not profile and not cls then
        return false
    end
    if (profile and profile.thermal == true) or (IsValid(nvgEnt) and nvgEnt.NVGIsThermal == true) then
        return false
    end
    if isstring(cls) and (string.find(string.lower(cls), "thermal", 1, true) or string.find(string.lower(cls), "spit7", 1, true)) then
        return false
    end

    return true
end

hg.IsNVGActiveForIR = NVG.IsActiveForIR

function NVG.SupportsThermalFusion(ent)
    local policy = hg_nvg_thermal_fusion:GetInt()
    if policy <= 0 or not IsValid(ent) then
        return false
    end

    local cls = ent:GetClass()
    local prof = NVG.DeviceProfiles[cls] or DEFAULT_PROFILE
    if (prof and prof.thermal == true) or ent.NVGIsThermal == true or ent.NVGThermalFusion == false then
        return false
    end
    if ent.NVGThermalFusion == true then
        return true
    end
    if policy == 2 then
        return false
    end

    return (prof and prof.supportsFusion == true) and true or false
end

if not CLIENT then
    return
end

local hg_nvg_monocular_mode = ConVarExists("hg_nvg_monocular_mode") and GetConVar("hg_nvg_monocular_mode")
    or CreateClientConVar("hg_nvg_monocular_mode", "dual", true, false, "NVG peripheral vision mode: dual (eye-relief unaided periphery) or classic (blackout mask).")
local hg_nvg_fov_mode = ConVarExists("hg_nvg_fov_mode") and GetConVar("hg_nvg_fov_mode")
    or CreateClientConVar("hg_nvg_fov_mode", "tube", true, false, "NVG FOV reduction scope: tube (inside NVG tubes only) or global (entire screen).")
local hg_nvg_monocular_eye = ConVarExists("hg_nvg_monocular_eye") and GetConVar("hg_nvg_monocular_eye")
    or CreateClientConVar("hg_nvg_monocular_eye", "right", true, false, "Monocular NVG tube eye position: right, left, or center (auto-centers when aiming).")
local hg_nvg_phosphor = ConVarExists("hg_nvg_phosphor") and GetConVar("hg_nvg_phosphor")
    or CreateClientConVar("hg_nvg_phosphor", "device", true, false, "NVG phosphor color: device, white, green, or amber.")
local hg_nvg_fast_postfx = ConVarExists("hg_nvg_fast_postfx") and GetConVar("hg_nvg_fast_postfx")
    or CreateClientConVar("hg_nvg_fast_postfx", "1", true, false, "Use GPU procedural film grain and single-pass lens blur for higher NVG FPS.", 0, 1)
local hg_nvg_autogate = ConVarExists("hg_nvg_autogate") and GetConVar("hg_nvg_autogate")
    or CreateClientConVar("hg_nvg_autogate", "1", true, false, "Enable automatic NVG tube brightness gating in bright environments.", 0, 1)
local hg_nvg_per_tube_autogate = ConVarExists("hg_nvg_per_tube_autogate") and GetConVar("hg_nvg_per_tube_autogate")
    or CreateClientConVar("hg_nvg_per_tube_autogate", "1", true, false, "Enable independent per-tube brightness auto-gating on multi-tube NVGs (bino/quad).", 0, 1)
local hg_nvg_ir_isolation = ConVarExists("hg_nvg_ir_isolation") and GetConVar("hg_nvg_ir_isolation")
    or CreateClientConVar("hg_nvg_ir_isolation", "1", true, false, "Isolate IR lasers and illuminators strictly inside NVG tubes (0 = off, 1 = full res, 2 = half res).", 0, 2)
local hg_nvg_ir_brightness = ConVarExists("hg_nvg_ir_brightness") and GetConVar("hg_nvg_ir_brightness")
    or CreateClientConVar("hg_nvg_ir_brightness", "1", true, false, "Brightness multiplier for built-in NVG IR illuminators.", 0.25, 2.5)
local hg_nvg_fusion_enabled = ConVarExists("hg_nvg_fusion_enabled") and GetConVar("hg_nvg_fusion_enabled")
    or CreateClientConVar("hg_nvg_fusion_enabled", "0", true, false, "Enable COTI / ENVG-B thermal fusion overlay on supported NVGs.", 0, 1)
local hg_nvg_fusion_mode = ConVarExists("hg_nvg_fusion_mode") and GetConVar("hg_nvg_fusion_mode")
    or CreateClientConVar("hg_nvg_fusion_mode", "outline", true, false, "COTI thermal fusion mode: outline, highlight, or full.")
local hg_nvg_fusion_palette = ConVarExists("hg_nvg_fusion_palette") and GetConVar("hg_nvg_fusion_palette")
    or CreateClientConVar("hg_nvg_fusion_palette", "amber", true, false, "COTI thermal fusion palette: amber, white, or red.")
local hg_nvg_fusion_intensity = ConVarExists("hg_nvg_fusion_intensity") and GetConVar("hg_nvg_fusion_intensity")
    or CreateClientConVar("hg_nvg_fusion_intensity", "1", true, false, "COTI thermal fusion brightness/glow intensity multiplier.", 0.4, 1.8)
local hg_nvg_fusion_eye = ConVarExists("hg_nvg_fusion_eye") and GetConVar("hg_nvg_fusion_eye")
    or CreateClientConVar("hg_nvg_fusion_eye", "right", true, false, "COTI thermal projection eye zone: right, left, right_fixed, left_fixed, center, or full.")
local hg_nvg_fusion_radius = ConVarExists("hg_nvg_fusion_radius") and GetConVar("hg_nvg_fusion_radius")
    or CreateClientConVar("hg_nvg_fusion_radius", "0.22", true, false, "COTI thermal projection circle radius (fraction of screen height).", 0.10, 0.42)
local hg_nvg_fusion_ring = ConVarExists("hg_nvg_fusion_ring") and GetConVar("hg_nvg_fusion_ring")
    or CreateClientConVar("hg_nvg_fusion_ring", "reticle", true, false, "COTI thermal projection boundary line style: reticle, thin, or off.")

local FUSION_MODES_ORDER = { "outline", "highlight", "full" }
local VALID_FUSION_MODES = { outline = true, highlight = true, full = true }
local pendingFusionEnabled
local pendingFusionEnabledUntil = 0
local pendingFusionMode
local pendingFusionModeUntil = 0

local function ReadFusionEnabled()
    local cvarVal = hg_nvg_fusion_enabled:GetBool()
    if pendingFusionEnabled ~= nil then
        if cvarVal == pendingFusionEnabled or CurTime() >= pendingFusionEnabledUntil then
            pendingFusionEnabled = nil
        else
            return pendingFusionEnabled
        end
    end
    return cvarVal
end

local function ReadFusionModeRaw()
    local cvarVal = string.lower(hg_nvg_fusion_mode:GetString() or "")
    if pendingFusionMode ~= nil then
        if cvarVal == pendingFusionMode or CurTime() >= pendingFusionModeUntil then
            pendingFusionMode = nil
        else
            return pendingFusionMode
        end
    end
    return cvarVal
end

function NVG.GetIRBrightnessScale()
    return math.Clamp(hg_nvg_ir_brightness:GetFloat(), 0.25, 2.5)
end

function NVG.GetFusionMode(nvgEnt)
    local raw = ReadFusionModeRaw()
    if VALID_FUSION_MODES[raw] then
        return raw
    end
    if IsValid(nvgEnt) and isstring(nvgEnt.NVGFusionDefaultMode) then
        local def = string.lower(nvgEnt.NVGFusionDefaultMode)
        if VALID_FUSION_MODES[def] then
            return def
        end
    end
    return "outline"
end

function NVG.IsFusionActive(nvgEnt)
    if not NVG.SupportsThermalFusion(nvgEnt) then
        return false
    end
    if IsValid(nvgEnt) and nvgEnt.NVGFusionAlwaysOn == true then
        return true
    end
    return ReadFusionEnabled()
end

function NVG.ToggleFusion()
    local nextOn = not ReadFusionEnabled()
    pendingFusionEnabled = nextOn
    pendingFusionEnabledUntil = CurTime() + 0.5
    if isfunction(hg_nvg_fusion_enabled.SetBool) then
        pcall(hg_nvg_fusion_enabled.SetBool, hg_nvg_fusion_enabled, nextOn)
    end
    RunConsoleCommand("hg_nvg_fusion_enabled", nextOn and "1" or "0")
    if surface and isfunction(surface.PlaySound) then
        surface.PlaySound("buttons/lightswitch2.wav")
    end
    return nextOn
end

function NVG.CycleFusionMode(autoEnable)
    local cur = NVG.GetFusionMode()
    local nextIdx = 1
    for i = 1, #FUSION_MODES_ORDER do
        if FUSION_MODES_ORDER[i] == cur then
            nextIdx = (i % #FUSION_MODES_ORDER) + 1
            break
        end
    end
    local nextMode = FUSION_MODES_ORDER[nextIdx]
    pendingFusionMode = nextMode
    pendingFusionModeUntil = CurTime() + 0.5
    if isfunction(hg_nvg_fusion_mode.SetString) then
        pcall(hg_nvg_fusion_mode.SetString, hg_nvg_fusion_mode, nextMode)
    end
    RunConsoleCommand("hg_nvg_fusion_mode", nextMode)
    if autoEnable and not ReadFusionEnabled() then
        pendingFusionEnabled = true
        pendingFusionEnabledUntil = CurTime() + 0.5
        if isfunction(hg_nvg_fusion_enabled.SetBool) then
            pcall(hg_nvg_fusion_enabled.SetBool, hg_nvg_fusion_enabled, true)
        end
        RunConsoleCommand("hg_nvg_fusion_enabled", "1")
    end
    if surface and isfunction(surface.PlaySound) then
        surface.PlaySound("buttons/lightswitch2.wav")
    end
    return nextMode
end

concommand.Add("hg_nvg_toggle_fusion", function()
    NVG.ToggleFusion()
end)

concommand.Add("hg_nvg_cycle_fusion_mode", function()
    NVG.CycleFusionMode(false)
end)

local colormodify01 = {
    ["$pp_colour_addr"] = 0,
    ["$pp_colour_addg"] = 0.15,
    ["$pp_colour_addb"] = 0.17,
    ["$pp_colour_brightness"] = 0.01,
    ["$pp_colour_contrast"] = 1,
    ["$pp_colour_colour"] = 0,
    ["$pp_colour_mulr"] = 0,
    ["$pp_colour_mulg"] = 0,
    ["$pp_colour_mulb"] = 0,
}

local colormodify02 = {
    ["$pp_colour_addr"] = 0,
    ["$pp_colour_addg"] = 0.15,
    ["$pp_colour_addb"] = 0.17,
    ["$pp_colour_brightness"] = -0.1,
    ["$pp_colour_contrast"] = 1,
    ["$pp_colour_colour"] = 1,
    ["$pp_colour_mulr"] = 0,
    ["$pp_colour_mulg"] = 0,
    ["$pp_colour_mulb"] = 0,
}

local PHOSPHOR_TINTS = {
    white = { addr = 0.05, addg = 0.14, addb = 0.19, rimR = 145, rimG = 200, rimB = 225 },
    green = { addr = 0.00, addg = 0.20, addb = 0.04, rimR = 95,  rimG = 210, rimB = 115 },
    amber = { addr = 0.18, addg = 0.13, addb = 0.01, rimR = 230, rimG = 175, rimB = 85  },
}

local function GetEyeSign()
    local eyeMode = string.lower(hg_nvg_monocular_eye:GetString() or "right")
    if eyeMode == "left" then
        return -1
    elseif eyeMode == "center" then
        return 0
    end
    return 1
end

local monoAdsLerp = 0
local hgFovCvar = GetConVar("hg_fov")

local function ComputeMonocularCenterX(sw, sh, midX)
    local eyeSign = GetEyeSign()
    local refW = math.min(sw, sh * (16 / 9))
    local hipOffset = eyeSign * (refW / 6)
    return midX + hipOffset * (1 - monoAdsLerp)
end

local function IsPeripheralModeActive(profile)
    if not profile then
        return false
    end
    local ap = profile.aperture
    if ap ~= "mono" and ap ~= "bino" and ap ~= "quad" then
        return false
    end
    return string.lower(hg_nvg_monocular_mode:GetString() or "dual") ~= "classic"
end

local function IsTubeOnlyFOVActive(profile)
    if not IsPeripheralModeActive(profile) then
        return false
    end
    return string.lower(hg_nvg_fov_mode:GetString() or "tube") ~= "global"
end

function NVG.GetIRLampGeometry(profile, baseViewFov, angles, isPeriphActive, isDualPass)
    local fov = math.Clamp(baseViewFov or 80, 45, 110)
    local tanHalfV = math.tan(math.rad(fov * 0.5)) * 0.75
    local ap = profile and profile.aperture

    if isPeriphActive and ap == "mono" then
        local sw, sh = ScrW(), ScrH()
        local vp = GetViewPunchAngles()
        local midX = sw * 0.5 - vp.r * 6
        local midY = sh * 0.5 - vp.x * 6
        local cx = ComputeMonocularCenterX(sw, sh, midX)
        local lampAng = angles and util.AimVector(angles, fov, cx, midY, sw, sh):Angle() or EyeAngles()
        local rMul = isDualPass and 2.35 or 1.80
        local minCone = isDualPass and 48 or 30
        local maxCone = isDualPass and 62 or 42
        local cone = math.Clamp(math.deg(2 * math.atan(((profile and profile.tubeRadius) or 0.345) * rMul * tanHalfV)), minCone, maxCone)
        return cone, cone, (profile and profile.irFarZ) or 2400, lampAng
    elseif isPeriphActive and ap == "bino" then
        local r = (profile and profile.tubeRadius) or 0.402
        local sep = (profile and profile.tubeSep) or 0.232
        local a_sh = (sep + r) * (isDualPass and 1.15 or 0.90)
        local b_sh = math.sqrt(math.max(0.02, r * r - sep * sep)) * (isDualPass and 1.18 or 0.95)
        local hFov = math.Clamp(math.deg(2 * math.atan(a_sh * 2 * tanHalfV)), isDualPass and 64 or 50, isDualPass and 82 or 68)
        local vFov = math.Clamp(math.deg(2 * math.atan(b_sh * 2 * tanHalfV)), isDualPass and 44 or 34, isDualPass and 56 or 46)
        return hFov, vFov, (profile and profile.irFarZ) or 2600, angles
    elseif isPeriphActive and ap == "quad" then
        local ir = (profile and profile.innerRadius) or 0.392
        local isep = (profile and profile.innerSep) or 0.195
        local oor = (profile and profile.outerRadius) or 0.362
        local osep = (profile and profile.outerSep) or 0.502
        local a_sh = (osep + oor) * (isDualPass and 1.12 or 0.90)
        local b_sh = math.sqrt(math.max(0.02, ir * ir - isep * isep)) * (isDualPass and 1.18 or 0.96)
        local hFov = math.Clamp(math.deg(2 * math.atan(a_sh * 2 * tanHalfV)), isDualPass and 82 or 68, isDualPass and 104 or 88)
        local vFov = math.Clamp(math.deg(2 * math.atan(b_sh * 2 * tanHalfV)), isDualPass and 46 or 36, isDualPass and 60 or 48)
        return hFov, vFov, (profile and profile.irFarZ) or 2800, angles
    end

    local hFov = math.Clamp(fov * 0.80, 50, 76)
    local vFov = math.Clamp(fov * 0.60, 38, 56)
    return hFov, vFov, (profile and profile.irFarZ) or 2400, angles
end

function NVG.GetIRLampConeForClass(cls, baseFov)
    local prof = NVG.DeviceProfiles[cls] or DEFAULT_PROFILE
    local isDualPass = hg_nvg_ir_isolation:GetInt() > 0
    local hFov, vFov, farZ = NVG.GetIRLampGeometry(prof, baseFov, nil, IsPeripheralModeActive(prof), isDualPass)
    return hFov, vFov, farZ
end

local function ResolvePhosphorTint(profile)
    local mode = string.lower(hg_nvg_phosphor:GetString() or "device")
    local preset = PHOSPHOR_TINTS[mode]
    if preset then
        return preset.addr, preset.addg, preset.addb, preset.rimR, preset.rimG, preset.rimB
    end

    local r = (profile and profile.addr) or 0
    local g = (profile and profile.addg) or 0.15
    local b = (profile and profile.addb) or 0.17
    local rimR = math.Clamp(math.floor(40 + r * 950), 30, 235)
    local rimG = math.Clamp(math.floor(60 + g * 800), 45, 235)
    local rimB = math.Clamp(math.floor(60 + b * 800), 45, 235)
    return r, g, b, rimR, rimG, rimB
end

-- ============================================================================
-- Zero-Stall CPU Lightmap Auto-Gating (Never uses render.ReadPixel)
-- ============================================================================
local nextGateSample = 0
local rawSceneLuma = 0
local rawTargetGate = 0
local currentAutoGate = 0

local tubeTargetGates = {}
local tubeCurrentGates = {}
local tubeEffGates = {}
local tubeRawLumas = {}
local lastPerTubeCount = 0
local lastPerTubeFrame = -100

local function LightVecLuma(v)
    if not isvector(v) then return 0 end
    return v.x * 0.2126 + v.y * 0.7152 + v.z * 0.0722
end

local function SamplePointLuminance(pos, dir)
    local sum = 0
    if isfunction(render.ComputeLighting) then
        sum = sum + LightVecLuma(render.ComputeLighting(pos, dir))
    end
    if isfunction(render.ComputeDynamicLighting) then
        sum = sum + LightVecLuma(render.ComputeDynamicLighting(pos, dir))
    end
    return sum
end

local function SampleDirectionLuminance(ply, eyePos, dir, sunInfo)
    local backDir = -dir
    local lumaEye = SamplePointLuminance(eyePos, dir) * 0.78
    local tr = util.TraceLine({
        start = eyePos,
        endpos = eyePos + dir * 1800,
        filter = ply,
        mask = MASK_VISIBLE,
    })

    local midPos = (eyePos + tr.HitPos) * 0.5
    local hitPos = tr.HitPos - tr.Normal * 8
    local lumaMid = SamplePointLuminance(midPos, backDir)
    local lumaHit = SamplePointLuminance(hitPos, tr.HitNormal or backDir)

    local lumaSky = 0
    if tr.HitSky then
        lumaSky = 0.65
        if sunInfo and sunInfo.direction and (sunInfo.obstruction or 0) > 0 then
            local dot = math.max(0, sunInfo.direction:Dot(dir))
            lumaSky = lumaSky + dot * dot * sunInfo.obstruction * 1.15
        end
    end

    return math.max(lumaEye, lumaMid, lumaHit, lumaSky)
end

local function SampleTubeRayLuminance(ply, eyePos, eyeAng, viewFov, sw, sh, px, py, zoomInfo, sunInfo)
    local sx, sy = px, py
    if zoomInfo and zoomInfo.active then
        local scaleX = zoomInfo.scaleX or 1
        local scaleY = zoomInfo.scaleY or 1
        if scaleX > 0.001 then
            sx = sw * 0.5 + (px - sw * 0.5) / scaleX
        end
        if scaleY > 0.001 then
            sy = sh * 0.5 + (py - sh * 0.5) / scaleY
        end
    end
    sx = math.Clamp(sx, 2, sw - 2)
    sy = math.Clamp(sy, 2, sh - 2)
    local dir = util.AimVector(eyeAng, viewFov, sx, sy, sw, sh)
    return SampleDirectionLuminance(ply, eyePos, dir, sunInfo)
end

local function SampleTubeLuminance(ply, eyePos, eyeAng, viewFov, sw, sh, c, zoomInfo, sunInfo)
    local sideSign = (c.x < sw * 0.5) and -1 or 1
    local l0 = SampleTubeRayLuminance(ply, eyePos, eyeAng, viewFov, sw, sh, c.x, c.y, zoomInfo, sunInfo)
    local l1 = SampleTubeRayLuminance(ply, eyePos, eyeAng, viewFov, sw, sh, c.x + sideSign * c.r * 0.42, c.y, zoomInfo, sunInfo)
    local l2 = SampleTubeRayLuminance(ply, eyePos, eyeAng, viewFov, sw, sh, c.x + sideSign * c.r * 0.18, c.y - c.r * 0.36, zoomInfo, sunInfo)
    local peakLuma = math.max(l0, l1, l2)
    local avgLuma = (l0 + l1 + l2) / 3
    return 0.48 * peakLuma + 0.52 * avgLuma
end

local function UpdateAutoGate(ply, profile, circles, zoomInfo)
    local now = CurTime()
    local circleCount = circles and #circles or 0
    local usePerTube = hg_nvg_autogate:GetBool() and hg_nvg_per_tube_autogate:GetBool() and circleCount > 1

    if now >= nextGateSample then
        nextGateSample = now + 0.05

        local view = render.GetViewSetup(true)
        local eyePos = (view and view.origin) or ply:EyePos()
        local eyeAng = (view and view.angles) or EyeAngles()
        local viewFov = (view and view.fov) or ((hgFovCvar and hgFovCvar:GetFloat()) or 90)
        local sunInfo = isfunction(util.GetSunInfo) and util.GetSunInfo() or nil
        local sw, sh = ScrW(), ScrH()

        if circleCount >= 1 then
            local sumLuma = 0
            local sumGate = 0
            for i = 1, circleCount do
                local luma = SampleTubeLuminance(ply, eyePos, eyeAng, viewFov, sw, sh, circles[i], zoomInfo, sunInfo)
                local target = math.Clamp((luma - 0.10) / 0.68, 0, 1)
                tubeRawLumas[i] = luma
                tubeTargetGates[i] = target
                sumLuma = sumLuma + luma
                sumGate = sumGate + target
            end
            rawSceneLuma = sumLuma / circleCount
            rawTargetGate = sumGate / circleCount
        else
            rawSceneLuma = SampleDirectionLuminance(ply, eyePos, EyeVector(), sunInfo)
            rawTargetGate = math.Clamp((rawSceneLuma - 0.12) / 0.72, 0, 1)
        end
    end

    local desired = hg_nvg_autogate:GetBool() and rawTargetGate or 0
    local rate = (desired > currentAutoGate) and 0.22 or 0.09
    currentAutoGate = LerpFT(rate, currentAutoGate, desired)
    if currentAutoGate < 0.004 then
        currentAutoGate = 0
    end

    local strength = (profile and profile.autoGate) or 1.0
    if usePerTube then
        local frameNow = FrameNumber()
        if circleCount ~= lastPerTubeCount or frameNow - lastPerTubeFrame > 15 then
            for i = 1, circleCount do
                tubeCurrentGates[i] = currentAutoGate
            end
        end
        lastPerTubeCount = circleCount
        lastPerTubeFrame = frameNow

        local minEffGate = 1
        for i = 1, circleCount do
            local target = tubeTargetGates[i] or rawTargetGate
            local cur = tubeCurrentGates[i] or currentAutoGate
            local tRate = (target > cur) and 0.24 or 0.08
            cur = LerpFT(tRate, cur, target)
            if cur < 0.004 then
                cur = 0
            end
            tubeCurrentGates[i] = cur
            local eff = cur * strength
            tubeEffGates[i] = eff
            if eff < minEffGate then
                minEffGate = eff
            end
        end

        return minEffGate, currentAutoGate, tubeEffGates
    end

    return currentAutoGate * strength, currentAutoGate, nil
end

local function ComputeNVGLampBrightness(nvgEnt, profile, cfg)
    local gateStrength = (profile and profile.autoGate) or 1.0
    local userScale = NVG.GetIRBrightnessScale()

    if cfg ~= nil then
        local baseBright = math.max(tonumber(cfg.brightness) or 0.2, 0.2) * 2.75
        return baseBright * (1 - currentAutoGate * gateStrength * 0.35) * userScale
    end

    local baseBright = (profile and profile.passiveBrightness) or (IsValid(nvgEnt) and tonumber(nvgEnt.Brightness)) or 0.20
    return baseBright * (1 - currentAutoGate * gateStrength * 0.55) * userScale
end

-- ============================================================================
-- Per-NVG Smooth Dynamic FOV Penalty & Monocular IR Lamp Alignment
-- ============================================================================
local lerpedFovPenalty = 0

local function HasExternalNVGCalcViewHook()
    local hooks = hook.GetTable()["HG_CalcView"]
    if not istable(hooks) then
        return false
    end
    for name in pairs(hooks) do
        if name ~= "HG_NVG_CalcView" and isstring(name) and string.find(string.upper(name), "NVG", 1, true) then
            return true
        end
    end
    return false
end

hook.Add("HG_CalcView", "HG_NVG_CalcView", function(ply, origin, angles, fova, znear, zfar)
    local lp = IsValid(lply) and lply or LocalPlayer()
    if not IsValid(lp) or not IsValid(ply) or not ply:Alive() or GetViewEntity() ~= lp then
        lerpedFovPenalty = LerpFT(0.2, lerpedFovPenalty, 0)
        monoAdsLerp = LerpFT(0.2, monoAdsLerp, 0)
        return
    end

    local nvgEnt, profile = NVG.GetActiveDevice(ply)
    local scale = math.Clamp(hg_nvg_fov_scale:GetFloat(), 0, 1.5)
    local targetPenalty = (profile and (profile.fovPenalty or 0) or 0) * scale

    lerpedFovPenalty = LerpFT(0.18, lerpedFovPenalty, targetPenalty)
    if lerpedFovPenalty < 0.02 then
        lerpedFovPenalty = 0
    end

    local tubeOnlyFov = IsTubeOnlyFOVActive(profile)
    if not tubeOnlyFov and istable(fova) and lerpedFovPenalty > 0 and not HasExternalNVGCalcViewHook() then
        fova[1] = (fova[1] or 0) - lerpedFovPenalty
    end

    local isAiming = false
    if isfunction(hg.IsAimingNoScope) and hg.IsAimingNoScope(ply) then
        isAiming = true
    else
        local wep = ply.GetActiveWeapon and ply:GetActiveWeapon()
        if IsValid(wep) and isfunction(wep.IsZoom) and wep:IsZoom() then
            isAiming = true
        end
    end

    monoAdsLerp = LerpFT(0.22, monoAdsLerp, isAiming and 1 or 0)

    if IsValid(lp.NVGLamp) and isvector(origin) and isangle(angles) then
        lp.NVGLamp:SetPos(origin)
        hgFovCvar = hgFovCvar or GetConVar("hg_fov")
        local baseViewFov = math.max(45, math.Clamp((hgFovCvar and hgFovCvar:GetFloat()) or 90, 75, 100) - lerpedFovPenalty)
        local cfg = IsValid(nvgEnt) and isfunction(nvgEnt.GetNVGIRLightConfig) and nvgEnt:GetNVGIRLightConfig() or nil
        local gatedBright = ComputeNVGLampBrightness(nvgEnt, profile, cfg)
        local isDualPass = hg_nvg_ir_isolation:GetInt() > 0
        local hFov, vFov, farZ, lampAng = NVG.GetIRLampGeometry(profile, baseViewFov, angles, IsPeripheralModeActive(profile), isDualPass)

        lp.NVGLamp:SetBrightness(gatedBright)
        lp.NVGLamp:SetHorizontalFOV(hFov)
        lp.NVGLamp:SetVerticalFOV(vFov)
        lp.NVGLamp:SetFarZ(farZ)
        lp.NVGLamp:SetConstantAttenuation((cfg and tonumber(cfg.attenuation)) or 0.10)
        lp.NVGLamp:SetLinearAttenuation((cfg and tonumber(cfg.linear_attenuation)) or 0)
        lp.NVGLamp:SetAngles(lampAng or angles)
        lp.NVGLamp:Update()
    end
end)

-- ============================================================================
-- High-FPS Single-Pass Blur & Seamless Organic Film-Grain Texture
-- ============================================================================
local blurMat2 = Material("pp/blurscreen")
local blurDynamic = 0

function NVG.BlurScreen(density, alpha)
    if not blurMat2 then
        blurMat2 = Material("pp/blurscreen")
    end
    if not blurMat2 then return end

    local d = density or 0.4
    local a = alpha or 255
    local sw, sh = ScrW(), ScrH()
    local ft = math.max(FrameTime(), 0.0001)

    surface.SetDrawColor(255, 255, 255, a)
    surface.SetMaterial(blurMat2)

    if hg_nvg_fast_postfx:GetBool() then
        blurMat2:SetFloat("$blur", math.max(0.01, d * 1.5 * blurDynamic))
        blurMat2:Recompute()
        render.UpdateScreenEffectTexture()
        surface.DrawTexturedRect(0, 0, sw, sh)
    else
        for i = 1, 3 do
            blurMat2:SetFloat("$blur", i * d * blurDynamic)
            blurMat2:Recompute()
            render.UpdateScreenEffectTexture()
            surface.DrawTexturedRect(0, 0, sw, sh)
        end
    end

    blurDynamic = math.Clamp(blurDynamic + ft * 7, 0, 1)
end

local grainRT
local grainMat
local grainFailed = false

local function EnsureGrainMaterial()
    if grainMat then
        return grainMat
    end
    if grainFailed then
        return nil
    end

    local ok, mat = pcall(function()
        -- No CLAMPS/CLAMPT flags so wrapped random UV tiling is seamless
        local rt = GetRenderTargetEx("_hg_nvg_grain_organic_256", 256, 256, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, bit.bor(256, 512), 0, IMAGE_FORMAT_RGBA8888)
        if not rt then
            return nil
        end

        render.PushRenderTarget(rt)
        local bakeOk, bakeErr = pcall(function()
            cam.Start2D()
            render.Clear(128, 128, 128, 0, true, false)

            -- Seamless zero-mean analog phosphor micro-specks (no horizontal scanline banding)
            for i = 1, 9000 do
                local isLight = (i % 2 == 0)
                local bright = isLight and math.random(190, 255) or math.random(0, 65)
                local dotA = math.random(35, 145)
                surface.SetDrawColor(bright, bright, bright, dotA)
                surface.DrawRect(math.random(0, 255), math.random(0, 255), 1, 1)
            end

            cam.End2D()
        end)
        render.PopRenderTarget()

        if not bakeOk then
            ErrorNoHalt("[hg.NVG] Grain bake failed: " .. tostring(bakeErr) .. "\n")
            return nil
        end

        grainRT = rt
        return CreateMaterial("hg_nvg_grain_organic_mat", "UnlitGeneric", {
            ["$basetexture"] = rt:GetName(),
            ["$translucent"] = "1",
            ["$vertexalpha"] = "1",
            ["$vertexcolor"] = "1",
            ["$ignorez"] = "1",
        })
    end)

    if not ok or not mat then
        grainFailed = true
        return nil
    end

    grainMat = mat
    return grainMat
end

function NVG.DrawGrain(alpha)
    local sw, sh = ScrW(), ScrH()
    local a = math.Clamp(alpha or 24, 0, 255)

    if hg_nvg_fast_postfx:GetBool() then
        local mat = EnsureGrainMaterial()
        if mat then
            local u0 = math.random()
            local v0 = math.random()
            local uSpan = (sw / 256) * (math.random(0, 1) == 0 and 1 or -1)
            local vSpan = (sh / 256) * (math.random(0, 1) == 0 and 1 or -1)

            surface.SetDrawColor(255, 255, 255, math.Clamp(math.floor(a * 1.15), 0, 255))
            surface.SetMaterial(mat)
            surface.DrawTexturedRectUV(0, 0, sw, sh, u0, v0, u0 + uSpan, v0 + vSpan)
            return
        end
    end

    local count = hg_nvg_fast_postfx:GetBool() and 90 or 500
    for _ = 1, count do
        local bright = math.random(0, 255)
        surface.SetDrawColor(bright, bright, bright, a)
        surface.DrawRect(math.random(0, sw), math.random(0, sh), 1, 1)
    end
end

function NVG.ApplyColorModify(nvgEnt, profile, effGate)
    local addr, addg, addb = ResolvePhosphorTint(profile)
    local brightnessOffset = 0
    if IsValid(nvgEnt) and isfunction(nvgEnt.GetNVGViewBrightness) then
        brightnessOffset = (nvgEnt:GetNVGViewBrightness() - 0.5) * 0.4
    end

    local g = math.Clamp(effGate or 0, 0, 1)
    local tintScale = 1 - 0.36 * g
    local brightGate = -0.18 * g

    colormodify01["$pp_colour_addr"] = addr * tintScale
    colormodify01["$pp_colour_addg"] = addg * tintScale
    colormodify01["$pp_colour_addb"] = addb * tintScale
    colormodify01["$pp_colour_brightness"] = 0.01 + brightnessOffset + brightGate

    colormodify02["$pp_colour_addr"] = addr * tintScale
    colormodify02["$pp_colour_addg"] = addg * tintScale
    colormodify02["$pp_colour_addb"] = addb * tintScale
    colormodify02["$pp_colour_brightness"] = -0.10 + brightnessOffset + brightGate * 0.7

    DrawColorModify(colormodify01)
    DrawColorModify(colormodify02)
end

local matDownsample = Material("pp/downsample")
local matBloom = Material("pp/bloom")
local texScreenEffect = render.GetScreenEffectTexture(0)
local texBloom0 = render.GetBloomTex0()

local function DrawStencilBloom(darken, multiply, sizex, sizey, passes, colorMul, colr, colg, colb, stencilRef)
    if not render.SupportsPixelShaders_2_0() then return end
    texScreenEffect = texScreenEffect or render.GetScreenEffectTexture(0)
    texBloom0 = texBloom0 or render.GetBloomTex0()
    if not matDownsample or not matBloom or not texScreenEffect or not texBloom0 then return end

    render.SetStencilEnable(false)
    render.CopyRenderTargetToTexture(texScreenEffect)

    matDownsample:SetTexture("$fbtexture", texScreenEffect)
    matDownsample:SetFloat("$darken", darken)
    matDownsample:SetFloat("$multiply", multiply)

    render.PushRenderTarget(texBloom0)
    local ok, err = pcall(function()
        render.SetMaterial(matDownsample)
        render.DrawScreenQuad()
        render.BlurRenderTarget(texBloom0, sizex, sizey, passes)
    end)
    render.PopRenderTarget()

    render.SetStencilEnable(true)
    render.SetStencilWriteMask(0)
    render.SetStencilTestMask(stencilRef)
    render.SetStencilReferenceValue(stencilRef)
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)

    if not ok then
        ErrorNoHalt("[hg.NVG] Stencil bloom downsample error: " .. tostring(err) .. "\n")
        return
    end

    matBloom:SetFloat("$levelr", colr)
    matBloom:SetFloat("$levelg", colg)
    matBloom:SetFloat("$levelb", colb)
    matBloom:SetFloat("$colormul", colorMul)
    matBloom:SetTexture("$basetexture", texBloom0)

    render.SetMaterial(matBloom)
    render.DrawScreenQuad()
end

-- ============================================================================
-- COTI / ENVG-B Thermal Fusion Overlay (Depth-Occluded, Bitwise Tube-Clipped)
-- ============================================================================
local FUSION_PALETTES = {
    amber = { r = 255, g = 132, b = 28,  addR = 0.56, addG = 0.24, addB = 0.03, ragR = 1.0, ragG = 0.50, ragB = 0.12 },
    white = { r = 255, g = 250, b = 238, addR = 0.52, addG = 0.50, addB = 0.46, ragR = 1.0, ragG = 0.98, ragB = 0.92 },
    red   = { r = 255, g = 62,  b = 42,  addR = 0.58, addG = 0.10, addB = 0.06, ragR = 1.0, ragG = 0.26, ragB = 0.18 },
}

local FUSION_THERMAL_BIT = 4 -- 0x04 (preserves 0x01 tube & 0x02 inner clear lens)
local FUSION_COTI_BIT = 8    -- 0x08 (inner single-eye COTI projection circle)
local FUSION_MAX_DIST_SQR = 3200 * 3200
local FUSION_SCAN_INTERVAL = 0.08
local FUSION_RAGDOLL_COOL_TIME = 20

local housingMat = CreateMaterial("hg_nvg_housing_vtx", "UnlitGeneric", {
    ["$basetexture"] = "color/white",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
    ["$translucent"] = "1",
    ["$nocull"] = "1",
    ["$ignorez"] = "1",
})

local CIRCLE_SEGMENTS = 64
local circlePoly = {}
local cosTable = {}
local sinTable = {}
local shadeTable = {}
local glintTable = {}

local GLINT_ANGLE = -math.pi * 0.65

for i = 0, CIRCLE_SEGMENTS do
    local ang = (i / CIRCLE_SEGMENTS) * math.pi * 2
    cosTable[i] = math.cos(ang)
    sinTable[i] = math.sin(ang)
    -- Subtle top-left ambient cylindrical shading on the matte polymer housing
    shadeTable[i] = 0.5 + 0.5 * math.sin(ang + math.pi * 0.35)
    -- Ultra-subtle directional upper-left glass glint (~65° arc, NOT a 360° neon ring)
    local dCos = math.max(0, math.cos(ang - GLINT_ANGLE))
    glintTable[i] = dCos * dCos * dCos * dCos
    if i < CIRCLE_SEGMENTS then
        circlePoly[i + 1] = { x = 0, y = 0 }
    end
end

local function UpdateCirclePoly(cx, cy, radius)
    for i = 0, CIRCLE_SEGMENTS - 1 do
        local v = circlePoly[i + 1]
        v.x = cx + cosTable[i] * radius
        v.y = cy + sinTable[i] * radius
    end
    return circlePoly
end

local function UpdateEllipsePoly(cx, cy, rx, ry)
    for i = 0, CIRCLE_SEGMENTS - 1 do
        local v = circlePoly[i + 1]
        v.x = cx + cosTable[i] * rx
        v.y = cy + sinTable[i] * ry
    end
    return circlePoly
end

local function EmitAnnulusBand(cx, cy, r0, r1, r0R, r0G, r0B, r0A, r1R, r1G, r1B, r1A, rimShadeBoost)
    for i = 0, CIRCLE_SEGMENTS - 1 do
        local c0, s0 = cosTable[i], sinTable[i]
        local c1, s1 = cosTable[i + 1], sinTable[i + 1]
        local b0 = rimShadeBoost and math.floor(shadeTable[i] * rimShadeBoost) or 0
        local b1 = rimShadeBoost and math.floor(shadeTable[i + 1] * rimShadeBoost) or 0

        mesh.Position(Vector(cx + c0 * r0, cy + s0 * r0, 0))
        mesh.Color(math.min(255, r0R + b0), math.min(255, r0G + b0), math.min(255, r0B + b0), r0A)
        mesh.AdvanceVertex()

        mesh.Position(Vector(cx + c0 * r1, cy + s0 * r1, 0))
        mesh.Color(math.min(255, r1R + b0), math.min(255, r1G + b0), math.min(255, r1B + b0), r1A)
        mesh.AdvanceVertex()

        mesh.Position(Vector(cx + c1 * r1, cy + s1 * r1, 0))
        mesh.Color(math.min(255, r1R + b1), math.min(255, r1G + b1), math.min(255, r1B + b1), r1A)
        mesh.AdvanceVertex()

        mesh.Position(Vector(cx + c1 * r0, cy + s1 * r0, 0))
        mesh.Color(math.min(255, r0R + b1), math.min(255, r0G + b1), math.min(255, r0B + b1), r0A)
        mesh.AdvanceVertex()
    end
end

local function ComputeCOTICircle(profile, sw, sh)
    local eyeMode = string.lower(hg_nvg_fusion_eye:GetString() or "right")
    if eyeMode == "full" then
        return nil, nil, nil
    end

    local vp = GetViewPunchAngles()
    local midX = sw * 0.5 - vp.r * 6
    local midY = sh * 0.5 - vp.x * 6
    local radiusFrac = math.Clamp(hg_nvg_fusion_radius:GetFloat(), 0.10, 0.42)
    local cotiR = sh * radiusFrac
    local ap = profile and profile.aperture
    local periph = IsPeripheralModeActive(profile)

    if periph and ap == "mono" then
        local cx = ComputeMonocularCenterX(sw, sh, midX)
        cotiR = math.min(cotiR, sh * ((profile.tubeRadius or 0.345) * 0.90))
        return cx, midY, cotiR
    end

    local eyeSign = 1
    if eyeMode == "left" or eyeMode == "left_fixed" then
        eyeSign = -1
    elseif eyeMode == "center" then
        eyeSign = 0
    end

    local adsFactor = 1
    if eyeMode == "right" or eyeMode == "left" then
        adsFactor = 1 - monoAdsLerp
    end

    if periph and ap == "bino" then
        local sep = sh * (profile.tubeSep or 0.232)
        local tubeR = sh * (profile.tubeRadius or 0.402)
        cotiR = math.min(cotiR, tubeR * 0.90)
        return midX + eyeSign * sep * adsFactor, midY, cotiR
    elseif periph and ap == "quad" then
        local isep = sh * (profile.innerSep or 0.195)
        local tubeR = sh * (profile.innerRadius or 0.392)
        cotiR = math.min(cotiR, tubeR * 0.90)
        return midX + eyeSign * isep * adsFactor, midY, cotiR
    end

    local sep = (ap == "mono") and 0 or (sh * 0.18)
    return midX + eyeSign * sep * adsFactor, midY, cotiR
end

local function DrawCOTIBoundaryRing(cx, cy, r, pal, intensity)
    local ringStyle = string.lower(hg_nvg_fusion_ring:GetString() or "reticle")
    if ringStyle == "off" or not housingMat then return end

    local px = math.Clamp(ScrH() / 1080, 0.85, 2.0)
    local coreHalf = 0.85 * px
    local featherOuter = 2.15 * px
    local coreAlpha = math.Clamp(math.floor(((ringStyle == "reticle") and 168 or 118) * intensity), 55, 235)
    local tickAlpha = math.min(250, math.floor(coreAlpha * 1.30))
    local isReticle = (ringStyle == "reticle")
    local quadCount = isReticle and (3 * CIRCLE_SEGMENTS + 4) or (3 * CIRCLE_SEGMENTS)

    render.SetMaterial(housingMat)
    local ok, err = pcall(function()
        mesh.Begin(MATERIAL_QUADS, quadCount)
        EmitAnnulusBand(cx, cy, r - featherOuter, r - coreHalf, pal.r, pal.g, pal.b, 0,         pal.r, pal.g, pal.b, coreAlpha)
        EmitAnnulusBand(cx, cy, r - coreHalf,     r + coreHalf, pal.r, pal.g, pal.b, coreAlpha, pal.r, pal.g, pal.b, coreAlpha)
        EmitAnnulusBand(cx, cy, r + coreHalf,     r + featherOuter, pal.r, pal.g, pal.b, coreAlpha, pal.r, pal.g, pal.b, 0)

        if isReticle then
            local tickLen = math.max(5 * px, r * 0.052)
            local halfT = 1.0 * px
            local rOuter = r
            local rInner = math.max(1, r - tickLen)
            local dirs = {
                { 1, 0, 0, 1 },
                { 0, 1, -1, 0 },
                { -1, 0, 0, -1 },
                { 0, -1, 1, 0 },
            }
            for i = 1, 4 do
                local d = dirs[i]
                local dx, dy, pxDir, pyDir = d[1], d[2], d[3] * halfT, d[4] * halfT

                mesh.Position(Vector(cx + dx * rOuter - pxDir, cy + dy * rOuter - pyDir, 0))
                mesh.Color(pal.r, pal.g, pal.b, tickAlpha)
                mesh.AdvanceVertex()

                mesh.Position(Vector(cx + dx * rOuter + pxDir, cy + dy * rOuter + pyDir, 0))
                mesh.Color(pal.r, pal.g, pal.b, tickAlpha)
                mesh.AdvanceVertex()

                mesh.Position(Vector(cx + dx * rInner + pxDir, cy + dy * rInner + pyDir, 0))
                mesh.Color(pal.r, pal.g, pal.b, tickAlpha)
                mesh.AdvanceVertex()

                mesh.Position(Vector(cx + dx * rInner - pxDir, cy + dy * rInner - pyDir, 0))
                mesh.Color(pal.r, pal.g, pal.b, tickAlpha)
                mesh.AdvanceVertex()
            end
        end

        mesh.End()
    end)

    if not ok then
        ErrorNoHalt("[hg.NVG] COTI boundary ring mesh error: " .. tostring(err) .. "\n")
    end
end

local OUTLINE_RING_INNER = {
    {  1.0000,  0.0000 },
    {  0.7071,  0.7071 },
    {  0.0000,  1.0000 },
    { -0.7071,  0.7071 },
    { -1.0000,  0.0000 },
    { -0.7071, -0.7071 },
    {  0.0000, -1.0000 },
    {  0.7071, -0.7071 },
}

local OUTLINE_RING_OUTER = {
    {  0.9239,  0.3827 },
    {  0.3827,  0.9239 },
    { -0.3827,  0.9239 },
    { -0.9239,  0.3827 },
    { -0.9239, -0.3827 },
    { -0.3827, -0.9239 },
    {  0.3827, -0.9239 },
    {  0.9239, -0.3827 },
}

local matColorMod = Material("pp/colour")
local matDebugWhite = Material("models/debug/debugwhite")
local thermalMaskRT
local thermalMaskMat
local thermalMaskFailed = false
local ragdollSeen = setmetatable({}, { __mode = "k" })
local nextFusionScan = 0
local cachedScanPly
local cachedHotEnts = {}
local cachedHotWeapons = {}
local cachedWarmEnts = {}

local function ResolveFusionPalette(nvgEnt)
    local mode = string.lower(hg_nvg_fusion_palette:GetString() or "")
    if FUSION_PALETTES[mode] then
        return FUSION_PALETTES[mode]
    end
    if IsValid(nvgEnt) and isstring(nvgEnt.NVGFusionPalette) then
        local entPal = string.lower(nvgEnt.NVGFusionPalette)
        if FUSION_PALETTES[entPal] then
            return FUSION_PALETTES[entPal]
        end
    end
    return FUSION_PALETTES.amber
end

local function EnsureThermalMaskRT()
    if thermalMaskRT and thermalMaskMat then
        return thermalMaskRT, thermalMaskMat
    end
    if thermalMaskFailed then
        return nil, nil
    end

    local ok, rt, mat = pcall(function()
        local newRT = GetRenderTargetEx(
            "_hg_nvg_tmask_full",
            ScrW(),
            ScrH(),
            RT_SIZE_FULL_FRAME_BUFFER,
            MATERIAL_RT_DEPTH_NONE,
            bit.bor(4, 8, 256, 512),
            0,
            IMAGE_FORMAT_BGR888
        )
        if not newRT then return nil, nil end

        local newMat = CreateMaterial("hg_nvg_tmask_mat_full", "UnlitGeneric", {
            ["$basetexture"] = newRT:GetName(),
            ["$additive"] = "1",
            ["$vertexcolor"] = "1",
            ["$vertexalpha"] = "1",
            ["$ignorez"] = "1",
        })
        return newRT, newMat
    end)

    if not ok or not rt or not mat then
        thermalMaskFailed = true
        if not ok then
            ErrorNoHalt("[hg.NVG] Thermal fusion mask RT creation failed: " .. tostring(rt) .. "\n")
        end
        return nil, nil
    end

    thermalMaskRT = rt
    thermalMaskMat = mat
    thermalMaskFailed = false
    return rt, mat
end

local SANDBOX_VM_WHITELIST = {
    weapon_physgun = true,
    gmod_tool = true,
    gmod_camera = true,
    weapon_crowbar = true,
    weapon_pistol = true,
    weapon_crossbow = true,
    gmod_smoothcamera = true,
    none = true,
}

local FUSION_WEAPON_COOL_RATE = 1 / 22
local weaponHeat = setmetatable({}, { __mode = "k" })
local cachedHotWeaponModels = {}
local cachedWarmWeaponModels = {}
local activeZoomInfo = { active = false, scaleX = 1, scaleY = 1 }

local function GetRagdollHeat(ent, now)
    local born = ent.GetCreationTime and ent:GetCreationTime()
    if not born or born <= 0 then
        born = ragdollSeen[ent]
        if not born then
            born = now
            ragdollSeen[ent] = born
        end
    end
    return math.Clamp(1 - (now - born) / FUSION_RAGDOLL_COOL_TIME, 0, 1)
end

local function GetWeaponHeat(wep, now)
    local entry = weaponHeat[wep]
    if not entry then return 0 end
    local heat = entry.heat - (now - entry.t) * FUSION_WEAPON_COOL_RATE
    if heat <= 0 then
        weaponHeat[wep] = nil
        return 0
    end
    return heat
end

function NVG.AddWeaponHeat(wep, customImpulse)
    if not IsValid(wep) or not wep:IsWeapon() then return end
    local now = CurTime()
    local entry = weaponHeat[wep]
    local curHeat = 0
    if entry then
        if now - (entry.lastShot or 0) < 0.008 then
            return
        end
        curHeat = math.max(0, entry.heat - (now - entry.t) * FUSION_WEAPON_COOL_RATE)
    else
        entry = {}
        weaponHeat[wep] = entry
    end

    local impulse = customImpulse
    if impulse == nil then
        local dmg = tonumber(wep.Primary and wep.Primary.Damage) or 28
        impulse = math.Clamp(dmg / 420, 0.045, 0.14)
    end

    entry.heat = math.Clamp(curHeat + impulse, 0, 1)
    entry.t = now
    entry.lastShot = now
end

hook.Add("EntityFireBullets", "HG_NVG_TrackWeaponHeat", function(ent)
    if not IsValid(ent) then return end
    local resolvedWep = nil
    if ent:IsWeapon() then
        resolvedWep = ent
    elseif ent.GetActiveWeapon then
        local aw = ent:GetActiveWeapon()
        if IsValid(aw) and aw:IsWeapon() then
            resolvedWep = aw
        end
    end
    if IsValid(resolvedWep) then
        NVG.AddWeaponHeat(resolvedWep)
    end
end)

local function ComputeTubeZoomRect(profile, sw, sh)
    if not IsTubeOnlyFOVActive(profile) or lerpedFovPenalty <= 0.05 then
        return false, 0, 0, sw, sh, 1, 1
    end

    local view = render.GetViewSetup(true)
    local outerFov = math.Clamp((view and view.fov) or ((hgFovCvar and hgFovCvar:GetFloat()) or 90), 35, 130)
    local lp = IsValid(lply) and lply or LocalPlayer()
    local wep = IsValid(lp) and lp.GetActiveWeapon and lp:GetActiveWeapon() or nil
    local isMagScope = IsValid(wep) and isfunction(wep.HasAttachment) and wep:HasAttachment("sight", "optic") and not wep.viewmode1
    local adsDamp = isMagScope and (1 - 0.55 * monoAdsLerp) or (1 - 0.15 * monoAdsLerp)
    local effPenalty = lerpedFovPenalty * math.Clamp(adsDamp, 0.35, 1)
    local tubeFov = math.Clamp(outerFov - effPenalty, 30, outerFov)
    local tanOuter = math.tan(math.rad(outerFov * 0.5))
    local tanTube = math.tan(math.rad(tubeFov * 0.5))
    local s = (tanTube > 0.001) and math.Clamp(tanOuter / tanTube, 1, 1.65) or 1
    local halfExtraW = math.floor(sw * (s - 1) * 0.5 + 0.5)
    local halfExtraH = math.floor(sh * (s - 1) * 0.5 + 0.5)
    if halfExtraW <= 0 and halfExtraH <= 0 then
        return false, 0, 0, sw, sh, 1, 1
    end

    local zoomW = sw + halfExtraW * 2
    local zoomH = sh + halfExtraH * 2
    return true, -halfExtraW, -halfExtraH, zoomW, zoomH, zoomW / sw, zoomH / sh
end

local function CollectThermalTargets(ply)
    local now = CurTime()
    hgThirdPersonCvar = hgThirdPersonCvar or GetConVar("hg_thirdperson")
    local isThirdPerson = (GetViewEntity() ~= ply) or (hgThirdPersonCvar and hgThirdPersonCvar:GetBool())

    if now >= nextFusionScan or cachedScanPly ~= ply then
        nextFusionScan = now + FUSION_SCAN_INTERVAL
        cachedScanPly = ply

        for i = #cachedHotEnts, 1, -1 do cachedHotEnts[i] = nil end
        for i = #cachedHotWeaponModels, 1, -1 do cachedHotWeaponModels[i] = nil end
        for i = #cachedWarmEnts, 1, -1 do cachedWarmEnts[i] = nil end
        for i = #cachedWarmWeaponModels, 1, -1 do cachedWarmWeaponModels[i] = nil end

        local eyePos = ply:EyePos()
        local wepSeen = {}
        local ragOwnerFn = hg and isfunction(hg.RagdollOwner) and hg.RagdollOwner or nil

        local oldRagSet = {}
        local liveRagOwner = {}
        for _, p in player.Iterator() do
            if IsValid(p) then
                if IsValid(p.OldRagdoll) then oldRagSet[p.OldRagdoll] = true end
                local nwOld = p:GetNWEntity("FakeRagdollOld")
                if IsValid(nwOld) then oldRagSet[nwOld] = true end
                if p:Alive() then
                    if IsValid(p.FakeRagdoll) then liveRagOwner[p.FakeRagdoll] = p end
                    local nwFake = p:GetNWEntity("FakeRagdoll")
                    if IsValid(nwFake) then liveRagOwner[nwFake] = p end
                    if p.ragdoll_index and p.ragdoll_index > 0 then
                        local idxEnt = Entity(p.ragdoll_index)
                        if IsValid(idxEnt) then liveRagOwner[idxEnt] = p end
                    end
                end
            end
        end

        local allEnts = ents.GetAll()
        for i = 1, #allEnts do
            local ent = allEnts[i]
            if not IsValid(ent) or ent:EntIndex() <= 0 then continue end

            if ent:IsWeapon() then
                if wepSeen[ent] then continue end
                if eyePos:DistToSqr(ent:GetPos()) > FUSION_MAX_DIST_SQR then continue end
                local heat = GetWeaponHeat(ent, now)
                if heat <= 0.03 then continue end
                wepSeen[ent] = true

                local isLocal1PWeapon = (not isThirdPerson) and (ent:GetOwner() == ply or (IsValid(ply.FakeRagdoll) and ply.GetActiveWeapon and ply:GetActiveWeapon() == ent))
                if not isLocal1PWeapon and ent:GetNoDraw() then continue end

                local bodyMdl = IsValid(ent.worldModel) and ent.worldModel or ent
                local barrelMdl = istable(ent.modelAtt) and IsValid(ent.modelAtt["barrel"]) and ent.modelAtt["barrel"] or nil
                local bodyHeat = heat * (isLocal1PWeapon and (1 - 0.50 * monoAdsLerp) or 1)

                if IsValid(bodyMdl) and bodyHeat > 0.03 then
                    cachedWarmWeaponModels[#cachedWarmWeaponModels + 1] = { mdl = bodyMdl, heat = bodyHeat, noSetup = isLocal1PWeapon }
                end
                if IsValid(barrelMdl) then
                    local barrelHeat = math.min(1, heat * 1.45)
                    cachedWarmWeaponModels[#cachedWarmWeaponModels + 1] = { mdl = barrelMdl, heat = barrelHeat, noSetup = isLocal1PWeapon }
                    if barrelHeat >= 0.58 and (not isLocal1PWeapon or monoAdsLerp < 0.35) then
                        cachedHotWeaponModels[#cachedHotWeaponModels + 1] = { mdl = barrelMdl, noSetup = isLocal1PWeapon }
                    end
                end
                if IsValid(bodyMdl) and heat >= 0.72 and (not isLocal1PWeapon or monoAdsLerp < 0.25) then
                    cachedHotWeaponModels[#cachedHotWeaponModels + 1] = { mdl = bodyMdl, noSetup = isLocal1PWeapon }
                end
                continue
            end

            if ent:GetNoDraw() then continue end

            local mdl = ent:GetModel()
            if not mdl or mdl == "" then continue end

            if eyePos:DistToSqr(ent:GetPos()) > FUSION_MAX_DIST_SQR then continue end

            if ent:IsOnFire() then
                if (ent == ply or ent:GetOwner() == ply) and not isThirdPerson then continue end
                cachedHotEnts[#cachedHotEnts + 1] = ent
                continue
            end

            local isRagdoll = (ent.GetClass and ent:GetClass() == "prop_ragdoll") or (ent.IsRagdoll and ent:IsRagdoll())
            if isRagdoll then
                if oldRagSet[ent] then continue end
                local owner = liveRagOwner[ent] or (ragOwnerFn and ragOwnerFn(ent)) or nil
                if IsValid(owner) and owner:IsPlayer() and owner:Alive() then
                    if owner ~= ply or isThirdPerson then
                        cachedHotEnts[#cachedHotEnts + 1] = ent
                    end
                else
                    local heat = GetRagdollHeat(ent, now)
                    if heat > 0.02 then
                        cachedWarmEnts[#cachedWarmEnts + 1] = { ent = ent, heat = heat }
                    end
                end
                continue
            end

            if (ent.IsGlideVehicle and isfunction(ent.GetIsEngineOn) and ent:GetIsEngineOn()) or (ent:IsVehicle() and IsValid(ent:GetDriver())) then
                cachedWarmEnts[#cachedWarmEnts + 1] = { ent = ent, heat = 0.45 }
                continue
            end

            if (ent == ply or ent:GetOwner() == ply) and not isThirdPerson then
                continue
            end

            if ent:IsPlayer() then
                if ent:Alive() then
                    cachedHotEnts[#cachedHotEnts + 1] = ent
                end
            elseif ent:IsNPC() or ent:IsNextBot() then
                if not ent.Health or ent:Health() > 0 then
                    cachedHotEnts[#cachedHotEnts + 1] = ent
                end
            end
        end
    end

    local localFirstPersonBody = nil
    if not isThirdPerson and ply:Alive() then
        if IsValid(ply.FakeRagdoll) then
            localFirstPersonBody = ply.FakeRagdoll
        else
            local activeWep = ply.GetActiveWeapon and ply:GetActiveWeapon()
            if not (IsValid(activeWep) and SANDBOX_VM_WHITELIST[activeWep:GetClass()]) then
                localFirstPersonBody = ply
            end
        end
    end

    return cachedHotEnts, cachedHotWeaponModels, cachedWarmEnts, cachedWarmWeaponModels, localFirstPersonBody
end

local function SetColorModParams(tex, addr, addg, addb, brightness, contrast, colour)
    matColorMod:SetTexture("$fbtexture", tex)
    matColorMod:SetFloat("$pp_colour_addr", addr)
    matColorMod:SetFloat("$pp_colour_addg", addg)
    matColorMod:SetFloat("$pp_colour_addb", addb)
    matColorMod:SetFloat("$pp_colour_brightness", brightness)
    matColorMod:SetFloat("$pp_colour_contrast", contrast)
    matColorMod:SetFloat("$pp_colour_colour", colour)
    matColorMod:SetFloat("$pp_colour_mulr", 0)
    matColorMod:SetFloat("$pp_colour_mulg", 0)
    matColorMod:SetFloat("$pp_colour_mulb", 0)
    matColorMod:SetFloat("$pp_colour_inv", 0)
end

local function DrawLocalFirstPersonBody(body)
    if not body:GetBoneMatrix(0) then
        body:SetupBones()
    end
    local hb = body:LookupBone("ValveBiped.Bip01_Head1")
    if hb and isfunction(hg.CollapseBoneSubtree) then
        local hm = body:GetBoneMatrix(hb)
        if hm and hm:GetScale():LengthSqr() > 0.01 then
            hg.CollapseBoneSubtree(body, hb, true)
        end
    end
    body:DrawModel()
end

local function RenderThermalFusion(nvgEnt, ply, profile, tubeBit, zoomInfo)
    if not IsValid(ply) or not NVG.IsFusionActive(nvgEnt) then
        return false
    end

    local pal = ResolveFusionPalette(nvgEnt)
    local mode = NVG.GetFusionMode(nvgEnt)
    local intensity = math.Clamp(hg_nvg_fusion_intensity:GetFloat(), 0.4, 1.8)
    local sw, sh = ScrW(), ScrH()
    local cotiX, cotiY, cotiR = ComputeCOTICircle(profile, sw, sh)
    local useInnerCircle = (cotiX ~= nil and cotiR ~= nil and cotiR > 8)
    local ringStyle = string.lower(hg_nvg_fusion_ring:GetString() or "reticle")
    local isZoomed = (zoomInfo and zoomInfo.active == true) and true or false
    local deferRing = isZoomed and useInnerCircle and ringStyle ~= "off"

    local scanOk, hotEnts, hotWeaponModels, warmEnts, warmWeaponModels, localFirstPersonBody = pcall(CollectThermalTargets, ply)
    if not scanOk then
        ErrorNoHalt("[hg.NVG] Thermal target scan error: " .. tostring(hotEnts) .. "\n")
        if deferRing then
            return true, cotiX, cotiY, cotiR, pal, intensity
        end
        return false
    end
    local hasHot = (#hotEnts > 0) or (#hotWeaponModels > 0) or IsValid(localFirstPersonBody)
    local hasWarm = (#warmEnts > 0) or (#warmWeaponModels > 0)
    if not hasHot and not hasWarm then
        if useInnerCircle and ringStyle ~= "off" then
            if deferRing then
                return true, cotiX, cotiY, cotiR, pal, intensity
            end
            if tubeBit then
                render.SetStencilWriteMask(0)
                render.SetStencilTestMask(tubeBit)
                render.SetStencilReferenceValue(tubeBit)
                render.SetStencilCompareFunction(STENCIL_EQUAL)
                render.SetStencilPassOperation(STENCIL_KEEP)
                render.SetStencilFailOperation(STENCIL_KEEP)
                render.SetStencilZFailOperation(STENCIL_KEEP)
            end
            DrawCOTIBoundaryRing(cotiX, cotiY, cotiR, pal, intensity)
        end
        return false
    end

    if not isfunction(cam.Start3D) then
        if deferRing then
            return true, cotiX, cotiY, cotiR, pal, intensity
        end
        return false
    end

    local view = render.GetViewSetup(true)
    local viewOrigin = (view and view.origin) or EyePos()
    local viewAngles = (view and view.angles) or EyeAngles()
    local viewFov = view and view.fov

    local manageStencil = (tubeBit == nil)
    if manageStencil then
        render.ClearStencil()
        render.SetStencilEnable(true)
    end

    local clipBit = useInnerCircle and FUSION_COTI_BIT or tubeBit
    local preCotiX, preCotiY, preCotiRx, preCotiRy = cotiX, cotiY, cotiR, cotiR
    if isZoomed and useInnerCircle then
        preCotiX = sw * 0.5 + (cotiX - sw * 0.5) / zoomInfo.scaleX
        preCotiY = sh * 0.5 + (cotiY - sh * 0.5) / zoomInfo.scaleY
        preCotiRx = cotiR / zoomInfo.scaleX
        preCotiRy = cotiR / zoomInfo.scaleY
    end

    local ok, err = pcall(function()
        -- Step 0: Write Stencil Bit 3 (0x08) for the single-eye COTI inner projection circle (pre-zoom ellipse when zoomed)
        if useInnerCircle then
            render.OverrideColorWriteEnable(true, false)
            render.OverrideAlphaWriteEnable(true, false)
            render.SetStencilWriteMask(FUSION_COTI_BIT)

            if tubeBit then
                render.SetStencilTestMask(tubeBit)
                render.SetStencilReferenceValue(bit.bor(tubeBit, FUSION_COTI_BIT))
                render.SetStencilCompareFunction(STENCIL_EQUAL)
            else
                render.SetStencilTestMask(0xFF)
                render.SetStencilReferenceValue(FUSION_COTI_BIT)
                render.SetStencilCompareFunction(STENCIL_ALWAYS)
            end

            render.SetStencilPassOperation(STENCIL_REPLACE)
            render.SetStencilFailOperation(STENCIL_KEEP)
            render.SetStencilZFailOperation(STENCIL_KEEP)

            draw.NoTexture()
            surface.SetDrawColor(255, 255, 255, 255)
            if isZoomed then
                surface.DrawPoly(UpdateEllipsePoly(preCotiX, preCotiY, preCotiRx, preCotiRy))
            else
                surface.DrawPoly(UpdateCirclePoly(cotiX, cotiY, cotiR))
            end

            render.OverrideColorWriteEnable(false, false)
            render.OverrideAlphaWriteEnable(false, false)
        end

        -- Step A: Warm / cooling entities (dead ragdolls + running vehicles + heated weapons/barrels)
        if hasWarm and matDebugWhite then
            render.SetStencilWriteMask(0)
            if clipBit then
                render.SetStencilTestMask(clipBit)
                render.SetStencilReferenceValue(clipBit)
                render.SetStencilCompareFunction(STENCIL_EQUAL)
            else
                render.SetStencilTestMask(0xFF)
                render.SetStencilReferenceValue(0)
                render.SetStencilCompareFunction(STENCIL_ALWAYS)
            end
            render.SetStencilPassOperation(STENCIL_KEEP)
            render.SetStencilFailOperation(STENCIL_KEEP)
            render.SetStencilZFailOperation(STENCIL_KEEP)

            local warmBaseBlend = (mode == "full") and 0.48 or ((mode == "highlight") and 0.32 or 0.22)
            cam.Start3D(viewOrigin, viewAngles, viewFov)
            local drawOk, drawErr = pcall(function()
                cam.IgnoreZ(false)
                render.SuppressEngineLighting(true)
                render.MaterialOverride(matDebugWhite)
                render.SetColorModulation(pal.ragR, pal.ragG, pal.ragB)

                for i = 1, #warmEnts do
                    local info = warmEnts[i]
                    local ent = info.ent
                    if IsValid(ent) then
                        render.SetBlend(math.Clamp(warmBaseBlend * info.heat * intensity, 0, 0.75))
                        ent:SetupBones()
                        ent:DrawModel()
                    end
                end

                for i = 1, #warmWeaponModels do
                    local item = warmWeaponModels[i]
                    local mdl = item.mdl
                    if IsValid(mdl) then
                        render.SetBlend(math.Clamp(warmBaseBlend * item.heat * intensity, 0, 0.75))
                        if not item.noSetup then
                            mdl:SetupBones()
                        end
                        mdl:DrawModel()
                    end
                end
            end)
            render.SetBlend(1)
            render.SetColorModulation(1, 1, 1)
            render.MaterialOverride(nil)
            render.SuppressEngineLighting(false)
            cam.IgnoreZ(false)
            cam.End3D()

            if not drawOk then
                error(drawErr)
            end
        end

        -- Step B: Depth-tested hot target silhouette into Stencil Bit 2 (0x04)
        if hasHot then
            render.OverrideColorWriteEnable(true, false)
            render.OverrideAlphaWriteEnable(true, false)
            render.SetStencilWriteMask(FUSION_THERMAL_BIT)

            if clipBit then
                render.SetStencilTestMask(clipBit)
                render.SetStencilReferenceValue(bit.bor(clipBit, FUSION_THERMAL_BIT))
                render.SetStencilCompareFunction(STENCIL_EQUAL)
            else
                render.SetStencilTestMask(0xFF)
                render.SetStencilReferenceValue(FUSION_THERMAL_BIT)
                render.SetStencilCompareFunction(STENCIL_ALWAYS)
            end

            render.SetStencilPassOperation(STENCIL_REPLACE)
            render.SetStencilFailOperation(STENCIL_KEEP)
            render.SetStencilZFailOperation(STENCIL_KEEP)

            cam.Start3D(viewOrigin, viewAngles, viewFov)
            local silOk, silErr = pcall(function()
                cam.IgnoreZ(false)
                for i = 1, #hotEnts do
                    local ent = hotEnts[i]
                    if IsValid(ent) then
                        ent:SetupBones()
                        ent:DrawModel()
                    end
                end

                for i = 1, #hotWeaponModels do
                    local item = hotWeaponModels[i]
                    local mdl = item.mdl
                    if IsValid(mdl) then
                        if not item.noSetup then
                            mdl:SetupBones()
                        end
                        mdl:DrawModel()
                    end
                end

                if IsValid(localFirstPersonBody) then
                    DrawLocalFirstPersonBody(localFirstPersonBody)
                end
            end)
            cam.IgnoreZ(false)
            cam.End3D()

            render.OverrideColorWriteEnable(false, false)
            render.OverrideAlphaWriteEnable(false, false)

            if not silOk then
                error(silErr)
            end

            -- Step C: Capture full-res silhouette mask without touching active render target + restore HDR image
            texScreenEffect = texScreenEffect or render.GetScreenEffectTexture(0)
            local maskRT, maskMat = EnsureThermalMaskRT()
            local matchMask = clipBit and bit.bor(clipBit, FUSION_THERMAL_BIT) or FUSION_THERMAL_BIT

            if maskRT and maskMat and texScreenEffect and matColorMod then
                render.SetStencilEnable(false)
                render.CopyRenderTargetToTexture(texScreenEffect)

                render.SetStencilEnable(true)
                render.SetStencilWriteMask(0)
                render.SetStencilPassOperation(STENCIL_KEEP)
                render.SetStencilFailOperation(STENCIL_KEEP)
                render.SetStencilZFailOperation(STENCIL_KEEP)

                -- Clear black across the entire tubeBit so bright NVG outside cotiR never bleeds inward
                draw.NoTexture()
                if tubeBit then
                    render.SetStencilTestMask(tubeBit)
                    render.SetStencilReferenceValue(tubeBit)
                    render.SetStencilCompareFunction(STENCIL_EQUAL)
                else
                    render.SetStencilTestMask(0xFF)
                    render.SetStencilReferenceValue(0)
                    render.SetStencilCompareFunction(STENCIL_ALWAYS)
                end
                surface.SetDrawColor(0, 0, 0, 255)
                surface.DrawRect(0, 0, sw, sh)

                render.SetStencilTestMask(matchMask)
                render.SetStencilReferenceValue(matchMask)
                render.SetStencilCompareFunction(STENCIL_EQUAL)
                surface.SetDrawColor(255, 255, 255, 255)
                surface.DrawRect(0, 0, sw, sh)

                -- Copy silhouette mask directly; never call render.BlurRenderTarget on the main backbuffer
                render.SetStencilEnable(false)
                render.CopyRenderTargetToTexture(maskRT)

                render.SetStencilEnable(true)
                render.SetStencilWriteMask(0)
                if tubeBit then
                    render.SetStencilTestMask(tubeBit)
                    render.SetStencilReferenceValue(tubeBit)
                    render.SetStencilCompareFunction(STENCIL_EQUAL)
                else
                    render.SetStencilTestMask(0xFF)
                    render.SetStencilReferenceValue(0)
                    render.SetStencilCompareFunction(STENCIL_ALWAYS)
                end
                render.SetStencilPassOperation(STENCIL_KEEP)
                render.SetStencilFailOperation(STENCIL_KEEP)
                render.SetStencilZFailOperation(STENCIL_KEEP)

                SetColorModParams(texScreenEffect, 0, 0, 0, 0, 1, 1)
                render.SetMaterial(matColorMod)
                render.DrawScreenQuad()
            elseif texScreenEffect and (mode == "highlight" or mode == "full") then
                render.SetStencilEnable(false)
                render.CopyRenderTargetToTexture(texScreenEffect)
                render.SetStencilEnable(true)
            end

            -- Step D1: Shaded thermal body fill (highlight / full modes)
            if (mode == "highlight" or mode == "full") and texScreenEffect and matColorMod then
                render.SetStencilWriteMask(0)
                render.SetStencilTestMask(matchMask)
                render.SetStencilReferenceValue(matchMask)
                render.SetStencilCompareFunction(STENCIL_EQUAL)
                render.SetStencilPassOperation(STENCIL_KEEP)
                render.SetStencilFailOperation(STENCIL_KEEP)
                render.SetStencilZFailOperation(STENCIL_KEEP)

                if mode == "highlight" then
                    SetColorModParams(texScreenEffect, pal.addR * 0.45 * intensity, pal.addG * 0.45 * intensity, pal.addB * 0.45 * intensity, 0.08 * intensity, 1.22, 0.25)
                else
                    SetColorModParams(texScreenEffect, pal.addR * intensity, pal.addG * intensity, pal.addB * intensity, 0.22 * intensity, 1.55, 0.0)
                end
                render.SetMaterial(matColorMod)
                render.DrawScreenQuad()
            end

            -- Step D2: 16-tap interleaved 2-ring ENVG-B silhouette outline strictly outside body & inside clipBit
            if maskMat then
                render.SetStencilWriteMask(0)
                render.SetStencilTestMask(matchMask)
                render.SetStencilReferenceValue(clipBit or 0)
                render.SetStencilCompareFunction(STENCIL_EQUAL)
                render.SetStencilPassOperation(STENCIL_KEEP)
                render.SetStencilFailOperation(STENCIL_KEEP)
                render.SetStencilZFailOperation(STENCIL_KEEP)

                local scaleDiv = isZoomed and zoomInfo.scaleY or 1
                local rInner = math.Clamp(sh / 580, 1.4, 4.0) / scaleDiv
                local rOuter = rInner * 1.95
                local baseCore = (mode == "outline") and 122 or ((mode == "highlight") and 96 or 74)
                local baseHalo = (mode == "outline") and 36 or ((mode == "highlight") and 28 or 22)
                local coreAlpha = math.Clamp(math.floor(baseCore * intensity), 18, 240)
                local haloAlpha = math.Clamp(math.floor(baseHalo * intensity), 6, 125)

                local oldClip = isfunction(DisableClipping) and DisableClipping(true) or false
                surface.SetMaterial(maskMat)

                surface.SetDrawColor(pal.r, pal.g, pal.b, haloAlpha)
                for i = 1, 8 do
                    local d = OUTLINE_RING_OUTER[i]
                    surface.DrawTexturedRect(d[1] * rOuter, d[2] * rOuter, sw, sh)
                end

                surface.SetDrawColor(pal.r, pal.g, pal.b, coreAlpha)
                for i = 1, 8 do
                    local d = OUTLINE_RING_INNER[i]
                    surface.DrawTexturedRect(d[1] * rInner, d[2] * rInner, sw, sh)
                end

                if isfunction(DisableClipping) then
                    DisableClipping(oldClip)
                end
            end
        end

        -- Step D3: Framed COTI boundary ring (deferred until after zoom blit when tube zoom is active)
        if not deferRing and useInnerCircle and ringStyle ~= "off" then
            render.SetStencilWriteMask(0)
            if tubeBit then
                render.SetStencilTestMask(tubeBit)
                render.SetStencilReferenceValue(tubeBit)
                render.SetStencilCompareFunction(STENCIL_EQUAL)
            else
                render.SetStencilTestMask(0xFF)
                render.SetStencilReferenceValue(0)
                render.SetStencilCompareFunction(STENCIL_ALWAYS)
            end
            render.SetStencilPassOperation(STENCIL_KEEP)
            render.SetStencilFailOperation(STENCIL_KEEP)
            render.SetStencilZFailOperation(STENCIL_KEEP)

            DrawCOTIBoundaryRing(cotiX, cotiY, cotiR, pal, intensity)
        end
    end)

    -- Unconditional state restoration
    render.OverrideColorWriteEnable(false, false)
    render.OverrideAlphaWriteEnable(false, false)
    render.MaterialOverride(nil)
    render.SuppressEngineLighting(false)
    render.SetBlend(1)
    render.SetColorModulation(1, 1, 1)
    cam.IgnoreZ(false)

    -- Step E: Restore stencil cleanly for subsequent bloom & grain
    if tubeBit then
        render.SetStencilEnable(true)
        render.SetStencilWriteMask(0)
        render.SetStencilTestMask(tubeBit)
        render.SetStencilReferenceValue(tubeBit)
        render.SetStencilCompareFunction(STENCIL_EQUAL)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilFailOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)
    else
        render.SetStencilEnable(false)
        render.SetStencilWriteMask(255)
        render.SetStencilTestMask(255)
        render.SetStencilReferenceValue(0)
        render.SetStencilCompareFunction(STENCIL_ALWAYS)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilFailOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)
    end

    if not ok then
        ErrorNoHalt("[hg.NVG] Thermal fusion pass error: " .. tostring(err) .. "\n")
    end

    if deferRing then
        return true, cotiX, cotiY, cotiR, pal, intensity
    end
    return false
end

local GATE_GRID_COLS = 44
local GATE_GRID_ROWS = 22
local gateGridX = {}
local gateGridY = {}
local gateGridAlpha = {}
local gateVtxPos = Vector(0, 0, 0)

local function DrawPerTubeAutoGateMesh(circles, baseEffGate, effGates, stencilRef)
    if not housingMat or not circles or #circles <= 1 or not effGates then return end

    local count = #circles
    local maxDelta = 0
    for i = 1, count do
        local d = (effGates[i] or baseEffGate) - baseEffGate
        if d > maxDelta then
            maxDelta = d
        end
    end
    if maxDelta < 0.015 then return end

    local sw, sh = ScrW(), ScrH()
    local minX, minY = sw, sh
    local maxX, maxY = 0, 0
    for i = 1, count do
        local c = circles[i]
        local pad = c.r * 1.05
        local x0 = c.x - pad
        local x1 = c.x + pad
        local y0 = c.y - pad
        local y1 = c.y + pad
        if x0 < minX then minX = x0 end
        if x1 > maxX then maxX = x1 end
        if y0 < minY then minY = y0 end
        if y1 > maxY then maxY = y1 end
    end

    minX = math.max(0, minX)
    minY = math.max(0, minY)
    maxX = math.min(sw, maxX)
    maxY = math.min(sh, maxY)
    if maxX <= minX or maxY <= minY then return end

    local spanX = maxX - minX
    local spanY = maxY - minY
    local stride = GATE_GRID_COLS + 1

    for col = 0, GATE_GRID_COLS do
        gateGridX[col] = minX + (col / GATE_GRID_COLS) * spanX
    end
    for row = 0, GATE_GRID_ROWS do
        gateGridY[row] = minY + (row / GATE_GRID_ROWS) * spanY
    end

    for row = 0, GATE_GRID_ROWS do
        local vy = gateGridY[row]
        local rowBase = row * stride
        for col = 0, GATE_GRID_COLS do
            local vx = gateGridX[col]
            local wSum = 0
            local gSum = 0
            local nearestIdx = 1
            local nearestNormDist = math.huge

            for i = 1, count do
                local c = circles[i]
                local dx = vx - c.x
                local dy = vy - c.y
                local dist = math.sqrt(dx * dx + dy * dy)
                local invR = (c.r > 0.001) and (1 / c.r) or 1
                local normDist = dist * invR
                if normDist < nearestNormDist then
                    nearestNormDist = normDist
                    nearestIdx = i
                end
                local t = math.Clamp((c.r * 1.04 - dist) / (c.r * 0.14), 0, 1)
                if t > 0 then
                    local w = t * t * (3 - 2 * t)
                    wSum = wSum + w
                    gSum = gSum + w * (effGates[i] or baseEffGate)
                end
            end

            local fusedGate = (wSum > 0.0001) and (gSum / wSum) or (effGates[nearestIdx] or baseEffGate)
            local delta = math.Clamp(fusedGate - baseEffGate, 0, 1)
            gateGridAlpha[rowBase + col] = math.Clamp(math.floor(delta * 0.62 * 255 + 0.5), 0, 175)
        end
    end

    local activeQuads = 0
    for row = 0, GATE_GRID_ROWS - 1 do
        local r0 = row * stride
        local r1 = r0 + stride
        for col = 0, GATE_GRID_COLS - 1 do
            if gateGridAlpha[r0 + col] > 0
                or gateGridAlpha[r0 + col + 1] > 0
                or gateGridAlpha[r1 + col + 1] > 0
                or gateGridAlpha[r1 + col] > 0 then
                activeQuads = activeQuads + 1
            end
        end
    end
    if activeQuads <= 0 then return end

    render.SetStencilWriteMask(0)
    render.SetStencilTestMask(stencilRef)
    render.SetStencilReferenceValue(stencilRef)
    render.SetStencilCompareFunction(STENCIL_EQUAL)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)

    render.SetMaterial(housingMat)
    local ok, err = pcall(function()
        mesh.Begin(MATERIAL_QUADS, activeQuads)

        for row = 0, GATE_GRID_ROWS - 1 do
            local y0 = gateGridY[row]
            local y1 = gateGridY[row + 1]
            local r0 = row * stride
            local r1 = r0 + stride
            for col = 0, GATE_GRID_COLS - 1 do
                local a00 = gateGridAlpha[r0 + col]
                local a10 = gateGridAlpha[r0 + col + 1]
                local a11 = gateGridAlpha[r1 + col + 1]
                local a01 = gateGridAlpha[r1 + col]
                if a00 > 0 or a10 > 0 or a11 > 0 or a01 > 0 then
                    local x0 = gateGridX[col]
                    local x1 = gateGridX[col + 1]

                    gateVtxPos.x = x0
                    gateVtxPos.y = y0
                    mesh.Position(gateVtxPos)
                    mesh.Color(2, 4, 3, a00)
                    mesh.AdvanceVertex()

                    gateVtxPos.x = x1
                    gateVtxPos.y = y0
                    mesh.Position(gateVtxPos)
                    mesh.Color(2, 4, 3, a10)
                    mesh.AdvanceVertex()

                    gateVtxPos.x = x1
                    gateVtxPos.y = y1
                    mesh.Position(gateVtxPos)
                    mesh.Color(2, 4, 3, a11)
                    mesh.AdvanceVertex()

                    gateVtxPos.x = x0
                    gateVtxPos.y = y1
                    mesh.Position(gateVtxPos)
                    mesh.Color(2, 4, 3, a01)
                    mesh.AdvanceVertex()
                end
            end
        end

        mesh.End()
    end)

    if not ok then
        ErrorNoHalt("[hg.NVG] Per-tube auto-gate mesh error: " .. tostring(err) .. "\n")
    end
end

local function ApplyNVGPostFX(nvgEnt, ply, profile, stencilRef, circles)
    local doZoom, zoomX, zoomY, zoomW, zoomH, scaleX, scaleY = false, 0, 0, 0, 0, 1, 1
    if stencilRef ~= nil then
        doZoom, zoomX, zoomY, zoomW, zoomH, scaleX, scaleY = ComputeTubeZoomRect(profile, ScrW(), ScrH())
    end
    activeZoomInfo.active = doZoom
    activeZoomInfo.scaleX = scaleX
    activeZoomInfo.scaleY = scaleY

    local effGate, rawGate, tubeGates = 0, 0, nil
    if IsValid(ply) then
        effGate, rawGate, tubeGates = UpdateAutoGate(ply, profile, circles, activeZoomInfo)
    end

    NVG.BlurScreen(profile.blurDensity or (IsValid(nvgEnt) and nvgEnt.BlurAmmout) or 0.02, profile.blurAlpha or 58)
    NVG.ApplyColorModify(nvgEnt, profile, effGate)

    local deferRing, cotiX, cotiY, cotiR, pal, intensity = RenderThermalFusion(nvgEnt, ply, profile, stencilRef, activeZoomInfo)

    if doZoom and stencilRef ~= nil and matColorMod then
        texScreenEffect = texScreenEffect or render.GetScreenEffectTexture(0)
        if texScreenEffect then
            render.SetStencilEnable(false)
            render.CopyRenderTargetToTexture(texScreenEffect)

            render.SetStencilEnable(true)
            render.SetStencilWriteMask(0)
            render.SetStencilTestMask(stencilRef)
            render.SetStencilReferenceValue(stencilRef)
            render.SetStencilCompareFunction(STENCIL_EQUAL)
            render.SetStencilPassOperation(STENCIL_KEEP)
            render.SetStencilFailOperation(STENCIL_KEEP)
            render.SetStencilZFailOperation(STENCIL_KEEP)

            SetColorModParams(texScreenEffect, 0, 0, 0, 0, 1, 1)
            render.SetMaterial(matColorMod)
            render.DrawScreenQuadEx(zoomX, zoomY, zoomW, zoomH)
        end
    end

    if tubeGates and stencilRef ~= nil and circles and #circles > 1 then
        DrawPerTubeAutoGateMesh(circles, effGate, tubeGates, stencilRef)
    end

    if doZoom and deferRing then
        DrawCOTIBoundaryRing(cotiX, cotiY, cotiR, pal, intensity)
    end

    local bloomDarken = profile.bloomDarken or 0.42
    local bloomMul = profile.bloomMul or 0.92
    local grainAlpha = profile.grainAlpha or 24

    if hg_nvg_autogate:GetBool() then
        local strength = (profile and profile.autoGate) or 1.0
        local avgEffGate = rawGate * strength
        if strength < 0.5 then
            -- Legacy Gen-2 tubes (PNV-10T) dazzle & bloom noticeably in bright light
            local dazzle = math.Clamp((rawGate - 0.35) / 0.65, 0, 1)
            bloomDarken = Lerp(dazzle, bloomDarken, 0.26)
            bloomMul = Lerp(dazzle, bloomMul, 1.35)
        else
            -- Modern auto-gated tubes stay crisp under bright lights
            bloomDarken = Lerp(avgEffGate, bloomDarken, 0.72)
            bloomMul = Lerp(avgEffGate, bloomMul, 0.30)
        end

        if rawSceneLuma < 0.05 then
            grainAlpha = grainAlpha + (1 - rawSceneLuma / 0.05) * 9
        else
            grainAlpha = grainAlpha * (1 - avgEffGate * 0.40)
        end
    end

    if stencilRef ~= nil then
        DrawStencilBloom(bloomDarken, bloomMul, 4, 4, 1, 0, 10, 12, 8, stencilRef)
        render.SetStencilWriteMask(0)
        render.SetStencilTestMask(stencilRef)
        render.SetStencilReferenceValue(stencilRef)
        render.SetStencilCompareFunction(STENCIL_EQUAL)
    else
        DrawBloom(bloomDarken, bloomMul, 4, 4, 1, 0, 10, 12, 8)
    end
    NVG.DrawGrain(grainAlpha)
end

-- ============================================================================
-- Multi-Tube Optical Compositor (Zero-Copy In-Place Stencil Clipping)
-- ============================================================================

local function ComputeOverlapFade(circles, selfIdx, px, py)
    if #circles <= 1 then return 1 end
    local minFade = 1
    for j = 1, #circles do
        if j ~= selfIdx then
            local o = circles[j]
            local dx = px - o.x
            local dy = py - o.y
            local dist = math.sqrt(dx * dx + dy * dy)
            local fade = math.Clamp((dist - o.r * 0.88) / (o.r * 0.14), 0, 1)
            if fade < minFade then
                minFade = fade
            end
        end
    end
    return minFade
end

local function EmitInnerVignetteBands(circles, idx, rimR, rimG, rimB)
    local c = circles[idx]
    local cx, cy, r = c.x, c.y, c.r

    local bands = {
        { r * 0.76, r * 0.91, 4, 7, 6, 0,   4, 7, 6, 28  },
        { r * 0.91, r * 0.97, 3, 5, 5, 28,  3, 5, 5, 92  },
        { r * 0.97, r * 1.00, 3, 4, 4, 92,  3, 4, 4, 205 },
    }

    for b = 1, #bands do
        local bd = bands[b]
        local r0, r1 = bd[1], bd[2]
        local cr0, cg0, cb0, ca0 = bd[3], bd[4], bd[5], bd[6]
        local cr1, cg1, cb1, ca1 = bd[7], bd[8], bd[9], bd[10]

        for i = 0, CIRCLE_SEGMENTS - 1 do
            local c0, s0 = cosTable[i], sinTable[i]
            local c1, s1 = cosTable[i + 1], sinTable[i + 1]

            local p00x, p00y = cx + c0 * r0, cy + s0 * r0
            local p01x, p01y = cx + c0 * r1, cy + s0 * r1
            local p11x, p11y = cx + c1 * r1, cy + s1 * r1
            local p10x, p10y = cx + c1 * r0, cy + s1 * r0

            local f00 = ComputeOverlapFade(circles, idx, p00x, p00y)
            local f01 = ComputeOverlapFade(circles, idx, p01x, p01y)
            local f11 = ComputeOverlapFade(circles, idx, p11x, p11y)
            local f10 = ComputeOverlapFade(circles, idx, p10x, p10y)

            mesh.Position(Vector(p00x, p00y, 0))
            mesh.Color(cr0, cg0, cb0, math.floor(ca0 * f00))
            mesh.AdvanceVertex()

            mesh.Position(Vector(p01x, p01y, 0))
            mesh.Color(cr1, cg1, cb1, math.floor(ca1 * f01))
            mesh.AdvanceVertex()

            mesh.Position(Vector(p11x, p11y, 0))
            mesh.Color(cr1, cg1, cb1, math.floor(ca1 * f11))
            mesh.AdvanceVertex()

            mesh.Position(Vector(p10x, p10y, 0))
            mesh.Color(cr0, cg0, cb0, math.floor(ca0 * f10))
            mesh.AdvanceVertex()
        end
    end

    -- Ultra-subtle directional upper-left specular glass glint (max alpha 16)
    local gr0, gr1 = r * 0.955, r * 0.978
    for i = 0, CIRCLE_SEGMENTS - 1 do
        local c0, s0 = cosTable[i], sinTable[i]
        local c1, s1 = cosTable[i + 1], sinTable[i + 1]
        local g0 = math.floor(16 * glintTable[i])
        local g1 = math.floor(16 * glintTable[i + 1])

        local p00x, p00y = cx + c0 * gr0, cy + s0 * gr0
        local p01x, p01y = cx + c0 * gr1, cy + s0 * gr1
        local p11x, p11y = cx + c1 * gr1, cy + s1 * gr1
        local p10x, p10y = cx + c1 * gr0, cy + s1 * gr0

        local f0 = ComputeOverlapFade(circles, idx, p01x, p01y)
        local f1 = ComputeOverlapFade(circles, idx, p11x, p11y)

        mesh.Position(Vector(p00x, p00y, 0))
        mesh.Color(rimR, rimG, rimB, 0)
        mesh.AdvanceVertex()

        mesh.Position(Vector(p01x, p01y, 0))
        mesh.Color(rimR, rimG, rimB, math.floor(g0 * f0))
        mesh.AdvanceVertex()

        mesh.Position(Vector(p11x, p11y, 0))
        mesh.Color(rimR, rimG, rimB, math.floor(g1 * f1))
        mesh.AdvanceVertex()

        mesh.Position(Vector(p10x, p10y, 0))
        mesh.Color(rimR, rimG, rimB, 0)
        mesh.AdvanceVertex()
    end
end

local function BuildApertureCircles(profile, sw, sh, vp)
    local midX = sw * 0.5 - vp.r * 6
    local midY = sh * 0.5 - vp.x * 6
    local ap = profile.aperture

    if ap == "mono" then
        local cx = ComputeMonocularCenterX(sw, sh, midX)
        return {
            { x = cx, y = midY, r = sh * (profile.tubeRadius or 0.345) },
        }
    elseif ap == "bino" then
        local r = sh * (profile.tubeRadius or 0.402)
        local sep = sh * (profile.tubeSep or 0.232)
        return {
            { x = midX - sep, y = midY, r = r },
            { x = midX + sep, y = midY, r = r },
        }
    elseif ap == "quad" then
        local ir = sh * (profile.innerRadius or 0.392)
        local isep = sh * (profile.innerSep or 0.195)
        local oor = sh * (profile.outerRadius or 0.362)
        local osep = sh * (profile.outerSep or 0.502)
        local drop = sh * (profile.outerDrop or 0.012)
        return {
            { x = midX - osep, y = midY + drop, r = oor },
            { x = midX - isep, y = midY,        r = ir  },
            { x = midX + isep, y = midY,        r = ir  },
            { x = midX + osep, y = midY + drop, r = oor },
        }
    end

    return {}
end

local function DrawMultiTubeHousingOuter(circles, profile, midX, midY)
    if not housingMat then return end

    render.SetMaterial(housingMat)
    local ok, err = pcall(function()
        mesh.Begin(MATERIAL_QUADS, #circles * 5 * CIRCLE_SEGMENTS + 1)

        for idx = 1, #circles do
            local c = circles[idx]
            local r = c.r
            -- Cosine-feathered matte-dark near-eye defocused housing & rubber eyecup bokeh
            EmitAnnulusBand(c.x, c.y, r * 0.985, r * 1.025, 5, 6, 7, 215, 5, 6, 7, 255, 4)
            EmitAnnulusBand(c.x, c.y, r * 1.025, r * 1.085, 5, 6, 7, 255, 5, 6, 7, 252, 7)
            EmitAnnulusBand(c.x, c.y, r * 1.085, r * 1.155, 4, 5, 6, 252, 4, 5, 6, 165, 4)
            EmitAnnulusBand(c.x, c.y, r * 1.155, r * 1.235, 4, 5, 6, 165, 3, 4, 5, 62,  nil)
            EmitAnnulusBand(c.x, c.y, r * 1.235, r * 1.325, 3, 4, 5, 62,  3, 4, 5, 0,   nil)
        end

        -- Soft top helmet-mount bridge shadow connecting goggle body toward brow mount
        local topRef = circles[1]
        local bridgeX = (#circles == 1) and topRef.x or midX
        local armHalfBottom = (#circles == 1) and (topRef.r * 0.24) or (topRef.r * 0.56)
        local armHalfTop = (#circles == 1) and (topRef.r * 0.42) or (topRef.r * 0.92)
        local armYBottom = midY - topRef.r * 0.96
        local armYTop = math.min(0, armYBottom - topRef.r * 0.55)
        local armAlpha = (profile.aperture == "quad") and 145 or 165

        mesh.Position(Vector(bridgeX - armHalfTop, armYTop, 0))
        mesh.Color(4, 5, 6, 0)
        mesh.AdvanceVertex()

        mesh.Position(Vector(bridgeX + armHalfTop, armYTop, 0))
        mesh.Color(4, 5, 6, 0)
        mesh.AdvanceVertex()

        mesh.Position(Vector(bridgeX + armHalfBottom, armYBottom, 0))
        mesh.Color(5, 6, 7, armAlpha)
        mesh.AdvanceVertex()

        mesh.Position(Vector(bridgeX - armHalfBottom, armYBottom, 0))
        mesh.Color(5, 6, 7, armAlpha)
        mesh.AdvanceVertex()

        mesh.End()
    end)

    if not ok then
        ErrorNoHalt("[hg.NVG] Outer housing mesh error: " .. tostring(err) .. "\n")
    end
end

local function DrawMultiTubeVignetteInner(circles, rimR, rimG, rimB)
    if not housingMat then return end

    render.SetMaterial(housingMat)
    local ok, err = pcall(function()
        mesh.Begin(MATERIAL_QUADS, #circles * 4 * CIRCLE_SEGMENTS)

        for idx = 1, #circles do
            EmitInnerVignetteBands(circles, idx, rimR, rimG, rimB)
        end

        mesh.End()
    end)

    if not ok then
        ErrorNoHalt("[hg.NVG] Inner vignette mesh error: " .. tostring(err) .. "\n")
    end
end

local function RenderMultiTubeDualVision(nvgEnt, ply, profile)
    local sw, sh = ScrW(), ScrH()
    local vp = GetViewPunchAngles()
    local circles = BuildApertureCircles(profile, sw, sh, vp)
    if #circles == 0 then
        return
    end

    local midX = sw * 0.5 - vp.r * 6
    local midY = sh * 0.5 - vp.x * 6
    local _, _, _, rimR, rimG, rimB = ResolvePhosphorTint(profile)
    local periphDim = math.Clamp(profile.peripheralDim or 0, 0, 0.85)

    -- In-place two-reference stencil union: untouched native backbuffer stays outside ref=1
    local ok, err = pcall(function()
        render.ClearStencil()
        render.SetStencilEnable(true)
        render.SetStencilWriteMask(255)
        render.SetStencilTestMask(255)

        -- Pass A: write Bit 0 (0x01) at outer stencil seam (r * 1.045)
        render.SetStencilWriteMask(1)
        render.SetStencilTestMask(255)
        render.SetStencilReferenceValue(1)
        render.SetStencilCompareFunction(STENCIL_ALWAYS)
        render.SetStencilPassOperation(STENCIL_REPLACE)
        render.SetStencilFailOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)

        render.OverrideColorWriteEnable(true, false)
        render.OverrideAlphaWriteEnable(true, false)

        draw.NoTexture()
        surface.SetDrawColor(255, 255, 255, 255)
        for idx = 1, #circles do
            local c = circles[idx]
            surface.DrawPoly(UpdateCirclePoly(c.x, c.y, c.r * 1.045))
        end

        render.OverrideColorWriteEnable(false, false)
        render.OverrideAlphaWriteEnable(false, false)

        -- Clip all NVG post-FX strictly inside Bit 0 (0x01); preserves Bit 2 (0x04) thermal mask
        render.SetStencilWriteMask(0)
        render.SetStencilTestMask(1)
        render.SetStencilReferenceValue(1)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilCompareFunction(STENCIL_EQUAL)
        if NVG._nvgRTValidFrame == FrameNumber() and NVG._nvgRTMat then
            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(NVG._nvgRTMat)
            surface.DrawTexturedRect(0, 0, sw, sh)
        end
        ApplyNVGPostFX(nvgEnt, ply, profile, 1, circles)

        -- Natural eye-relief peripheral shadow on dual/quad tubes (mono leaves outside 100% untouched)
        if periphDim > 0 then
            render.SetStencilWriteMask(0)
            render.SetStencilTestMask(1)
            render.SetStencilReferenceValue(1)
            render.SetStencilCompareFunction(STENCIL_NOTEQUAL)
            draw.NoTexture()
            surface.SetDrawColor(0, 0, 0, math.floor(periphDim * 255))
            surface.DrawRect(0, 0, sw, sh)
        end

        -- Pass B: write Bit 1 (0x02) at clear inner lens union (r * 0.992)
        render.SetStencilWriteMask(2)
        render.SetStencilTestMask(255)
        render.SetStencilReferenceValue(2)
        render.SetStencilCompareFunction(STENCIL_ALWAYS)
        render.SetStencilPassOperation(STENCIL_REPLACE)

        render.OverrideColorWriteEnable(true, false)
        render.OverrideAlphaWriteEnable(true, false)

        draw.NoTexture()
        surface.SetDrawColor(255, 255, 255, 255)
        for idx = 1, #circles do
            local c = circles[idx]
            surface.DrawPoly(UpdateCirclePoly(c.x, c.y, c.r * 0.992))
        end

        render.OverrideColorWriteEnable(false, false)
        render.OverrideAlphaWriteEnable(false, false)

        -- Outer bokeh housing draws only outside Bit 1 (no seam walls across overlaps!)
        render.SetStencilWriteMask(0)
        render.SetStencilTestMask(2)
        render.SetStencilReferenceValue(2)
        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilCompareFunction(STENCIL_NOTEQUAL)
        DrawMultiTubeHousingOuter(circles, profile, midX, midY)

        -- Soft internal optical vignette & ultra-faint directional glass glint inside Bit 1
        render.SetStencilWriteMask(0)
        render.SetStencilTestMask(2)
        render.SetStencilReferenceValue(2)
        render.SetStencilCompareFunction(STENCIL_EQUAL)
        DrawMultiTubeVignetteInner(circles, rimR, rimG, rimB)
    end)

    -- Unconditional state restoration even if drawing threw an error
    render.OverrideColorWriteEnable(false, false)
    render.OverrideAlphaWriteEnable(false, false)
    render.SetStencilEnable(false)
    render.SetStencilWriteMask(255)
    render.SetStencilTestMask(255)
    render.SetStencilReferenceValue(0)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)

    if not ok then
        ErrorNoHalt("[hg.NVG] Multi-tube stencil pass error: " .. tostring(err) .. "\n")
    end

    if NVG._renderPass == "unaided" and isfunction(NVG.PostRenderScene) then
        NVG.PostRenderScene()
    end
end

-- ============================================================================
-- Full-Frame Sealed / Classic Overlay Renderer
-- ============================================================================
local overlayMatCache = {}

local function GetOverlayMaterial(nvgEnt, profile)
    if IsValid(nvgEnt) and nvgEnt.OverlayMaterial then
        return nvgEnt.OverlayMaterial
    end

    local path = (profile and profile.overlay) or "overlays/nvg_scene_opticf2.png"
    local flags = (profile and profile.overlayFlags) or ""
    local key = path .. "|" .. flags
    if not overlayMatCache[key] then
        overlayMatCache[key] = flags ~= "" and Material(path, flags) or Material(path)
    end
    return overlayMatCache[key]
end

local function RenderFullFrameNVG(nvgEnt, ply, profile)
    ApplyNVGPostFX(nvgEnt, ply, profile)

    local overlayMaterial = GetOverlayMaterial(nvgEnt, profile)
    if not overlayMaterial then return end

    local vp = GetViewPunchAngles()
    local sw, sh = ScrW(), ScrH()

    if profile.aspectOverlay then
        local srcW = profile.sourceW or 1920
        local srcH = profile.sourceH or 1080
        local scale = math.max(sw / srcW, sh / srcH)
        local drawW, drawH = srcW * scale, srcH * scale
        local drawX = (sw - drawW) * 0.5 - vp.r * 6
        local drawY = (sh - drawH) * 0.5 - vp.x * 6
        local drawRight, drawBottom = drawX + drawW, drawY + drawH
        local pad = 2

        surface.SetDrawColor(0, 0, 0, 255)
        if drawX > 0 then
            surface.DrawRect(-pad, -pad, drawX + pad * 2, sh + pad * 2)
        end
        if drawRight < sw then
            surface.DrawRect(drawRight - pad, -pad, sw - drawRight + pad * 2, sh + pad * 2)
        end
        if drawY > 0 then
            surface.DrawRect(-pad, -pad, sw + pad * 2, drawY + pad * 2)
        end
        if drawBottom < sh then
            surface.DrawRect(-pad, drawBottom - pad, sw + pad * 2, sh - drawBottom + pad * 2)
        end

        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(overlayMaterial)
        surface.DrawTexturedRect(drawX, drawY, drawW, drawH)
    else
        local left = -sw + (sw * 1.5) / 2
        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(overlayMaterial)
        surface.DrawTexturedRect(left - vp.r * 6, -20 - vp.x * 6, sw * 1.5, sh + 40)

        surface.SetDrawColor(0, 0, 0, 255)
        surface.DrawRect(left, (sh + 20) - vp.x * 6, sw * 1.5, sh + 40)
        surface.DrawRect(left, -(sh + 40) - vp.x * 6, sw * 1.5, sh + 40)
    end
end

-- ============================================================================
-- Shared IR / Local NVG Lamp Lifecycle Management
-- ============================================================================
local function ShouldUseLamp(nvgEnt, profile)
    if IsValid(nvgEnt) and isfunction(nvgEnt.IsNVGIRLightOn) then
        return nvgEnt:IsNVGIRLightOn() == true
    end
    return profile and profile.passiveLamp == true
end

local function EnsureLocalNVGLamp(nvgEnt, owner, profile, preScene, origin, angles, fov)
    if not IsValid(owner) then return true end

    if not ShouldUseLamp(nvgEnt, profile) then
        if IsValid(owner.NVGLamp) then
            owner.NVGLamp:Remove()
            owner.NVGLamp = nil
        end
        return true
    end

    local cfg = IsValid(nvgEnt) and isfunction(nvgEnt.GetNVGIRLightConfig) and nvgEnt:GetNVGIRLightConfig() or nil
    hgFovCvar = hgFovCvar or GetConVar("hg_fov")
    local baseViewFov = fov or math.max(45, math.Clamp((hgFovCvar and hgFovCvar:GetFloat()) or 90, 75, 100) - lerpedFovPenalty)
    local gatedBright = ComputeNVGLampBrightness(nvgEnt, profile, cfg)
    local isDualPass = preScene == true or hg_nvg_ir_isolation:GetInt() > 0
    local useAng = angles or EyeAngles()
    local usePos = origin or owner:EyePos()
    local hFov, vFov, farZ, lampAng = NVG.GetIRLampGeometry(profile, baseViewFov, useAng, IsPeripheralModeActive(profile), isDualPass)

    local existed = IsValid(owner.NVGLamp)
    local lamp = existed and owner.NVGLamp or ProjectedTexture()
    if not IsValid(lamp) then
        return true
    end

    lamp:SetTexture((cfg and cfg.texture) or "effects/flashlight001")
    lamp:SetBrightness(gatedBright)
    lamp:SetEnableShadows((cfg and cfg.shadows) == true)
    if cfg and cfg.color then
        lamp:SetColor(cfg.color)
    end

    lamp:SetHorizontalFOV(hFov)
    lamp:SetVerticalFOV(vFov)
    lamp:SetFarZ(farZ)
    lamp:SetNearZ((cfg and tonumber(cfg.near_z)) or 15)
    lamp:SetConstantAttenuation((cfg and tonumber(cfg.attenuation)) or 0.10)
    lamp:SetLinearAttenuation((cfg and tonumber(cfg.linear_attenuation)) or 0)
    lamp:SetPos(usePos)
    lamp:SetAngles(lampAng or useAng)
    lamp:Update()

    owner.NVGLamp = lamp
    if preScene then
        return true
    end
    return existed
end

-- ============================================================================
-- Dual-Pass Optical IR Isolation Engine
-- ============================================================================
local tubeRTs = {}
local tubeMats = {}
local tubeRTKeys = {}
local tubeRTFailed = {}
local tubeRTFailKeys = {}
local mutedLamps = {}
local inPreRender = false
local nvgView = {
    x = 0,
    y = 0,
    drawhud = false,
    drawviewmodel = false,
    dopostprocess = false,
    drawmonitors = false,
    bloomtone = true,
}

function NVG.ResolveWeaponIRState(wep)
    if not IsValid(wep) or not wep.shouldTransmit then
        return false, false, false, false
    end

    local state = wep.lasertoggle or 0
    if state == 0 then
        return false, false, false, false
    end

    local owner = wep:GetOwner()
    if IsValid(owner) and owner.GetActiveWeapon and owner:GetActiveWeapon() ~= wep and wep.shouldntDrawHolstered then
        return false, false, false, false
    end

    local u = wep.attachments and wep.attachments.underbarrel
    local attData
    if u and not table.IsEmpty(u) and hg.attachments and hg.attachments.underbarrel then
        attData = hg.attachments.underbarrel[u[1]]
    end
    if not attData then
        attData = wep.laserData
    end
    if not attData or (not attData.nvgLaser and not attData.nvgFlashlight) then
        return false, false, false, false
    end

    local laserOn = bit.band(state, 1) == 1
    local flashOn = bit.band(state, 2) == 2

    local laserModeNW = wep:GetNWInt("hg_td_laserMode", 0)
    local flashModeNW = wep:GetNWInt("hg_td_flashlightMode", 0)

    local function resolve(enable, modeNW, canWhite, canNVG)
        if not enable then return false, false end
        if modeNW == 1 then
            return canWhite, false
        elseif modeNW == 2 then
            return false, canNVG
        else
            if canNVG then
                return false, true
            else
                return canWhite, false
            end
        end
    end

    local canWhiteLaser = attData.whiteLaser or not attData.nvgLaser
    local canNVGLaser = attData.nvgLaser and true or false
    local canWhiteFlash = attData.whiteFlashlight or not attData.nvgFlashlight
    local canNVGFlash = attData.nvgFlashlight and true or false

    local showWhiteLaser, showNVGLaser = resolve(laserOn, laserModeNW, canWhiteLaser, canNVGLaser)
    local showWhiteFlash, showNVGFlash = resolve(flashOn, flashModeNW, canWhiteFlash, canNVGFlash)

    return showWhiteLaser, showNVGLaser, showWhiteFlash, showNVGFlash
end

local function HasAnyActiveIRSource(ply, nvgEnt, profile)
    if ShouldUseLamp(nvgEnt, profile) or IsValid(ply.NVGLamp) or IsValid(ply.EZNVGlamp) then
        return true
    end

    if istable(NVG.RemoteIRLamps) and next(NVG.RemoteIRLamps) ~= nil then
        return true
    end

    local weaponsList = hg.weapons
    if istable(weaponsList) then
        for i = 1, #weaponsList do
            local wep = weaponsList[i]
            if not IsValid(wep) then continue end
            if IsValid(wep.hg_td_irFlashlight) then
                return true
            end
            local _, showNVGLaser, _, showNVGFlash = NVG.ResolveWeaponIRState(wep)
            if showNVGLaser or showNVGFlash then
                return true
            end
        end
    end

    return false
end

local function EnsureTubeRT(isoMode)
    local mode = (isoMode == 2) and 2 or 1
    local rtW, rtH, sizeMode, resKey, rtName, matName

    if mode == 2 then
        rtW = math.max(64, math.floor(ScrW() * 0.5))
        rtH = math.max(64, math.floor(ScrH() * 0.5))
        sizeMode = RT_SIZE_NO_CHANGE
        resKey = rtW .. "x" .. rtH
        rtName = "_hg_nvg_dpass_h_" .. resKey
        matName = "hg_nvg_dpass_hm_" .. resKey
    else
        rtW = ScrW()
        rtH = ScrH()
        sizeMode = RT_SIZE_FULL_FRAME_BUFFER
        resKey = "full"
        rtName = "_hg_nvg_dualpass_rt_full"
        matName = "hg_nvg_dualpass_mat_full"
    end

    if tubeRTs[mode] and tubeMats[mode] and tubeRTKeys[mode] == resKey then
        return tubeRTs[mode], tubeMats[mode]
    end
    if tubeRTFailed[mode] and tubeRTFailKeys[mode] == resKey then
        return nil, nil
    end

    local ok, rt, mat = pcall(function()
        local newRT = GetRenderTargetEx(
            rtName,
            rtW,
            rtH,
            sizeMode,
            MATERIAL_RT_DEPTH_SEPARATE,
            bit.bor(4, 8, 256, 512),
            0,
            IMAGE_FORMAT_BGR888
        )
        if not newRT then return nil, nil end

        local newMat = CreateMaterial(matName, "UnlitGeneric", {
            ["$basetexture"] = newRT:GetName(),
            ["$ignorez"] = "1",
        })
        return newRT, newMat
    end)

    if not ok or not rt or not mat then
        tubeRTFailed[mode] = true
        tubeRTFailKeys[mode] = resKey
        if not ok then
            ErrorNoHalt("[hg.NVG] Dual-pass RT creation failed: " .. tostring(rt) .. "\n")
        end
        return nil, nil
    end

    tubeRTs[mode] = rt
    tubeMats[mode] = mat
    tubeRTKeys[mode] = resKey
    tubeRTFailed[mode] = false
    tubeRTFailKeys[mode] = ""
    return rt, mat
end

local function MuteSingleLamp(lamp)
    if not IsValid(lamp) or not isfunction(lamp.SetBrightness) or not isfunction(lamp.Update) then
        return
    end
    local b = isfunction(lamp.GetBrightness) and lamp:GetBrightness() or 0
    if b > 0 then
        mutedLamps[#mutedLamps + 1] = { lamp = lamp, brightness = b }
        lamp:SetBrightness(0)
        lamp:Update()
    end
end

local function RestoreIRLamps()
    for i = #mutedLamps, 1, -1 do
        local entry = mutedLamps[i]
        mutedLamps[i] = nil
        local lamp = entry.lamp
        if IsValid(lamp) and isfunction(lamp.SetBrightness) and isfunction(lamp.Update) then
            lamp:SetBrightness(entry.brightness)
            lamp:Update()
        end
    end
end

local function MuteIRLamps(ply)
    RestoreIRLamps()

    if IsValid(ply) then
        MuteSingleLamp(ply.NVGLamp)
        MuteSingleLamp(ply.EZNVGlamp)
    end

    if istable(NVG.RemoteIRLamps) then
        for _, entry in pairs(NVG.RemoteIRLamps) do
            if istable(entry) then
                MuteSingleLamp(entry.lamp)
            end
        end
    end

    local weaponsList = hg.weapons
    if istable(weaponsList) then
        for i = 1, #weaponsList do
            local wep = weaponsList[i]
            if not IsValid(wep) then continue end
            MuteSingleLamp(wep.hg_td_irFlashlight)

            local u = wep.attachments and wep.attachments.underbarrel
            local attData
            if u and not table.IsEmpty(u) and hg.attachments and hg.attachments.underbarrel then
                attData = hg.attachments.underbarrel[u[1]]
            end
            if not attData then
                attData = wep.laserData
            end
            if attData and attData.nvgFlashlight and not attData.whiteFlashlight then
                MuteSingleLamp(wep.flashlight)
            end
        end
    end
end

function NVG.PostRenderScene()
    NVG._renderPass = nil
    RestoreIRLamps()
end

function NVG.PreRenderScene(ply, view, renderView)
    if inPreRender then return false end
    local isoMode = hg_nvg_ir_isolation:GetInt()
    if isoMode <= 0 then return false end
    if not IsValid(ply) or not NVG.IsActiveForIR(ply) then return false end

    local nvgEnt, profile = NVG.GetActiveDevice(ply)
    if not IsValid(nvgEnt) or not IsPeripheralModeActive(profile) then return false end
    if not HasAnyActiveIRSource(ply, nvgEnt, profile) then return false end

    local rt, mat = EnsureTubeRT(isoMode)
    if not rt or not mat then return false end

    RestoreIRLamps()
    local lampFov = (view and view.fov) or renderView.fov
    EnsureLocalNVGLamp(nvgEnt, ply, profile, true, renderView.origin, renderView.angles, lampFov)

    nvgView.w = rt:Width()
    nvgView.h = rt:Height()
    nvgView.origin = renderView.origin
    nvgView.angles = renderView.angles
    nvgView.fov = renderView.fov or lampFov
    nvgView.aspect = ScrW() / math.max(1, ScrH())
    nvgView.znear = renderView.znear
    nvgView.zfar = renderView.zfar

    inPreRender = true
    NVG._renderPass = "nvg"

    local renderOk, renderErr = false, nil
    local pushOk, pushErr = pcall(function()
        render.PushRenderTarget(rt, 0, 0, nvgView.w, nvgView.h)
        renderOk, renderErr = pcall(function()
            render.Clear(0, 0, 0, 255, true, true)
            render.SetWriteDepthToDestAlpha(false)
            render.RenderView(nvgView)
        end)
        render.PopRenderTarget()
    end)

    inPreRender = false

    if not pushOk or not renderOk then
        ErrorNoHalt("[hg.NVG] Dual-pass RenderView error: " .. tostring(pushOk and renderErr or pushErr) .. "\n")
        NVG._renderPass = nil
        NVG._nvgRTValidFrame = nil
        return false
    end

    NVG._nvgRTValidFrame = FrameNumber()
    NVG._nvgRTMat = mat
    MuteIRLamps(ply)
    NVG._renderPass = "unaided"
    return true
end

local function DispatchNVGDraw(nvgEnt, ply, profile)
    local lp = IsValid(lply) and lply or ply
    if not IsValid(lp) then return end

    if not EnsureLocalNVGLamp(nvgEnt, lp, profile) then
        if IsValid(nvgEnt) then
            nvgEnt.__hgNVGLampWarmFrame = FrameNumber()
        end
        return
    end

    if IsValid(nvgEnt) and nvgEnt.__hgNVGLampWarmFrame == FrameNumber() then
        return
    end

    if IsPeripheralModeActive(profile) then
        RenderMultiTubeDualVision(nvgEnt, ply, profile)
    else
        RenderFullFrameNVG(nvgEnt, ply, profile)
    end
end

-- ============================================================================
-- Public Base Overlay Entrypoint (ent_new_nvg_base & derived entities)
-- ============================================================================
function hg.RenderNVGOverlay(self, ply)
    local lp = IsValid(lply) and lply or LocalPlayer()
    local cls = IsValid(self) and self:GetClass() or "ent_new_nvg_base"
    local profile = ResolveEntityProfile(self, cls)

    if not IsValid(self) or not self.GetEnabled or not self:GetEnabled() then
        if IsValid(self) then
            self.__hgNVGLampWarmFrame = nil
        end
        if profile.drawClosedHelmet and hg.DrawFirstPersonHelmet then
            hg.DrawFirstPersonHelmet(self, ply)
        end
        if IsValid(lp) and IsValid(lp.NVGLamp) then
            lp.NVGLamp:Remove()
            lp.NVGLamp = nil
        end
        return
    end

    DispatchNVGDraw(self, ply, profile)
end

-- ============================================================================
-- Non-Invasive Wrapping of Workshop 3832334054 NVG Classes (Thermal Untouched)
-- ============================================================================
local function WrapNVGTable(tbl, cls)
    if not istable(tbl) or not isfunction(tbl.DrawOverlay) then return false end
    if tbl.DrawOverlay == tbl.__hgWrappedDrawOverlay then return true end

    local orig = tbl.DrawOverlay
    tbl.__hgOrigDrawOverlay = orig

    local wrapped = function(self, ply)
        if not IsValid(self) or not self.GetEnabled or not self:GetEnabled() then
            self.__hgNVGLampWarmFrame = nil
            return orig(self, ply)
        end

        local profile = ResolveEntityProfile(self, cls)
        local periphActive = IsPeripheralModeActive(profile)
        local customPhosphor = string.lower(hg_nvg_phosphor:GetString() or "device") ~= "device"
        if not hg_nvg_fast_postfx:GetBool() and not hg_nvg_autogate:GetBool() and not customPhosphor and not periphActive then
            return orig(self, ply)
        end

        DispatchNVGDraw(self, ply, profile)
    end

    tbl.__hgWrappedDrawOverlay = wrapped
    tbl.DrawOverlay = wrapped
    return true
end

function NVG.InstallEntityHooks()
    for i = 1, #WRAPPABLE_CLASSES do
        local cls = WRAPPABLE_CLASSES[i]
        local stored = scripted_ents.GetStored(cls)
        if stored and istable(stored.t) then
            WrapNVGTable(stored.t, cls)
        end
    end
end

hook.Add("InitPostEntity", "HG_NVG_InstallEntityHooks", function()
    NVG.InstallEntityHooks()
    timer.Simple(2, NVG.InstallEntityHooks)
    timer.Simple(6, NVG.InstallEntityHooks)
end)

local nextWrapCheck = 0
hook.Add("Think", "HG_NVG_LazyWrapEquipped", function()
    local now = CurTime()
    if now < nextWrapCheck then return end
    nextWrapCheck = now + 0.5

    local lp = IsValid(lply) and lply or LocalPlayer()
    if not IsValid(lp) or not lp.GetEquipmentBySlot then return end

    local eyes = lp:GetEquipmentBySlot(SLOT_EYES)
    if not IsValid(eyes) then return end

    local cls = eyes:GetClass()
    local profile = NVG.DeviceProfiles[cls]
    if profile and not profile.thermal then
        local stored = scripted_ents.GetStored(cls)
        if stored and istable(stored.t) then
            WrapNVGTable(stored.t, cls)
        end
        if rawget(eyes:GetTable(), "DrawOverlay") then
            WrapNVGTable(eyes:GetTable(), cls)
        end
    end
end)

NVG.InstallEntityHooks()
