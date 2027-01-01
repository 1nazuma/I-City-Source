hg = hg or {}
hg.NVG = hg.NVG or {}

local NVG = hg.NVG
local SLOT_EYES = ZC_ARMOR_SLOT_EYES or 6
local NVG_SENTINEL = "__zc_new_nvg__"

local hg_nvg_fov_scale = ConVarExists("hg_nvg_fov_scale") and GetConVar("hg_nvg_fov_scale")
    or CreateConVar("hg_nvg_fov_scale", "1", bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED), "Scale per-NVG FOV reduction when active (0 = disabled, 1 = default).", 0, 1.5)

NVG.DeviceProfiles = {
    ent_new_armor_nvg_tatm_pvs14 = {
        fovPenalty = 5,
        monocular = true,
        overlay = "overlays/narrow.png",
        overlayFlags = "mips",
        aspectOverlay = true,
        sourceW = 1920,
        sourceH = 1080,
        addg = 0.20,
        addb = 0.05,
        blurDensity = 0.02,
        blurAlpha = 60,
        bloomDarken = 0.42,
        bloomMul = 0.95,
        grainAlpha = 24,
    },
    ent_new_armor_nvg_gpnvg18_blk = {
        fovPenalty = 12,
        monocular = false,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
    ent_new_armor_nvg_gpnvg18_tan = {
        fovPenalty = 12,
        monocular = false,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
    ent_new_nvg_base = {
        fovPenalty = 12,
        monocular = false,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        drawClosedHelmet = true,
        passiveLamp = true,
        blurDensity = 0.02,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
    nightvision1 = {
        fovPenalty = 12,
        monocular = false,
        overlay = "overlays/nvg_scene_opticf2.png",
        addg = 0.15,
        addb = 0.17,
        blurDensity = 0.2,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
    ent_new_armor_nvg_pvs31a = {
        fovPenalty = 15,
        monocular = false,
        overlay = "overlays/custom_lens.png",
        addg = 0.10,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
    ent_new_armor_nvg_tatm_n15 = {
        fovPenalty = 17,
        monocular = false,
        overlay = "overlays/custom_lens2.png",
        overlayFlags = "smooth",
        addg = 0.10,
        addb = 0.17,
        blurDensity = 0.02,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
    ent_new_armor_thermal_tatm_spit7 = {
        fovPenalty = 18,
        monocular = false,
        thermal = true,
    },
    ent_new_armor_nvg_tatm_pnv10t = {
        fovPenalty = 20,
        monocular = false,
        overlay = "overlays/binocular.png",
        overlayFlags = "mips",
        addg = 0.20,
        addb = 0.00,
        blurDensity = 0.02,
        blurAlpha = 65,
        bloomDarken = 0.4,
        bloomMul = 1,
        grainAlpha = 25,
    },
}

local DEFAULT_PROFILE = {
    fovPenalty = 14,
    monocular = false,
    overlay = "overlays/nvg_scene_opticf2.png",
    addg = 0.15,
    addb = 0.17,
    blurDensity = 0.02,
    blurAlpha = 65,
    bloomDarken = 0.4,
    bloomMul = 1,
    grainAlpha = 25,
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
    if IsValid(ent) and (ent.NVGFOVPenalty ~= nil or ent.NVGMonocular ~= nil) then
        local custom = table.Copy(base)
        if ent.NVGFOVPenalty ~= nil then
            custom.fovPenalty = tonumber(ent.NVGFOVPenalty) or base.fovPenalty
        end
        if ent.NVGMonocular ~= nil then
            custom.monocular = ent.NVGMonocular == true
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

if not CLIENT then
    return
end

local hg_nvg_monocular_mode = ConVarExists("hg_nvg_monocular_mode") and GetConVar("hg_nvg_monocular_mode")
    or CreateClientConVar("hg_nvg_monocular_mode", "dual", true, false, "Monocular NVG vision mode: dual (one eye unaided, one eye NVG) or classic (blackout).")
local hg_nvg_monocular_eye = ConVarExists("hg_nvg_monocular_eye") and GetConVar("hg_nvg_monocular_eye")
    or CreateClientConVar("hg_nvg_monocular_eye", "right", true, false, "Monocular NVG tube eye position: right, left, or center (auto-centers when aiming).")
local hg_nvg_phosphor = ConVarExists("hg_nvg_phosphor") and GetConVar("hg_nvg_phosphor")
    or CreateClientConVar("hg_nvg_phosphor", "device", true, false, "NVG phosphor color: device, white, green, or amber.")
local hg_nvg_fast_postfx = ConVarExists("hg_nvg_fast_postfx") and GetConVar("hg_nvg_fast_postfx")
    or CreateClientConVar("hg_nvg_fast_postfx", "1", true, false, "Use GPU procedural film grain and single-pass lens blur for higher NVG FPS.", 0, 1)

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
    white = { addr = 0.05, addg = 0.14, addb = 0.19, rimR = 135, rimG = 195, rimB = 225 },
    green = { addr = 0.00, addg = 0.20, addb = 0.04, rimR = 85,  rimG = 215, rimB = 110 },
    amber = { addr = 0.18, addg = 0.13, addb = 0.01, rimR = 235, rimG = 175, rimB = 75  },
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

local function IsDualVisionActive(profile)
    if not profile or not profile.monocular then
        return false
    end
    return string.lower(hg_nvg_monocular_mode:GetString() or "dual") ~= "classic"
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
    local rimR = math.Clamp(math.floor(40 + r * 950), 25, 240)
    local rimG = math.Clamp(math.floor(60 + g * 800), 40, 240)
    local rimB = math.Clamp(math.floor(60 + b * 800), 40, 240)
    return r, g, b, rimR, rimG, rimB
end

-- ============================================================================
-- Per-NVG Smooth Dynamic FOV Penalty & Monocular IR Lamp Alignment
-- ============================================================================
local lerpedFovPenalty = 0
local monoAdsLerp = 0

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

    if istable(fova) and lerpedFovPenalty > 0 and not HasExternalNVGCalcViewHook() then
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
        if IsDualVisionActive(profile) then
            local eyeSign = GetEyeSign()
            local yawOffset = -eyeSign * 5.5 * (1 - monoAdsLerp * 0.94)
            local baseFovCvar = GetConVar("hg_fov")
            local baseFov = baseFovCvar and baseFovCvar:GetFloat() or 90
            local coneFov = math.Clamp(baseFov * 0.52, 38, 48)
            local lampAng = Angle(angles.p, angles.y, angles.r)
            lampAng:RotateAroundAxis(lampAng:Up(), yawOffset)

            lp.NVGLamp:SetFOV(coneFov)
            lp.NVGLamp:SetFarZ(500000 / math.max(coneFov, 25))
            lp.NVGLamp:SetAngles(lampAng)
            lp.NVGLamp:Update()
        else
            local baseFov = math.Clamp((lp:GetFOV() or 90), 50, 115)
            local wideFov = math.Clamp(baseFov + 10, 60, 125)
            lp.NVGLamp:SetFOV(wideFov)
            lp.NVGLamp:SetFarZ(500000 / math.max(baseFov, 35))
            lp.NVGLamp:SetAngles(angles)
            lp.NVGLamp:Update()
        end
    end
end)

-- ============================================================================
-- High-FPS Single-Pass Blur & Baked GPU Procedural Film-Grain Texture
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
        blurMat2:SetFloat("$blur", math.max(0.01, d * 1.6 * blurDynamic))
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
        local rt = GetRenderTargetEx("_hg_nvg_grain_256", 256, 256, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, bit.bor(256, 512), 0, IMAGE_FORMAT_RGBA8888)
        if not rt then
            return nil
        end

        render.PushRenderTarget(rt)
        local bakeOk, bakeErr = pcall(function()
            cam.Start2D()
            render.Clear(128, 128, 128, 0, true, false)

            -- Subtle horizontal micro-scanlines
            for y = 0, 255, 2 do
                surface.SetDrawColor(25, 25, 25, 28)
                surface.DrawRect(0, y, 256, 1)
            end

            -- Baked phosphor scintillation grain (one-time startup pass)
            for _ = 1, 3200 do
                local bright = math.random(0, 255)
                local dotA = (bright > 180 or bright < 70) and math.random(120, 230) or math.random(55, 130)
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
        return CreateMaterial("hg_nvg_grain_mat", "UnlitGeneric", {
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
    local a = math.Clamp(alpha or 25, 0, 255)

    if hg_nvg_fast_postfx:GetBool() then
        local mat = EnsureGrainMaterial()
        if mat then
            local u0 = math.random()
            local v0 = math.random()
            local uSpan = sw / 192
            local vSpan = sh / 192

            surface.SetDrawColor(255, 255, 255, math.Clamp(math.floor(a * 1.45), 0, 255))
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

function NVG.ApplyColorModify(nvgEnt, profile)
    local addr, addg, addb = ResolvePhosphorTint(profile)
    local brightnessOffset = 0
    if IsValid(nvgEnt) and isfunction(nvgEnt.GetNVGViewBrightness) then
        brightnessOffset = (nvgEnt:GetNVGViewBrightness() - 0.5) * 0.4
    end

    colormodify01["$pp_colour_addr"] = addr
    colormodify01["$pp_colour_addg"] = addg
    colormodify01["$pp_colour_addb"] = addb
    colormodify01["$pp_colour_brightness"] = 0.01 + brightnessOffset

    colormodify02["$pp_colour_addr"] = addr
    colormodify02["$pp_colour_addg"] = addg
    colormodify02["$pp_colour_addb"] = addb
    colormodify02["$pp_colour_brightness"] = -0.10 + brightnessOffset

    DrawColorModify(colormodify01)
    DrawColorModify(colormodify02)
end

-- ============================================================================
-- Dedicated Unaided Backbuffer RT & BO6 Monocular Dual-Vision Compositor
-- ============================================================================
local unaidedRT
local unaidedMat
local unaidedW, unaidedH = 0, 0

local function GetUnaidedSceneRT(sw, sh)
    if unaidedRT and unaidedMat and unaidedW == sw and unaidedH == sh then
        return unaidedRT, unaidedMat
    end

    local flags = bit.bor(4, 8, 256, 512) -- CLAMPS | CLAMPT | NOMIP | NOLOD
    local rt = GetRenderTargetEx("_hg_nvg_unaided_" .. sw .. "x" .. sh, sw, sh, RT_SIZE_NO_CHANGE, MATERIAL_RT_DEPTH_NONE, flags, 0, IMAGE_FORMAT_RGB888)
    if not rt then
        return nil, nil
    end

    if not unaidedMat then
        unaidedMat = CreateMaterial("hg_nvg_unaided_mat", "UnlitGeneric", {
            ["$basetexture"] = rt:GetName(),
            ["$ignorez"] = "1",
            ["$nocull"] = "1",
            ["$vertexcolor"] = "1",
        })
    else
        unaidedMat:SetTexture("$basetexture", rt)
    end

    unaidedRT = rt
    unaidedW = sw
    unaidedH = sh
    return unaidedRT, unaidedMat
end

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

for i = 0, CIRCLE_SEGMENTS do
    local ang = (i / CIRCLE_SEGMENTS) * math.pi * 2
    cosTable[i] = math.cos(ang)
    sinTable[i] = math.sin(ang)
    -- Subtle top-left cylindrical ambient rim highlight on the physical polymer housing
    shadeTable[i] = 0.5 + 0.5 * math.sin(ang + math.pi * 0.35)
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

local function DrawMonocularHousing(cx, cy, rInner, rimR, rimG, rimB)
    if not housingMat then return end

    render.SetMaterial(housingMat)
    local ok, err = pcall(function()
        mesh.Begin(MATERIAL_QUADS, 6 * CIRCLE_SEGMENTS + 1)

        -- 1. Subtle internal optical tube edge vignette
        EmitAnnulusBand(cx, cy, rInner * 0.80, rInner * 0.955, 4, 10, 6, 0, 4, 10, 6, 78, nil)
        -- 2. Subtle phosphor-tinted internal glass rim reflection
        EmitAnnulusBand(cx, cy, rInner * 0.955, rInner * 0.972, rimR, rimG, rimB, 56, 8, 10, 10, 190, nil)
        -- 3. Crisp inner objective aperture bezel
        EmitAnnulusBand(cx, cy, rInner * 0.972, rInner * 1.005, 6, 7, 8, 190, 7, 8, 9, 255, 6)
        -- 4. Solid polymer PVS-14 tube body & rubber eyecup wall (covers stencil seam at 1.075 * rInner)
        EmitAnnulusBand(cx, cy, rInner * 1.005, rInner * 1.135, 7, 8, 9, 255, 6, 7, 8, 255, 11)
        -- 5. Near-eye defocused rubber eyecup inner feather
        EmitAnnulusBand(cx, cy, rInner * 1.135, rInner * 1.185, 6, 7, 8, 255, 6, 7, 8, 115, 4)
        -- 6. Near-eye defocused bokeh outer feather into naked-eye world
        EmitAnnulusBand(cx, cy, rInner * 1.185, rInner * 1.245, 5, 6, 7, 115, 5, 6, 7, 0, nil)

        -- Helmet J-arm silhouette connecting top of monocular tube toward brow mount
        local armHalfBottom = rInner * 0.24
        local armHalfTop = rInner * 0.40
        local armYBottom = cy - rInner * 1.09
        local armYTop = math.min(0, armYBottom - rInner * 0.42)

        mesh.Position(Vector(cx - armHalfTop, armYTop, 0))
        mesh.Color(6, 7, 8, 0)
        mesh.AdvanceVertex()

        mesh.Position(Vector(cx + armHalfTop, armYTop, 0))
        mesh.Color(6, 7, 8, 0)
        mesh.AdvanceVertex()

        mesh.Position(Vector(cx + armHalfBottom, armYBottom, 0))
        mesh.Color(8, 9, 11, 175)
        mesh.AdvanceVertex()

        mesh.Position(Vector(cx - armHalfBottom, armYBottom, 0))
        mesh.Color(8, 9, 11, 175)
        mesh.AdvanceVertex()

        mesh.End()
    end)

    if not ok then
        ErrorNoHalt("[hg.NVG] Housing mesh error: " .. tostring(err) .. "\n")
    end
end

local function RenderMonocularDualVision(nvgEnt, ply, profile)
    local sw, sh = ScrW(), ScrH()
    local rt, mat = GetUnaidedSceneRT(sw, sh)
    if not rt or not mat then
        -- Graceful fallback if GPU RT allocation fails
        NVG.BlurScreen(profile.blurDensity or 0.02, profile.blurAlpha or 60)
        NVG.ApplyColorModify(nvgEnt, profile)
        DrawBloom(profile.bloomDarken or 0.42, profile.bloomMul or 0.95, 4, 4, 1, 0, 10, 12, 8)
        NVG.DrawGrain(profile.grainAlpha or 24)
        return
    end

    -- 1. Single VRAM blit of the natural, full-color 3D scene (zero extra RenderView passes!)
    render.CopyRenderTargetToTexture(rt)

    -- 2. Apply BO6 NVG phosphor pass across backbuffer
    NVG.BlurScreen(profile.blurDensity or 0.02, profile.blurAlpha or 55)
    NVG.ApplyColorModify(nvgEnt, profile)
    DrawBloom(profile.bloomDarken or 0.42, profile.bloomMul or 0.95, 4, 4, 1, 0, 10, 12, 8)
    NVG.DrawGrain(profile.grainAlpha or 24)

    -- 3. Monocular aperture position (dominant-eye offset smoothly centers on ADS + viewpunch inertia)
    local eyeSign = GetEyeSign()
    local vp = GetViewPunchAngles()
    local cx = sw * 0.5 + eyeSign * sh * 0.105 * (1 - monoAdsLerp * 0.94) - vp.r * 6
    local cy = sh * 0.5 - vp.x * 6
    local rInner = sh * 0.342
    local rStencil = rInner * 1.075

    -- 4. Stencil-restore full-color naked-eye peripheral vision outside the monocular tube
    local ok, err = pcall(function()
        render.ClearStencil()
        render.SetStencilEnable(true)
        render.SetStencilWriteMask(255)
        render.SetStencilTestMask(255)
        render.SetStencilReferenceValue(77)
        render.SetStencilCompareFunction(STENCIL_ALWAYS)
        render.SetStencilPassOperation(STENCIL_REPLACE)
        render.SetStencilFailOperation(STENCIL_KEEP)
        render.SetStencilZFailOperation(STENCIL_KEEP)

        render.OverrideColorWriteEnable(true, false)
        render.OverrideAlphaWriteEnable(true, false)

        draw.NoTexture()
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawPoly(UpdateCirclePoly(cx, cy, rStencil))

        render.OverrideColorWriteEnable(false, false)
        render.OverrideAlphaWriteEnable(false, false)

        render.SetStencilPassOperation(STENCIL_KEEP)
        render.SetStencilCompareFunction(STENCIL_NOTEQUAL)

        surface.SetDrawColor(255, 255, 255, 255)
        surface.SetMaterial(mat)
        surface.DrawTexturedRect(0, 0, sw, sh)
    end)

    -- Unconditional state restoration even if drawing threw an error
    render.OverrideColorWriteEnable(false, false)
    render.OverrideAlphaWriteEnable(false, false)
    render.SetStencilEnable(false)
    render.SetStencilReferenceValue(0)
    render.SetStencilCompareFunction(STENCIL_ALWAYS)
    render.SetStencilPassOperation(STENCIL_KEEP)
    render.SetStencilFailOperation(STENCIL_KEEP)
    render.SetStencilZFailOperation(STENCIL_KEEP)

    if not ok then
        ErrorNoHalt("[hg.NVG] Monocular stencil pass error: " .. tostring(err) .. "\n")
    end

    -- 5. Hardware-interpolated physical PVS-14 tube housing & rubber eyecup ring
    local _, _, _, rimR, rimG, rimB = ResolvePhosphorTint(profile)
    DrawMonocularHousing(cx, cy, rInner, rimR, rimG, rimB)
end

-- ============================================================================
-- Full-Frame Multi-Tube / Classic Overlay Renderer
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
    NVG.BlurScreen(profile.blurDensity or (IsValid(nvgEnt) and nvgEnt.BlurAmmout) or 0.02, profile.blurAlpha or 65)
    NVG.ApplyColorModify(nvgEnt, profile)
    DrawBloom(profile.bloomDarken or 0.4, profile.bloomMul or 1, 4, 4, 1, 0, 12, 12, 6)
    NVG.DrawGrain(profile.grainAlpha or 25)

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

local function EnsureLocalNVGLamp(nvgEnt, owner, profile)
    if not IsValid(owner) then return true end

    if not ShouldUseLamp(nvgEnt, profile) then
        if IsValid(owner.NVGLamp) then
            owner.NVGLamp:Remove()
            owner.NVGLamp = nil
        end
        return true
    end

    if IsValid(owner.NVGLamp) then
        return true
    end

    local cfg = IsValid(nvgEnt) and isfunction(nvgEnt.GetNVGIRLightConfig) and nvgEnt:GetNVGIRLightConfig() or nil
    local baseFov = owner:GetFOV()
    if not baseFov or baseFov <= 0 then baseFov = 90 end

    local lampFov = IsDualVisionActive(profile) and math.Clamp(baseFov * 0.52, 38, 48) or math.Clamp(baseFov + ((cfg and cfg.fov_offset) or 10), 60, 125)
    local lamp = ProjectedTexture()
    lamp:SetTexture((cfg and cfg.texture) or "effects/flashlight001")
    lamp:SetBrightness((cfg and cfg.brightness) or 0.2)
    lamp:SetEnableShadows((cfg and cfg.shadows) == true)
    if cfg and cfg.color then
        lamp:SetColor(cfg.color)
    end
    lamp:SetFOV(lampFov)
    lamp:SetFarZ(((cfg and cfg.far_z_scale) or 500000) / math.max(baseFov, 25))
    lamp:SetNearZ((cfg and cfg.near_z) or 15)
    lamp:SetConstantAttenuation((cfg and cfg.attenuation) or 0.1)
    lamp:SetPos(owner:EyePos())
    lamp:SetAngles(EyeAngles())
    lamp:Update()

    owner.NVGLamp = lamp
    return false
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

    if IsDualVisionActive(profile) then
        RenderMonocularDualVision(nvgEnt, ply, profile)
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
        local dualActive = IsDualVisionActive(profile)
        local customPhosphor = string.lower(hg_nvg_phosphor:GetString() or "device") ~= "device"
        if not hg_nvg_fast_postfx:GetBool() and not customPhosphor and not dualActive then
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
