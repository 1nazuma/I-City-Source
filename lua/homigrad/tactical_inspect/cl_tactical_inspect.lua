if SERVER then return end

hg = hg or {}
hg.TacticalInspect = hg.TacticalInspect or {}
local TI = hg.TacticalInspect

-- ============================================================================
-- Client ConVars
-- ============================================================================
local cv_mag_card = CreateClientConVar("hg_tactical_mag_card", "0", true, false, "Replace vanilla magazine check HUD on R with tactical card (0 = vanilla Z-City)", 0, 1)
local cv_theme = CreateClientConVar("hg_tactical_inspect_theme", "0", true, false, "Tactical inspect UI color theme (0-5)", 0, 5)
local cv_anim = CreateClientConVar("hg_tactical_inspect_anim", "1", true, false, "Enable native left-arm TPIK wrist raise & camera glance during self-pulse inspect", 0, 1)
local cv_ecg = CreateClientConVar("hg_tactical_inspect_ecg", "1", true, false, "Show live P-QRS-T ECG curve on tactical watch card", 0, 1)
local cv_lookdown = CreateClientConVar("hg_tactical_lookdown_ammo", "1", true, false, "Show chest rig reserve ammo card when looking down at your body", 0, 1)
local cv_potatopc = GetConVar("hg_potatopc")
local cv_hb_vol = GetConVar("hg_heartbeat_volume")
local cv_hg_font = GetConVar("hg_font")
local cv_thirdperson = GetConVar("hg_thirdperson")
local cv_gopro = GetConVar("hg_gopro")

-- ============================================================================
-- Localized Math / Surface / Draw References
-- ============================================================================
local math_Clamp = math.Clamp
local math_floor = math.floor
local math_min = math.min
local math_max = math.max
local math_sin = math.sin
local math_cos = math.cos
local math_exp = math.exp
local math_abs = math.abs
local math_sqrt = math.sqrt
local math_acos = math.acos
local math_atan2 = math.atan2
local math_rad = math.rad
local math_random = math.random
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local surface_DrawOutlinedRect = surface.DrawOutlinedRect
local surface_DrawLine = surface.DrawLine
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect
local surface_SetFont = surface.SetFont
local surface_GetTextSize = surface.GetTextSize
local draw_SimpleText = draw.SimpleText

local function L(key, ...)
	if hg and hg.L then
		local val = hg.L(key, ...)
		if isstring(val) and val ~= "" and val ~= key then
			return val
		end
	end
	return key
end

local cachedScrW = ScrW()
local cachedScrH = ScrH()
local cachedScrScale = cachedScrH / 1080

local function RefreshScreenMetrics()
	cachedScrW = ScrW()
	cachedScrH = ScrH()
	cachedScrScale = cachedScrH / 1080
end

local function S(n)
	return math_max(1, math_floor(n * cachedScrScale + 0.5))
end

-- ============================================================================
-- Themes & Scratch Color (Zero per-frame Color allocations)
-- ============================================================================
local THEMES = {
	[0] = { -- Bone
		text  = Color(238, 236, 229),
		muted = Color(172, 174, 168),
		half  = Color(226, 188, 106),
		watch = Color(234, 230, 216),
		bpm   = Color(228, 224, 214),
		bg    = Color(12, 13, 14)
	},
	[1] = { -- Olive
		text  = Color(196, 214, 176),
		muted = Color(138, 152, 122),
		half  = Color(208, 190, 122),
		watch = Color(188, 214, 158),
		bpm   = Color(196, 214, 176),
		bg    = Color(12, 15, 11)
	},
	[2] = { -- Sand
		text  = Color(236, 204, 144),
		muted = Color(172, 146, 104),
		half  = Color(230, 170, 82),
		watch = Color(236, 204, 144),
		bpm   = Color(232, 188, 122),
		bg    = Color(16, 13, 10)
	},
	[3] = { -- Rust
		text  = Color(226, 134, 126),
		muted = Color(162, 100, 96),
		half  = Color(216, 122, 96),
		watch = Color(226, 134, 126),
		bpm   = Color(214, 88, 80),
		bg    = Color(16, 11, 11)
	},
	[4] = { -- Slate
		text  = Color(208, 218, 224),
		muted = Color(148, 158, 166),
		half  = Color(214, 188, 126),
		watch = Color(204, 218, 226),
		bpm   = Color(208, 218, 224),
		bg    = Color(11, 13, 16)
	},
	[5] = { -- White
		text  = Color(248, 248, 246),
		muted = Color(196, 196, 192),
		half  = Color(234, 212, 152),
		watch = Color(248, 248, 246),
		bpm   = Color(248, 248, 246),
		bg    = Color(14, 14, 15)
	}
}

local COL_OK    = Color(162, 214, 148)
local COL_WARN  = Color(232, 186, 98)
local COL_CRIT  = Color(228, 92, 82)
local COL_INFO  = Color(152, 200, 228)
local COL_BLACK = Color(0, 0, 0)

local scratchCol = Color(255, 255, 255, 255)
local function SetScratchCol(col, a)
	scratchCol.r = col.r
	scratchCol.g = col.g
	scratchCol.b = col.b
	scratchCol.a = math_Clamp(math_floor(a + 0.5), 0, 255)
	return scratchCol
end

local function GetTheme()
	local idx = math_Clamp(cv_theme:GetInt(), 0, 5)
	return THEMES[idx] or THEMES[0]
end

local function IsFlagTrue(v)
	return v == true or (isnumber(v) and v > 0)
end

-- ============================================================================
-- Fonts (resolution-scaled & rebuilt on font/screen changes)
-- ============================================================================
local function GetFontFamily()
	if cv_hg_font then
		local f = cv_hg_font:GetString()
		if isstring(f) and f ~= "" then
			return f
		end
	end
	return "Bahnschrift"
end

local function CreateTIFonts()
	RefreshScreenMetrics()
	local fam = GetFontFamily()
	surface.CreateFont("TI_Main",  { font = fam, size = math_max(16, S(21)), weight = 700, antialias = true, extended = true })
	surface.CreateFont("TI_Sub",   { font = fam, size = math_max(13, S(16)), weight = 600, antialias = true, extended = true })
	surface.CreateFont("TI_Micro", { font = fam, size = math_max(11, S(13)), weight = 500, antialias = true, extended = true })
	surface.CreateFont("TI_Watch", { font = fam, size = math_max(20, S(26)), weight = 700, antialias = true, extended = true })
end

CreateTIFonts()
hook.Add("OnScreenSizeChanged", "ICity_TI_Fonts", CreateTIFonts)
hook.Add("HG_FontChanged", "ICity_TI_Fonts", CreateTIFonts)

-- ============================================================================
-- Pure-Lua Allocation-Free Quaternion & Matrix Helpers
-- (Never calls QUATERNION:Angle() to avoid unclamped math.asin NaN bugs)
-- ============================================================================
local function QuatNormalize(w, x, y, z)
	local len = math_sqrt(w * w + x * x + y * y + z * z)
	if len > 1e-8 then
		local inv = 1.0 / len
		return w * inv, x * inv, y * inv, z * inv
	end
	return 1.0, 0.0, 0.0, 0.0
end

local function QuatMul(aw, ax, ay, az, bw, bx, by, bz)
	return
		aw * bw - ax * bx - ay * by - az * bz,
		aw * bx + ax * bw + ay * bz - az * by,
		aw * by - ax * bz + ay * bw + az * bx,
		aw * bz + ax * by - ay * bx + az * bw
end

local function QuatConj(w, x, y, z)
	return w, -x, -y, -z
end

local function QuatFromAxisAngle(ax, ay, az, rad)
	local len = math_sqrt(ax * ax + ay * ay + az * az)
	if len < 1e-8 then
		return 1.0, 0.0, 0.0, 0.0
	end
	local half = rad * 0.5
	local s = math_sin(half) / len
	return math_cos(half), ax * s, ay * s, az * s
end

local function QuatFromTo(fx, fy, fz, tx, ty, tz)
	local dot = fx * tx + fy * ty + fz * tz
	if dot > 0.9999 then
		return 1.0, 0.0, 0.0, 0.0
	end
	if dot < -0.9995 then
		local ax, ay, az
		if math_abs(fx) < 0.9 then
			ax, ay, az = 0.0, -fz, fy
		else
			ax, ay, az = fz, 0.0, -fx
		end
		local alen = math_sqrt(ax * ax + ay * ay + az * az)
		if alen > 1e-8 then
			return 0.0, ax / alen, ay / alen, az / alen
		end
		return 0.0, 0.0, 0.0, 1.0
	end
	local cx = fy * tz - fz * ty
	local cy = fz * tx - fx * tz
	local cz = fx * ty - fy * tx
	return QuatNormalize(1.0 + dot, cx, cy, cz)
end

local function QuatSLerp(aw, ax, ay, az, bw, bx, by, bz, t)
	if t <= 0 then return aw, ax, ay, az end
	if t >= 1 then return bw, bx, by, bz end
	local dot = aw * bw + ax * bx + ay * by + az * bz
	if dot < 0 then
		bw, bx, by, bz = -bw, -bx, -by, -bz
		dot = -dot
	end
	if dot > 0.9995 then
		return QuatNormalize(
			aw + (bw - aw) * t,
			ax + (bx - ax) * t,
			ay + (by - ay) * t,
			az + (bz - az) * t
		)
	end
	dot = math_Clamp(dot, -1.0, 1.0)
	local theta = math_acos(dot)
	local sinTheta = math_sin(theta)
	if math_abs(sinTheta) < 1e-6 then
		return QuatNormalize(
			aw + (bw - aw) * t,
			ax + (bx - ax) * t,
			ay + (by - ay) * t,
			az + (bz - az) * t
		)
	end
	local invSin = 1.0 / sinTheta
	local sA = math_sin((1.0 - t) * theta) * invSin
	local sB = math_sin(t * theta) * invSin
	return QuatNormalize(
		aw * sA + bw * sB,
		ax * sA + bx * sB,
		ay * sA + by * sB,
		az * sA + bz * sB
	)
end

local function QuatFromOrtho3x3(m11, m12, m13, m21, m22, m23, m31, m32, m33)
	local trace = m11 + m22 + m33
	local w, x, y, z
	if trace > 0.0 then
		local s = math_sqrt(trace + 1.0) * 2.0
		w = 0.25 * s
		x = (m32 - m23) / s
		y = (m13 - m31) / s
		z = (m21 - m12) / s
	elseif m11 > m22 and m11 > m33 then
		local s = math_sqrt(math_max(0.0, 1.0 + m11 - m22 - m33)) * 2.0
		w = (m32 - m23) / s
		x = 0.25 * s
		y = (m12 + m21) / s
		z = (m13 + m31) / s
	elseif m22 > m33 then
		local s = math_sqrt(math_max(0.0, 1.0 + m22 - m11 - m33)) * 2.0
		w = (m13 - m31) / s
		x = (m12 + m21) / s
		y = 0.25 * s
		z = (m23 + m32) / s
	else
		local s = math_sqrt(math_max(0.0, 1.0 + m33 - m11 - m22)) * 2.0
		w = (m21 - m12) / s
		x = (m13 + m31) / s
		y = (m23 + m32) / s
		z = 0.25 * s
	end
	return QuatNormalize(w, x, y, z)
end

local function QuatFromBasis(xAxis, yAxis, zAxis)
	return QuatFromOrtho3x3(
		xAxis.x, yAxis.x, zAxis.x,
		xAxis.y, yAxis.y, zAxis.y,
		xAxis.z, yAxis.z, zAxis.z
	)
end

-- Returns qw, qx, qy, qz, sx, sy, sz (strips model/bone scale from rotation)
local function QuatFromBoneMatrix(mat)
	local m11, m12, m13, _, m21, m22, m23, _, m31, m32, m33 = mat:Unpack()
	local sx = math_sqrt(m11 * m11 + m21 * m21 + m31 * m31)
	local sy = math_sqrt(m12 * m12 + m22 * m22 + m32 * m32)
	local sz = math_sqrt(m13 * m13 + m23 * m23 + m33 * m33)
	local isx = sx > 1e-6 and (1.0 / sx) or 1.0
	local isy = sy > 1e-6 and (1.0 / sy) or 1.0
	local isz = sz > 1e-6 and (1.0 / sz) or 1.0
	local qw, qx, qy, qz = QuatFromOrtho3x3(
		m11 * isx, m12 * isy, m13 * isz,
		m21 * isx, m22 * isy, m23 * isz,
		m31 * isx, m32 * isy, m33 * isz
	)
	return qw, qx, qy, qz, sx, sy, sz
end

local function WriteQuatMatrix(mat, w, x, y, z, px, py, pz, sx, sy, sz)
	local r11 = (1.0 - 2.0 * (y * y + z * z)) * sx
	local r12 = (2.0 * (x * y - w * z)) * sy
	local r13 = (2.0 * (x * z + w * y)) * sz
	local r21 = (2.0 * (x * y + w * z)) * sx
	local r22 = (1.0 - 2.0 * (x * x + z * z)) * sy
	local r23 = (2.0 * (y * z - w * x)) * sz
	local r31 = (2.0 * (x * z - w * y)) * sx
	local r32 = (2.0 * (y * z + w * x)) * sy
	local r33 = (1.0 - 2.0 * (x * x + y * y)) * sz
	mat:SetUnpacked(
		r11, r12, r13, px,
		r21, r22, r23, py,
		r31, r32, r33, pz,
		0.0, 0.0, 0.0, 1.0
	)
end

-- ============================================================================
-- Shared Materials & Frosted Tactical Card
-- ============================================================================
local MAT_BLUR   = Material("pp/blurscreen")
local MAT_GRAD_L = Material("vgui/gradient-l")
local MAT_GRAD_R = Material("vgui/gradient-r")
local MAT_GRAD_U = Material("vgui/gradient-u")
local MAT_GRAD_D = Material("vgui/gradient-d")

local lastBlurFrame = -1
local lastBlurVal = -1

local function DrawTacticalCard(x, y, w, h, alpha, theme, accentCol)
	alpha = math_Clamp(alpha or 0, 0, 1)
	if alpha <= 0.01 then return end

	local potato = cv_potatopc and cv_potatopc:GetBool()
	if not potato and alpha >= 0.08 and MAT_BLUR and not MAT_BLUR:IsError() then
		local fn = FrameNumber()
		if lastBlurFrame ~= fn then
			lastBlurFrame = fn
			render.UpdateScreenEffectTexture()
		end
		local qBlur = math_floor(3.2 * alpha * 4 + 0.5) * 0.25
		if qBlur ~= lastBlurVal then
			lastBlurVal = qBlur
			MAT_BLUR:SetFloat("$blur", qBlur)
			MAT_BLUR:Recompute()
		end

		render.SetScissorRect(x, y, x + w, y + h, true)
		surface_SetDrawColor(255, 255, 255, math_floor(215 * alpha))
		surface_SetMaterial(MAT_BLUR)
		surface_DrawTexturedRect(0, 0, cachedScrW, cachedScrH)
		render.SetScissorRect(0, 0, 0, 0, false)
	end

	local bg = theme.bg
	surface_SetDrawColor(bg.r, bg.g, bg.b, math_floor(192 * alpha))
	surface_DrawRect(x, y, w, h)

	local acc = accentCol or theme.text
	surface_SetDrawColor(acc.r, acc.g, acc.b, math_floor(24 * alpha))
	surface_DrawRect(x, y, w, S(2))

	surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(48 * alpha))
	surface_DrawOutlinedRect(x, y, w, h, 1)

	local blen = math_max(6, S(10))
	local bt = math_max(1, S(2))
	surface_SetDrawColor(acc.r, acc.g, acc.b, math_floor(210 * alpha))
	surface_DrawRect(x, y, blen, bt)
	surface_DrawRect(x, y, bt, blen)
	surface_DrawRect(x + w - blen, y, blen, bt)
	surface_DrawRect(x + w - bt, y, bt, blen)
	surface_DrawRect(x, y + h - bt, blen, bt)
	surface_DrawRect(x, y + h - blen, bt, blen)
	surface_DrawRect(x + w - blen, y + h - bt, blen, bt)
	surface_DrawRect(x + w - bt, y + h - blen, bt, blen)
end

-- ============================================================================
-- PART A: Tactical Magazine Check & Chest Rig Reserve Ammo Card
-- ============================================================================
function TI.IsMagHUDEnabled()
	return cv_mag_card:GetBool()
end

local function GetMagFillLabel(ratio, clip, maxClip)
	if clip <= 0 then
		return L("ti.mag_empty"), COL_CRIT
	elseif ratio >= 0.92 or (maxClip > 0 and clip >= maxClip) then
		return L("ti.mag_full"), nil
	elseif ratio >= 0.68 then
		return L("ti.mag_almost_full"), nil
	elseif ratio >= 0.42 then
		return L("ti.mag_about_half"), "half"
	elseif ratio >= 0.18 then
		return L("ti.mag_less_half"), "half"
	else
		return L("ti.mag_almost_empty"), COL_CRIT
	end
end

local function GetWeaponFireModeLabel(wep)
	if wep.GetFireMode and istable(wep.FireModes) and #wep.FireModes > 0 then
		local fm = wep:GetFireMode()
		if fm then
			local key = "weapons.fm_" .. fm
			if hg and hg.Lang and hg.Lang.Exists(key) then
				return hg.L(key)
			end
			return string.upper(tostring(fm))
		end
	elseif wep.SupportsVanillaSelectFire and wep:SupportsVanillaSelectFire() then
		local semi = wep:GetNW2Bool("HG_SemiMode", false)
		local key = semi and "weapons.fm_semi" or "weapons.fm_auto"
		if hg and hg.Lang and hg.Lang.Exists(key) then
			return hg.L(key)
		end
		return semi and "SEMI" or "AUTO"
	end
	return ""
end

local function ComputeMagCardData(wep, headerOverride)
	local owner = wep:GetOwner()
	local rawMax = math_max(0, wep:GetMaxClip1() or 0)
	local clip = math_max(0, wep:Clip1() or 0)
	local ammo = IsValid(owner) and math_max(0, owner:GetAmmoCount(wep:GetPrimaryAmmoType()) or 0) or 0
	local isLoose = wep.AnimInsert and true or false
	local closedBolt = (not wep.OpenBolt) and (not isLoose)
	local chambered = closedBolt and (rawMax > 1) and (clip > rawMax)

	local magRounds = clip
	if closedBolt and rawMax > 0 and clip > rawMax then
		magRounds = rawMax
	end
	local ratio = rawMax > 0 and math_Clamp(magRounds / rawMax, 0, 1) or (clip > 0 and 1 or 0)

	local fillText, fillFlag = GetMagFillLabel(ratio, clip, rawMax)

	local rawAmmo = wep.Primary and wep.Primary.Ammo
	local dispAmmo = (rawAmmo and hg and hg.Lang and hg.Lang.GetItemName(rawAmmo)) or rawAmmo or ""
	local fmLabel = GetWeaponFireModeLabel(wep)
	local subLine = dispAmmo
	if fmLabel ~= "" then
		subLine = (subLine ~= "") and (subLine .. "  ·  " .. fmLabel) or fmLabel
	end

	local summaryText
	local iconsW
	local extraCount = 0
	local fullMags, rem, partialFrac, totalMags = 0, 0, 0, 0

	if isLoose then
		local drawn = math_min(ammo, 8)
		iconsW = drawn * (S(7) + S(4))
		if ammo > 8 then
			extraCount = ammo - 8
		end
		summaryText = ammo > 0 and L("ti.shells_count", ammo) or L("ti.reserve_none")
	else
		local cap = math_max(1, rawMax)
		fullMags = math_floor(ammo / cap)
		rem = ammo % cap
		partialFrac = rem > 0 and (rem / cap) or 0
		totalMags = fullMags + (rem > 0 and 1 or 0)
		local drawn = math_min(totalMags, 8)
		iconsW = drawn * (S(10) + S(4))
		if totalMags > 8 then
			extraCount = totalMags - 8
		end
		if fullMags > 0 and rem > 0 then
			summaryText = L("ti.reserve_full_half", fullMags, 1)
		elseif fullMags > 0 then
			summaryText = L("ti.reserve_full_only", fullMags)
		elseif rem > 0 then
			summaryText = L("ti.reserve_half_only", 1)
		else
			summaryText = L("ti.reserve_none")
		end
	end

	local hasHeader = isstring(headerOverride) and headerOverride ~= ""
	local pad = S(12)
	local chText = chambered and L("ti.chamber_plus_one") or ""

	surface_SetFont("TI_Main")
	local fillW = surface_GetTextSize(fillText)
	surface_SetFont("TI_Micro")
	local headerW = hasHeader and surface_GetTextSize(headerOverride) or 0
	local chW = chambered and (surface_GetTextSize(chText) + S(8) + S(12)) or 0
	local subW = subLine ~= "" and surface_GetTextSize(subLine) or 0
	local extraW = extraCount > 0 and (surface_GetTextSize("+" .. extraCount) + S(6)) or 0
	local sumW = surface_GetTextSize(summaryText)

	local maxInnerW = math_max(
		headerW,
		fillW + chW,
		subW,
		iconsW + extraW + S(14) + sumW
	)
	local maxCapW = math_floor(cachedScrW * 0.44)
	local cardW = math_Clamp(math_max(S(276), maxInnerW + pad * 2 + S(4)), S(220), maxCapW)
	local cardH = hasHeader and S(138) or S(118)

	return {
		rawMax = rawMax,
		clip = clip,
		ammo = ammo,
		isLoose = isLoose,
		chambered = chambered,
		chText = chText,
		ratio = ratio,
		fillText = fillText,
		fillFlag = fillFlag,
		subLine = subLine,
		fullMags = fullMags,
		rem = rem,
		partialFrac = partialFrac,
		totalMags = totalMags,
		extraCount = extraCount,
		summaryText = summaryText,
		hasHeader = hasHeader,
		pad = pad,
		cardW = cardW,
		cardH = cardH
	}
end

local function DrawTacticalMagCard(wep, x, y, alpha, longMul, theme, headerOverride, precomp)
	if not IsValid(wep) then return end
	local d = precomp or ComputeMagCardData(wep, headerOverride)
	local cardW, cardH, pad = d.cardW, d.cardH, d.pad

	local statusCol = theme.text
	if d.fillFlag == "half" then
		statusCol = theme.half
	elseif istable(d.fillFlag) then
		statusCol = d.fillFlag
	end

	DrawTacticalCard(x, y, cardW, cardH, alpha * (0.88 + 0.12 * longMul), theme, statusCol)

	local tx = x + pad
	local ty = y + S(10)

	if d.hasHeader then
		draw_SimpleText(headerOverride, "TI_Micro", tx, ty, SetScratchCol(theme.muted, 232 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		ty = ty + S(16)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(52 * alpha))
		surface_DrawRect(tx, ty, cardW - pad * 2, 1)
		ty = ty + S(5)
	end

	draw_SimpleText(d.fillText, "TI_Main", tx + 1, ty + 1, SetScratchCol(COL_BLACK, 165 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw_SimpleText(d.fillText, "TI_Main", tx, ty, SetScratchCol(statusCol, 242 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	if d.chambered then
		surface_SetFont("TI_Micro")
		local cw, ch = surface_GetTextSize(d.chText)
		local bx = x + cardW - pad - cw - S(8)
		local by = ty + S(2)
		surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(28 * alpha))
		surface_DrawRect(bx, by, cw + S(8), ch + S(4))
		surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(120 * alpha))
		surface_DrawOutlinedRect(bx, by, cw + S(8), ch + S(4), 1)
		draw_SimpleText(d.chText, "TI_Micro", bx + (cw + S(8)) * 0.5, by + (ch + S(4)) * 0.5, SetScratchCol(theme.text, 235 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	ty = ty + S(26)
	if d.subLine ~= "" then
		draw_SimpleText(d.subLine, "TI_Micro", tx, ty, SetScratchCol(theme.muted, 225 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	ty = ty + S(20)
	local barW = cardW - pad * 2
	local segCount = 5
	local segGap = S(4)
	local segW = (barW - segGap * (segCount - 1)) / segCount
	local segH = S(8)
	local filledExact = d.ratio * segCount

	for i = 1, segCount do
		local sx = tx + (i - 1) * (segW + segGap)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(38 * alpha))
		surface_DrawRect(sx, ty, segW, segH)

		local segFill = math_Clamp(filledExact - (i - 1), 0, 1)
		if segFill > 0 then
			surface_SetDrawColor(statusCol.r, statusCol.g, statusCol.b, math_floor((215 + 30 * longMul) * alpha))
			surface_DrawRect(sx, ty, segW * segFill, segH)
		end
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(70 * alpha))
		surface_DrawOutlinedRect(sx, ty, segW, segH, 1)
	end

	ty = ty + segH + S(12)
	if d.isLoose then
		local shellW = S(7)
		local shellH = S(16)
		local drawn = math_min(d.ammo, 8)
		for i = 1, drawn do
			local ix = tx + (i - 1) * (shellW + S(4))
			surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(210 * alpha))
			surface_DrawRect(ix, ty + S(3), shellW, shellH - S(3))
			surface_SetDrawColor(theme.half.r, theme.half.g, theme.half.b, math_floor(235 * alpha))
			surface_DrawRect(ix, ty + shellH - S(3), shellW, S(3))
		end
		if d.extraCount > 0 then
			draw_SimpleText("+" .. d.extraCount, "TI_Micro", tx + drawn * (shellW + S(4)) + S(4), ty + shellH * 0.5, SetScratchCol(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	else
		local magW = S(10)
		local magH = S(18)
		local magGap = S(4)
		local drawn = math_min(d.totalMags, 8)
		for i = 1, drawn do
			local ix = tx + (i - 1) * (magW + magGap)
			local isPartial = (i > d.fullMags)
			local f = isPartial and d.partialFrac or 1
			local fillCol = isPartial and theme.half or theme.text

			surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(36 * alpha))
			surface_DrawRect(ix, ty, magW, magH)

			local fh = math_max(2, math_floor((magH - 2) * f + 0.5))
			surface_SetDrawColor(fillCol.r, fillCol.g, fillCol.b, math_floor(210 * alpha))
			surface_DrawRect(ix + 1, ty + magH - 1 - fh, magW - 2, fh)

			surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(95 * alpha))
			surface_DrawOutlinedRect(ix, ty, magW, magH, 1)
		end
		if d.extraCount > 0 then
			draw_SimpleText("+" .. d.extraCount, "TI_Micro", tx + drawn * (magW + magGap) + S(3), ty + magH * 0.5, SetScratchCol(theme.muted, 235 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	draw_SimpleText(d.summaryText, "TI_Micro", x + cardW - pad, y + cardH - S(11), SetScratchCol(d.ammo > 0 and theme.muted or COL_CRIT, 230 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

function TI.DrawMagHUD(wep, ammoLongCheck, lerpAmmoCheck)
	if not IsValid(wep) then return end
	local alpha = math_Clamp(lerpAmmoCheck or 0, 0, 1)
	if alpha <= 0.01 then return end

	TI._lastMagHudFrame = FrameNumber()

	local theme = GetTheme()
	local ease = math.ease.OutExpo(alpha)
	local longMul = math_Clamp(((ammoLongCheck or 0) - 2.0) / 3.0, 0, 1)

	local d = ComputeMagCardData(wep, nil)
	local slideX = (1 - ease) * S(38)
	local x = cachedScrW - d.cardW - S(28) + slideX
	local y = cachedScrH - d.cardH - S(34)

	DrawTacticalMagCard(wep, x, y, alpha, longMul, theme, nil, d)
end

-- ============================================================================
-- PART B: Same-Model idle_all_01 Finger & Pristine Arm-Length Cache
-- (Sampled ONLY in Think — never inside RenderOverride / PostLeftArmIK)
-- ============================================================================
local MODEL_POSE_CACHE = {}

hook.Add("PostCleanupMap", "ICity_TI_ClearPoseCache", function()
	table.Empty(MODEL_POSE_CACHE)
end)

local IDLE_SEQ_CANDIDATES = {
	"idle_all_01",
	"idle_all_02",
	"idle_subtle",
	"idle_melee"
}

local function PickIdleSequence(cs)
	for i = 1, #IDLE_SEQ_CANDIDATES do
		local name = IDLE_SEQ_CANDIDATES[i]
		local seq = cs:LookupSequence(name)
		if seq and seq >= 0 then
			return seq
		end
	end
	local actCandidates = { ACT_HL2MP_IDLE, ACT_IDLE }
	for i = 1, #actCandidates do
		local seq = cs:SelectWeightedSequence(actCandidates[i])
		if seq and seq >= 0 then
			local seqName = string.lower(cs:GetSequenceName(seq) or "")
			if not string.find(seqName, "ragdoll", 1, true) then
				return seq
			end
		end
	end
	return nil
end

local function BuildModelPoseCache(mdl)
	local cs = ClientsideModel(mdl, RENDERGROUP_OTHER)
	if not IsValid(cs) then return false end

	local ok, result = pcall(function()
		cs:SetNoDraw(true)
		local seq = PickIdleSequence(cs)
		if not seq then
			return false
		end

		cs:ResetSequence(seq)
		cs:SetCycle(0)
		cs:SetPoseParameter("aim_pitch", 0)
		cs:SetPoseParameter("aim_yaw", 0)
		cs:InvalidateBoneCache()
		cs:SetupBones()

		local lClav = cs:LookupBone("ValveBiped.Bip01_L_Clavicle")
		local lUpper = cs:LookupBone("ValveBiped.Bip01_L_UpperArm")
		local lFore = cs:LookupBone("ValveBiped.Bip01_L_Forearm")
		local lHand = cs:LookupBone("ValveBiped.Bip01_L_Hand")

		local upperLen = 12.0
		local foreLen = 12.0
		local clavToUpperLocal = nil

		if lUpper and lFore and lHand then
			local upperMat = cs:GetBoneMatrix(lUpper)
			local foreMat = cs:GetBoneMatrix(lFore)
			local handMat = cs:GetBoneMatrix(lHand)
			if upperMat and foreMat and handMat then
				local uPos = upperMat:GetTranslation()
				local fPos = foreMat:GetTranslation()
				local hPos = handMat:GetTranslation()
				local d1 = fPos:Distance(uPos)
				local d2 = hPos:Distance(fPos)
				if d1 > 0.5 then upperLen = d1 end
				if d2 > 0.5 then foreLen = d2 end
				if lClav then
					local clavMat = cs:GetBoneMatrix(lClav)
					if clavMat then
						local invClav = clavMat:GetInverse()
						if invClav then
							clavToUpperLocal = invClav * uPos
						end
					end
				end
			end
		end

		-- Topological BFS from L_Hand in parent-before-child order
		local fingers = {}
		if lHand then
			local handMat = cs:GetBoneMatrix(lHand)
			if handMat then
				local refQuats = {}
				local hw, hx, hy, hz = QuatFromBoneMatrix(handMat)
				refQuats[lHand] = { hw, hx, hy, hz }

				local queue = { lHand }
				local head = 1
				while head <= #queue do
					local parentId = queue[head]
					head = head + 1
					local pq = refQuats[parentId]
					local children = cs:GetChildBones(parentId)
					if children then
						for i = 1, #children do
							local childId = children[i]
							local bName = cs:GetBoneName(childId)
							local bLower = isstring(bName) and string.lower(bName) or ""
							if bLower ~= "" and not string.find(bLower, "attachment", 1, true) and not string.find(bLower, "weapon", 1, true) then
								local cMat = cs:GetBoneMatrix(childId)
								if cMat and pq then
									local cw, cx, cy, cz = QuatFromBoneMatrix(cMat)
									local ipw, ipx, ipy, ipz = QuatConj(pq[1], pq[2], pq[3], pq[4])
									local rw, rx, ry, rz = QuatMul(ipw, ipx, ipy, ipz, cw, cx, cy, cz)
									rw, rx, ry, rz = QuatNormalize(rw, rx, ry, rz)
									refQuats[childId] = { cw, cx, cy, cz }
									fingers[#fingers + 1] = {
										name = bName,
										boneId = childId,
										parentId = parentId,
										rw = rw,
										rx = rx,
										ry = ry,
										rz = rz
									}
									queue[#queue + 1] = childId
								end
							end
						end
					end
				end
			end
		end

		return {
			upperLen = upperLen,
			foreLen = foreLen,
			clavToUpperLocal = clavToUpperLocal,
			fingers = fingers
		}
	end)

	cs:Remove()
	if not ok or not result then return false end
	return result
end

local function EnsureModelPoseCache(mdl)
	if not isstring(mdl) or mdl == "" then return nil end
	local cached = MODEL_POSE_CACHE[mdl]
	if cached ~= nil then
		return cached or nil
	end
	local built = BuildModelPoseCache(mdl)
	MODEL_POSE_CACHE[mdl] = built
	return built or nil
end

-- ============================================================================
-- PART C: Self-Pulse & Tactical Watch State Machine
-- ============================================================================
local inspectHeld = false
local inspectToggle = false
local waitMouseRelease = false
local combatInterrupted = false
local watchAlpha = 0
local armWeight = 0
local ecgPhase = 0
local breathPhase = 0
local lastBeatTime = 0
local lookDownActive = false
local lookDownAlpha = 0
local lastChestWep = nil
local smoothChestX, smoothChestY = nil, nil
local smoothWristX, smoothWristY = nil, nil

local chestWorldPos = Vector(0, 0, 0)
local wristWorldPos = Vector(0, 0, 0)
TI._chestWorldPos = nil
TI._chestPosTime = 0
TI._wristWorldPos = nil
TI._wristPosTime = 0
TI._lastMagHudFrame = -1

local ECG_SAMPLES = 92
local ecgHistory = {}
for i = 1, ECG_SAMPLES do
	ecgHistory[i] = 0
end
local ecgWriteIdx = 1
local ecgAccum = 0

local cachedDateSec = -1
local cachedClockStr = "00:00:00"
local cachedDateStr = "0000.00.00"

local COMPASS_KEYS = {
	[0] = "ti.dir_n",
	[1] = "ti.dir_ne",
	[2] = "ti.dir_e",
	[3] = "ti.dir_se",
	[4] = "ti.dir_s",
	[5] = "ti.dir_sw",
	[6] = "ti.dir_w",
	[7] = "ti.dir_nw"
}

local diagRows = {
	{ label = "", val = "", col = COL_OK },
	{ label = "", val = "", col = COL_OK },
	{ label = "", val = "", col = COL_OK }
}

local function ResetAllInspectState()
	inspectHeld = false
	inspectToggle = false
	waitMouseRelease = false
	combatInterrupted = false
	watchAlpha = 0
	armWeight = 0
	lookDownActive = false
	lookDownAlpha = 0
	lastChestWep = nil
	smoothChestX, smoothChestY = nil, nil
	smoothWristX, smoothWristY = nil, nil
	TI._chestPosTime = 0
	TI._wristPosTime = 0
	ecgAccum = 0
	for i = 1, ECG_SAMPLES do
		ecgHistory[i] = 0
	end
end

local function StartInspect(isToggle)
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if ply.organism and ply.organism.otrub then return end
	if IsValid(ply.FakeRagdoll) then return end

	combatInterrupted = false
	if isToggle then
		inspectToggle = true
		inspectHeld = false
	else
		inspectHeld = true
		inspectToggle = false
	end
	waitMouseRelease = input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT)
end

local function StopInspect(isCombatInterrupt)
	inspectHeld = false
	inspectToggle = false
	waitMouseRelease = false
	if isCombatInterrupt then
		combatInterrupted = true
	end
end

local function IsInspectRequested()
	return inspectHeld or inspectToggle
end

concommand.Add("+hg_body_inspect", function()
	StartInspect(false)
end)

concommand.Add("-hg_body_inspect", function()
	StopInspect(false)
end)

concommand.Add("hg_body_inspect_toggle", function()
	if IsInspectRequested() then
		StopInspect(false)
	else
		StartInspect(true)
	end
end)

hook.Add("radialOptions", "ICity_BodyInspect", function()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if ply.organism and ply.organism.otrub then return end
	if IsValid(ply.FakeRagdoll) then return end
	if not istable(hg.radialOptions) then return end

	local active = IsInspectRequested()
	local label = active and L("radial.body_inspect_stop") or L("radial.body_inspect")

	hg.radialOptions[#hg.radialOptions + 1] = {
		function()
			if IsInspectRequested() then
				StopInspect(false)
			else
				StartInspect(true)
			end
		end,
		label
	}
end)

local function SamplePQRS(u)
	local p = 0.14 * math_exp(-((u - 0.16) * (u - 0.16)) / 0.0009)
	local q = -0.18 * math_exp(-((u - 0.30) * (u - 0.30)) / 0.00018)
	local r = 1.00 * math_exp(-((u - 0.335) * (u - 0.335)) / 0.00022)
	local s = -0.34 * math_exp(-((u - 0.37) * (u - 0.37)) / 0.00022)
	local t = 0.28 * math_exp(-((u - 0.56) * (u - 0.56)) / 0.0022)
	return p + q + r + s + t
end

local function GetCompassDir(yaw)
	local norm = (360 - (yaw % 360)) % 360
	local idx = math_floor((norm + 22.5) / 45) % 8
	return L(COMPASS_KEYS[idx] or "ti.dir_n"), math_floor(norm + 0.5) % 360
end

local function GetZCityPulseDiag(org)
	local bpm = tonumber(org.heartbeat or org.pulse) or 0
	local blood = tonumber(org.blood) or 5000
	local shock = tonumber(org.shock) or 0
	local alive = (org.alive ~= false) and (bpm > 10)

	if not alive then
		return 0, L("ti.pulse_absent"), COL_CRIT, true
	end

	-- Z-City org.shock uses a 0-100 scale
	if bpm < 35 or blood < 2400 or shock > 30 then
		return bpm, L("ti.pulse_barely"), COL_CRIT, true
	end

	local bpmStr = tostring(math_floor(bpm + 0.5)) .. " " .. L("ti.bpm_unit")
	if bpm <= 50 then
		return bpm, L("ti.pulse_low") .. " · " .. bpmStr, COL_WARN, false
	elseif bpm <= 95 then
		return bpm, L("ti.pulse_normal") .. " · " .. bpmStr, COL_OK, false
	elseif bpm <= 130 then
		return bpm, L("ti.pulse_high") .. " · " .. bpmStr, COL_WARN, false
	else
		return bpm, L("ti.pulse_racing") .. " · " .. bpmStr, COL_CRIT, false
	end
end

local function GetZCityBloodDiag(ply, org)
	local blood = tonumber(org.blood) or 5000
	local bleed = tonumber(org.bleed) or 0
	local arteria = IsFlagTrue(org.arteria) or (IsValid(ply) and istable(ply.arterialwounds) and #ply.arterialwounds > 0)

	if arteria then
		return L("ti.blood_arterial"), COL_CRIT
	elseif blood < 2000 then
		return L("ti.blood_critical"), COL_CRIT
	elseif blood < 3000 then
		return L("ti.blood_heavy"), COL_CRIT
	elseif blood < 4000 then
		return L("ti.blood_moderate"), COL_WARN
	elseif blood < 4650 or bleed > 1.0 then
		return L("ti.blood_light"), COL_WARN
	end
	return L("ti.blood_normal"), COL_OK
end

local function GetZCityTempDiag(org)
	local temp = tonumber(org.temperature) or 36.7

	if temp < 30.0 then
		return L("ti.temp_freezing"), COL_INFO
	elseif temp < 34.0 then
		return L("ti.temp_cold"), COL_INFO
	elseif temp < 35.6 then
		return L("ti.temp_cool"), COL_WARN
	elseif temp <= 37.8 then
		return L("ti.temp_normal"), COL_OK
	elseif temp < 39.2 then
		return L("ti.temp_warm"), COL_WARN
	end
	return L("ti.temp_fever"), COL_CRIT
end

local function IsWeaponReloadingOrZooming(wep)
	if not IsValid(wep) then return false, false end
	local isReloading = isnumber(wep.reload) and wep.reload > CurTime()
	local isZooming = (wep.IsZoom and wep:IsZoom()) and true or false
	return isReloading, isZooming
end

local function CanPlayInspectAnim(ply)
	if not cv_anim:GetBool() then return false end
	if not IsValid(ply) or not ply:Alive() then return false end
	if ply.organism and ply.organism.otrub then return false end
	if IsValid(ply.FakeRagdoll) then return false end
	if ply:InVehicle() then return false end
	if ply:GetNetVar("handcuffed") then return false end
	if ply.zmanipstart then return false end
	if IsValid(ply:GetNetVar("carryent")) or IsValid(ply:GetNetVar("carryent2")) then return false end
	if ply:GetNetVar("headcrab") then return false end
	if hg and hg.CanUseLeftHand and not hg.CanUseLeftHand(ply) then return false end
	local wep = ply:GetActiveWeapon()
	local isReloading, isZooming = IsWeaponReloadingOrZooming(wep)
	if isReloading or isZooming then return false end
	return true
end

hook.Add("Think", "ICity_TacticalInspect_Think", function()
	local ply = LocalPlayer()
	local valid = IsValid(ply) and ply:Alive() and not (ply.organism and ply.organism.otrub) and not IsValid(ply.FakeRagdoll)
	if not valid then
		if inspectHeld or inspectToggle or watchAlpha > 0 or armWeight > 0 or lookDownAlpha > 0 then
			ResetAllInspectState()
		end
		return
	end

	local wep = ply:GetActiveWeapon()
	local isReloading, isZooming = IsWeaponReloadingOrZooming(wep)
	local requested = IsInspectRequested()

	if requested then
		local cursorOpen = vgui.CursorVisible()
		local mouseDown = (not cursorOpen) and (
			input.IsMouseDown(MOUSE_LEFT)
			or input.IsMouseDown(MOUSE_RIGHT)
			or ply:KeyDown(IN_ATTACK)
			or ply:KeyDown(IN_ATTACK2)
		)
		local reloadDown = (not cursorOpen) and ply:KeyDown(IN_RELOAD)

		if waitMouseRelease then
			if not mouseDown then
				waitMouseRelease = false
			end
		elseif mouseDown or reloadDown or isReloading or isZooming then
			StopInspect(true)
			requested = false
		end
	end

	local ft = math_min(FrameTime(), 0.1)

	-- Evaluate passive Look-Down Chest Rig Reserve Ammo state
	if not cv_thirdperson then
		cv_thirdperson = GetConVar("hg_thirdperson")
	end
	local isThirdPerson = cv_thirdperson and cv_thirdperson:GetBool() or false
	local hasClipWep = IsValid(wep) and ((ishgweapon and ishgweapon(wep)) or (wep.GetMaxClip1 and (wep:GetMaxClip1() or 0) > 0))
	local canLookDown = false

	if cv_lookdown:GetBool() and not ply:InVehicle() and GetViewEntity() == ply and not isThirdPerson then
		if hasClipWep and not isReloading and not isZooming and not ply:KeyDown(IN_RELOAD) and (wep.hudinspect or 0) <= CurTime() then
			local pitch = ply:EyeAngles().p
			local enterP = requested and 46 or 50
			local exitP = requested and 38 or 43
			if lookDownActive then
				canLookDown = pitch >= exitP
			else
				canLookDown = pitch >= enterP
			end
		end
	end

	if hasClipWep and canLookDown then
		lastChestWep = wep
	elseif not hasClipWep then
		lastChestWep = nil
		lookDownAlpha = 0
	end

	lookDownActive = canLookDown
	local ldTarget = lookDownActive and 1 or 0
	lookDownAlpha = Lerp(math_Clamp(ft * (lookDownActive and 8.5 or 7.5), 0, 1), lookDownAlpha, ldTarget)
	if lookDownAlpha <= 0.005 then
		lookDownAlpha = 0
		if not lookDownActive then
			lastChestWep = nil
		end
	end

	-- Gaze-zone auto-pause / resume: watch HUD & left-arm IK drop to exact 0 while looking down
	local watchTarget = (requested and not lookDownActive) and 1 or 0
	local watchSpeed = (watchTarget > watchAlpha) and 5.2 or (combatInterrupted and 8.5 or 6.0)
	watchAlpha = math.Approach(watchAlpha, watchTarget, ft * watchSpeed)
	if watchAlpha <= 0.002 then
		watchAlpha = 0
	elseif watchAlpha >= 0.999 then
		watchAlpha = 1
	end

	local armCanPlay = requested and (not lookDownActive) and CanPlayInspectAnim(ply)
	local armTarget = armCanPlay and 1 or 0
	local armSpeed = (armTarget > armWeight) and 4.5 or (combatInterrupted and 7.8 or 5.4)
	armWeight = math.Approach(armWeight, armTarget, ft * armSpeed)
	if armWeight <= 0.002 then
		armWeight = 0
		if not requested then
			combatInterrupted = false
		end
	elseif armWeight >= 0.999 then
		armWeight = 1
	end

	if requested or armWeight > 0.002 then
		EnsureModelPoseCache(ply:GetModel())
	end

	if watchAlpha <= 0.01 then
		return
	end

	local org = ply.organism or {}
	local bpm, _, _, isWeak = GetZCityPulseDiag(org)
	local blood = tonumber(org.blood) or 5000
	local o2tbl = org.o2
	local o2val = istable(o2tbl) and (tonumber(o2tbl[1]) or 30) or 30
	local pain = tonumber(org.pain) or 0

	local breathRate = 1.15 + (o2val < 18 and 0.9 or 0) + (pain > 30 and 0.45 or 0)
	breathPhase = breathPhase + ft * breathRate

	if bpm > 10 then
		ecgPhase = (ecgPhase + ft * (math_Clamp(bpm, 25, 220) / 60)) % 1
	end

	ecgAccum = ecgAccum + ft
	local step = 1 / 38
	local steps = 0
	while ecgAccum >= step and steps < 4 do
		ecgAccum = ecgAccum - step
		steps = steps + 1
		local val
		if bpm > 10 then
			local amp = isWeak and math_Clamp(blood / 3500, 0.22, 0.55) or 1.0
			val = SamplePQRS(ecgPhase) * amp
			if isWeak then
				val = val + (math_random() - 0.5) * 0.08
			end
		else
			val = (math_random() - 0.5) * 0.025
		end
		ecgHistory[ecgWriteIdx] = val
		ecgWriteIdx = (ecgWriteIdx % ECG_SAMPLES) + 1
	end

	-- Synced heartbeat audio only while actually viewing the watch
	if watchAlpha > 0.45 and bpm > 20 then
		local interval = 60 / math_Clamp(bpm, 25, 220)
		if (CurTime() - lastBeatTime) >= interval then
			lastBeatTime = CurTime()
			local volMul = cv_hb_vol and math_Clamp(cv_hb_vol:GetFloat(), 0, 1.5) or 1.0
			local bloodRatio = math_Clamp(blood / 5000, 0.2, 1.0)
			local vol = math_Clamp(0.26 * bloodRatio * volMul, 0.04, 0.45)
			local pitch = math_Clamp(52 + (bpm - 60) * 0.18, 48, 86)
			ply:EmitSound("heartbeat/heartbeat_single.wav", 45, pitch, vol, CHAN_STATIC)
		end
	end
end)

-- ============================================================================
-- PART D: C1-Continuous Post-TPIK Analytic 2-Bone IK + Swing-Twist + Fingers
-- ============================================================================
local MAX_TWIST_RAD = math_rad(115)
local INV_SQRT2 = 0.7071067811865475 -- cos(45 deg) = sin(45 deg) for ValveBiped Forearm->Hand +90 deg X bind roll
local scratchLocalMat = Matrix()
local origWorldMap = {}
local outWorldMap = {}
local ulnaBaseState = {}
local wristBaseState = {}

local function SnapshotBoneBase(ent, boneId, dst)
	local mat = boneId and ent:GetBoneMatrix(boneId) or nil
	if mat then
		dst.ok = true
		dst.w, dst.x, dst.y, dst.z, dst.sx, dst.sy, dst.sz = QuatFromBoneMatrix(mat)
	else
		dst.ok = false
	end
end

local function ApplyTwistHelperBone(ent, boneId, baseState, x2, twistAngle, qFore0W, qFore0X, qFore0Y, qFore0Z, qAl2W, qAl2X, qAl2Y, qAl2Z, fSx, fSy, fSz, w)
	local mat = ent:GetBoneMatrix(boneId)
	if not mat then return nil end
	local qTwW, qTwX, qTwY, qTwZ = QuatFromAxisAngle(x2.x, x2.y, x2.z, twistAngle)
	local qTgtW, qTgtX, qTgtY, qTgtZ = QuatMul(qTwW, qTwX, qTwY, qTwZ, qFore0W, qFore0X, qFore0Y, qFore0Z)
	local nw, nx, ny, nz
	if baseState.ok then
		local qAlW, qAlX, qAlY, qAlZ = QuatMul(qAl2W, qAl2X, qAl2Y, qAl2Z, baseState.w, baseState.x, baseState.y, baseState.z)
		nw, nx, ny, nz = QuatSLerp(qAlW, qAlX, qAlY, qAlZ, qTgtW, qTgtX, qTgtY, qTgtZ, w)
	else
		nw, nx, ny, nz = qTgtW, qTgtX, qTgtY, qTgtZ
	end
	local pos = mat:GetTranslation()
	local sx = baseState.ok and baseState.sx or fSx
	local sy = baseState.ok and baseState.sy or fSy
	local sz = baseState.ok and baseState.sz or fSz
	WriteQuatMatrix(mat, nw, nx, ny, nz, pos.x, pos.y, pos.z, sx, sy, sz)
	ent:SetBoneMatrix(boneId, mat)
	return mat
end

local function ApplyFingerSlerp(ent, ply, poseCache, lHand, handMat, w, mirrorPly)
	if not (poseCache and poseCache.fingers and #poseCache.fingers > 0) then return end
	table.Empty(origWorldMap)
	table.Empty(outWorldMap)
	origWorldMap[lHand] = handMat
	outWorldMap[lHand] = handMat

	local fingers = poseCache.fingers
	for i = 1, #fingers do
		local f = fingers[i]
		local bMat = ent:GetBoneMatrix(f.boneId)
		if bMat then
			origWorldMap[f.boneId] = bMat
		end
	end

	for i = 1, #fingers do
		local f = fingers[i]
		local oParent = origWorldMap[f.parentId]
		local oBone = origWorldMap[f.boneId]
		local pOut = outWorldMap[f.parentId]
		if oParent and oBone and pOut then
			local invParent = oParent:GetInverse()
			if invParent then
				local curLocal = invParent * oBone
				local lPos = curLocal:GetTranslation()
				local qlw, qlx, qly, qlz, lsx, lsy, lsz = QuatFromBoneMatrix(curLocal)
				local ow, ox, oy, oz = QuatSLerp(qlw, qlx, qly, qlz, f.rw, f.rx, f.ry, f.rz, w)
				WriteQuatMatrix(scratchLocalMat, ow, ox, oy, oz, lPos.x, lPos.y, lPos.z, lsx, lsy, lsz)
				local wOut = pOut * scratchLocalMat
				outWorldMap[f.boneId] = wOut
				ent:SetBoneMatrix(f.boneId, wOut)
				if mirrorPly then
					ply:SetBoneMatrix(f.boneId, wOut)
				end
			end
		end
	end
end

function TI.PostLeftArmIK(ent, ply, wpn, pass)
	if ply ~= LocalPlayer() then return end
	if not IsValid(ent) or not ply:Alive() then return end
	if IsValid(ply.FakeRagdoll) then return end

	local isMainPass = not (hg and hg.NVG and hg.NVG._renderPass == "unaided")

	-- Cache 3D torso anchor only when look-down chest card is active or fading
	if isMainPass and (lookDownActive or lookDownAlpha > 0.005) then
		local spineIdx = hg.LookupBoneCached and (hg.LookupBoneCached(ent, "ValveBiped.Bip01_Spine2") or hg.LookupBoneCached(ent, "ValveBiped.Bip01_Spine4"))
		local spineMat = spineIdx and ent:GetBoneMatrix(spineIdx)
		if spineMat then
			local spPos = spineMat:GetTranslation()
			local yawRad = math_rad(ply:EyeAngles().y)
			chestWorldPos:SetUnpacked(spPos.x + math_cos(yawRad) * 5, spPos.y + math_sin(yawRad) * 5, spPos.z)
		else
			local pPos = ply:GetPos()
			chestWorldPos:SetUnpacked(pPos.x, pPos.y, pPos.z + 46)
		end
		TI._chestWorldPos = chestWorldPos
		TI._chestPosTime = CurTime()
	end

	if armWeight <= 0.002 then return end
	if not (hg and hg.LookupBoneCached and hg.bone_apply_matrix) then return end

	local lClav = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Clavicle")
	local lUpper = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_UpperArm")
	local lFore = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Forearm")
	local lHand = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Hand")
	if not (lUpper and lFore and lHand) then return end

	local upperMat = ent:GetBoneMatrix(lUpper)
	local foreMat = ent:GetBoneMatrix(lFore)
	local handMat = ent:GetBoneMatrix(lHand)
	if not (upperMat and foreMat and handMat) then return end

	local w = math.ease.InOutQuad(armWeight)

	local lUlna = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Ulna")
	local lWrist = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Wrist")
	local neckIdx = hg.LookupBoneCached(ent, "ValveBiped.Bip01_Neck1")
	local headIdx = hg.LookupBoneCached(ent, "ValveBiped.Bip01_Head1")
	local rHandIdx = hg.LookupBoneCached(ent, "ValveBiped.Bip01_R_Hand")

	local qUpperBaseW, qUpperBaseX, qUpperBaseY, qUpperBaseZ, uSx, uSy, uSz = QuatFromBoneMatrix(upperMat)
	local qForeBaseW, qForeBaseX, qForeBaseY, qForeBaseZ, fSx, fSy, fSz = QuatFromBoneMatrix(foreMat)
	local qHandBaseW, qHandBaseX, qHandBaseY, qHandBaseZ, hSx, hSy, hSz = QuatFromBoneMatrix(handMat)

	SnapshotBoneBase(ent, lUlna, ulnaBaseState)
	SnapshotBoneBase(ent, lWrist, wristBaseState)

	local pShoulderBase = upperMat:GetTranslation()
	local pElbowBase = foreMat:GetTranslation()
	local pHandBase = handMat:GetTranslation()

	-- Pristine scaled arm lengths & pinned clavicle shoulder socket
	local poseCache = MODEL_POSE_CACHE[ent:GetModel()]
	local L1, L2
	local S = pShoulderBase

	if poseCache then
		L1 = poseCache.upperLen * uSx
		L2 = poseCache.foreLen * fSx
		if poseCache.clavToUpperLocal and lClav then
			local clavMat = ent:GetBoneMatrix(lClav)
			if clavMat then
				local pPinned = clavMat * poseCache.clavToUpperLocal
				S = LerpVector(w, pShoulderBase, pPinned)
			end
		end
	else
		L1 = pElbowBase:Distance(pShoulderBase)
		L2 = pHandBase:Distance(pElbowBase)
	end

	if L1 <= 0.5 then L1 = 12.0 * (uSx > 0.05 and uSx or 1.0) end
	if L2 <= 0.5 then L2 = 12.0 * (fSx > 0.05 and fSx or 1.0) end
	local totalLen = L1 + L2
	local armScale = math_Clamp(totalLen / 23.5, 0.45, 1.40)

	-- Skeleton-grounded eye frame (never calls GetAttachment; stable in 1P/3P/crouch/lean)
	local headMat = headIdx and ent:GetBoneMatrix(headIdx)
	local neckMat = neckIdx and ent:GetBoneMatrix(neckIdx)
	local eyePos
	if headMat and neckMat then
		local hPos = headMat:GetTranslation()
		local nPos = neckMat:GetTranslation()
		local neckDelta = hPos - nPos
		local ndLen = neckDelta:Length()
		local maxNeckOff = 3.2 * armScale
		if ndLen > 0.001 then
			local effOff = math_min(ndLen * 0.55, maxNeckOff)
			eyePos = hPos + (neckDelta / ndLen) * effOff
		else
			eyePos = hPos + Vector(0, 0, 2.5 * armScale)
		end
	elseif headMat then
		eyePos = headMat:GetTranslation() + Vector(0, 0, 3.0 * armScale)
	else
		eyePos = ply:EyePos()
	end

	local rawEyeAng = ply:EyeAngles()
	local clampedP = math_Clamp(rawEyeAng.p, -35, 35)
	local leanRoll = -(tonumber(lean_lerp) or 0) * 6.0
	local aimAng = Angle(clampedP, rawEyeAng.y, leanRoll)
	local fwd, right, up = aimAng:Forward(), aimAng:Right(), aimAng:Up()

	local org = ply.organism or {}
	local pain = tonumber(org.pain) or 0
	local blood = tonumber(org.blood) or 5000

	local swayX = math_cos(breathPhase * 1.15) * 0.18 * armScale
	local swayZ = math_sin(breathPhase * 2.0) * 0.28 * armScale
	if pain > 35 or blood < 3600 then
		local tAmt = math_Clamp((pain - 35) / 80, 0, 0.35) + math_Clamp((3600 - blood) / 2200, 0, 0.35)
		local tr = math_sin(CurTime() * 19.0) * 0.28 * tAmt * armScale
		swayX = swayX + tr
		swayZ = swayZ + tr * 0.65
	end

	local fwdDist = math_max(14.5, 16.0 * armScale)
	local pRaw = eyePos + fwd * fwdDist - right * (5.8 * armScale) - up * (5.6 * armScale) + right * swayX + up * swayZ

	-- Weapon lateral clearance (keep raised wrist clear of rifle/optics/pistol)
	local rHandMat = rHandIdx and ent:GetBoneMatrix(rHandIdx)
	if rHandMat then
		local lat = (pRaw - rHandMat:GetTranslation()):Dot(-right)
		local minLat = 4.8 * armScale
		if lat < minLat then
			pRaw = pRaw - right * (minLat - lat)
		end
	end

	-- Head/face clearance sphere (prevents clipping face/helmet in 3P & large-head PMs)
	local fromEye = pRaw - eyePos
	local eyeDist = fromEye:Length()
	local minEyeDist = math_max(13.2, 14.0 * armScale)
	if eyeDist > 0.001 and eyeDist < minEyeDist then
		pRaw = eyePos + (fromEye / eyeDist) * minEyeDist
	end

	-- Reach shell clamp around shoulder S
	local dMin = math_max(math_abs(L1 - L2) + 0.12 * totalLen, 0.38 * totalLen)
	local dMax = 0.92 * totalLen

	local toTarget = pRaw - S
	local tDist = toTarget:Length()
	local pTarget = pRaw
	if tDist > 0.001 then
		local cDist = math_Clamp(tDist, dMin, dMax)
		if cDist ~= tDist then
			pTarget = S + (toTarget / tDist) * cDist
		end
	end

	-- C1-continuous hand target & elbow pole blending from post-DoTPIK state
	local pBlend = LerpVector(w, pHandBase, pTarget)
	local toW = pBlend - S
	local d = toW:Length()
	if d < 0.001 then return end
	local uDir = toW / d
	local cd = math_Clamp(d, dMin, dMax)
	if cd ~= d then
		d = cd
		pBlend = S + uDir * d
	end

	local basePoleVec = pElbowBase - S
	if basePoleVec:LengthSqr() > 1e-4 then
		basePoleVec:Normalize()
	else
		basePoleVec = -up
	end
	local inspectPoleVec = (-up * 0.86 - right * 0.24 + fwd * 0.44):GetNormalized()
	local poleVec = LerpVector(w, basePoleVec, inspectPoleVec)

	-- Project pole orthogonal to uDir (zero degeneracy even vertically)
	local bVec = poleVec - uDir * poleVec:Dot(uDir)
	if bVec:LengthSqr() < 1e-4 then
		bVec = (-up) - uDir * (-up):Dot(uDir)
		if bVec:LengthSqr() < 1e-4 then
			bVec = (-right) - uDir * (-right):Dot(uDir)
		end
	end
	local bDir = bVec:GetNormalized()

	-- Exact analytic 2-bone Law of Cosines (shoulder stays pinned; no < 15u pop)
	local cosA = math_Clamp((L1 * L1 + d * d - L2 * L2) / (2.0 * L1 * d), -1.0, 1.0)
	local sinA = math_sqrt(math_max(0.0, 1.0 - cosA * cosA))
	local E = S + uDir * (L1 * cosA) + bDir * (L1 * sinA)

	local x1 = (E - S):GetNormalized()
	local x2 = (pBlend - E):GetNormalized()
	local zElbow = uDir:Cross(bDir):GetNormalized()
	local yUpper = zElbow:Cross(x1):GetNormalized()
	local yFore = zElbow:Cross(x2):GetNormalized()

	local qUpper0W, qUpper0X, qUpper0Y, qUpper0Z = QuatFromBasis(x1, yUpper, zElbow)
	local qFore0W, qFore0X, qFore0Y, qFore0Z = QuatFromBasis(x2, yFore, zElbow)

	-- Inner-wrist / palmar (-Y) facing eye with bounded flexion
	local xHand = (x2 + up * 0.12 + right * 0.16):GetNormalized()
	local toEye = (eyePos - pBlend):GetNormalized()
	local nFace = toEye - xHand * toEye:Dot(xHand)
	if nFace:LengthSqr() < 1e-4 then
		nFace = up - xHand * up:Dot(xHand)
	end
	nFace:Normalize()
	local yHand = -nFace
	local zHand = xHand:Cross(yHand):GetNormalized()

	local qHandTgtW, qHandTgtX, qHandTgtY, qHandTgtZ = QuatFromBasis(xHand, yHand, zHand)
	local qHandOutW, qHandOutX, qHandOutY, qHandOutZ = QuatSLerp(
		qHandBaseW, qHandBaseX, qHandBaseY, qHandBaseZ,
		qHandTgtW, qHandTgtX, qHandTgtY, qHandTgtZ,
		w
	)

	-- Closed-form local-X swing-twist decomposition (zero candy-wrapper, zero gimbal flip)
	-- Account for ValveBiped's +90 deg local-X bind roll from L_Forearm to L_Hand
	local qHandZeroW, qHandZeroX, qHandZeroY, qHandZeroZ = QuatMul(
		qFore0W, qFore0X, qFore0Y, qFore0Z,
		INV_SQRT2, INV_SQRT2, 0.0, 0.0
	)
	local ihw, ihx, ihy, ihz = QuatConj(qHandZeroW, qHandZeroX, qHandZeroY, qHandZeroZ)
	local qRelW, qRelX = QuatMul(ihw, ihx, ihy, ihz, qHandTgtW, qHandTgtX, qHandTgtY, qHandTgtZ)
	if qRelW < 0 then
		qRelW = -qRelW
		qRelX = -qRelX
	end
	local twistRad = math_Clamp(2.0 * math_atan2(qRelX, qRelW), -MAX_TWIST_RAD, MAX_TWIST_RAD)

	local wFore, wUlna, wWrist
	if lUlna and lWrist then
		wFore, wUlna, wWrist = 0.15, 0.55, 0.92
	elseif lWrist then
		wFore, wUlna, wWrist = 0.25, nil, 0.85
	elseif lUlna then
		wFore, wUlna, wWrist = 0.25, 0.70, nil
	else
		wFore, wUlna, wWrist = 0.50, nil, nil
	end

	local qTwFW, qTwFX, qTwFY, qTwFZ = QuatFromAxisAngle(x2.x, x2.y, x2.z, twistRad * wFore)
	local qForeTgtW, qForeTgtX, qForeTgtY, qForeTgtZ = QuatMul(qTwFW, qTwFX, qTwFY, qTwFZ, qFore0W, qFore0X, qFore0Y, qFore0Z)

	-- Minimal-arc alignment of base quaternions onto solved directions for seamless entry/exit
	local x1Base = upperMat:GetForward():GetNormalized()
	local qAl1W, qAl1X, qAl1Y, qAl1Z = QuatFromTo(x1Base.x, x1Base.y, x1Base.z, x1.x, x1.y, x1.z)
	local qUpperAlW, qUpperAlX, qUpperAlY, qUpperAlZ = QuatMul(qAl1W, qAl1X, qAl1Y, qAl1Z, qUpperBaseW, qUpperBaseX, qUpperBaseY, qUpperBaseZ)
	local qUpperOutW, qUpperOutX, qUpperOutY, qUpperOutZ = QuatSLerp(
		qUpperAlW, qUpperAlX, qUpperAlY, qUpperAlZ,
		qUpper0W, qUpper0X, qUpper0Y, qUpper0Z,
		w
	)

	local x2Base = foreMat:GetForward():GetNormalized()
	local qAl2W, qAl2X, qAl2Y, qAl2Z = QuatFromTo(x2Base.x, x2Base.y, x2Base.z, x2.x, x2.y, x2.z)
	local qForeAlW, qForeAlX, qForeAlY, qForeAlZ = QuatMul(qAl2W, qAl2X, qAl2Y, qAl2Z, qForeBaseW, qForeBaseX, qForeBaseY, qForeBaseZ)
	local qForeOutW, qForeOutX, qForeOutY, qForeOutZ = QuatSLerp(
		qForeAlW, qForeAlX, qForeAlY, qForeAlZ,
		qForeTgtW, qForeTgtX, qForeTgtY, qForeTgtZ,
		w
	)

	-- Hierarchy-safe bone application
	WriteQuatMatrix(upperMat, qUpperOutW, qUpperOutX, qUpperOutY, qUpperOutZ, S.x, S.y, S.z, uSx, uSy, uSz)
	hg.bone_apply_matrix(ent, lUpper, upperMat, lFore, pass)

	WriteQuatMatrix(foreMat, qForeOutW, qForeOutX, qForeOutY, qForeOutZ, E.x, E.y, E.z, fSx, fSy, fSz)
	hg.bone_apply_matrix(ent, lFore, foreMat, lHand, pass)

	local ulnaMatOut = (lUlna and wUlna) and ApplyTwistHelperBone(
		ent, lUlna, ulnaBaseState, x2, twistRad * wUlna,
		qFore0W, qFore0X, qFore0Y, qFore0Z, qAl2W, qAl2X, qAl2Y, qAl2Z, fSx, fSy, fSz, w
	) or nil
	local wristMatOut = (lWrist and wWrist) and ApplyTwistHelperBone(
		ent, lWrist, wristBaseState, x2, twistRad * wWrist,
		qFore0W, qFore0X, qFore0Y, qFore0Z, qAl2W, qAl2X, qAl2Y, qAl2Z, fSx, fSy, fSz, w
	) or nil

	WriteQuatMatrix(handMat, qHandOutW, qHandOutX, qHandOutY, qHandOutZ, pBlend.x, pBlend.y, pBlend.z, hSx, hSy, hSz)
	hg.bone_apply_matrix(ent, lHand, handMat, nil, pass)

	local mirrorPly = IsValid(ply.OldRagdoll) and ent ~= ply
	if mirrorPly then
		hg.bone_apply_matrix(ply, lUpper, upperMat, lFore, pass)
		hg.bone_apply_matrix(ply, lFore, foreMat, lHand, pass)
		if lUlna and ulnaMatOut then ply:SetBoneMatrix(lUlna, ulnaMatOut) end
		if lWrist and wristMatOut then ply:SetBoneMatrix(lWrist, wristMatOut) end
		hg.bone_apply_matrix(ply, lHand, handMat, nil, pass)
	end

	-- Same-model idle_all_01 topological parent-local finger SLERP
	ApplyFingerSlerp(ent, ply, poseCache, lHand, handMat, w, mirrorPly)

	if isMainPass then
		wristWorldPos:SetUnpacked(pBlend.x, pBlend.y, pBlend.z)
		TI._wristWorldPos = wristWorldPos
		TI._wristPosTime = CurTime()
	end
end

-- ============================================================================
-- Subtle 1P Camera Glance (Covers Both Weapon & Non-Weapon Cameras)
-- ============================================================================
local lastCamGlanceFrame = -1

local function ApplyInspectCameraGlance(ply, view)
	if not view or not view.angles then return end
	if ply ~= LocalPlayer() then return end
	if watchAlpha <= 0.01 or armWeight <= 0.01 then return end

	local fn = FrameNumber()
	if lastCamGlanceFrame == fn then return end
	if IsValid(ply.FakeRagdoll) then return end
	if GetViewEntity() ~= ply then return end

	if not cv_thirdperson then cv_thirdperson = GetConVar("hg_thirdperson") end
	if not cv_gopro then cv_gopro = GetConVar("hg_gopro") end
	if (cv_thirdperson and cv_thirdperson:GetBool()) or (cv_gopro and cv_gopro:GetBool()) then return end

	lastCamGlanceFrame = fn

	local org = ply.organism or {}
	local pain = tonumber(org.pain) or 0
	local blood = tonumber(org.blood) or 5000
	local ease = math.ease.OutQuad(watchAlpha) * math.ease.InOutQuad(armWeight)

	local swayP = math_sin(breathPhase * 2.0) * 0.35 * ease
	local swayR = math_cos(breathPhase * 1.15) * 0.32 * ease
	local tremor = 0
	if pain > 35 or blood < 3600 then
		local tAmt = math_Clamp((pain - 35) / 80, 0, 0.35) + math_Clamp((3600 - blood) / 2200, 0, 0.35)
		tremor = math_sin(CurTime() * 19.0) * 0.25 * tAmt * ease
	end

	view.angles.p = view.angles.p + 2.0 * ease + swayP + tremor
	view.angles.r = view.angles.r + swayR - tremor * 0.6
end

hook.Add("PostHGCalcView", "ICity_BodyInspect_Cam", ApplyInspectCameraGlance)
hook.Add("PostPostHGCalcView", "ICity_BodyInspect_CamFallback", ApplyInspectCameraGlance)

-- ============================================================================
-- HUD Rendering
-- ============================================================================
local function DrawVignette(alpha, theme)
	local w, h = cachedScrW, cachedScrH
	local edge = math_floor(math_min(w, h) * 0.22)
	local a = math_floor(88 * alpha)
	surface_SetDrawColor(theme.bg.r, theme.bg.g, theme.bg.b, a)
	if MAT_GRAD_L and not MAT_GRAD_L:IsError() then
		surface_SetMaterial(MAT_GRAD_L)
		surface_DrawTexturedRect(0, 0, edge, h)
	end
	if MAT_GRAD_R and not MAT_GRAD_R:IsError() then
		surface_SetMaterial(MAT_GRAD_R)
		surface_DrawTexturedRect(w - edge, 0, edge, h)
	end
	if MAT_GRAD_U and not MAT_GRAD_U:IsError() then
		surface_SetMaterial(MAT_GRAD_U)
		surface_DrawTexturedRect(0, 0, w, edge * 0.75)
	end
	if MAT_GRAD_D and not MAT_GRAD_D:IsError() then
		surface_SetMaterial(MAT_GRAD_D)
		surface_DrawTexturedRect(0, h - edge * 0.75, w, edge * 0.75)
	end
end

hook.Add("HUDPaint", "ICity_BodyInspect_HUD", function()
	if watchAlpha <= 0.005 and lookDownAlpha <= 0.005 then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if ply.organism and ply.organism.otrub then return end
	if IsValid(ply.FakeRagdoll) then return end
	if GetViewEntity() ~= ply then return end

	local theme = GetTheme()
	local scrW, scrH = cachedScrW, cachedScrH
	local ft = math_min(FrameTime(), 0.1)

	-- ------------------------------------------------------------------------
	-- WATCH / PULSE CARD (Drops cleanly to exact 0 when looking down)
	-- ------------------------------------------------------------------------
	if watchAlpha > 0.005 then
		local org = ply.organism or {}
		local alpha = watchAlpha
		local ease = math.ease.OutExpo(alpha)

		DrawVignette(alpha, theme)

		local _, pulseTxt, pulseCol, isWeak = GetZCityPulseDiag(org)
		local bloodTxt, bloodCol = GetZCityBloodDiag(ply, org)
		local tempTxt, tempCol = GetZCityTempDiag(org)

		local r1 = diagRows[1]
		r1.label = L("ti.diag_pulse")
		r1.val = pulseTxt
		r1.col = pulseCol

		local r2 = diagRows[2]
		r2.label = L("ti.diag_blood")
		r2.val = bloodTxt
		r2.col = bloodCol

		local r3 = diagRows[3]
		r3.label = L("ti.diag_temp")
		r3.val = tempTxt
		r3.col = tempCol

		local nowSec = os.time()
		if nowSec ~= cachedDateSec then
			cachedDateSec = nowSec
			cachedClockStr = os.date("%H:%M:%S", nowSec)
			cachedDateStr = os.date("%Y.%m.%d", nowSec)
		end

		local watchTitle = L("ti.watch_title")
		local dirName, azDeg = GetCompassDir(ply:EyeAngles().y)
		local compassStr = string.format("%03d° %s", azDeg, dirName)

		-- Dynamic width so EN / ZH-CN / RU never collide at 720p or 1080p
		local pad = S(12)
		surface_SetFont("TI_Micro")
		local headerW = surface_GetTextSize(watchTitle) + S(20) + surface_GetTextSize(compassStr)
		surface_SetFont("TI_Watch")
		local clockW = surface_GetTextSize(cachedClockStr)
		surface_SetFont("TI_Micro")
		local dateW = surface_GetTextSize(cachedDateStr)
		local maxRowW = math_max(headerW, clockW + S(16) + dateW)

		for i = 1, 3 do
			local r = diagRows[i]
			surface_SetFont("TI_Micro")
			local lblW = surface_GetTextSize(r.label)
			surface_SetFont("TI_Sub")
			local valW = surface_GetTextSize(r.val)
			local totalRowW = S(9) + lblW + S(22) + valW
			if totalRowW > maxRowW then
				maxRowW = totalRowW
			end
		end

		local lw = math_Clamp(math_max(S(280), maxRowW + pad * 2 + S(12)), S(240), math_floor(scrW * 0.44))
		local lh = cv_ecg:GetBool() and S(198) or S(138)

		local targetLX = S(36) - (1 - ease) * S(32)
		local targetLY = scrH - lh - S(62)
		local wristScreenX, wristScreenY = nil, nil
		if armWeight > 0.15 and TI._wristWorldPos and (CurTime() - (TI._wristPosTime or 0)) < 0.15 then
			local sp = TI._wristWorldPos:ToScreen()
			if sp and sp.visible then
				wristScreenX, wristScreenY = sp.x, sp.y
				targetLX = math_Clamp(sp.x - lw * 0.65, S(24), math_max(S(24), scrW * 0.42 - lw * 0.25))
				targetLY = math_Clamp(sp.y + S(14), S(76), math_max(S(76), scrH - lh - S(52)))
			end
		end

		if not smoothWristX then
			smoothWristX, smoothWristY = targetLX, targetLY
		else
			local lf = math_Clamp(ft * 9.0, 0, 1)
			smoothWristX = Lerp(lf, smoothWristX, targetLX)
			smoothWristY = Lerp(lf, smoothWristY, targetLY)
		end

		local lx = math_floor(smoothWristX + 0.5)
		local ly = math_floor(smoothWristY + 0.5)

		if wristScreenX and wristScreenY then
			local linkA = alpha * armWeight
			if linkA > 0.05 then
				local ax = math_Clamp(wristScreenX, lx + S(18), lx + lw - S(18))
				local ay = ly
				surface_SetDrawColor(theme.watch.r, theme.watch.g, theme.watch.b, math_floor(135 * linkA))
				surface_DrawLine(wristScreenX, wristScreenY, ax, ay)
				surface_DrawRect(wristScreenX - 2, wristScreenY - 2, 4, 4)
			end
		end

		DrawTacticalCard(lx, ly, lw, lh, alpha, theme, theme.watch)

		draw_SimpleText(watchTitle, "TI_Micro", lx + pad, ly + S(10), SetScratchCol(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw_SimpleText(compassStr, "TI_Micro", lx + lw - pad, ly + S(10), SetScratchCol(theme.watch, 235 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		draw_SimpleText(cachedClockStr, "TI_Watch", lx + pad, ly + S(27), SetScratchCol(theme.watch, 245 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw_SimpleText(cachedDateStr, "TI_Micro", lx + lw - pad, ly + S(36), SetScratchCol(theme.muted, 195 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		local curY = ly + S(58)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(55 * alpha))
		surface_DrawRect(lx + pad, curY, lw - pad * 2, 1)
		curY = curY + S(8)

		if cv_ecg:GetBool() then
			local ew = lw - pad * 2
			local eh = S(48)
			local ex = lx + pad
			local ey = curY
			local midY = ey + eh * 0.62

			surface_SetDrawColor(0, 0, 0, math_floor(95 * alpha))
			surface_DrawRect(ex, ey, ew, eh)
			surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(45 * alpha))
			surface_DrawOutlinedRect(ex, ey, ew, eh, 1)

			surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(28 * alpha))
			surface_DrawLine(ex, midY, ex + ew, midY)
			for g = 1, 3 do
				local gx = ex + ew * (g / 4)
				surface_DrawLine(gx, ey, gx, ey + eh)
			end

			local lineCol = isWeak and COL_CRIT or theme.bpm
			local dx = ew / (ECG_SAMPLES - 1)
			local prevX, prevY

			for i = 0, ECG_SAMPLES - 1 do
				local idx = ((ecgWriteIdx + i - 1) % ECG_SAMPLES) + 1
				local sample = ecgHistory[idx] or 0
				local px = ex + i * dx
				local py = math_Clamp(midY - sample * (eh * 0.50), ey + 2, ey + eh - 2)
				if prevX then
					local fade = math_Clamp((i / ECG_SAMPLES) ^ 0.9, 0.12, 1.0)
					surface_SetDrawColor(lineCol.r, lineCol.g, lineCol.b, math_floor(245 * alpha * fade))
					surface_DrawLine(prevX, prevY, px, py)
				end
				prevX, prevY = px, py
			end

			if prevX and prevY then
				surface_SetDrawColor(lineCol.r, lineCol.g, lineCol.b, math_floor(255 * alpha))
				surface_DrawRect(prevX - 1, prevY - 1, 3, 3)
			end

			curY = curY + eh + S(8)
		end

		local rowStep = S(22)
		for i = 1, 3 do
			local r = diagRows[i]
			surface_SetDrawColor(r.col.r, r.col.g, r.col.b, math_floor(235 * alpha))
			surface_DrawRect(lx + pad, curY + S(2), S(3), S(14))

			draw_SimpleText(r.label, "TI_Micro", lx + pad + S(9), curY + S(9), SetScratchCol(theme.muted, 225 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw_SimpleText(r.val, "TI_Sub", lx + lw - pad, curY + S(9), SetScratchCol(r.col, 245 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

			curY = curY + rowStep
		end

		if inspectToggle then
			draw_SimpleText(L("ti.hint_close"), "TI_Micro", scrW * 0.5, scrH - S(26), SetScratchCol(theme.muted, 175 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	else
		smoothWristX, smoothWristY = nil, nil
	end

	-- ------------------------------------------------------------------------
	-- CHEST RIG RESERVE AMMO CARD (Lower-left dock, clear of weapon & arms)
	-- ------------------------------------------------------------------------
	local activeWep = ply:GetActiveWeapon()
	local magHudActive = (FrameNumber() - (TI._lastMagHudFrame or -10)) <= 1
	if lookDownAlpha > 0.005 and not magHudActive and IsValid(lastChestWep) and lastChestWep == activeWep then
		local chestHeader = L("ti.chest_title")
		local d = ComputeMagCardData(lastChestWep, chestHeader)
		local cw, ch = d.cardW, d.cardH

		local targetCX = S(36)
		local targetCY = scrH - ch - S(58)

		if TI._chestWorldPos and (CurTime() - (TI._chestPosTime or 0)) < 0.2 then
			local sp = TI._chestWorldPos:ToScreen()
			if sp and sp.visible then
				local px = math_Clamp((sp.x - scrW * 0.5) * 0.14, -S(20), S(20))
				local py = math_Clamp((sp.y - scrH * 0.65) * 0.14, -S(18), S(18))
				targetCX = targetCX + px
				targetCY = targetCY + py
			end
		end

		local maxDockX = math_max(S(24), math_floor(scrW * 0.36) - cw)
		targetCX = math_Clamp(targetCX, S(24), maxDockX)
		targetCY = math_Clamp(targetCY, math_floor(scrH * 0.52), scrH - ch - S(40))

		if not smoothChestX then
			smoothChestX, smoothChestY = targetCX, targetCY
		else
			local lf = math_Clamp(ft * 9.0, 0, 1)
			smoothChestX = Lerp(lf, smoothChestX, targetCX)
			smoothChestY = Lerp(lf, smoothChestY, targetCY)
		end

		DrawTacticalMagCard(lastChestWep, math_floor(smoothChestX + 0.5), math_floor(smoothChestY + 0.5), lookDownAlpha, 1.0, theme, chestHeader, d)
	else
		smoothChestX, smoothChestY = nil, nil
	end
end)
