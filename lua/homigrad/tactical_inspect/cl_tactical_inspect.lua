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

-- ============================================================================
-- Helpers & Localization
-- ============================================================================
local math_Clamp = math.Clamp
local math_floor = math.floor
local math_ceil = math.ceil
local math_min = math.min
local math_max = math.max
local math_sin = math.sin
local math_cos = math.cos
local math_exp = math.exp
local math_abs = math.abs
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect
local surface_DrawOutlinedRect = surface.DrawOutlinedRect
local surface_DrawLine = surface.DrawLine
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect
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

local function S(n)
	return math_max(1, math_floor(n * (ScrH() / 1080) + 0.5))
end

-- ============================================================================
-- Themes (6 palettes matching reference tactical aesthetic)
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

local COL_OK   = Color(162, 214, 148)
local COL_WARN = Color(232, 186, 98)
local COL_CRIT = Color(228, 92, 82)
local COL_INFO = Color(152, 200, 228)

local function GetTheme()
	local idx = math_Clamp(cv_theme:GetInt(), 0, 5)
	return THEMES[idx] or THEMES[0]
end

local function ColAlpha(col, a)
	return Color(col.r, col.g, col.b, math_Clamp(math_floor(a + 0.5), 0, 255))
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
	local fam = GetFontFamily()
	surface.CreateFont("TI_Title", { font = fam, size = math_max(15, S(19)), weight = 700, antialias = true, extended = true })
	surface.CreateFont("TI_Main",  { font = fam, size = math_max(16, S(21)), weight = 700, antialias = true, extended = true })
	surface.CreateFont("TI_Sub",   { font = fam, size = math_max(13, S(16)), weight = 600, antialias = true, extended = true })
	surface.CreateFont("TI_Micro", { font = fam, size = math_max(11, S(13)), weight = 500, antialias = true, extended = true })
	surface.CreateFont("TI_Watch", { font = fam, size = math_max(20, S(26)), weight = 700, antialias = true, extended = true })
end

CreateTIFonts()
hook.Add("OnScreenSizeChanged", "ICity_TI_Fonts", CreateTIFonts)
hook.Add("HG_FontChanged", "ICity_TI_Fonts", CreateTIFonts)

-- ============================================================================
-- Shared Materials & Frosted Tactical Card
-- ============================================================================
local MAT_BLUR   = Material("pp/blurscreen")
local MAT_GRAD_L = Material("vgui/gradient-l")
local MAT_GRAD_R = Material("vgui/gradient-r")
local MAT_GRAD_U = Material("vgui/gradient-u")
local MAT_GRAD_D = Material("vgui/gradient-d")

local lastBlurFrame = -1

local function DrawTacticalCard(x, y, w, h, alpha, theme, accentCol)
	alpha = math_Clamp(alpha or 0, 0, 1)
	if alpha <= 0.01 then return end

	local potato = cv_potatopc and cv_potatopc:GetBool()
	if not potato and MAT_BLUR and not MAT_BLUR:IsError() then
		local fn = FrameNumber()
		if lastBlurFrame ~= fn then
			lastBlurFrame = fn
			render.UpdateScreenEffectTexture()
		end
		MAT_BLUR:SetFloat("$blur", 3.2 * alpha)
		MAT_BLUR:Recompute()

		local sx, sy = x, y
		local ex, ey = x + w, y + h
		render.SetScissorRect(sx, sy, ex, ey, true)
		surface_SetDrawColor(255, 255, 255, math_floor(215 * alpha))
		surface_SetMaterial(MAT_BLUR)
		surface_DrawTexturedRect(0, 0, ScrW(), ScrH())
		render.SetScissorRect(0, 0, 0, 0, false)
	end

	-- Base frosted fill
	local bg = theme.bg
	surface_SetDrawColor(bg.r, bg.g, bg.b, math_floor(188 * alpha))
	surface_DrawRect(x, y, w, h)

	-- Subtle top sheen bar
	local acc = accentCol or theme.text
	surface_SetDrawColor(acc.r, acc.g, acc.b, math_floor(22 * alpha))
	surface_DrawRect(x, y, w, S(2))

	-- Inner hairline frame
	surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(48 * alpha))
	surface_DrawOutlinedRect(x, y, w, h, 1)

	-- Corner tactical brackets
	local blen = math_max(6, S(10))
	local bt = math_max(1, S(2))
	surface_SetDrawColor(acc.r, acc.g, acc.b, math_floor(210 * alpha))
	-- Top-left
	surface_DrawRect(x, y, blen, bt)
	surface_DrawRect(x, y, bt, blen)
	-- Top-right
	surface_DrawRect(x + w - blen, y, blen, bt)
	surface_DrawRect(x + w - bt, y, bt, blen)
	-- Bottom-left
	surface_DrawRect(x, y + h - bt, blen, bt)
	surface_DrawRect(x, y + h - blen, bt, blen)
	-- Bottom-right
	surface_DrawRect(x + w - blen, y + h - bt, blen, bt)
	surface_DrawRect(x + w - bt, y + h - blen, bt, blen)
end

-- ============================================================================
-- PART A: Tactical Magazine Check HUD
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

local function DrawTacticalMagCard(wep, x, y, alpha, longMul, theme, headerOverride)
	if not IsValid(wep) then return end
	local owner = wep:GetOwner()
	if not IsValid(owner) then return end

	local rawMax = math_max(0, wep:GetMaxClip1() or 0)
	local clip = math_max(0, wep:Clip1() or 0)
	local ammo = math_max(0, owner:GetAmmoCount(wep:GetPrimaryAmmoType()) or 0)
	local isLoose = wep.AnimInsert and true or false
	local closedBolt = (not wep.OpenBolt) and (not isLoose)
	local chambered = closedBolt and (clip > 0)

	local magRounds = clip
	if closedBolt and rawMax > 0 and clip > rawMax then
		magRounds = rawMax
	end
	local ratio = rawMax > 0 and math_Clamp(magRounds / rawMax, 0, 1) or (clip > 0 and 1 or 0)

	local fillText, fillFlag = GetMagFillLabel(ratio, clip, rawMax)
	local statusCol = theme.text
	if fillFlag == "half" then
		statusCol = theme.half
	elseif istable(fillFlag) then
		statusCol = fillFlag
	end

	local rawAmmo = wep.Primary and wep.Primary.Ammo
	local dispAmmo = (rawAmmo and hg and hg.Lang and hg.Lang.GetItemName(rawAmmo)) or rawAmmo or ""
	local fmLabel = GetWeaponFireModeLabel(wep)
	local subLine = dispAmmo
	if fmLabel ~= "" then
		subLine = (subLine ~= "") and (subLine .. "  ·  " .. fmLabel) or fmLabel
	end

	local hasHeader = isstring(headerOverride) and headerOverride ~= ""
	local cardW = S(276)
	local cardH = hasHeader and S(138) or S(118)
	local pad = S(12)

	DrawTacticalCard(x, y, cardW, cardH, alpha * (0.88 + 0.12 * longMul), theme, statusCol)

	local tx = x + pad
	local ty = y + S(10)

	if hasHeader then
		draw_SimpleText(headerOverride, "TI_Micro", tx, ty, ColAlpha(theme.muted, 232 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		ty = ty + S(16)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(52 * alpha))
		surface_DrawRect(tx, ty, cardW - pad * 2, 1)
		ty = ty + S(5)
	end

	-- Row 1: Fuzzy fill state + optional +1 chamber tag
	draw_SimpleText(fillText, "TI_Main", tx + 1, ty + 1, Color(0, 0, 0, math_floor(165 * alpha)), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw_SimpleText(fillText, "TI_Main", tx, ty, ColAlpha(statusCol, 242 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	if chambered then
		local chText = L("ti.chamber_plus_one")
		surface.SetFont("TI_Micro")
		local cw, ch = surface.GetTextSize(chText)
		local bx = x + cardW - pad - cw - S(8)
		local by = ty + S(2)
		surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(28 * alpha))
		surface_DrawRect(bx, by, cw + S(8), ch + S(4))
		surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(120 * alpha))
		surface_DrawOutlinedRect(bx, by, cw + S(8), ch + S(4), 1)
		draw_SimpleText(chText, "TI_Micro", bx + (cw + S(8)) * 0.5, by + (ch + S(4)) * 0.5, ColAlpha(theme.text, 235 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- Row 2: Caliber & Firemode
	ty = ty + S(26)
	if subLine ~= "" then
		draw_SimpleText(subLine, "TI_Micro", tx, ty, ColAlpha(theme.muted, 225 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	-- Row 3: 5-segment active mag bar
	ty = ty + S(20)
	local barW = cardW - pad * 2
	local segCount = 5
	local segGap = S(4)
	local segW = (barW - segGap * (segCount - 1)) / segCount
	local segH = S(8)
	local filledExact = ratio * segCount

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

	-- Row 4: Reserve magazines or loose shells
	ty = ty + segH + S(12)
	local summaryText = ""

	if isLoose then
		local shellW = S(7)
		local shellH = S(16)
		local drawn = math_min(ammo, 8)
		for i = 1, drawn do
			local ix = tx + (i - 1) * (shellW + S(4))
			surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(210 * alpha))
			surface_DrawRect(ix, ty + S(3), shellW, shellH - S(3))
			surface_SetDrawColor(theme.half.r, theme.half.g, theme.half.b, math_floor(235 * alpha))
			surface_DrawRect(ix, ty + shellH - S(3), shellW, S(3))
		end
		if ammo > 8 then
			draw_SimpleText("+" .. (ammo - 8), "TI_Micro", tx + drawn * (shellW + S(4)) + S(4), ty + shellH * 0.5, ColAlpha(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		summaryText = ammo > 0 and L("ti.shells_count", ammo) or L("ti.reserve_none")
	else
		local cap = math_max(1, rawMax)
		local fullMags = math_floor(ammo / cap)
		local rem = ammo % cap
		local partialFrac = rem > 0 and (rem / cap) or 0
		local totalMags = fullMags + (rem > 0 and 1 or 0)

		local magW = S(10)
		local magH = S(18)
		local magGap = S(4)
		local maxDraw = 8
		local drawn = math_min(totalMags, maxDraw)

		for i = 1, drawn do
			local ix = tx + (i - 1) * (magW + magGap)
			local isPartial = (i > fullMags)
			local f = isPartial and partialFrac or 1
			local fillCol = isPartial and theme.half or theme.text

			surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(36 * alpha))
			surface_DrawRect(ix, ty, magW, magH)

			local fh = math_max(2, math_floor((magH - 2) * f + 0.5))
			surface_SetDrawColor(fillCol.r, fillCol.g, fillCol.b, math_floor(210 * alpha))
			surface_DrawRect(ix + 1, ty + magH - 1 - fh, magW - 2, fh)

			surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(95 * alpha))
			surface_DrawOutlinedRect(ix, ty, magW, magH, 1)
		end

		if totalMags > maxDraw then
			draw_SimpleText("+" .. (totalMags - maxDraw), "TI_Micro", tx + maxDraw * (magW + magGap) + S(3), ty + magH * 0.5, ColAlpha(theme.muted, 235 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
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

	draw_SimpleText(summaryText, "TI_Micro", x + cardW - pad, y + cardH - S(11), ColAlpha(ammo > 0 and theme.muted or COL_CRIT, 230 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
end

function TI.DrawMagHUD(wep, ammoLongCheck, lerpAmmoCheck)
	if not IsValid(wep) then return end
	local alpha = math_Clamp(lerpAmmoCheck or 0, 0, 1)
	if alpha <= 0.01 then return end

	TI._lastMagHudFrame = FrameNumber()

	local theme = GetTheme()
	local scrW, scrH = ScrW(), ScrH()
	local ease = math.ease.OutExpo(alpha)
	local longMul = math_Clamp(((ammoLongCheck or 0) - 2.0) / 3.0, 0, 1)

	local cardW = S(276)
	local cardH = S(118)
	local slideX = (1 - ease) * S(38)
	local x = scrW - cardW - S(28) + slideX
	local y = scrH - cardH - S(34)

	DrawTacticalMagCard(wep, x, y, alpha, longMul, theme, nil)
end

-- ============================================================================
-- PART B: Self-Pulse & Tactical Watch / Body Inspect
-- ============================================================================
local INSPECT_TIMEOUT = 10.0

local inspectHeld = false
local inspectToggle = false
local inspectUntil = 0
local inspectStartTime = 0
local waitMouseRelease = false
local inspectAlpha = 0
local ecgPhase = 0
local breathPhase = 0
local lastBeatTime = 0
local lookDownActive = false
local lookDownAlpha = 0
local smoothChestX, smoothChestY = nil, nil
local smoothWristX, smoothWristY = nil, nil

TI._chestWorldPos = nil
TI._chestPosTime = 0
TI._wristWorldPos = nil
TI._wristPosTime = 0
TI._camOrigin = nil
TI._camOriginTime = 0
TI._lastMagHudFrame = -1

local ECG_SAMPLES = 92
local ecgHistory = {}
for i = 1, ECG_SAMPLES do
	ecgHistory[i] = 0
end
local ecgWriteIdx = 1
local ecgAccum = 0

local function StartInspect(isToggle)
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if ply.organism and ply.organism.otrub then return end
	if IsValid(ply.FakeRagdoll) then return end

	if isToggle then
		inspectToggle = true
	else
		inspectHeld = true
	end
	inspectStartTime = CurTime()
	inspectUntil = CurTime() + INSPECT_TIMEOUT
	waitMouseRelease = input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT)
end

local function StopInspect()
	inspectHeld = false
	inspectToggle = false
	waitMouseRelease = false
end

local function IsInspectRequested()
	if not (inspectHeld or inspectToggle) then return false end
	if CurTime() > inspectUntil then
		StopInspect()
		return false
	end
	return true
end

concommand.Add("+hg_body_inspect", function()
	StartInspect(false)
end)

concommand.Add("-hg_body_inspect", function()
	inspectHeld = false
end)

concommand.Add("hg_body_inspect_toggle", function()
	if IsInspectRequested() then
		StopInspect()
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
				StopInspect()
			else
				StartInspect(true)
			end
		end,
		label
	}
end)

-- Realistic P-QRS-T waveform sampled over normalized cycle u in [0, 1)
local function SamplePQRS(u)
	-- Gaussian helpers for P, Q, R, S, T waves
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
	local keys = {
		[0] = "ti.dir_n",
		[1] = "ti.dir_ne",
		[2] = "ti.dir_e",
		[3] = "ti.dir_se",
		[4] = "ti.dir_s",
		[5] = "ti.dir_sw",
		[6] = "ti.dir_w",
		[7] = "ti.dir_nw"
	}
	return L(keys[idx] or "ti.dir_n"), math_floor(norm + 0.5)
end

local function GetZCityPulseDiag(org)
	local bpm = tonumber(org.heartbeat or org.pulse) or 0
	local blood = tonumber(org.blood) or 5000
	local shock = tonumber(org.shock) or 0
	local alive = (org.alive ~= false) and (bpm > 10)

	if not alive then
		return 0, L("ti.pulse_absent"), COL_CRIT, true
	end

	if bpm < 35 or blood < 2400 or shock > 1.2 then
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

local function GetZCityBloodDiag(org)
	local blood = tonumber(org.blood) or 5000
	local bleed = tonumber(org.bleed) or 0
	local arteria = IsFlagTrue(org.arteria)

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

hook.Add("Think", "ICity_TacticalInspect_Think", function()
	local ply = LocalPlayer()
	local valid = IsValid(ply) and ply:Alive() and not (ply.organism and ply.organism.otrub) and not IsValid(ply.FakeRagdoll)
	local requested = IsInspectRequested()

	if requested and valid then
		local mouseDown = (not vgui.CursorVisible()) and (input.IsMouseDown(MOUSE_LEFT) or input.IsMouseDown(MOUSE_RIGHT) or ply:KeyDown(IN_ATTACK) or ply:KeyDown(IN_ATTACK2))
		if waitMouseRelease then
			if not mouseDown then
				waitMouseRelease = false
			end
		elseif mouseDown then
			StopInspect()
			requested = false
		end
	elseif requested and not valid then
		StopInspect()
		requested = false
	end

	local ft = math_min(FrameTime(), 0.1)
	local target = requested and 1 or 0
	local speed = requested and 7.5 or 6.0
	inspectAlpha = Lerp(math_Clamp(ft * speed, 0, 1), inspectAlpha, target)

	if inspectAlpha <= 0.005 then
		inspectAlpha = 0
	end

	-- Evaluate passive Look-Down Chest Rig Reserve Ammo state
	if not cv_thirdperson then
		cv_thirdperson = GetConVar("hg_thirdperson")
	end
	local canLookDown = false
	if cv_lookdown:GetBool() and valid and not ply:InVehicle() and GetViewEntity() == ply and not (cv_thirdperson and cv_thirdperson:GetBool()) then
		local wep = ply:GetActiveWeapon()
		local hasClipWep = IsValid(wep) and ((ishgweapon and ishgweapon(wep)) or (wep.GetMaxClip1 and (wep:GetMaxClip1() or 0) > 0))
		if hasClipWep and not wep.reload and not (wep.IsZoom and wep:IsZoom()) then
			local pitch = ply:EyeAngles().p
			local enterP = (inspectAlpha > 0.25) and 42 or 50
			local exitP = (inspectAlpha > 0.25) and 36 or 43
			if lookDownActive then
				canLookDown = pitch >= exitP
			else
				canLookDown = pitch >= enterP
			end
		end
	end
	lookDownActive = canLookDown
	local ldTarget = lookDownActive and 1 or 0
	lookDownAlpha = Lerp(math_Clamp(ft * (lookDownActive and 8.0 or 6.5), 0, 1), lookDownAlpha, ldTarget)
	if lookDownAlpha <= 0.005 then
		lookDownAlpha = 0
	end

	if inspectAlpha <= 0 then
		return
	end

	local org = (IsValid(ply) and ply.organism) or {}
	local bpm, _, _, isWeak = GetZCityPulseDiag(org)
	local blood = tonumber(org.blood) or 5000
	local o2tbl = org.o2
	local o2val = istable(o2tbl) and (tonumber(o2tbl[1]) or 30) or 30
	local pain = tonumber(org.pain) or 0

	local breathRate = 1.15 + (o2val < 18 and 0.9 or 0) + (pain > 30 and 0.45 or 0)
	breathPhase = breathPhase + ft * breathRate

	-- Advance ECG waveform trace
	if bpm > 10 then
		ecgPhase = (ecgPhase + ft * (math_Clamp(bpm, 25, 220) / 60)) % 1
	end

	ecgAccum = ecgAccum + ft
	local step = 1 / 38
	if ecgAccum >= step then
		ecgAccum = ecgAccum - step
		local val = 0
		if bpm > 10 then
			local amp = isWeak and math_Clamp(blood / 3500, 0.22, 0.55) or 1.0
			val = SamplePQRS(ecgPhase) * amp
			if isWeak then
				val = val + (math.random() - 0.5) * 0.08
			end
		else
			val = (math.random() - 0.5) * 0.025
		end
		ecgHistory[ecgWriteIdx] = val
		ecgWriteIdx = (ecgWriteIdx % ECG_SAMPLES) + 1
	end

	-- Synced tactile heartbeat audio feedback when inspecting
	if inspectAlpha > 0.45 and bpm > 20 then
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

-- Native Left-Arm TPIK wrist raise & chest-rig glance
local vecZero = Vector(0, 0, 0)
local wristOffsetAng = Angle(-14, -52, -52)

local function GetModelEyePos(ent, ply)
	-- Never call ent:LookupAttachment / ent:GetAttachment inside RenderOverride/TPIK:
	-- it forces an engine SetupBones() rebuild that un-hides the local head/helmet
	-- and wipes weapon bone matrices.
	if TI._camOrigin and (CurTime() - (TI._camOriginTime or 0)) < 0.2 then
		return TI._camOrigin
	end
	local headIdx = hg.LookupBoneCached and hg.LookupBoneCached(ent, "ValveBiped.Bip01_Head1")
	local headMat = headIdx and ent:GetBoneMatrix(headIdx)
	if headMat then
		return headMat:GetTranslation() + Vector(0, 0, 3.0)
	end
	return ply:EyePos()
end

local function GetModelArmLengths(ent)
	local lUpper = hg.LookupBoneCached and hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_UpperArm")
	local lFore = hg.LookupBoneCached and hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Forearm")
	local lHand = hg.LookupBoneCached and hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Hand")
	-- BoneLength(boneID) measures distance from boneID to its PARENT bone.
	local upperLen = lFore and ent:BoneLength(lFore) or 0
	local foreLen = lHand and ent:BoneLength(lHand) or 0
	if not upperLen or upperLen <= 0.5 then upperLen = 12 end
	if not foreLen or foreLen <= 0.5 then foreLen = upperLen end
	local totalLen = upperLen + foreLen
	local armScale = math_Clamp(totalLen / 24.0, 0.55, 1.25)
	return lUpper, lFore, upperLen, foreLen, totalLen, armScale
end

local function CanPlayInspectAnim(ply)
	if not cv_anim:GetBool() then return false end
	if not IsValid(ply) or not ply:Alive() then return false end
	if ply:GetNetVar("handcuffed") then return false end
	if IsValid(ply.FakeRagdoll) then return false end
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) then
		if wep.reload then return false end
		if wep.IsZoom and wep:IsZoom() then return false end
	end
	return true
end

function TI.ApplyLeftArmIK(ent, ply, wpn, pass)
	if ply ~= LocalPlayer() then return end
	if not IsValid(ent) or not ply:Alive() then return end
	if IsValid(ply.FakeRagdoll) then return end

	local isMainPass = not (hg and hg.NVG and hg.NVG._renderPass == "unaided")

	-- Cache real 3D torso anchor for chest reserve ammo HUD
	if isMainPass then
		local spineIdx = hg.LookupBoneCached and (hg.LookupBoneCached(ent, "ValveBiped.Bip01_Spine2") or hg.LookupBoneCached(ent, "ValveBiped.Bip01_Spine4"))
		local spineMat = spineIdx and ent:GetBoneMatrix(spineIdx)
		if spineMat then
			TI._chestWorldPos = spineMat:GetTranslation() + spineMat:GetAngles():Forward() * 4
		else
			TI._chestWorldPos = ply:GetPos() + Vector(0, 0, 46)
		end
		TI._chestPosTime = CurTime()
	end

	if inspectAlpha <= 0.01 then return end
	if not CanPlayInspectAnim(ply) then return end
	if ply.zmanipstart then return end
	if hg and hg.CanUseLeftHand and not hg.CanUseLeftHand(ply) then return end
	if not (hg and hg.LookupBoneCached and hg.bone_apply_matrix) then return end

	local lh = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Hand")
	local lhmat = lh and ent:GetBoneMatrix(lh)
	if not lhmat then return end

	local lUpper, _, _, _, totalLen, armScale = GetModelArmLengths(ent)

	local org = ply.organism or {}
	local pain = tonumber(org.pain) or 0
	local blood = tonumber(org.blood) or 5000

	local eyePos = GetModelEyePos(ent, ply)
	local rawEyeAng = ply:EyeAngles()
	local clampedP = math_Clamp(rawEyeAng.p, -45, 38)
	local armAng = Angle(clampedP, rawEyeAng.y, rawEyeAng.r * 0.35)
	local fwd, right, up = armAng:Forward(), armAng:Right(), armAng:Up()

	local swayX = math_cos(breathPhase * 1.15) * 0.18 * armScale
	local swayZ = math_sin(breathPhase * 2.0) * 0.28 * armScale
	if pain > 35 or blood < 3600 then
		local tAmt = math_Clamp((pain - 35) / 80, 0, 0.35) + math_Clamp((3600 - blood) / 2200, 0, 0.35)
		local tr = math_sin(CurTime() * 19.0) * 0.28 * tAmt * armScale
		swayX = swayX + tr
		swayZ = swayZ + tr * 0.65
	end

	local wristTargetPos = eyePos + fwd * (13.2 * armScale) - right * (6.6 * armScale) - up * (4.8 * armScale) + right * swayX + up * swayZ
	local _, wristTargetAng = LocalToWorld(vecZero, wristOffsetAng, wristTargetPos, armAng)

	local targetPos = wristTargetPos
	local targetAng = wristTargetAng

	-- Blend left hand gently toward chest rig when glancing down while inspecting
	local chestBlend = math_Clamp((rawEyeAng.p - 40) / 18, 0, 1)
	if chestBlend > 0.01 then
		local flatAng = Angle(0, rawEyeAng.y, 0)
		local flatFwd, flatRight = flatAng:Forward(), flatAng:Right()
		local chestRef = TI._chestWorldPos or (ply:GetPos() + Vector(0, 0, 46))
		local chestTargetPos = chestRef + flatFwd * (9.0 * armScale) - flatRight * (3.8 * armScale) + Vector(0, 0, 1.5 * armScale)
		local _, chestTargetAng = LocalToWorld(vecZero, Angle(-12, -32, 96), chestTargetPos, flatAng)
		targetPos = LerpVector(chestBlend, wristTargetPos, chestTargetPos)
		targetAng = LerpAngle(chestBlend, wristTargetAng, chestTargetAng)
	end

	-- Clamp reach to real shoulder distance so short/anime PMs never raise arms into the sky
	local shoulderMat = lUpper and ent:GetBoneMatrix(lUpper)
	if shoulderMat then
		local shoulderPos = shoulderMat:GetTranslation()
		local toTarget = targetPos - shoulderPos
		local dist = toTarget:Length()
		local maxReach = totalLen * 0.86
		local minReach = totalLen * 0.36
		if dist > 0.001 then
			if dist > maxReach then
				targetPos = shoulderPos + (toTarget / dist) * maxReach
			elseif dist < minReach then
				targetPos = shoulderPos + (toTarget / dist) * minReach
			end
		end
	end

	local ease = math.ease.InOutSine(inspectAlpha)
	local finalPos = LerpVector(ease, lhmat:GetTranslation(), targetPos)
	local finalAng = LerpAngle(ease, lhmat:GetAngles(), targetAng)

	lhmat:SetTranslation(finalPos)
	lhmat:SetAngles(finalAng)
	hg.bone_apply_matrix(ent, lh, lhmat, nil, pass)

	ply.lhold = nil
	ply._hgBodyInspectLHIK = true
	if IsValid(wpn) then
		wpn.lhandik = true
	end

	if isMainPass then
		ply.lerp_lh = math_max(ply.lerp_lh or 0, ease)
		TI._wristWorldPos = finalPos
		TI._wristPosTime = CurTime()
	end
end

hook.Add("IKPoleLeftArm", "ICity_BodyInspect_LPole", function(ply, ent, pos, segments)
	if ply ~= LocalPlayer() then return end
	if not ply._hgBodyInspectLHIK or inspectAlpha <= 0.05 then return end
	if not segments or not segments[1] or not segments[1].Pos then return end

	local armScale = 1.0
	if IsValid(ent) then
		local _, _, _, _, _, sc = GetModelArmLengths(ent)
		armScale = sc
	end

	local rawEyeAng = ply:EyeAngles()
	local armAng = Angle(math_Clamp(rawEyeAng.p, -45, 38), rawEyeAng.y, rawEyeAng.r * 0.35)
	local desiredPole = segments[1].Pos - armAng:Right() * (18 * armScale) - armAng:Up() * (19 * armScale) + armAng:Forward() * (6 * armScale)
	local ease = math.ease.InOutSine(inspectAlpha)
	return LerpVector(ease, pos, desiredPole)
end)

-- Relax all 5 left-hand fingers into an open palm after DoTPIK solves L_Hand
local OPEN_FINGER_FANS = { 5, 1, -3, -8 }
local THUMB_BASE_ANG = Angle(-34, -22, 42)
local THUMB_MID_ANG  = Angle(-26, -12, 36)
local THUMB_TIP_ANG  = Angle(-20, -6, 30)

local function ApplyOpenFingerChain(ent, lhAng, name0, name1, name2, ang0Local, ang1Local, ang2Local, ease)
	local b0 = hg.LookupBoneCached(ent, name0)
	local b1 = hg.LookupBoneCached(ent, name1)
	local b2 = hg.LookupBoneCached(ent, name2)
	if not b0 or not b1 or not b2 then return end

	local m0 = ent:GetBoneMatrix(b0)
	local m1 = ent:GetBoneMatrix(b1)
	local m2 = ent:GetBoneMatrix(b2)
	if not m0 or not m1 or not m2 then return end

	local p0 = m0:GetTranslation()
	local len0 = math_Clamp(m1:GetTranslation():Distance(p0), 0.4, 4.0)
	local len1 = math_Clamp(m2:GetTranslation():Distance(m1:GetTranslation()), 0.4, 4.0)

	local _, a0 = LocalToWorld(vecZero, ang0Local, p0, lhAng)
	local _, a1 = LocalToWorld(vecZero, ang1Local, p0, lhAng)
	local _, a2 = LocalToWorld(vecZero, ang2Local, p0, lhAng)

	local p1 = p0 + a0:Forward() * len0
	local p2 = p1 + a1:Forward() * len1

	m0:SetAngles(LerpAngle(ease, m0:GetAngles(), a0))
	m1:SetTranslation(LerpVector(ease, m1:GetTranslation(), p1))
	m1:SetAngles(LerpAngle(ease, m1:GetAngles(), a1))
	m2:SetTranslation(LerpVector(ease, m2:GetTranslation(), p2))
	m2:SetAngles(LerpAngle(ease, m2:GetAngles(), a2))

	ent:SetBoneMatrix(b0, m0)
	ent:SetBoneMatrix(b1, m1)
	ent:SetBoneMatrix(b2, m2)
end

function TI.PostLeftArmIK(ent, ply, wpn, pass)
	if ply ~= LocalPlayer() then return end
	if not IsValid(ent) or inspectAlpha <= 0.01 then return end
	if not CanPlayInspectAnim(ply) then return end
	if ply.zmanipstart then return end
	if hg and hg.CanUseLeftHand and not hg.CanUseLeftHand(ply) then return end
	if not (hg and hg.LookupBoneCached) then return end

	local lHand = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Hand")
	local handMat = lHand and ent:GetBoneMatrix(lHand)
	if not handMat then return end

	local lFore = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Forearm")
	local lUlna = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Ulna")
	local lWrist = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Wrist")
	local foreMat = lFore and ent:GetBoneMatrix(lFore)

	local ease = math.ease.InOutSine(inspectAlpha)
	local lhAng = handMat:GetAngles()

	-- Distribute anatomical supination along Forearm -> Ulna -> Wrist & straighten L_Hand
	if foreMat then
		local foreVec = handMat:GetTranslation() - foreMat:GetTranslation()
		if foreVec:LengthSqr() > 0.01 then
			local foreDir = foreVec:GetNormalized()
			local foreAng = foreMat:GetAngles()
			local handAng = handMat:GetAngles()

			local fUp = foreAng:Up() - foreDir * foreAng:Up():Dot(foreDir)
			local hUp = handAng:Up() - foreDir * handAng:Up():Dot(foreDir)
			if fUp:LengthSqr() > 0.000001 and hUp:LengthSqr() > 0.000001 then
				fUp:Normalize()
				hUp:Normalize()

				local cosA = math_Clamp(fUp:Dot(hUp), -1, 1)
				local sinA = fUp:Cross(hUp):Dot(foreDir)
				local deltaRoll = math.deg(math.atan2(sinA, cosA))

				local foreRot = Angle(foreAng.p, foreAng.y, foreAng.r)
				foreRot:RotateAroundAxis(foreDir, deltaRoll * 0.45 * ease)
				foreMat:SetAngles(foreRot)
				ent:SetBoneMatrix(lFore, foreMat)

				if lUlna then
					local ulnaMat = ent:GetBoneMatrix(lUlna)
					if ulnaMat then
						local ulnaRot = Angle(foreAng.p, foreAng.y, foreAng.r)
						ulnaRot:RotateAroundAxis(foreDir, deltaRoll * 0.78 * ease)
						ulnaMat:SetAngles(ulnaRot)
						ent:SetBoneMatrix(lUlna, ulnaMat)
					end
				end

				if lWrist then
					local wristMat = ent:GetBoneMatrix(lWrist)
					if wristMat then
						local wristRot = Angle(foreAng.p, foreAng.y, foreAng.r)
						wristRot:RotateAroundAxis(foreDir, deltaRoll * 0.94 * ease)
						wristMat:SetAngles(wristRot)
						ent:SetBoneMatrix(lWrist, wristMat)
					end
				end

				local straightHandAng = Angle(foreAng.p, foreAng.y, foreAng.r)
				straightHandAng:RotateAroundAxis(foreDir, deltaRoll)
				lhAng = LerpAngle(0.75 * ease, handAng, straightHandAng)
				handMat:SetAngles(lhAng)

				if hg.bone_apply_matrix then
					hg.bone_apply_matrix(ent, lHand, handMat, nil, pass)
				else
					ent:SetBoneMatrix(lHand, handMat)
				end
			end
		end
	end

	local isMainPass = not (hg and hg.NVG and hg.NVG._renderPass == "unaided")
	if isMainPass then
		TI._wristWorldPos = handMat:GetTranslation()
		TI._wristPosTime = CurTime()
	end

	for f = 1, 4 do
		local fan = OPEN_FINGER_FANS[f]
		local c0 = 6 + f * 1.5
		local c1 = 12 + f * 2.0
		local c2 = 18 + f * 2.0
		ApplyOpenFingerChain(
			ent, lhAng,
			"ValveBiped.Bip01_L_Finger" .. f,
			"ValveBiped.Bip01_L_Finger" .. f .. "1",
			"ValveBiped.Bip01_L_Finger" .. f .. "2",
			Angle(-fan, -c0, 0),
			Angle(-fan, -c1, 0),
			Angle(-fan, -c2, 0),
			ease
		)
	end

	ApplyOpenFingerChain(
		ent, lhAng,
		"ValveBiped.Bip01_L_Finger0",
		"ValveBiped.Bip01_L_Finger01",
		"ValveBiped.Bip01_L_Finger02",
		THUMB_BASE_ANG,
		THUMB_MID_ANG,
		THUMB_TIP_ANG,
		ease
	)
end

-- Subtle glance-down & breathing sway camera offset
hook.Add("PostHGCalcView", "ICity_BodyInspect_Cam", function(ply, view)
	if not view or not view.angles then return end
	if ply ~= LocalPlayer() then return end

	if view.origin then
		TI._camOrigin = Vector(view.origin.x, view.origin.y, view.origin.z)
		TI._camOriginTime = CurTime()
	end

	if inspectAlpha <= 0.01 then return end
	if not CanPlayInspectAnim(ply) then return end

	local org = ply.organism or {}
	local pain = tonumber(org.pain) or 0
	local blood = tonumber(org.blood) or 5000
	local ease = math.ease.OutQuad(inspectAlpha)

	local swayP = math_sin(breathPhase * 2.0) * 0.35 * ease
	local swayR = math_cos(breathPhase * 1.15) * 0.32 * ease
	local tremor = 0
	if pain > 35 or blood < 3600 then
		local tAmt = math_Clamp((pain - 35) / 80, 0, 0.35) + math_Clamp((3600 - blood) / 2200, 0, 0.35)
		tremor = math_sin(CurTime() * 19.0) * 0.25 * tAmt * ease
	end

	view.angles.p = view.angles.p + 2.2 * ease + swayP + tremor
	view.angles.r = view.angles.r + swayR - tremor * 0.6
end)

local function DrawVignette(alpha, theme)
	local w, h = ScrW(), ScrH()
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
	if inspectAlpha <= 0.01 and lookDownAlpha <= 0.01 then return end
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if ply.organism and ply.organism.otrub then return end

	local theme = GetTheme()
	local scrW, scrH = ScrW(), ScrH()
	local ft = math_min(FrameTime(), 0.1)

	if inspectAlpha > 0.01 then
		local org = ply.organism or {}
		local alpha = inspectAlpha
		local ease = math.ease.OutExpo(alpha)

		DrawVignette(alpha, theme)

		local _, pulseTxt, pulseCol, isWeak = GetZCityPulseDiag(org)
		local bloodTxt, bloodCol = GetZCityBloodDiag(org)
		local tempTxt, tempCol = GetZCityTempDiag(org)

		-- ------------------------------------------------------------------------
		-- SINGLE COMPACT WRIST CARD: Watch, ECG & Z-City Pulse Diagnosis
		-- ------------------------------------------------------------------------
		local lw = S(280)
		local lh = cv_ecg:GetBool() and S(198) or S(138)
		local pad = S(12)

		local targetLX = S(32) - (1 - ease) * S(38)
		local targetLY = scrH * 0.56 - lh * 0.5
		local wristScreenX, wristScreenY = nil, nil
		if TI._wristWorldPos and (CurTime() - (TI._wristPosTime or 0)) < 0.15 then
			local sp = TI._wristWorldPos:ToScreen()
			if sp and sp.visible then
				wristScreenX, wristScreenY = sp.x, sp.y
				targetLX = math_Clamp(sp.x - lw * 0.72, S(24), math_max(S(24), scrW * 0.36 - lw * 0.2))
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

		-- Subtle hairline callout tick from watch card toward the 3D left wrist
		if wristScreenX and wristScreenY then
			local ax = math_Clamp(wristScreenX, lx + S(18), lx + lw - S(18))
			local ay = ly
			surface_SetDrawColor(theme.watch.r, theme.watch.g, theme.watch.b, math_floor(135 * alpha))
			surface_DrawLine(wristScreenX, wristScreenY, ax, ay)
			surface_DrawRect(wristScreenX - 2, wristScreenY - 2, 4, 4)
		end

		DrawTacticalCard(lx, ly, lw, lh, alpha, theme, theme.watch)

		-- Header: Title + compass
		local dirName, azDeg = GetCompassDir(ply:EyeAngles().y)
		draw_SimpleText(L("ti.watch_title"), "TI_Micro", lx + pad, ly + S(10), ColAlpha(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw_SimpleText(string.format("%03d° %s", azDeg, dirName), "TI_Micro", lx + lw - pad, ly + S(10), ColAlpha(theme.watch, 235 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		-- Live clock
		local clockStr = os.date("%H:%M:%S")
		draw_SimpleText(clockStr, "TI_Watch", lx + pad, ly + S(27), ColAlpha(theme.watch, 245 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		-- Date tag on right
		local dateStr = os.date("%Y.%m.%d")
		draw_SimpleText(dateStr, "TI_Micro", lx + lw - pad, ly + S(36), ColAlpha(theme.muted, 195 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		local curY = ly + S(58)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(55 * alpha))
		surface_DrawRect(lx + pad, curY, lw - pad * 2, 1)
		curY = curY + S(8)

		-- ECG waveform box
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

			-- Subtle grid baseline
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

			-- Sweeping head dot
			if prevX and prevY then
				surface_SetDrawColor(lineCol.r, lineCol.g, lineCol.b, math_floor(255 * alpha))
				surface_DrawRect(prevX - 1, prevY - 1, 3, 3)
			end

			curY = curY + eh + S(8)
		end

		-- Single-line minimalist Z-City diagnostic rows (Label left, Value right)
		local rows = {
			{ label = L("ti.diag_pulse"), val = pulseTxt, col = pulseCol },
			{ label = L("ti.diag_blood"), val = bloodTxt, col = bloodCol },
			{ label = L("ti.diag_temp"),  val = tempTxt,  col = tempCol  }
		}

		local rowStep = S(22)
		for i = 1, #rows do
			local r = rows[i]
			surface_SetDrawColor(r.col.r, r.col.g, r.col.b, math_floor(235 * alpha))
			surface_DrawRect(lx + pad, curY + S(2), S(3), S(14))

			draw_SimpleText(r.label, "TI_Micro", lx + pad + S(9), curY + S(9), ColAlpha(theme.muted, 225 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw_SimpleText(r.val, "TI_Sub", lx + lw - pad, curY + S(9), ColAlpha(r.col, 245 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

			curY = curY + rowStep
		end

		-- Bottom subtle dismiss hint
		draw_SimpleText(L("ti.hint_close"), "TI_Micro", scrW * 0.5, scrH - S(26), ColAlpha(theme.muted, 175 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		smoothWristX, smoothWristY = nil, nil
	end

	-- ------------------------------------------------------------------------
	-- CHEST RIG RESERVE AMMO CARD (look down at torso)
	-- ------------------------------------------------------------------------
	if lookDownAlpha > 0.01 and TI._lastMagHudFrame ~= FrameNumber() then
		local wep = ply:GetActiveWeapon()
		if IsValid(wep) then
			local cw = S(276)
			local ch = S(138)
			local targetCX = scrW * 0.5 - cw * 0.5
			local targetCY = scrH - ch - S(58)

			if inspectAlpha <= 0.25 and TI._chestWorldPos and (CurTime() - (TI._chestPosTime or 0)) < 0.2 then
				local sp = TI._chestWorldPos:ToScreen()
				if sp and sp.visible then
					targetCX = math_Clamp(sp.x - cw * 0.5, S(40), scrW - cw - S(40))
					targetCY = math_Clamp(sp.y - ch * 0.5, scrH * 0.36, scrH - ch - S(48))
				end
			end

			if not smoothChestX then
				smoothChestX, smoothChestY = targetCX, targetCY
			else
				local lf = math_Clamp(ft * 9.0, 0, 1)
				smoothChestX = Lerp(lf, smoothChestX, targetCX)
				smoothChestY = Lerp(lf, smoothChestY, targetCY)
			end

			DrawTacticalMagCard(wep, math_floor(smoothChestX + 0.5), math_floor(smoothChestY + 0.5), lookDownAlpha, 1.0, theme, L("ti.chest_title"))
		end
	else
		smoothChestX, smoothChestY = nil, nil
	end
end)
