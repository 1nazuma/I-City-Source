if SERVER then return end

hg = hg or {}
hg.TacticalInspect = hg.TacticalInspect or {}
local TI = hg.TacticalInspect

-- ============================================================================
-- Client ConVars
-- ============================================================================
local cv_hud = CreateClientConVar("hg_tactical_inspect_hud", "1", true, false, "Replace vanilla magazine check HUD with tactical card", 0, 1)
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
	surface.CreateFont("TI_Title", { font = fam, size = math_max(20, S(26)), weight = 700, antialias = true, extended = true })
	surface.CreateFont("TI_Main",  { font = fam, size = math_max(22, S(30)), weight = 700, antialias = true, extended = true })
	surface.CreateFont("TI_Sub",   { font = fam, size = math_max(17, S(21)), weight = 600, antialias = true, extended = true })
	surface.CreateFont("TI_Micro", { font = fam, size = math_max(14, S(17)), weight = 500, antialias = true, extended = true })
	surface.CreateFont("TI_Watch", { font = fam, size = math_max(28, S(38)), weight = 700, antialias = true, extended = true })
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
	return cv_hud:GetBool()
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
	local cardW = S(368)
	local cardH = hasHeader and S(194) or S(168)
	local pad = S(18)

	DrawTacticalCard(x, y, cardW, cardH, alpha * (0.88 + 0.12 * longMul), theme, statusCol)

	local tx = x + pad
	local ty = y + S(14)

	if hasHeader then
		draw_SimpleText(headerOverride, "TI_Micro", tx, ty, ColAlpha(theme.muted, 232 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		ty = ty + S(22)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(52 * alpha))
		surface_DrawRect(tx, ty - S(2), cardW - pad * 2, 1)
		ty = ty + S(4)
	end

	-- Row 1: Fuzzy fill state + optional +1 chamber tag
	draw_SimpleText(fillText, "TI_Main", tx + 1, ty + 1, Color(0, 0, 0, math_floor(165 * alpha)), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	draw_SimpleText(fillText, "TI_Main", tx, ty, ColAlpha(statusCol, 242 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	if chambered then
		local chText = L("ti.chamber_plus_one")
		surface.SetFont("TI_Micro")
		local cw, ch = surface.GetTextSize(chText)
		local bx = x + cardW - pad - cw - S(12)
		local by = ty + S(4)
		surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(28 * alpha))
		surface_DrawRect(bx, by, cw + S(12), ch + S(6))
		surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(120 * alpha))
		surface_DrawOutlinedRect(bx, by, cw + S(12), ch + S(6), 1)
		draw_SimpleText(chText, "TI_Micro", bx + (cw + S(12)) * 0.5, by + (ch + S(6)) * 0.5, ColAlpha(theme.text, 235 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- Row 2: Caliber & Firemode
	ty = ty + S(36)
	if subLine ~= "" then
		draw_SimpleText(subLine, "TI_Micro", tx, ty, ColAlpha(theme.muted, 225 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	-- Row 3: 5-segment active mag bar
	ty = ty + S(26)
	local barW = cardW - pad * 2
	local segCount = 5
	local segGap = S(5)
	local segW = (barW - segGap * (segCount - 1)) / segCount
	local segH = S(12)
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
	ty = ty + segH + S(16)
	local summaryText = ""

	if isLoose then
		local shellW = S(10)
		local shellH = S(22)
		local drawn = math_min(ammo, 8)
		for i = 1, drawn do
			local ix = tx + (i - 1) * (shellW + S(5))
			surface_SetDrawColor(theme.text.r, theme.text.g, theme.text.b, math_floor(210 * alpha))
			surface_DrawRect(ix, ty + S(4), shellW, shellH - S(4))
			surface_SetDrawColor(theme.half.r, theme.half.g, theme.half.b, math_floor(235 * alpha))
			surface_DrawRect(ix, ty + shellH - S(4), shellW, S(4))
		end
		if ammo > 8 then
			draw_SimpleText("+" .. (ammo - 8), "TI_Micro", tx + drawn * (shellW + S(5)) + S(5), ty + shellH * 0.5, ColAlpha(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
		summaryText = ammo > 0 and L("ti.shells_count", ammo) or L("ti.reserve_none")
	else
		local cap = math_max(1, rawMax)
		local fullMags = math_floor(ammo / cap)
		local rem = ammo % cap
		local partialFrac = rem > 0 and (rem / cap) or 0
		local totalMags = fullMags + (rem > 0 and 1 or 0)

		local magW = S(14)
		local magH = S(26)
		local magGap = S(6)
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
			draw_SimpleText("+" .. (totalMags - maxDraw), "TI_Micro", tx + maxDraw * (magW + magGap) + S(4), ty + magH * 0.5, ColAlpha(theme.muted, 235 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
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

	draw_SimpleText(summaryText, "TI_Micro", x + cardW - pad, y + cardH - S(16), ColAlpha(ammo > 0 and theme.muted or COL_CRIT, 230 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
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

	local cardW = S(368)
	local cardH = S(168)
	local slideX = (1 - ease) * S(46)
	local x = scrW - cardW - S(34) + slideX
	local y = scrH - cardH - S(42)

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
end

local function StopInspect()
	inspectHeld = false
	inspectToggle = false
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

local function GetPulseInfo(org)
	local bpm = tonumber(org.heartbeat or org.pulse) or 0
	local blood = tonumber(org.blood) or 5000
	local shock = tonumber(org.shock) or 0
	local alive = (org.alive ~= false) and (bpm > 10)

	if not alive then
		return 0, L("ti.bpm_none"), L("ti.pulse_absent"), COL_CRIT, true
	end

	local weak = (blood < 2600) or (shock > 1.2) or (bpm < 40)
	local bpmText = weak and L("ti.bpm_weak") or tostring(math_floor(bpm + 0.5))

	if weak then
		return bpm, bpmText, L("ti.pulse_weak"), COL_CRIT, true
	elseif bpm >= 135 then
		return bpm, bpmText, L("ti.pulse_racing"), COL_CRIT, false
	elseif bpm >= 102 then
		return bpm, bpmText, L("ti.pulse_elevated"), COL_WARN, false
	elseif blood < 3600 or shock > 0.55 then
		return bpm, bpmText, L("ti.pulse_thready"), COL_WARN, false
	else
		return bpm, bpmText, L("ti.pulse_steady"), COL_OK, false
	end
end

hook.Add("Think", "ICity_TacticalInspect_Think", function()
	local ply = LocalPlayer()
	local valid = IsValid(ply) and ply:Alive() and not (ply.organism and ply.organism.otrub) and not IsValid(ply.FakeRagdoll)
	local requested = IsInspectRequested()

	if requested and valid then
		if (CurTime() - inspectStartTime) > 0.28 and (ply:KeyDown(IN_ATTACK) or ply:KeyDown(IN_ATTACK2)) then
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
	local bpm, _, _, _, isWeak = GetPulseInfo(org)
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
local wristOffsetAng = Angle(-18, -56, 118)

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

	local org = ply.organism or {}
	local pain = tonumber(org.pain) or 0
	local blood = tonumber(org.blood) or 5000

	local eyePos = ply:EyePos()
	local rawEyeAng = ply:EyeAngles()
	local clampedP = math_Clamp(rawEyeAng.p, -45, 38)
	local armAng = Angle(clampedP, rawEyeAng.y, rawEyeAng.r * 0.35)
	local fwd, right, up = armAng:Forward(), armAng:Right(), armAng:Up()

	local swayX = math_cos(breathPhase * 1.15) * 0.18
	local swayZ = math_sin(breathPhase * 2.0) * 0.28
	if pain > 35 or blood < 3600 then
		local tAmt = math_Clamp((pain - 35) / 80, 0, 0.35) + math_Clamp((3600 - blood) / 2200, 0, 0.35)
		local tr = math_sin(CurTime() * 19.0) * 0.28 * tAmt
		swayX = swayX + tr
		swayZ = swayZ + tr * 0.65
	end

	local wristTargetPos = eyePos + fwd * 12.2 - right * 4.2 - up * 5.6 + right * swayX + up * swayZ
	local _, wristTargetAng = LocalToWorld(vecZero, wristOffsetAng, wristTargetPos, armAng)

	local targetPos = wristTargetPos
	local targetAng = wristTargetAng

	-- Blend left hand gently toward chest rig when glancing down while inspecting
	local chestBlend = math_Clamp((rawEyeAng.p - 40) / 18, 0, 1)
	if chestBlend > 0.01 then
		local flatAng = Angle(0, rawEyeAng.y, 0)
		local flatFwd, flatRight = flatAng:Forward(), flatAng:Right()
		local chestRef = TI._chestWorldPos or (ply:GetPos() + Vector(0, 0, 46))
		local chestTargetPos = chestRef + flatFwd * 9.0 - flatRight * 3.8 + Vector(0, 0, 1.5)
		local _, chestTargetAng = LocalToWorld(vecZero, Angle(-12, -32, 96), chestTargetPos, flatAng)
		targetPos = LerpVector(chestBlend, wristTargetPos, chestTargetPos)
		targetAng = LerpAngle(chestBlend, wristTargetAng, chestTargetAng)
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

	local rawEyeAng = ply:EyeAngles()
	local armAng = Angle(math_Clamp(rawEyeAng.p, -45, 38), rawEyeAng.y, rawEyeAng.r * 0.35)
	local desiredPole = segments[1].Pos - armAng:Right() * 18 - armAng:Up() * 20 + armAng:Forward() * 5
	local ease = math.ease.InOutSine(inspectAlpha)
	return LerpVector(ease, pos, desiredPole)
end)

-- Subtle glance-down & breathing sway camera offset
hook.Add("PostHGCalcView", "ICity_BodyInspect_Cam", function(ply, view)
	if not view or not view.angles then return end
	if inspectAlpha <= 0.01 then return end
	if ply ~= LocalPlayer() then return end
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

-- Build qualitative vital rows (NO raw HP / mL numbers)
local function BuildCirculationStatus(org)
	local blood = tonumber(org.blood) or 5000
	local bleed = tonumber(org.bleed) or 0
	local intBleed = tonumber(org.internalBleed) or 0
	local arteria = IsFlagTrue(org.arteria)

	if arteria then
		return L("ti.circ_arterial"), COL_CRIT, 3
	elseif blood < 2400 then
		return L("ti.circ_blood_crit"), COL_CRIT, 3
	elseif bleed > 18 or intBleed > 8 then
		return L("ti.circ_bleed_heavy"), COL_CRIT, 3
	elseif intBleed > 1 then
		return L("ti.circ_bleed_internal"), COL_WARN, 2
	elseif bleed > 1.5 then
		return L("ti.circ_bleed_light"), COL_WARN, 2
	elseif blood < 3800 then
		return L("ti.circ_blood_low"), COL_WARN, 1
	end
	return L("ti.circ_stable"), COL_OK, 0
end

local function BuildBreathingStatus(org)
	local o2tbl = org.o2
	local o2val = istable(o2tbl) and (tonumber(o2tbl[1]) or 30) or 30
	local co = tonumber(org.CO) or 0
	local holding = IsFlagTrue(org.holdingbreath)

	if o2val < 10 or co > 10 then
		return L("ti.breath_crit"), COL_CRIT, 3
	elseif o2val < 18 or co > 4 then
		return L("ti.breath_labored"), COL_WARN, 2
	elseif holding then
		return L("ti.breath_held"), COL_INFO, 1
	elseif o2val < 24 then
		return L("ti.breath_shallow"), COL_WARN, 1
	end
	return L("ti.breath_steady"), COL_OK, 0
end

local function BuildNervesStatus(org)
	local pain = tonumber(org.pain) or 0
	local shock = tonumber(org.shock) or 0
	local adr = tonumber(org.adrenaline) or 0
	local analg = tonumber(org.analgesia) or 0
	local disorient = tonumber(org.disorientation) or 0

	if shock > 1.2 or pain > 75 then
		return L("ti.nerves_shock"), COL_CRIT, 3
	elseif pain > 40 or disorient > 1.5 then
		return L("ti.nerves_pain_high"), COL_WARN, 2
	elseif adr > 1.2 then
		return L("ti.nerves_adrenaline"), COL_INFO, 1
	elseif analg > 0.6 then
		return L("ti.nerves_numb"), COL_INFO, 1
	elseif pain > 14 or shock > 0.35 then
		return L("ti.nerves_pain_mild"), COL_WARN, 1
	end
	return L("ti.nerves_clear"), COL_OK, 0
end

local LIMB_DEFS = {
	{ field = "skull",  disloc = nil,               label = "ti.limb_head"  },
	{ field = "chest",  disloc = nil,               label = "ti.limb_chest" },
	{ field = "pelvis", disloc = nil,               label = "ti.limb_torso" },
	{ field = "larm",   disloc = "larmdislocation", label = "ti.limb_larm"  },
	{ field = "rarm",   disloc = "rarmdislocation", label = "ti.limb_rarm"  },
	{ field = "lleg",   disloc = "llegdislocation", label = "ti.limb_lleg"  },
	{ field = "rleg",   disloc = "rlegdislocation", label = "ti.limb_rleg"  }
}

local function BuildLimbsStatus(org)
	local tags = {}
	local sev = 0
	for i = 1, #LIMB_DEFS do
		local def = LIMB_DEFS[i]
		local dmg = tonumber(org[def.field]) or 0
		local disloc = def.disloc and IsFlagTrue(org[def.disloc]) or false
		if disloc then
			tags[#tags + 1] = L(def.label) .. " " .. L("ti.trauma_dislocated")
			if sev < 3 then sev = 3 end
		elseif dmg >= 0.75 then
			tags[#tags + 1] = L(def.label) .. " " .. L("ti.trauma_severe")
			if sev < 3 then sev = 3 end
		elseif dmg >= 0.25 then
			tags[#tags + 1] = L(def.label) .. " " .. L("ti.trauma_hurt")
			if sev < 2 then sev = 2 end
		end
	end
	if #tags == 0 then
		return L("ti.limbs_intact"), COL_OK, 0
	end
	local col = (sev >= 3) and COL_CRIT or COL_WARN
	return table.concat(tags, " · "), col, sev
end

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

		local bpm, bpmText, pulseState, pulseCol, isWeak = GetPulseInfo(org)
		local circTxt, circCol, circSev = BuildCirculationStatus(org)
		local breathTxt, breathCol, breathSev = BuildBreathingStatus(org)
		local nervesTxt, nervesCol, nervesSev = BuildNervesStatus(org)
		local limbsTxt, limbsCol, limbsSev = BuildLimbsStatus(org)

		local maxSev = math_max(circSev, math_max(breathSev, math_max(nervesSev, limbsSev)))
		local overallTxt = L("ti.status_ok")
		local overallCol = COL_OK
		if maxSev >= 3 then
			overallTxt = L("ti.status_critical")
			overallCol = COL_CRIT
		elseif maxSev == 2 then
			overallTxt = L("ti.status_warning")
			overallCol = COL_WARN
		elseif maxSev == 1 then
			overallTxt = L("ti.status_caution")
			overallCol = theme.half
		end

		-- ------------------------------------------------------------------------
		-- LEFT CARD: Tactical Watch & Live P-QRS-T ECG (tracks raised left wrist)
		-- ------------------------------------------------------------------------
		local lw = S(408)
		local lh = cv_ecg:GetBool() and S(268) or S(176)
		local pad = S(20)

		local targetLX = S(42) - (1 - ease) * S(48)
		local targetLY = scrH * 0.56 - lh * 0.5
		local wristScreenX, wristScreenY = nil, nil
		if TI._wristWorldPos and (CurTime() - (TI._wristPosTime or 0)) < 0.15 then
			local sp = TI._wristWorldPos:ToScreen()
			if sp and sp.visible then
				wristScreenX, wristScreenY = sp.x, sp.y
				targetLX = math_Clamp(sp.x - lw * 0.72, S(28), math_max(S(28), scrW * 0.36 - lw * 0.25))
				targetLY = math_Clamp(sp.y + S(18), S(90), math_max(S(90), scrH - lh - S(60)))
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
			local ax = math_Clamp(wristScreenX, lx + S(24), lx + lw - S(24))
			local ay = ly
			surface_SetDrawColor(theme.watch.r, theme.watch.g, theme.watch.b, math_floor(135 * alpha))
			surface_DrawLine(wristScreenX, wristScreenY, ax, ay)
			surface_DrawRect(wristScreenX - 2, wristScreenY - 2, 4, 4)
		end

		DrawTacticalCard(lx, ly, lw, lh, alpha, theme, theme.watch)

		-- Header: Title + compass
		local dirName, azDeg = GetCompassDir(ply:EyeAngles().y)
		draw_SimpleText(L("ti.watch_title"), "TI_Micro", lx + pad, ly + S(14), ColAlpha(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw_SimpleText(string.format("%03d° %s", azDeg, dirName), "TI_Micro", lx + lw - pad, ly + S(14), ColAlpha(theme.watch, 235 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		-- Live clock
		local clockStr = os.date("%H:%M:%S")
		draw_SimpleText(clockStr, "TI_Watch", lx + pad, ly + S(40), ColAlpha(theme.watch, 245 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		-- Date tag on right
		local dateStr = os.date("%Y.%m.%d")
		draw_SimpleText(dateStr, "TI_Micro", lx + lw - pad, ly + S(54), ColAlpha(theme.muted, 195 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

		local curY = ly + S(90)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(55 * alpha))
		surface_DrawRect(lx + pad, curY, lw - pad * 2, 1)
		curY = curY + S(12)

		-- ECG waveform box
		if cv_ecg:GetBool() then
			local ew = lw - pad * 2
			local eh = S(82)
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
					if fade > 0.72 then
						surface_DrawLine(prevX, prevY + 1, px, py + 1)
					end
				end
				prevX, prevY = px, py
			end

			-- Sweeping head dot
			if prevX and prevY then
				surface_SetDrawColor(lineCol.r, lineCol.g, lineCol.b, math_floor(255 * alpha))
				surface_DrawRect(prevX - 2, prevY - 2, 5, 5)
			end

			curY = curY + eh + S(12)
		end

		-- BPM & Pulse state footer
		local pulseLabel = (bpm > 10 and not isWeak) and (bpmText .. " " .. L("ti.bpm_unit")) or bpmText
		draw_SimpleText(pulseLabel, "TI_Title", lx + pad, curY + S(18), ColAlpha(pulseCol, 245 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw_SimpleText(pulseState, "TI_Sub", lx + lw - pad, curY + S(18), ColAlpha(pulseCol, 230 * alpha), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		-- ------------------------------------------------------------------------
		-- RIGHT CARD: Qualitative Self-Check (NO raw HP / mL numbers)
		-- ------------------------------------------------------------------------
		local rw = S(464)
		local rh = S(286)
		local rx = scrW - rw - S(42) + (1 - ease) * S(48)
		local ry = scrH * 0.56 - rh * 0.5

		DrawTacticalCard(rx, ry, rw, rh, alpha, theme, overallCol)

		draw_SimpleText(L("ti.body_title"), "TI_Micro", rx + pad, ry + S(14), ColAlpha(theme.muted, 230 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		-- Overall status badge
		surface.SetFont("TI_Micro")
		local ow, oh = surface.GetTextSize(overallTxt)
		local obx = rx + rw - pad - ow - S(14)
		local oby = ry + S(11)
		surface_SetDrawColor(overallCol.r, overallCol.g, overallCol.b, math_floor(36 * alpha))
		surface_DrawRect(obx, oby, ow + S(14), oh + S(6))
		surface_SetDrawColor(overallCol.r, overallCol.g, overallCol.b, math_floor(155 * alpha))
		surface_DrawOutlinedRect(obx, oby, ow + S(14), oh + S(6), 1)
		draw_SimpleText(overallTxt, "TI_Micro", obx + (ow + S(14)) * 0.5, oby + (oh + S(6)) * 0.5, ColAlpha(overallCol, 245 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		local rowY = ry + S(48)
		surface_SetDrawColor(theme.muted.r, theme.muted.g, theme.muted.b, math_floor(55 * alpha))
		surface_DrawRect(rx + pad, rowY, rw - pad * 2, 1)
		rowY = rowY + S(14)

		local rows = {
			{ label = L("ti.row_circ"),   val = circTxt,   col = circCol   },
			{ label = L("ti.row_breath"), val = breathTxt, col = breathCol },
			{ label = L("ti.row_nerves"), val = nervesTxt, col = nervesCol },
			{ label = L("ti.row_limbs"),  val = limbsTxt,  col = limbsCol  }
		}

		local rowStep = S(54)
		for i = 1, #rows do
			local r = rows[i]
			surface_SetDrawColor(r.col.r, r.col.g, r.col.b, math_floor(235 * alpha))
			surface_DrawRect(rx + pad, rowY + S(4), S(5), S(34))

			draw_SimpleText(r.label, "TI_Micro", rx + pad + S(14), rowY, ColAlpha(theme.muted, 220 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			draw_SimpleText(r.val, "TI_Sub", rx + pad + S(14), rowY + S(21), ColAlpha(r.col, 242 * alpha), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

			rowY = rowY + rowStep
		end

		-- Bottom subtle dismiss hint
		draw_SimpleText(L("ti.hint_close"), "TI_Micro", scrW * 0.5, scrH - S(32), ColAlpha(theme.muted, 175 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	else
		smoothWristX, smoothWristY = nil, nil
	end

	-- ------------------------------------------------------------------------
	-- CHEST RIG RESERVE AMMO CARD (look down at torso)
	-- ------------------------------------------------------------------------
	if lookDownAlpha > 0.01 and TI._lastMagHudFrame ~= FrameNumber() then
		local wep = ply:GetActiveWeapon()
		if IsValid(wep) then
			local cw = S(368)
			local ch = S(194)
			local targetCX = scrW * 0.5 - cw * 0.5
			local targetCY = scrH - ch - S(72)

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
