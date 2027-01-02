local hide = {
	["CHudHealth"] = true,
	["CHudBattery"] = true,
	["CHudSecondaryAmmo"] = true,
	["CHudCrosshair"] = true,
	["CHudDamageIndicator"] = true,
	["CHudGeiger"] = true,
	["CHudSquadStatus"] = true,
	["CHudTrain"] = true,
	["CHudZoom"] = true,
	["CHudSuitPower"] = true,
	["CHUDQuickInfo"] = true,
	["CHudHistoryResource"] = true,
}

local gordon_hide = {
	["CHudHealth"] = true,
	["CHudBattery"] = true,
	["CHudSecondaryAmmo"] = true,
	["CHudCrosshair"] = true,
	["CHudSuitPower"] = true,
}

hook.Add("HUDShouldDraw", "homigrad", function(name)
	if not lply then return end
	if hide[name] or lply.PlayerClassName and lply.PlayerClassName == "Gordon" and gordon_hide[name] then
		return false
	end
end)
hook.Add("HUDDrawTargetID", "homigrad", function()
	return false
end)

hook.Add("DrawDeathNotice", "homigrad", function()
	return false
end)

hook.Add("HUDWeaponPickedUp", "HidePickedStuff", function(wep)
	--if not IsValid(lply) or not lply:Alive() then return end
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	--[[if not IsValid(wep) then return end
	if not wep.GetPrintName then return end
	
	lply:Notify("+ " .. wep:GetPrintName(), 0)]]

	return false
end)

hook.Add("HUDAmmoPickedUp", "HidePickedStuff", function(ammoname, amt)
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	return false
end)

hook.Add("HUDItemPickedUp", "HidePickedStuff", function(itemname)
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	return false
end)

hook.Add("HUDDrawPickupHistory", "HidePickedStuff", function()
	if IsValid(lply) and lply.PlayerClassName and lply.PlayerClassName == "Gordon" then
		return
	end

	return false
end)

--local hg_coolvetica = ConVarExists("hg_coolvetica") and GetConVar("hg_coolvetica") or CreateClientConVar("hg_coolvetica", "0", true, false, "changes every text to coolvetica because its good", 0, 1)
local hg_font = ConVarExists("hg_font") and GetConVar("hg_font") or CreateClientConVar("hg_font", "Bahnschrift", true, false, "Change UI text font")
local font = function() -- hg_coolvetica:GetBool() and "Coolvetica" or "Bahnschrift"
    local usefont = "Bahnschrift"

    if hg_font:GetString() ~= "" then
        usefont = hg_font:GetString()
    end

    return usefont
end

--atlaschat.coolvetica
local function CreateHomigradHudFonts()
	surface.CreateFont("HomigradFont", {
		font = font(),
		size = ScreenScale(10),
		weight = 1100,
		outline = false
	})

	surface.CreateFont("ScoreboardPlayer", {
		font = font(),
		size = ScreenScale(7),
		weight = 1100,
		outline = false
	})

	surface.CreateFont("HomigradFontBig", {
		font = font(),
		size = ScreenScale(12),
		weight = 1100,
		outline = false,
		shadow = true
	})

	surface.CreateFont("HomigradFontMedium", {
		font = font(),
		size = ScreenScale(8),
		weight = 1100,
		outline = false,
	})

	surface.CreateFont("HomigradFontLarge", {
		font = font(),
		size = ScreenScale(15),
		weight = 1100,
		outline = false
	})

	surface.CreateFont("HomigradFontGigantoNormous", {
		font = font(),
		size = ScreenScale(25),
		weight = 1100,
		outline = false,
		shadow = false
	})

	surface.CreateFont("HomigradFontSmall", {
		font = font(),
		size = 17,
		weight = 1100,
		outline = false
	})

	surface.CreateFont("HomigradFontVSmall", {
		font = font(),
		size = 12,
		weight = 400,
		outline = false
	})

	surface.CreateFont("ZCity_HudHintTitle", {
		font = font(),
		size = ScreenScale(11.5),
		weight = 600,
		outline = false
	})

	surface.CreateFont("ZCity_HudHintSub", {
		font = font(),
		size = ScreenScale(8.5),
		weight = 400,
		outline = false
	})
end

CreateHomigradHudFonts()

hg._hudHintRev = hg._hudHintRev or 1

local function BumpHudHintRev()
	hg._hudHintRev = (hg._hudHintRev or 1) + 1
end

hook.Add("OnScreenSizeChanged", "HG_RebuildHudFonts", function()
	CreateHomigradHudFonts()
	BumpHudHintRev()
end)

hook.Add("HG_KeybindsChanged", "HG_RebuildHudHints", BumpHudHintRev)
hook.Add("HG_LanguageChanged", "HG_RebuildHudHints", BumpHudHintRev)

function hg.GetUseBindDisplay()
	local key = (hg.Keybinds and hg.Keybinds.GetUseKeyDisplay and hg.Keybinds.GetUseKeyDisplay()) or input.LookupBinding("+use")

	if isstring(key) and key ~= "" then
		return string.upper(key)
	end

	return "E"
end

function hg.FormatHudHintMarkup(title, subText, maxWidth)
	local safeTitle = tostring(title or "")
	local safeSub = tostring(subText or "")
	safeSub = string.gsub(safeSub, "<font=ZCity_Tiny>", "<font=ZCity_HudHintSub>")
	safeSub = string.gsub(safeSub, "<font=ZCity_SuperTiny>", "<font=ZCity_HudHintSub>")

	return markup.Parse(
		"<font=ZCity_HudHintTitle>" .. safeTitle .. "</font>\n<font=ZCity_HudHintSub><colour=185,185,185>" .. safeSub .. "</colour></font>",
		maxWidth or 520
	)
end

local w, h

hook.Add("HUDPaint", "homigrad-dev", function()
	if engine.ActiveGamemode() ~= "sandbox" then return end
	w, h = ScrW(), ScrH()
end)

--draw.SimpleText(lply:Health(),"HomigradFontBig",100,h - 50,white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
function draw.CirclePart(x, y, radius, seg, parts, pos)
	local cir = {}
	table.insert(cir, {
		x = x,
		y = y,
		u = 0.5,
		v = 0.5
	})

	for i = 0, seg do
		local a = math.rad((i / seg) * -360 / parts - pos * 360 / parts) + math.pi
		table.insert(cir, {
			x = x + math.sin(a) * radius,
			y = y + math.cos(a) * radius,
			u = math.sin(a) / 2 + 0.5,
			v = math.cos(a) / 2 + 0.5
		})
		--draw.DrawText("asd","HomigradFontBig",x + math.sin(a) * radius,y + math.cos(a) * radius)
	end

	--local a = math.rad(0)
	--table.insert(cir, {x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = math.sin(a) / 2 + 0.5, v = math.cos(a) / 2 + 0.5})
	render.PushFilterMin(TEXFILTER.ANISOTROPIC)
	surface.DrawPoly(cir)
	render.PopFilterMin()
end

if IsValid(MENUPANELHUYHUY) then
	MENUPANELHUYHUY:Remove()
	MENUPANELHUYHUY = nil
end

hg.radialOptions = hg.radialOptions or {}
local colBlack = Color(0, 0, 0, 152)
local colOption = Color(14, 14, 18, 172)
local colWhite = Color(255, 255, 255, 255)
local colWhiteTransparent = Color(176, 40, 40, 100)
local colTransparent = Color(0, 0, 0, 0)
local matHuy = Material("vgui/white")
local vecXY = Vector(0, 0)
local vecDown = Vector(0, 1)
local isMouseIntersecting = false
local isMouseOnRadial = false
local current_option = 1
local current_option_select = 1
local hook_Run = hook.Run

local incoentCol = Color(128,0,0)
local taitorCol = Color(155,0,0)

local menuPanel
local RADIAL_LABEL_MAP = {
	["Change Posture\nRMB - Menu"] = "radial.change_posture",
	["Reset Posture"] = "radial.reset_posture",
	["Inspect"] = "radial.inspect",
	["Unload"] = "radial.unload",
	["Toggle Laser"] = "radial.toggle_laser",
	["Tactical Devices\nRMB - Menu"] = "radial.icf.tactical_devices",
	["Laser: ON"] = "radial.icf.laser_on",
	["Laser: OFF"] = "radial.icf.laser_off",
	["Light: ON"] = "radial.icf.light_on",
	["Light: OFF"] = "radial.icf.light_off",
	["Laser Mode: Auto"] = "radial.icf.laser_mode_auto",
	["Laser Mode: White"] = "radial.icf.laser_mode_white",
	["Laser Mode: IR"] = "radial.icf.laser_mode_ir",
	["Light Mode: Auto"] = "radial.icf.light_mode_auto",
	["Light Mode: White"] = "radial.icf.light_mode_white",
	["Light Mode: IR"] = "radial.icf.light_mode_ir",
	["Fold Stock"] = "radial.icf.fold_stock",
	["Extend Stock"] = "radial.icf.extend_stock",
	["Deploy Bipod"] = "radial.icf.deploy_bipod",
	["Fold Bipod"] = "radial.icf.fold_bipod",
	["Switch to Pump-Action"] = "radial.icf.switch_pump",
	["Switch to Semi-Auto"] = "radial.icf.switch_semi",
}

local RADIAL_FIREMODE_MAP = {
	["Full Auto"] = "radial.icf.fm_auto",
	["Semi-Auto"] = "radial.icf.fm_semi",
	["2-Round Burst"] = "radial.icf.fm_burst2",
	["3-Round Burst"] = "radial.icf.fm_burst3",
}

local function TranslateRadialLabel(txt)
	if not isstring(txt) or txt == "" then return txt end
	if not hg.Lang or not hg.Lang.Exists then return txt end

	local directKey = RADIAL_LABEL_MAP[txt]
	if directKey and hg.Lang.Exists(directKey) then
		return hg.L(directKey)
	end

	local fmInner = string.match(txt, "^Fire Mode:\n(.+)\nRMB %- Menu$")
	if fmInner then
		local fmKey = RADIAL_FIREMODE_MAP[fmInner]
		local locMode = (fmKey and hg.Lang.Exists(fmKey)) and hg.L(fmKey) or fmInner
		if hg.Lang.Exists("radial.icf.firemode_menu") then
			return string.Replace(hg.L("radial.icf.firemode_menu"), "{1}", locMode)
		end
		return txt
	end

	local baseName, suffix = string.match(txt, "^(.+)( %*)$")
	local fmKey = RADIAL_FIREMODE_MAP[baseName or txt]
	if fmKey and hg.Lang.Exists(fmKey) then
		return hg.L(fmKey) .. (suffix or "")
	end

	return txt
end

hg.TranslateRadialLabel = TranslateRadialLabel

local ROOT_MENU_TOKEN = { __isRoot = true }
local radialMenuStack = {}
local isInSubRadial = false

local function GetRadialSigPrefix(opt)
	if not istable(opt) then return "" end
	local raw = opt[2]
	if isfunction(raw) then return "<fn>" end
	if not isstring(raw) then return "" end
	local prefix = string.match(raw, "^([^:\n]+)") or raw
	return string.lower(string.Trim(prefix))
end

local function OptionMenuSignature(tbl)
	if not istable(tbl) or #tbl == 0 then return "" end
	return #tbl .. "|" .. GetRadialSigPrefix(tbl[1]) .. "|" .. GetRadialSigPrefix(tbl[#tbl])
end

local function IsInPlaceSubMenuRefresh(prevTbl, nextTbl)
	if not isInSubRadial then return false end
	if not istable(prevTbl) or not istable(nextTbl) then return false end
	if #prevTbl == 0 or #prevTbl ~= #nextTbl then return false end
	return OptionMenuSignature(prevTbl) == OptionMenuSignature(nextTbl)
end

local colBack = Color(0,0,0)
local surface, draw, hook, IsColor, IsValid, math, input = surface, draw, hook, IsColor, IsValid, math, input
local function CreateRadialMenu(options_arg, bAutoClose, bFromBack)
	local sizeX, sizeY = ScrW(), ScrH()
	local prevOptions = hg.radialOptions
	if not options_arg then
		table.Empty(radialMenuStack)
		isInSubRadial = false
	elseif not bFromBack then
		if not IsInPlaceSubMenuRefresh(prevOptions, options_arg) then
			if not isInSubRadial then
				radialMenuStack[#radialMenuStack + 1] = ROOT_MENU_TOKEN
			elseif istable(prevOptions) and #prevOptions > 0 and prevOptions ~= options_arg then
				radialMenuStack[#radialMenuStack + 1] = prevOptions
			end
		end
		isInSubRadial = true
	else
		isInSubRadial = true
	end

	hg.radialOptions = {}
	local paining = lply.organism and lply.organism.pain and (lply.organism.pain > 100 or lply.organism.brain > 0.2) or false
	
	if not options_arg then
		local functions = hook.GetTable()["radialOptions"]
		for i, func in SortedPairs(functions) do
			func()
		end
	end

	-- hook_Run("radialOptions")
	local options1 = options_arg or hg.radialOptions

	hg.radialOptions = options1
	
	if IsValid(MENUPANELHUYHUY) then
		MENUPANELHUYHUY:Remove()
		MENUPANELHUYHUY = nil
	end

	local scrH, scrW = ScrH(), ScrW()

	MENUPANELHUYHUY = vgui.Create("DPanel")
	menuPanel = MENUPANELHUYHUY
	menuPanel:SetPos(scrW / 2 - sizeX / 2, scrH / 2 - sizeY / 2)
	menuPanel:SetSize(sizeX, sizeY)
	menuPanel:MakePopup()
	menuPanel:SetKeyBoardInputEnabled(false)
	menuPanel:SetAlpha(0)
	menuPanel:AlphaTo(255,0.2)
	menuPanel.bAutoClose = bAutoClose
	menuPanel.isSubMenu = options_arg ~= nil
	if not options_arg and not bFromBack then input.SetCursorPos(sizeX / 2, sizeY / 2) end

	function menuPanel:Close()
		if not IsValid(self) or self.zcsoClosing then return end
		self.zcsoClosing = true
		self:AlphaTo(0,0.1,0,function()
			if IsValid(self) then self:Remove() end
			if menuPanel == self then
				menuPanel = nil
				isInSubRadial = false
			end
		end)
	end

	local thinkwait = 0
	if not options_arg then
		menuPanel.Think = function()
			if menuPanel:GetAlpha() < 255 then return end
			if thinkwait > CurTime() then return end
			thinkwait = CurTime() + 0.25
			table.Empty(hg.radialOptions)
			local functions = hook.GetTable()["radialOptions"]
			
			for i, func in SortedPairs(functions) do
					func()
			end
		end
	end
	
	local sizePan = 0
	local optionSelected = {}
	menuPanel.Paint = function(self, w, h)
		local x, y = input.GetCursorPos()
		x = x - sizeX / 2
		y = y - sizeY / 2
		vecXY.x = x
		vecXY.y = y
		local deg = (vecXY:GetNormalized() - vecDown):Angle()
		-- deg[2] = deg[2] - 180
		deg = math.NormalizeAngle((deg[2] - 180) * 2) + 180
		
		local options = {}
		if paining then
			options[#options + 1] = {function() RunConsoleCommand("hg_phrase") end, ""}
		else
			options = options1
		end

		sizePan = LerpFT( menuPanel:GetAlpha() > 100 and 0.05 or 0.25,sizePan,(menuPanel:GetAlpha()/255))
		local viewLerp = Lerp(math.ease.OutExpo(sizePan),0,1)
		local deadRadius = math.max(24, scrH * 0.045)
		local sqrtCenter = math.sqrt(x ^ 2 + y ^ 2)
		isMouseOnRadial = false
		for num, option in ipairs(options) do
			local num = num - 1

			local r = scrH * (options_arg ~= nil and 0.4 or 0.45) * viewLerp
			local partDeg = 360 / #options
			local sqrt = sqrtCenter
			local onThisRadial = sqrt <= r and sqrt > deadRadius
			if onThisRadial then isMouseOnRadial = true end
			isMouseIntersecting = onThisRadial and deg > num * partDeg and deg < (num + 1) * partDeg
			if isMouseIntersecting then current_option = num + 1 end

			optionSelected[num] = optionSelected[num] or 0
			optionSelected[num] = LerpFT(0.1, optionSelected[num], isMouseIntersecting and 1 or 0)

			if option[3] then --// Multibutton
				surface.SetMaterial(matHuy)
				surface.SetDrawColor(isMouseIntersecting and colBlack or colBlack)
				draw.CirclePart(w / 2, h / 2, r, 40, #options, num)
				local count = #option[4]
				
				local selectedPart = count - (math.floor((r - sqrt) / (r / count)))
				
				current_option_select = selectedPart
				for i, opt in pairs(option[4]) do
					local selected = selectedPart == i
					surface.SetMaterial(matHuy)
					surface.SetDrawColor((selected and isMouseIntersecting) and colWhiteTransparent or colTransparent)
					draw.CirclePart(w / 2, h / 2, r * (i / count), 40, #options, num)
					local a = -partDeg * num - partDeg / 2
					a = math.rad(a) + math.pi

					if paining then
						math.randomseed(math.Round(CurTime() / 5 + num + i, 0))
						opt = ""-- hg.get_status_message(ply)
						math.randomseed(os.time())
					end

					draw.DrawText(opt, "HomigradFont", scrW / 2 + math.sin(a) * r * (i / count - 0.5 / count), scrH / 2 + math.cos(a) * r * (i / count - 0.5 / count), colWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end

				continue
			end
			
			--print(options_arg ~= nil and true or false)
			surface.SetMaterial(matHuy)
			if option[6] and IsColor(option[6]) then --// Custom color
				if option[7] and IsColor(option[7]) then --// Custom select color
					surface.SetDrawColor(option[7]:Lerp(option[6], 1 - optionSelected[num]))
				else
					surface.SetDrawColor(colWhiteTransparent:Lerp(option[6], 1 - optionSelected[num]))
				end
			else
				if option[7] and IsColor(option[7]) then --// Custom select color
					surface.SetDrawColor(option[7]:Lerp(options_arg ~= nil and colOption or colBlack, 1 - optionSelected[num]))
				else
					surface.SetDrawColor(colWhiteTransparent:Lerp(options_arg ~= nil and colOption or colBlack, 1 - optionSelected[num]))
				end
			end

			draw.CirclePart(w / 2, h / 2, r * (1 + 0.1 * optionSelected[num]), 30, #options, num)
			local a = -partDeg * num - partDeg / 2
			a = math.rad(a) + math.pi

			--PrintTable(option)
			if option[5] then --// Icon
				local a = -partDeg * num - partDeg / 2
				a = math.rad(a) + math.pi

				surface.SetMaterial(option[5])
				surface.SetDrawColor(color_white)
				local sizeW = scrW / 2.25 + math.sin(a) * r * 0.7
				local sizeH = scrH / 2.2 + math.cos(a) * r * 0.7
		
				surface.DrawTexturedRect(sizeW, sizeH, scrW * 0.1, scrH * 0.1)
			else
				local txt = TranslateRadialLabel(option[2]) --// Text
				if txt and not options_old then return end
				if paining then
					math.randomseed(math.Round(CurTime() / 5 + num, 0))
					txt = hg.get_status_message(ply)
					math.randomseed(os.time())
				end
				draw.DrawText(txt, "HomigradFont", scrW / 2 + math.sin(a) * r * 0.75, scrH / 2 + math.cos(a) * r * 0.75, colWhite, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		if not paining then
			local centerHover = sqrtCenter <= deadRadius
			local centerAlpha = centerHover and 190 or 95
			surface.SetDrawColor(centerHover and 155 or 0, 0, 0, centerAlpha)
			draw.NoTexture()
			draw.CirclePart(w / 2, h / 2, deadRadius * viewLerp, 24, 1, 0)
			local centerLabel = (isInSubRadial and #radialMenuStack > 0) and (hg.L("radial.back") or "Back") or (hg.L("radial.cancel") or "Cancel")
			draw.SimpleText(centerLabel, "HomigradFontSmall", w / 2, h / 2, Color(255, 255, 255, centerHover and 240 or 140), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			local rawRoleName = (lply.role and lply.role.name) or ""
			local roleKey = rawRoleName ~= "" and ("role." .. string.lower(string.gsub(rawRoleName, "%s+", "_"))) or ""
			local dispRoleName = (roleKey ~= "" and hg.Lang and hg.Lang.Exists(roleKey)) and hg.L(roleKey) or rawRoleName
			draw.SimpleText(lply:GetPlayerName(),"HomigradFontGigantoNormous",scrW * 0.0215* viewLerp,scrH * 0.042, colBack, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText( dispRoleName,"HomigradFontGigantoNormous" ,scrW * 0.0215 * viewLerp,scrH * 0.098, colBack, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			local col = lply:GetPlayerColor():ToColor()
			draw.SimpleText(lply:GetPlayerName(),"HomigradFontGigantoNormous",scrW * 0.02 * viewLerp,scrH * 0.04, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText( dispRoleName,"HomigradFontGigantoNormous" ,scrW * 0.02 * viewLerp,scrH * 0.095, lply.role and lply.role.color or incoentCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			-- какой же тут говнокод все же...
			-- local walkBtn = input.LookupBinding("+walk") or "BIND YOUR +WALK KEY PLEASE. WRITE \"bind alt +walk\" IN CONSOLE FOR THE LOVE OF GOD"
			-- draw.SimpleText(walkBtn .. " | Misc", "HomigradFont", scrW * (0.981 + (0.04 * (1-viewLerp))),scrH * 0.9615, colBack, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			-- draw.SimpleText(walkBtn .. " | Misc", "HomigradFont", scrW * (0.98 + (0.04 * (1-viewLerp))),scrH * 0.96, colWhite, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end
end

local function PopRadialSubMenu()
	local prev = table.remove(radialMenuStack)
	local createFn = hg.CreateRadialMenu or CreateRadialMenu
	if prev == nil or prev == ROOT_MENU_TOKEN then
		table.Empty(radialMenuStack)
		isInSubRadial = false
		createFn(nil, false, true)
	else
		isInSubRadial = true
		createFn(prev, false, true)
	end
end

local function LabelIndicatesRMB(txt)
	if not isstring(txt) or txt == "" then return false end
	local low = string.lower(txt)
	return string.find(low, "rmb", 1, true) ~= nil
		or string.find(txt, "右键", 1, true) ~= nil
		or string.find(low, "пкм", 1, true) ~= nil
end

local function OptionHandlesRMB(option, func)
	if not istable(option) or option[3] then return false end
	if option.allowRMB == true then return true end
	if LabelIndicatesRMB(option[2]) or LabelIndicatesRMB(TranslateRadialLabel(option[2])) then
		return true
	end
	if debug and isfunction(debug.getinfo) and isfunction(func) then
		local info = debug.getinfo(func, "u")
		if info and ((info.nparams or 0) >= 1 or info.isvararg) then
			return true
		end
	end
	return false
end

local function PressRadialMenu(mouseClick)
	if IsValid(menuPanel) and menuPanel.zcsoClosing then return end
	local options = hg.radialOptions

	hook_Run("RadialMenuPressed")

	if not IsValid(menuPanel) then return end

	if not isMouseOnRadial then
		if isInSubRadial and #radialMenuStack > 0 then
			PopRadialSubMenu()
		else
			menuPanel:Close()
		end

		return
	end

	local opt = options[current_option]
	local func = opt and opt[1]

	if mouseClick == 2 and not OptionHandlesRMB(opt, func) then
		if isInSubRadial and #radialMenuStack > 0 then
			PopRadialSubMenu()
		end

		return
	end

	local needed_mouseclick
	if isfunction(func) then needed_mouseclick = func(mouseClick, current_option_select) end

	if needed_mouseclick ~= -1 and IsValid(menuPanel) and mouseClick ~= (needed_mouseclick or 2) and not menuPanel.bAutoClose then
		menuPanel:Close()
	end
end

hg.CreateRadialMenu = CreateRadialMenu
hg.PressRadialMenu = PressRadialMenu

local function IsBuiltinRadialBackend()
	return (hg.PressRadialMenu or PressRadialMenu) == PressRadialMenu
end

hook.Add("OnShowZCityPause", "HG_RadialMenu_EscClose", function()
	if IsValid(MENUPANELHUYHUY) and not MENUPANELHUYHUY.zcsoClosing then
		hook_Run("RadialMenuPressed")
		MENUPANELHUYHUY:Close()

		return false
	end
end)

hook.Add("RadialMenuPressed", "HG_ResetExternalRadialState", function()
	hg._externalRadialOpen = false
end)

function hg.ToggleRadialMenu(buttonCode)
	local ply = IsValid(lply) and lply or LocalPlayer()
	if not IsValid(ply) then
		return
	end

	if ply.organism and ply.organism.otrub then
		return
	end

	local K = hg.Keybinds
	if K then
		K._dispatchingSyntheticBind = true
	end

	local ok, handled = pcall(hook.Run, "PlayerBindPress", ply, "+menu", true, buttonCode)

	if K then
		K._dispatchingSyntheticBind = false
	end

	if not ok then
		ErrorNoHalt("[I-City Keybinds] Radial menu dispatch error: " .. tostring(handled) .. "\n")

		return
	end

	if handled ~= nil then
		return
	end

	local createFn = hg.CreateRadialMenu or CreateRadialMenu
	local pressFn = hg.PressRadialMenu or PressRadialMenu

	if IsBuiltinRadialBackend() then
		if not IsValid(MENUPANELHUYHUY) then
			createFn()
		else
			pressFn(1)
		end
	else
		if not hg._externalRadialOpen then
			hg._externalRadialOpen = true
			createFn()
		else
			hg._externalRadialOpen = false
			pressFn(1)
		end
	end
end

function hg.OpenRadialMenu(buttonCode)
	local ply = IsValid(lply) and lply or LocalPlayer()
	if not IsValid(ply) or (ply.organism and ply.organism.otrub) then
		return
	end

	if IsBuiltinRadialBackend() then
		if not IsValid(MENUPANELHUYHUY) then
			hg.ToggleRadialMenu(buttonCode)
		end
	else
		if not hg._externalRadialOpen then
			hg.ToggleRadialMenu(buttonCode)
			hg._externalRadialOpen = true
		end
	end
end

function hg.CloseOrSelectRadialMenu(buttonCode)
	local pressFn = hg.PressRadialMenu or PressRadialMenu

	if IsBuiltinRadialBackend() then
		if IsValid(MENUPANELHUYHUY) then
			pressFn(1)
		end
	else
		hg._externalRadialOpen = false
		pressFn(1)
	end
end

local firstTime = true
local firstTime2 = true
local firstTime3 = true
local firstTime4 = true
local firstTime5 = true
local firstTime6 = true

-- first time?..

hook.Add("HG_OnOtrub", "resetshit", function(ply)
	if ply == lply then
		hook_Run("RadialMenuPressed")

		if IsValid(menuPanel) then
			menuPanel:Close()
		end
	end
end)

hook.Add( "PlayerBindPress", "PlayerBindPressExample2huy", function( ply, bind, pressed, code )
	if bind == "+menu" and hg.Keybinds and hg.Keybinds.ShouldSuppressEngineBind and hg.Keybinds.ShouldSuppressEngineBind(bind, code) then
		return true
	end

	if string.find(bind, "+menu") then

		if (lply.organism and lply.organism.otrub) then
			return (bind == "+menu") or nil
		end

		if (bind == "+menu") then
			local createFn = hg.CreateRadialMenu or CreateRadialMenu
			local pressFn = hg.PressRadialMenu or PressRadialMenu

			if IsBuiltinRadialBackend() then
				if pressed and not IsValid(MENUPANELHUYHUY) then
					createFn()
				else
					pressFn(1)
				end
			else
				if pressed and not hg._externalRadialOpen then
					hg._externalRadialOpen = true
					createFn()
				else
					hg._externalRadialOpen = false
					pressFn(1)
				end
			end
		else
			if lply:IsAdmin() then return end
		end

		return true
	end
end)

hook.Add("Think", "hg-radial-menu", function()
	local organism = lply.organism
	if (organism and organism.otrub) then

		if IsValid(menuPanel) then
			hook_Run("RadialMenuPressed")
			menuPanel:Close()
		end

		return
	end
	-- The Think only handles an already-open menu. Menu opening is driven by
	-- PlayerBindPress, so leave the Think immediately while it is closed.
	if not IsValid(menuPanel) then return end
	
	if (engine.ActiveGamemode() ~= "sandbox" and input.IsKeyDown(KEY_Q)) or (engine.ActiveGamemode() == "sandbox" and input.IsKeyDown(KEY_C)) then
		if firstTime then
			firstTime = false
			--CreateRadialMenu()
		end

		firstTime4 = true
	else
		if firstTime4 then
			firstTime4 = false
			--PressRadialMenu()
		end

		firstTime = true
	end

	if input.IsMouseDown(MOUSE_LEFT) then
		if firstTime2 then
			firstTime2 = false
			--print("pressed")
		end

		firstTime3 = true
	else
		if firstTime3 then
			firstTime3 = false
			--print("released")
			PressRadialMenu(1)
		end

		firstTime2 = true
	end

	if input.IsMouseDown(MOUSE_RIGHT) then
		if firstTime5 then
			firstTime5 = false
			--print("pressed")
		end

		firstTime6 = true
	else
		if firstTime6 then
			firstTime6 = false
			--print("released")
			PressRadialMenu(2)
		end

		firstTime5 = true
	end
end)

local function dropWeapon()
	RunConsoleCommand("drop")
end

hook.Add("radialOptions", "77", function()
	local organism = lply.organism or {}
	if not organism.otrub and IsValid(lply:GetActiveWeapon()) and lply:GetActiveWeapon():GetClass() ~= "weapon_hands_sh" then
		local tbl = {dropWeapon, hg.L("radial.drop_weapon")}
		hg.radialOptions[#hg.radialOptions + 1] = tbl
	end
end)

hook.Add("radialOptions", "78_loot", function()
	if not IsValid(lply) or not lply:Alive() then return end
	local organism = lply.organism or {}
	if organism.otrub then return end

	local tr = hg.eyeTrace and hg.eyeTrace(lply, 60)
	local ent = tr and tr.Entity
	if not IsValid(ent) then return end

	local target = (hg.RagdollOwner and IsValid(hg.RagdollOwner(ent))) and hg.RagdollOwner(ent) or ent
	if not IsValid(target) or not target:GetNetVar("Inventory") then return end

	hg.radialOptions[#hg.radialOptions + 1] = {
		function()
			RunConsoleCommand("hg_loot")
		end,
		(hg.Lang and hg.Lang.Exists("radial.loot")) and hg.L("radial.loot") or "Search / Loot"
	}
end)

local randomGestures = {
	"wave",
	"salute",
	"halt",
	"group",
	"forward",
	"disagree",
	--"agree",
	"becon",
	{"point", function() RunConsoleCommand("hg_hand_gesture", "point") end},
	{"fuck you", function() RunConsoleCommand("hg_hand_gesture", "fuckyou") end},
	{"thumb_up", function() RunConsoleCommand("hg_hand_gesture" , "thumb_up") end},
}

hook.Add("radialOptions", "7", function()
    local ply = LocalPlayer()
    local organism = ply.organism or {}

    if ply:Alive() and not organism.otrub and hg.GetCurrentCharacter(ply) == ply then
        local pclass = ply.GetPlayerClass and ply:GetPlayerClass()
        if pclass and pclass.CanUseGestures ~= nil and not pclass.CanUseGestures then return end

        -- 职业可选手势白名单（class.GestureWhitelist = { wave = true, ... }）
        local gestures = randomGestures
        if pclass and pclass.GestureWhitelist then
            gestures = {}
            for _, g in ipairs(randomGestures) do
                local id = istable(g) and g[1] or g
                if pclass.GestureWhitelist[id] then
                    gestures[#gestures + 1] = g
                end
            end
        end

		local tbl = {function(mouseClick)
			if mouseClick == 1 then
				local pick = gestures[math.random(#gestures)]
				if istable(pick) then
					pick[2]()
				else
					RunConsoleCommand("act", pick)
				end
				if (ply.NextFoley or 0) < CurTime() then
					ply:EmitSound("player/clothes_generic_foley_0" .. math.random(5) .. ".wav", 55)
					ply.NextFoley = CurTime() + 1
				end
			else
				local commands = {}
				for i, str in ipairs(gestures) do
					local gKey = istable(str) and str[1] or str
					local langKey = "gesture." .. string.gsub(gKey, " ", "_")
					commands[i] = {
						[1] = function()
							if istable(str) then
								str[2]()
							else
								RunConsoleCommand("act", str)
								if (ply.NextFoley or 0) < CurTime() then
									ply:EmitSound("player/clothes_generic_foley_0" .. math.random(5) .. ".wav", 55)
									ply.NextFoley = CurTime() + 1
								end
							end
						end,
						[2] = (hg.Lang and hg.Lang.Exists(langKey)) and hg.L(langKey) or string.NiceName(gKey)
					}
				end
				(hg.CreateRadialMenu or CreateRadialMenu)(commands)
			end
		end, hg.L("radial.do_gesture")}
        hg.radialOptions[#hg.radialOptions + 1] = tbl
    end
end)

local font_size = 50
surface.CreateFont("HG_font", {
	font = "Arial",
	extended = false,
	size = font_size,
	weight = 500,
	outline = true
})

local CurTime = CurTime

local vector_one = Vector( 1, 1, 1 )

local function CopyRight( text, font, x, y, color, ang, scale )
	--render.PushFilterMag( TEXFILTER.ANISOTROPIC )
	--render.PushFilterMin( TEXFILTER.ANISOTROPIC )

	local m = Matrix()
	m:Translate( Vector( x, y, 0 ) )
	m:Rotate( Angle( 0, ang, 0 ) )
	m:Scale( vector_one * ( scale or 1 ) )

	surface.SetFont( font )
	local w, h = surface.GetTextSize( text )

	m:Translate( Vector( -(w / 2)-25, -h / 2, 0 ) )

	cam.PushModelMatrix( m, true )
		draw.RoundedBox(5,0,2,w+52,h+2,Color(0,0,0))
		draw.RoundedBox(5,0,2,w+50,h,Color(255,0,0))
		draw.DrawText( text, font, 25, 0, color )	
	cam.PopModelMatrix()

	--render.PopFilterMag()
	--render.PopFilterMin()
end

--hook.Add("HUDPaint","homigrad-copyright",function()
	--local i = 1
	--CopyRight("ЖДИ ДОКС ЖДИ СВАТ","HomigradFontBig",ScrW()/2 +(math.cos(CurTime()*1)*15*i),ScrH()/2+(math.sin(CurTime()*1)*55*i)+15,Color(255,255,255),math.cos(CurTime()*1)*1,2+math.sin(CurTime()*1)*0.5)
--end)

-- Identifier and EntHints run back-to-back during HUDPaint and request the
-- exact same eye trace. Reuse the result for this player and frame so only
-- the first hook pays for the bone/hull/trace work.
local hudTraceFrame, hudTraceOwner, hudTrace
local function getHudTrace()
	local frame = FrameNumber()
	if hudTraceFrame ~= frame or hudTraceOwner ~= lply then
		hudTraceFrame = frame
		hudTraceOwner = lply
		hudTrace = hg.eyeTrace(lply)
	end
	return hudTrace
end

hook.Add("HUDPaint","Identifier",function()
	if lply.organism and lply.organism.otrub then return end
	if not lply:Alive() then return end
	if lply:GetNetVar("disappearance", nil) then return end 
	
	local trace = getHudTrace()
	
	if not trace then return end

	local Size = math.max(math.min(1 - trace.Fraction, 1), 0.1)
	local x, y = trace.HitPos:ToScreen().x, trace.HitPos:ToScreen().y

	if trace.Hit and (trace.Entity:IsRagdoll() or trace.Entity:IsPlayer()) then
		if trace.Entity.PlayerClassName == "sc_infiltrator" then return end
		if trace.Entity:GetNetVar("disappearance", nil) then return end

		if GetViewEntity() == lply and not lply:InVehicle() then
			local wep = lply:GetActiveWeapon()
			if IsValid(wep) and wep.DrawMedicalAimHUD and hg.GetMedicalAimTarget then
				local medTarget = hg.GetMedicalAimTarget(lply, 60)
				if medTarget == trace.Entity then return end
			end
		end

		draw.NoTexture()

		local col = trace.Entity:GetPlayerColor():ToColor()
		col.a = 255 * Size * 1.5

		local coloutline = (col.r < 50 and col.g < 50 and col.b < 50) and Color(100,100,100) or Color(0,0,0)
		coloutline.a = 255 * Size * 1

		draw.DrawText(trace.Entity:GetPlayerName() or "", "HomigradFontLarge", x + 1, y + 31, coloutline, TEXT_ALIGN_CENTER)

		draw.DrawText(trace.Entity:GetPlayerName() or "", "HomigradFontLarge", x, y + 30, col, TEXT_ALIGN_CENTER)
	end
end)

local hint
local lastValidHintPos
local lastHintEnt
local hg_hints = ConVarExists("hg_hints") and GetConVar("hg_hints") or CreateClientConVar("hg_hints", "1", true, false, "Toggle UI hints")

local HintBackgroundColor = Color( 0, 0, 0, 200 )

hook.Add("HUDPaint","EntHints",function()
	if not hg_hints:GetBool() then return end 
	if lply.organism and lply.organism.otrub then return end
	if not lply:Alive() then return end
	
	local trace = getHudTrace()
	if not trace then return end

	local targetEnt, targetPos = nil, trace.HitPos
	if hg.FindLookInteractEntity then
		local foundEnt, foundPos = hg.FindLookInteractEntity(lply, 84)
		if IsValid(foundEnt) and (foundEnt.HudHintMarkup or foundEnt.UpdateHudHintMarkup) then
			targetEnt = foundEnt
			targetPos = foundPos or foundEnt:WorldSpaceCenter()
		end
	elseif IsValid(trace.Entity) and trace.Entity.HudHintMarkup then
		targetEnt = trace.Entity
		targetPos = trace.HitPos
	end

	local hasTarget = IsValid(targetEnt)
	if hasTarget then
		lastValidHintPos = targetPos
		lastHintEnt = targetEnt
	end

	HintBackgroundColor.a = LerpFT(0.12, HintBackgroundColor.a, hasTarget and 200 or 0)
	if HintBackgroundColor.a < 2 then
		return
	end

	local drawEnt = hasTarget and targetEnt or lastHintEnt
	local drawTrace = {HitPos = lastValidHintPos or trace.HitPos}
	hg.BasicHudHint(drawEnt, drawTrace, hint)
end)

local HintBorderColor = Color(155, 0, 0, 0)

function hg.BasicHudHint(ent, trace)
	if IsValid(ent) and isfunction(ent.UpdateHudHintMarkup) and (not ent.HudHintMarkup or ent._hudHintRev ~= hg._hudHintRev) then
		ent:UpdateHudHintMarkup()
		ent._hudHintRev = hg._hudHintRev
	end

	hint = (IsValid(ent) and ent.HudHintMarkup) or hint

	if not hint then return end

	local sw, sh = ScrW(), ScrH()
	local screenPos = trace.HitPos:ToScreen()
	local padX = math.max(ScreenScale(5), 10)
	local padY = math.max(ScreenScale(3), 6)
	local boxW = hint:GetWidth() + padX * 2
	local boxH = hint:GetHeight() + padY * 2

	local x = math.Clamp(screenPos.x, boxW * 0.5 + 12, sw - boxW * 0.5 - 12)
	local y = math.Clamp(screenPos.y + 84, boxH * 0.5 + 12, sh - boxH - 42)
	local boxX = x - boxW * 0.5
	local boxY = y - padY

	surface.SetDrawColor(12, 12, 15, HintBackgroundColor.a)
	surface.DrawRect(boxX, boxY, boxW, boxH)

	HintBorderColor.a = math.floor(HintBackgroundColor.a * 0.65)
	surface.SetDrawColor(HintBorderColor)
	surface.DrawOutlinedRect(boxX, boxY, boxW, boxH, 1)

	hint:Draw(x, y, TEXT_ALIGN_CENTER, nil, 240 * (HintBackgroundColor.a / 200), TEXT_ALIGN_CENTER)

	local subText = nil
	if IsValid(ent) and ent.AdditionalInfoFunc then
		local str = ent.AdditionalInfoFunc()
		if isstring(str) and str ~= "" then
			subText = str
		end
	end

	if IsValid(ent) and ent:IsWeapon() and not IsValid(ent:GetOwner()) and IsValid(lply) then
		local cls = ent:GetClass()
		if lply:HasWeapon(cls) then
			if ent:Clip1() > 0 then
				subText = (hg.Lang and hg.Lang.Exists("hint.strip_ammo")) and hg.L("hint.strip_ammo") or "[Strip Ammo]"
			end
		elseif hg.weaponInv and hg.weaponInv.CanInsert and ent.weaponInvCategory then
			local ok, canInsert = pcall(hg.weaponInv.CanInsert, lply, ent)
			if ok and canInsert == false and lply.weaponInv and lply.weaponInv[ent.weaponInvCategory] then
				local oldWep = lply.weaponInv[ent.weaponInvCategory][1]
				if IsValid(oldWep) then
					local oldName = (hg.WeaponSelector and hg.WeaponSelector.GetPrintName and hg.WeaponSelector.GetPrintName(oldWep)) or oldWep:GetPrintName()
					subText = (hg.Lang and hg.Lang.Exists("hint.replace_weapon")) and hg.L("hint.replace_weapon", oldName) or ("[Replace: " .. tostring(oldName) .. "]")
				end
			end
		end
	end

	if isstring(subText) and subText ~= "" then
		surface.SetFont("ZCity_HudHintSub")
		local w = surface.GetTextSize(subText)
		local alpha = math.floor(240 * (HintBackgroundColor.a / 200))
		surface.SetTextColor(0, 0, 0, alpha)
		surface.SetTextPos(math.Clamp(x - w * 0.5, 8, sw - w - 8) + 1, boxY + boxH + math.max(ScreenScale(2), 4) + 1)
		surface.DrawText(subText)
		surface.SetTextColor(255, 225, 195, alpha)
		surface.SetTextPos(math.Clamp(x - w * 0.5, 8, sw - w - 8), boxY + boxH + math.max(ScreenScale(2), 4))
		surface.DrawText(subText)
	end
end

-- Now playable :steamhappy:
-- No. fuc kyouy
if game.SinglePlayer() then
	hook.Add("HUDPaint","Exit the singleplayer",function()
		draw.SimpleText(hg.L("hud.sp_warning_1"), "HomigradFontMedium", ScrW() / 2,ScrH() / 2, nil, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(hg.L("hud.sp_warning_2"), "HomigradFontMedium", ScrW() / 2,ScrH() * 7 / 12, nil,TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end)
end
