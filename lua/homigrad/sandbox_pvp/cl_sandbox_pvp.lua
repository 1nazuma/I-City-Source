if engine.ActiveGamemode() ~= "sandbox" then return end

hg = hg or {}
hg.SandboxPVP = hg.SandboxPVP or {}
local PVP = hg.SandboxPVP

local hg_pvp_show_spawns = ConVarExists("hg_pvp_show_spawns") and GetConVar("hg_pvp_show_spawns")
	or CreateClientConVar("hg_pvp_show_spawns", "1", true, false, "Show 3D PVP spawn-point beacons for admins.", 0, 1)

local function PVPL(key, fallback, ...)
	if hg.Lang and hg.Lang.Exists(key) then
		return hg.L(key, ...)
	end
	return fallback
end

local clientState = {
	state = PVP.STATE_IDLE,
	countdownEnd = 0,
	roundStartTime = 0,
	endedUntil = 0,
	lastWinner = 0,
	scores = { [1] = 0, [2] = 0 },
	autoStart = true,
	resetOnStart = true,
	lockBuild = true,
	cleanCorpses = false,
	infiniteHandcuffs = true,
	softTimeLimit = 180,
	hardTimeLimit = 300,
	softLimitTriggered = false,
	lastWinReason = "",
	factions = {
		[1] = { name = "Alpha", className = "default", spawnCount = 0 },
		[2] = { name = "Bravo", className = "default", spawnCount = 0 },
	},
	classes = { "default" },
	players = {},
	playerByIdx = {},
}

function PVP.GetClientState()
	return clientState
end

local adminSpawns = { [1] = {}, [2] = {} }
local pvpFrame = nil
local lastCountdownBeep = -1

local colBg = Color(16, 16, 20, 240)
local colCard = Color(26, 26, 32, 235)
local colBorder = Color(72, 72, 82, 210)
local colAccentRed = Color(195, 45, 45, 255)
local colFacA = Color(75, 145, 245, 255)
local colFacB = Color(225, 75, 75, 255)
local colSpec = Color(155, 160, 170, 255)
local colReady = Color(70, 205, 105, 255)
local colNotReady = Color(165, 165, 175, 220)
local colWarn = Color(255, 175, 75, 255)
local colSub = Color(195, 198, 208, 235)

local function SendAction(action, writer)
	net.Start("ICity_SBPVP_Action")
	net.WriteString(action)
	if writer then
		writer()
	end
	net.SendToServer()
end

local function GetStateLabel(st)
	if st == PVP.STATE_PREP then return PVPL("sbpvp.state.prep", "PREPARING") end
	if st == PVP.STATE_COUNTDOWN then return PVPL("sbpvp.state.countdown", "COUNTDOWN") end
	if st == PVP.STATE_ACTIVE then return PVPL("sbpvp.state.active", "ACTIVE") end
	if st == PVP.STATE_ENDED then return PVPL("sbpvp.state.ended", "ENDED") end
	return PVPL("sbpvp.state.idle", "OFF")
end

local function RefreshPVPMenu()
	if not IsValid(pvpFrame) then return end
	if pvpFrame._RefreshUI then
		pvpFrame:_RefreshUI()
	end
end

net.Receive("ICity_SBPVP_Sync", function()
	local prevSoft = clientState.softLimitTriggered
	clientState.state = net.ReadUInt(4)
	clientState.countdownEnd = net.ReadFloat()
	clientState.roundStartTime = net.ReadFloat()
	clientState.endedUntil = net.ReadFloat()
	clientState.lastWinner = net.ReadUInt(3)
	clientState.scores[1] = net.ReadUInt(16)
	clientState.scores[2] = net.ReadUInt(16)
	clientState.autoStart = net.ReadBool()
	clientState.resetOnStart = net.ReadBool()
	clientState.lockBuild = net.ReadBool()
	clientState.cleanCorpses = net.ReadBool()
	clientState.infiniteHandcuffs = net.ReadBool()
	clientState.softTimeLimit = net.ReadUInt(12)
	clientState.hardTimeLimit = net.ReadUInt(12)
	clientState.softLimitTriggered = net.ReadBool()
	clientState.lastWinReason = net.ReadString()

	if not prevSoft and clientState.softLimitTriggered and clientState.state == PVP.STATE_ACTIVE then
		surface.PlaySound("buttons/blip2.wav")
	end

	if clientState.state == PVP.STATE_ACTIVE and PVP.OnActiveRoundStarted then
		PVP.OnActiveRoundStarted()
	end

	for fac = 1, 2 do
		clientState.factions[fac].name = net.ReadString()
		clientState.factions[fac].className = net.ReadString()
		clientState.factions[fac].spawnCount = net.ReadUInt(8)
	end

	local clsCount = net.ReadUInt(8)
	local classes = {}
	for i = 1, clsCount do
		classes[i] = net.ReadString()
	end
	clientState.classes = (#classes > 0) and classes or { "default" }

	local pCount = net.ReadUInt(8)
	local list = {}
	local byIdx = {}
	for i = 1, pCount do
		local entry = {
			entIdx = net.ReadUInt(12),
			faction = net.ReadUInt(2),
			ready = net.ReadBool(),
			alive = net.ReadBool(),
			incap = net.ReadBool(),
			inSpec = net.ReadBool(),
			isParticipant = net.ReadBool(),
			cuffed = net.ReadBool(),
		}
		list[i] = entry
		if entry.entIdx > 0 then
			byIdx[entry.entIdx] = entry
		end
	end
	clientState.players = list
	clientState.playerByIdx = byIdx

	RefreshPVPMenu()
end)

net.Receive("ICity_SBPVP_Spawns", function()
	for fac = 1, 2 do
		local n = net.ReadUInt(8)
		local list = {}
		for i = 1, n do
			list[i] = {
				pos = net.ReadVector(),
				ang = net.ReadAngle(),
			}
		end
		adminSpawns[fac] = list
	end
end)

local function StyleButton(btn, bgIdle, bgHover, borderCol, textFn)
	btn:SetText("")
	btn.Paint = function(self, w, h)
		local bg = self:IsHovered() and bgHover or bgIdle
		surface.SetDrawColor(bg)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(borderCol or colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		local txt = isfunction(textFn) and textFn() or tostring(textFn or "")
		draw.SimpleText(txt, "HomigradFontSmall", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

local function OpenPVPMenu()
	if IsValid(pvpFrame) then
		pvpFrame:Close()
		pvpFrame = nil
	end

	SendAction("request_sync")

	local sw, sh = ScrW(), ScrH()
	local fw = math.min(780, sw - 40)
	local fh = math.min(620, sh - 32)

	local frame = vgui.Create("DFrame")
	frame:SetSize(fw, fh)
	frame:Center()
	frame:SetTitle("")
	frame:MakePopup()
	frame:ShowCloseButton(true)
	pvpFrame = frame

	frame.Paint = function(self, w, h)
		surface.SetDrawColor(colBg)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colAccentRed)
		surface.DrawRect(0, 0, w, 3)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local scoreText = string.format("%s  %d : %d  %s", clientState.factions[1].name, clientState.scores[1], clientState.scores[2], clientState.factions[2].name)
		draw.SimpleText(PVPL("sbpvp.title", "Sandbox Custom PVP"), "HomigradFont", 16, 20, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(GetStateLabel(clientState.state) .. "   |   " .. scoreText, "HomigradFontSmall", w - 50, 20, colSub, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local activeTab = "lobby"
	local tabBar = vgui.Create("DPanel", frame)
	tabBar:SetPos(12, 40)
	tabBar:SetSize(fw - 24, 30)
	tabBar.Paint = function() end

	local contentArea = vgui.Create("DPanel", frame)
	contentArea:SetPos(12, 76)
	contentArea:SetSize(fw - 24, fh - 88)
	contentArea.Paint = function() end

	local lobbyPanel = vgui.Create("DPanel", contentArea)
	lobbyPanel:Dock(FILL)
	lobbyPanel.Paint = function() end

	local adminPanel = vgui.Create("DPanel", contentArea)
	adminPanel:Dock(FILL)
	adminPanel:SetVisible(false)
	adminPanel.Paint = function() end

	local isAdmin = IsValid(LocalPlayer()) and LocalPlayer():IsAdmin()

	local function SwitchTab(tab)
		activeTab = tab
		lobbyPanel:SetVisible(tab == "lobby")
		adminPanel:SetVisible(tab == "admin" and isAdmin)
	end

	local lobbyTabBtn = vgui.Create("DButton", tabBar)
	lobbyTabBtn:SetPos(0, 0)
	lobbyTabBtn:SetSize(160, 28)
	StyleButton(lobbyTabBtn, Color(36, 36, 44, 240), Color(55, 55, 65, 240), colBorder, function()
		return PVPL("sbpvp.tab.lobby", "Lobby")
	end)
	lobbyTabBtn.DoClick = function()
		SwitchTab("lobby")
		surface.PlaySound("shitty/tap-resonant.wav")
	end

	if isAdmin then
		local adminTabBtn = vgui.Create("DButton", tabBar)
		adminTabBtn:SetPos(166, 0)
		adminTabBtn:SetSize(180, 28)
		StyleButton(adminTabBtn, Color(36, 36, 44, 240), Color(70, 42, 44, 240), colAccentRed, function()
			return PVPL("sbpvp.tab.admin", "Admin Controls")
		end)
		adminTabBtn.DoClick = function()
			SwitchTab("admin")
			surface.PlaySound("shitty/tap-resonant.wav")
		end
	end

	local loadoutsBtn = vgui.Create("DButton", tabBar)
	loadoutsBtn:SetPos(tabBar:GetWide() - 190, 0)
	loadoutsBtn:SetSize(190, 28)
	StyleButton(loadoutsBtn, Color(36, 56, 78, 240), Color(48, 76, 108, 245), colFacA, function()
		return PVPL("sbpvp.open_loadouts", "Loadout Presets")
	end)
	loadoutsBtn.DoClick = function()
		RunConsoleCommand("hg_loadouts_menu")
		surface.PlaySound("shitty/tap-resonant.wav")
	end

	local aarBtn = vgui.Create("DButton", tabBar)
	aarBtn:SetPos(tabBar:GetWide() - 366, 0)
	aarBtn:SetSize(170, 28)
	StyleButton(aarBtn, Color(46, 52, 36, 240), Color(66, 78, 48, 245), colWarn, function()
		return PVPL("sbpvp.open_aar", "AAR / Replay")
	end)
	aarBtn.DoClick = function()
		if PVP.OpenAARMenu then
			PVP.OpenAARMenu()
		else
			RunConsoleCommand("hg_pvp_aar")
		end
		surface.PlaySound("shitty/tap-resonant.wav")
	end

	-- === LOBBY TAB ===
	local cw, ch = contentArea:GetWide(), contentArea:GetTall()
	local colGap = 10
	local colW = math.floor((cw - colGap * 2) / 3)
	local listH = ch - 60

	local colScrolls = {}
	local colDefs = {
		{ fac = 1, x = 0, color = colFacA, joinKey = "sbpvp.join_a", joinFb = "Join Faction A" },
		{ fac = 2, x = colW + colGap, color = colFacB, joinKey = "sbpvp.join_b", joinFb = "Join Faction B" },
		{ fac = 0, x = (colW + colGap) * 2, color = colSpec, joinKey = "sbpvp.join_spec", joinFb = "Join Spectator" },
	}

	for _, def in ipairs(colDefs) do
		local card = vgui.Create("DPanel", lobbyPanel)
		card:SetPos(def.x, 0)
		card:SetSize(colW, listH)
		card.Paint = function(self, w, h)
			surface.SetDrawColor(colCard)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(def.color)
			surface.DrawRect(0, 0, w, 3)
			surface.SetDrawColor(colBorder)
			surface.DrawOutlinedRect(0, 0, w, h, 1)

			local header
			local sub = ""
			if def.fac == 1 or def.fac == 2 then
				local fc = clientState.factions[def.fac]
				header = fc.name
				sub = PVPL("sbpvp.class_prefix", "Class: ") .. fc.className .. "  |  " .. tostring(fc.spawnCount) .. " sp"
			else
				header = PVPL("sbpvp.spectators", "Spectators")
				sub = PVPL("sbpvp.spec_sub", "Free Observer")
			end
			draw.SimpleText(header, "HomigradFont", 12, 20, def.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(sub, "ZCity_Tiny", 12, 38, colSub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		local scroll = vgui.Create("DScrollPanel", card)
		scroll:SetPos(8, 52)
		scroll:SetSize(colW - 16, listH - 96)
		colScrolls[def.fac] = scroll

		local joinBtn = vgui.Create("DButton", card)
		joinBtn:SetPos(8, listH - 36)
		joinBtn:SetSize(colW - 16, 28)
		StyleButton(joinBtn, Color(38, 40, 48, 240), Color(62, 66, 78, 245), def.color, function()
			return PVPL(def.joinKey, def.joinFb)
		end)
		joinBtn.DoClick = function()
			SendAction("join_faction", function()
				net.WriteUInt(def.fac, 2)
			end)
			surface.PlaySound("shitty/tap-resonant.wav")
		end
	end

	local readyBtn = vgui.Create("DButton", lobbyPanel)
	readyBtn:SetPos(0, ch - 48)
	readyBtn:SetSize(cw, 44)
	readyBtn:SetText("")
	readyBtn.Paint = function(self, w, h)
		local lp = LocalPlayer()
		local me = IsValid(lp) and clientState.playerByIdx[lp:EntIndex()] or nil
		local isReady = me and me.ready or false
		local canReady = (clientState.state == PVP.STATE_PREP or clientState.state == PVP.STATE_COUNTDOWN) and me and (me.faction == 1 or me.faction == 2)

		local bg
		if not canReady then
			bg = Color(42, 42, 48, 210)
		elseif isReady then
			bg = self:IsHovered() and Color(46, 148, 72, 245) or Color(34, 120, 56, 235)
		else
			bg = self:IsHovered() and Color(165, 48, 48, 245) or Color(128, 34, 34, 235)
		end

		surface.SetDrawColor(bg)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(isReady and colReady or colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local label
		if clientState.state == PVP.STATE_IDLE then
			label = PVPL("sbpvp.lobby_closed", "PVP lobby is currently closed (admin can open)")
		elseif clientState.state == PVP.STATE_ACTIVE then
			label = PVPL("sbpvp.round_running", "Round in progress...")
		elseif not me or (me.faction ~= 1 and me.faction ~= 2) then
			label = PVPL("sbpvp.join_first", "Join a faction before readying up")
		elseif isReady then
			label = (clientState.state == PVP.STATE_COUNTDOWN)
				and PVPL("sbpvp.cancel_ready", "READY  (Click to Cancel Countdown)")
				or PVPL("sbpvp.unready_btn", "READY  (Click to Unready)")
		else
			label = PVPL("sbpvp.ready_btn", "CLICK TO READY UP")
		end
		draw.SimpleText(label, "HomigradFont", w * 0.5, h * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	readyBtn.DoClick = function()
		SendAction("toggle_ready")
		surface.PlaySound("buttons/button14.wav")
	end

	-- === ADMIN TAB ===
	local nameEntries = {}
	local classCombos = {}
	local softWang, hardWang
	local syncingAdminUI = false

	if isAdmin then
		local topRow = vgui.Create("DPanel", adminPanel)
		topRow:SetPos(0, 0)
		topRow:SetSize(cw, 40)
		topRow.Paint = function() end

		local btnW = math.floor((cw - 18) / 4)
		local toggleModeBtn = vgui.Create("DButton", topRow)
		toggleModeBtn:SetPos(0, 0)
		toggleModeBtn:SetSize(btnW, 34)
		StyleButton(toggleModeBtn, Color(42, 42, 52, 240), Color(62, 62, 76, 240), colAccentRed, function()
			return (clientState.state == PVP.STATE_IDLE)
				and PVPL("sbpvp.admin.enable", "Open PVP Lobby")
				or PVPL("sbpvp.admin.disable", "Close PVP Mode")
		end)
		toggleModeBtn.DoClick = function()
			SendAction("set_enabled", function()
				net.WriteBool(clientState.state == PVP.STATE_IDLE)
			end)
			surface.PlaySound("buttons/button14.wav")
		end

		local forceStartBtn = vgui.Create("DButton", topRow)
		forceStartBtn:SetPos(btnW + 6, 0)
		forceStartBtn:SetSize(btnW, 34)
		StyleButton(forceStartBtn, Color(34, 96, 52, 240), Color(46, 128, 68, 240), colReady, function()
			return PVPL("sbpvp.admin.force_start", "Force Start (5s)")
		end)
		forceStartBtn.DoClick = function()
			SendAction("force_start")
			surface.PlaySound("buttons/button14.wav")
		end

		local forceEndBtn = vgui.Create("DButton", topRow)
		forceEndBtn:SetPos((btnW + 6) * 2, 0)
		forceEndBtn:SetSize(btnW, 34)
		StyleButton(forceEndBtn, Color(120, 36, 36, 240), Color(160, 48, 48, 240), colAccentRed, function()
			return PVPL("sbpvp.admin.force_end", "Force End Round")
		end)
		forceEndBtn.DoClick = function()
			SendAction("force_end")
			surface.PlaySound("buttons/button14.wav")
		end

		local resetScoresBtn = vgui.Create("DButton", topRow)
		resetScoresBtn:SetPos((btnW + 6) * 3, 0)
		resetScoresBtn:SetSize(cw - (btnW + 6) * 3, 34)
		StyleButton(resetScoresBtn, Color(46, 46, 54, 240), Color(68, 68, 78, 240), colBorder, function()
			return PVPL("sbpvp.admin.reset_scores", "Reset Scores")
		end)
		resetScoresBtn.DoClick = function()
			SendAction("reset_scores")
			surface.PlaySound("shitty/tap-resonant.wav")
		end

		local rulesBar = vgui.Create("DPanel", adminPanel)
		rulesBar:SetPos(0, 44)
		rulesBar:SetSize(cw, 68)
		rulesBar.Paint = function(self, w, h)
			surface.SetDrawColor(colCard)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(colBorder)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end

		local ruleRow1 = {
			{ key = "autoStart", labelKey = "sbpvp.rule.auto_start", fb = "Auto-Start When All Ready" },
			{ key = "resetOnStart", labelKey = "sbpvp.rule.reset_spawn", fb = "Respawn Players on Start" },
			{ key = "lockBuild", labelKey = "sbpvp.rule.lock_build", fb = "Lock Build/Noclip in Round" },
		}
		local rw1 = math.floor((cw - (#ruleRow1 + 1) * 6) / #ruleRow1)
		for i, rdef in ipairs(ruleRow1) do
			local rbtn = vgui.Create("DButton", rulesBar)
			rbtn:SetPos(6 + (i - 1) * (rw1 + 6), 5)
			rbtn:SetSize(rw1, 26)
			StyleButton(rbtn, Color(38, 38, 46, 240), Color(58, 58, 70, 240), colBorder, function()
				local on = clientState[rdef.key] == true
				return (on and "[ON] " or "[OFF] ") .. PVPL(rdef.labelKey, rdef.fb)
			end)
			rbtn.DoClick = function()
				SendAction("set_rule", function()
					net.WriteString(rdef.key)
					net.WriteBool(not (clientState[rdef.key] == true))
				end)
				surface.PlaySound("shitty/tap-resonant.wav")
			end
		end

		local ruleRow2 = {
			{ key = "cleanCorpses", labelKey = "sbpvp.rule.clean_corpses", fb = "Keep Map (Clear Corpses Only)" },
			{ key = "infiniteHandcuffs", labelKey = "sbpvp.rule.inf_cuffs", fb = "Infinite Handcuffs" },
		}
		local rw2 = math.floor((cw - (#ruleRow2 + 1) * 6) / #ruleRow2)
		for i, rdef in ipairs(ruleRow2) do
			local rbtn = vgui.Create("DButton", rulesBar)
			rbtn:SetPos(6 + (i - 1) * (rw2 + 6), 36)
			rbtn:SetSize(rw2, 26)
			StyleButton(rbtn, Color(38, 38, 46, 240), Color(58, 58, 70, 240), colBorder, function()
				local on = clientState[rdef.key] == true
				return (on and "[ON] " or "[OFF] ") .. PVPL(rdef.labelKey, rdef.fb)
			end)
			rbtn.DoClick = function()
				SendAction("set_rule", function()
					net.WriteString(rdef.key)
					net.WriteBool(not (clientState[rdef.key] == true))
				end)
				surface.PlaySound("shitty/tap-resonant.wav")
			end
		end

		local timersBar = vgui.Create("DPanel", adminPanel)
		timersBar:SetPos(0, 118)
		timersBar:SetSize(cw, 38)
		timersBar.Paint = function(self, w, h)
			surface.SetDrawColor(colCard)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(colBorder)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end

		local softLbl = vgui.Create("DLabel", timersBar)
		softLbl:SetPos(12, 8)
		softLbl:SetSize(160, 22)
		softLbl:SetFont("ZCity_Tiny")
		softLbl:SetTextColor(colSub)
		softLbl:SetText(PVPL("sbpvp.admin.soft_limit", "Soft Reveal Limit (s):"))

		softWang = vgui.Create("DNumberWang", timersBar)
		softWang:SetPos(174, 7)
		softWang:SetSize(74, 24)
		softWang:SetMinMax(0, 3600)
		softWang:SetDecimals(0)
		softWang:SetValue(clientState.softTimeLimit)

		local hardLbl = vgui.Create("DLabel", timersBar)
		hardLbl:SetPos(264, 8)
		hardLbl:SetSize(160, 22)
		hardLbl:SetFont("ZCity_Tiny")
		hardLbl:SetTextColor(colSub)
		hardLbl:SetText(PVPL("sbpvp.admin.hard_limit", "Hard Round Limit (s):"))

		hardWang = vgui.Create("DNumberWang", timersBar)
		hardWang:SetPos(426, 7)
		hardWang:SetSize(74, 24)
		hardWang:SetMinMax(0, 3600)
		hardWang:SetDecimals(0)
		hardWang:SetValue(clientState.hardTimeLimit)

		local hintLbl = vgui.Create("DLabel", timersBar)
		hintLbl:SetPos(512, 8)
		hintLbl:SetSize(112, 22)
		hintLbl:SetFont("ZCity_Tiny")
		hintLbl:SetTextColor(colNotReady)
		hintLbl:SetText(PVPL("sbpvp.admin.timers_hint", "0 = disabled"))

		local timersApplyBtn = vgui.Create("DButton", timersBar)
		timersApplyBtn:SetPos(cw - 116, 6)
		timersApplyBtn:SetSize(108, 26)
		StyleButton(timersApplyBtn, Color(42, 62, 92, 240), Color(56, 84, 124, 240), colWarn, function()
			return PVPL("sbpvp.admin.timers_apply", "Apply Timers")
		end)
		timersApplyBtn.DoClick = function()
			local sVal = IsValid(softWang) and math.Clamp(math.floor(softWang:GetValue() or 0), 0, 3600) or clientState.softTimeLimit
			local hVal = IsValid(hardWang) and math.Clamp(math.floor(hardWang:GetValue() or 0), 0, 3600) or clientState.hardTimeLimit
			SendAction("set_timers", function()
				net.WriteUInt(sVal, 12)
				net.WriteUInt(hVal, 12)
			end)
			surface.PlaySound("buttons/button14.wav")
		end

		for fac = 1, 2 do
			local fcColor = (fac == 1) and colFacA or colFacB
			local card = vgui.Create("DPanel", adminPanel)
			card:SetPos(0, 164 + (fac - 1) * 138)
			card:SetSize(cw, 130)
			card.Paint = function(self, w, h)
				surface.SetDrawColor(colCard)
				surface.DrawRect(0, 0, w, h)
				surface.SetDrawColor(fcColor)
				surface.DrawRect(0, 0, 4, h)
				surface.SetDrawColor(colBorder)
				surface.DrawOutlinedRect(0, 0, w, h, 1)

				local title = (fac == 1 and "Faction A  -  " or "Faction B  -  ") .. clientState.factions[fac].name
				draw.SimpleText(title, "HomigradFont", 14, 18, fcColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText(PVPL("sbpvp.admin.spawns", "Spawn Points: ") .. tostring(clientState.factions[fac].spawnCount), "HomigradFontSmall", w - 14, 18, colSub, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end

			local nameLbl = vgui.Create("DLabel", card)
			nameLbl:SetPos(14, 40)
			nameLbl:SetSize(120, 22)
			nameLbl:SetFont("ZCity_Tiny")
			nameLbl:SetTextColor(colSub)
			nameLbl:SetText(PVPL("sbpvp.admin.faction_name", "Faction Name:"))

			local nameEntry = vgui.Create("DTextEntry", card)
			nameEntry:SetPos(130, 38)
			nameEntry:SetSize(190, 26)
			nameEntry:SetFont("ZCity_Tiny")
			nameEntry:SetText(clientState.factions[fac].name)
			nameEntries[fac] = nameEntry

			local clsLbl = vgui.Create("DLabel", card)
			clsLbl:SetPos(338, 40)
			clsLbl:SetSize(120, 22)
			clsLbl:SetFont("ZCity_Tiny")
			clsLbl:SetTextColor(colSub)
			clsLbl:SetText(PVPL("sbpvp.admin.faction_class", "Bound Class:"))

			local clsCombo = vgui.Create("DComboBox", card)
			clsCombo:SetPos(456, 38)
			clsCombo:SetSize(180, 26)
			clsCombo:SetFont("ZCity_Tiny")
			clsCombo:SetSortItems(false)
			classCombos[fac] = clsCombo

			local applyBtn = vgui.Create("DButton", card)
			applyBtn:SetPos(644, 38)
			applyBtn:SetSize(cw - 658, 26)
			StyleButton(applyBtn, Color(42, 62, 92, 240), Color(56, 84, 124, 240), fcColor, function()
				return PVPL("sbpvp.admin.apply", "Apply")
			end)
			applyBtn.DoClick = function()
				local chosenName = IsValid(nameEntry) and nameEntry:GetValue() or clientState.factions[fac].name
				local _, chosenCls = nil, clientState.factions[fac].className
				if IsValid(clsCombo) then
					local _, data = clsCombo:GetSelected()
					if isstring(data) and data ~= "" then
						chosenCls = data
					end
				end
				SendAction("set_faction", function()
					net.WriteUInt(fac, 2)
					net.WriteString(chosenName)
					net.WriteString(chosenCls)
				end)
				surface.PlaySound("buttons/button14.wav")
			end

			local spBtnW = math.floor((cw - 40) / 3)
			local addSpBtn = vgui.Create("DButton", card)
			addSpBtn:SetPos(14, 84)
			addSpBtn:SetSize(spBtnW, 32)
			StyleButton(addSpBtn, Color(38, 62, 46, 240), Color(50, 86, 62, 240), colReady, function()
				return PVPL("sbpvp.admin.add_spawn", "Add Spawn Here")
			end)
			addSpBtn.DoClick = function()
				SendAction("add_spawn_here", function()
					net.WriteUInt(fac, 2)
				end)
				surface.PlaySound("buttons/button14.wav")
			end

			local undoSpBtn = vgui.Create("DButton", card)
			undoSpBtn:SetPos(20 + spBtnW, 84)
			undoSpBtn:SetSize(spBtnW, 32)
			StyleButton(undoSpBtn, Color(52, 48, 42, 240), Color(78, 70, 56, 240), colWarn, function()
				return PVPL("sbpvp.admin.undo_spawn", "Undo Last Spawn")
			end)
			undoSpBtn.DoClick = function()
				SendAction("undo_spawn", function()
					net.WriteUInt(fac, 2)
				end)
				surface.PlaySound("shitty/tap-resonant.wav")
			end

			local clrSpBtn = vgui.Create("DButton", card)
			clrSpBtn:SetPos(26 + spBtnW * 2, 84)
			clrSpBtn:SetSize(cw - (40 + spBtnW * 2), 32)
			StyleButton(clrSpBtn, Color(78, 34, 34, 240), Color(112, 44, 44, 240), colAccentRed, function()
				return PVPL("sbpvp.admin.clear_spawns", "Clear Spawns")
			end)
			clrSpBtn.DoClick = function()
				SendAction("clear_spawns", function()
					net.WriteUInt(fac, 2)
				end)
				surface.PlaySound("shitty/tap-resonant.wav")
			end
		end

		local bottomBar = vgui.Create("DPanel", adminPanel)
		bottomBar:SetPos(0, 442)
		bottomBar:SetSize(cw, 56)
		bottomBar.Paint = function(self, w, h)
			surface.SetDrawColor(colCard)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(colBorder)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
			draw.SimpleText(PVPL("sbpvp.admin.tool_hint", "Tip: Use Toolgun [I-City -> PVP Spawns]: LMB = A, RMB = B, R = Remove"), "ZCity_Tiny", 14, h - 14, colSub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		local beaconBtn = vgui.Create("DButton", bottomBar)
		beaconBtn:SetPos(14, 8)
		beaconBtn:SetSize(250, 26)
		StyleButton(beaconBtn, Color(42, 42, 52, 240), Color(62, 62, 76, 240), colBorder, function()
			return (hg_pvp_show_spawns:GetBool() and "[ON] " or "[OFF] ") .. PVPL("sbpvp.admin.show_beacons", "3D Spawn Beacons")
		end)
		beaconBtn.DoClick = function()
			RunConsoleCommand("hg_pvp_show_spawns", hg_pvp_show_spawns:GetBool() and "0" or "1")
			surface.PlaySound("shitty/tap-resonant.wav")
		end

		local saveBtn = vgui.Create("DButton", bottomBar)
		saveBtn:SetPos(274, 8)
		saveBtn:SetSize(220, 26)
		StyleButton(saveBtn, Color(38, 68, 92, 240), Color(52, 92, 126, 240), colFacA, function()
			return PVPL("sbpvp.admin.save_cfg", "Save Map Config")
		end)
		saveBtn.DoClick = function()
			SendAction("save_config")
			surface.PlaySound("buttons/button14.wav")
		end
	end

	frame._RefreshUI = function()
		for fac, scroll in pairs(colScrolls) do
			if IsValid(scroll) then
				scroll:Clear()
				local y = 2
				for _, pdata in ipairs(clientState.players) do
					if pdata.faction ~= fac then continue end
					local ent = Entity(pdata.entIdx)
					local nick = IsValid(ent) and ent:Nick() or ("#" .. tostring(pdata.entIdx))

					local row = vgui.Create("DPanel", scroll)
					row:SetPos(0, y)
					row:SetSize(colW - 22, 28)
					row.Paint = function(self, w, h)
						surface.SetDrawColor(36, 36, 44, 225)
						surface.DrawRect(0, 0, w, h)
						local tagCol = colNotReady
						local tagTxt = ""
						if clientState.state == PVP.STATE_ACTIVE and pdata.isParticipant then
							if pdata.inSpec or not pdata.alive then
								tagCol = colAccentRed
								tagTxt = "DEAD"
							elseif pdata.incap then
								tagCol = colWarn
								tagTxt = "KO"
							elseif pdata.cuffed then
								tagCol = colWarn
								tagTxt = "CUFFED"
							else
								tagCol = colReady
								tagTxt = "ALIVE"
							end
						elseif fac == 1 or fac == 2 then
							if pdata.ready then
								tagCol = colReady
								tagTxt = "READY"
							else
								tagCol = colNotReady
								tagTxt = "WAIT"
							end
						else
							tagCol = colSpec
							tagTxt = "SPEC"
						end
						surface.SetDrawColor(tagCol)
						surface.DrawRect(0, 0, 3, h)
						draw.SimpleText(nick, "ZCity_Tiny", 10, h * 0.5, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
						draw.SimpleText(tagTxt, "ZCity_Tiny", w - 8, h * 0.5, tagCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
					end
					y = y + 32
				end
			end
		end

		if isAdmin and not syncingAdminUI then
			syncingAdminUI = true
			if IsValid(softWang) and not softWang:HasFocus() then
				softWang:SetValue(clientState.softTimeLimit)
			end
			if IsValid(hardWang) and not hardWang:HasFocus() then
				hardWang:SetValue(clientState.hardTimeLimit)
			end
			for fac = 1, 2 do
				local ne = nameEntries[fac]
				if IsValid(ne) and not ne:HasFocus() then
					ne:SetText(clientState.factions[fac].name)
				end
				local cc = classCombos[fac]
				if IsValid(cc) and not cc:IsMenuOpen() then
					cc:Clear()
					local targetCls = clientState.factions[fac].className
					local selIdx = 1
					for idx, clsName in ipairs(clientState.classes) do
						cc:AddChoice(clsName, clsName, clsName == targetCls)
						if clsName == targetCls then
							selIdx = idx
						end
					end
					cc:ChooseOptionID(selIdx)
				end
			end
			syncingAdminUI = false
		end
	end

	frame:_RefreshUI()
end

net.Receive("ICity_SBPVP_OpenMenu", OpenPVPMenu)
concommand.Add("hg_pvp_menu", OpenPVPMenu)

hook.Add("HUDPaint", "ICity_SBPVP_HUD", function()
	if clientState.state == PVP.STATE_IDLE then return end

	local sw, sh = ScrW(), ScrH()
	local aliveA, totA, aliveB, totB = 0, 0, 0, 0
	for _, pdata in ipairs(clientState.players) do
		local okAlive = pdata.alive and not pdata.inSpec and not pdata.incap and not pdata.cuffed
		if pdata.faction == 1 then
			totA = totA + 1
			if okAlive then aliveA = aliveA + 1 end
		elseif pdata.faction == 2 then
			totB = totB + 1
			if okAlive then aliveB = aliveB + 1 end
		end
	end

	local barW = math.min(540, sw - 40)
	local barH = 44
	local barX = (sw - barW) * 0.5
	local barY = 12

	surface.SetDrawColor(14, 14, 18, 215)
	surface.DrawRect(barX, barY, barW, barH)
	surface.SetDrawColor(colFacA)
	surface.DrawRect(barX, barY, 4, barH)
	surface.SetDrawColor(colFacB)
	surface.DrawRect(barX + barW - 4, barY, 4, barH)
	surface.SetDrawColor(colBorder)
	surface.DrawOutlinedRect(barX, barY, barW, barH, 1)

	local midText = GetStateLabel(clientState.state)
	local midCol = colSub
	if clientState.state == PVP.STATE_COUNTDOWN then
		local rem = math.max(0, math.ceil(clientState.countdownEnd - CurTime()))
		midText = tostring(rem) .. "s"
	elseif clientState.state == PVP.STATE_ACTIVE then
		local el = math.max(0, math.floor(CurTime() - clientState.roundStartTime))
		if clientState.hardTimeLimit > 0 then
			local rem = math.max(0, clientState.hardTimeLimit - el)
			midText = string.format("%02d:%02d", math.floor(rem / 60), rem % 60)
			if rem <= 20 then
				midCol = colAccentRed
			elseif rem <= 60 then
				midCol = colWarn
			end
		else
			midText = string.format("%02d:%02d", math.floor(el / 60), el % 60)
		end

		if clientState.softLimitTriggered then
			midText = midText .. "  |  " .. PVPL("sbpvp.hud.revealed", "REVEALED")
			local pulse = math.sin(CurTime() * 6) > 0
			midCol = pulse and colWarn or colAccentRed
		elseif clientState.softTimeLimit > 0 then
			local sRem = math.max(0, clientState.softTimeLimit - el)
			if sRem > 0 and sRem <= 60 then
				local sStr = string.format("%02d:%02d", math.floor(sRem / 60), sRem % 60)
				midText = midText .. "  |  " .. PVPL("sbpvp.hud.reveal_in", "Reveal " .. sStr, sStr)
			end
		end
	end

	draw.SimpleText(clientState.factions[1].name .. "  [" .. aliveA .. "/" .. totA .. "]", "HomigradFontSmall", barX + 14, barY + 15, colFacA, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(tostring(clientState.scores[1]) .. "  -  " .. tostring(clientState.scores[2]), "HomigradFont", barX + barW * 0.5, barY + 15, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText("[" .. aliveB .. "/" .. totB .. "]  " .. clientState.factions[2].name, "HomigradFontSmall", barX + barW - 14, barY + 15, colFacB, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	draw.SimpleText(midText .. "   |   [F4] PVP", "ZCity_Tiny", barX + barW * 0.5, barY + 33, midCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	if clientState.state == PVP.STATE_COUNTDOWN then
		local rem = math.max(0, math.ceil(clientState.countdownEnd - CurTime()))
		if rem > 0 and rem ~= lastCountdownBeep then
			lastCountdownBeep = rem
			surface.PlaySound("buttons/blip1.wav")
		end

		local cy = sh * 0.30
		draw.SimpleTextOutlined(tostring(rem), "DermaLarge", sw * 0.5, cy, colWarn, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
		draw.SimpleTextOutlined(PVPL("sbpvp.countdown_sub", "Locked at faction spawns — Unready to cancel"), "HomigradFontSmall", sw * 0.5, cy + 34, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
	else
		lastCountdownBeep = -1
	end

	if clientState.state == PVP.STATE_ENDED then
		local winText, winCol
		if clientState.lastWinner == 1 then
			winText = PVPL("sbpvp.banner_win", clientState.factions[1].name .. " WINS!", clientState.factions[1].name)
			winCol = colFacA
		elseif clientState.lastWinner == 2 then
			winText = PVPL("sbpvp.banner_win", clientState.factions[2].name .. " WINS!", clientState.factions[2].name)
			winCol = colFacB
		else
			winText = PVPL("sbpvp.banner_draw", "DRAW!")
			winCol = colWarn
		end
		local by = sh * 0.30
		local subTxt = (clientState.lastWinReason == "time")
			and PVPL("sbpvp.banner_sub_time", "Hard time limit reached — more combat-capable survivors")
			or PVPL("sbpvp.banner_sub", "Enemy faction eliminated or incapacitated")
		surface.SetDrawColor(12, 12, 16, 220)
		surface.DrawRect(sw * 0.5 - 260, by - 42, 520, 102)
		surface.SetDrawColor(winCol)
		surface.DrawRect(sw * 0.5 - 260, by - 42, 520, 3)
		surface.DrawOutlinedRect(sw * 0.5 - 260, by - 42, 520, 102, 1)
		draw.SimpleText(winText, "DermaLarge", sw * 0.5, by - 10, winCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(subTxt, "HomigradFontSmall", sw * 0.5, by + 22, colSub, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(PVPL("sbpvp.banner_aar_hint", "Press [F4] or type !aar to view After-Action Replay"), "ZCity_Tiny", sw * 0.5, by + 44, colWarn, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end)

hook.Add("SetupOutlines", "ICity_SBPVP_SoftRevealOutlines", function(Add)
	if clientState.state ~= PVP.STATE_ACTIVE or not clientState.softLimitTriggered then return end
	if hg and hg.NVG and hg.NVG._renderPass == "nvg" then return end
	if not isfunction(Add) then return end

	local lp = LocalPlayer()
	local entsA, entsB = {}, {}
	for _, pdata in ipairs(clientState.players) do
		if not pdata.isParticipant then continue end
		if not pdata.alive or pdata.inSpec or pdata.incap or pdata.cuffed then continue end
		local ent = Entity(pdata.entIdx)
		if not IsValid(ent) or ent == lp then continue end
		local charEnt = (hg.GetCurrentCharacter and hg.GetCurrentCharacter(ent)) or ent
		if not IsValid(charEnt) or charEnt:IsDormant() then continue end
		if pdata.faction == 1 then
			entsA[#entsA + 1] = charEnt
		elseif pdata.faction == 2 then
			entsB[#entsB + 1] = charEnt
		end
	end

	if #entsA > 0 then
		Add(entsA, colFacA, OUTLINE_MODE_BOTH or 0)
	end
	if #entsB > 0 then
		Add(entsB, colFacB, OUTLINE_MODE_BOTH or 0)
	end
end)

local cylMins = Vector(-16, -16, 0)
local cylMaxs = Vector(16, 16, 72)

hook.Add("PostDrawTranslucentRenderables", "ICity_SBPVP_DrawSpawns", function()
	local lp = LocalPlayer()
	if not IsValid(lp) or not lp:IsAdmin() or not hg_pvp_show_spawns:GetBool() then return end
	if clientState.state == PVP.STATE_ACTIVE and not lp:GetNWBool("ICitySandboxSpec", false) then return end

	for fac = 1, 2 do
		local list = adminSpawns[fac]
		local col = (fac == 1) and colFacA or colFacB
		local fillCol = Color(col.r, col.g, col.b, 42)
		local facName = clientState.factions[fac].name

		for i = 1, #list do
			local sp = list[i]
			local pos = sp.pos
			local ang = Angle(0, sp.ang.y, 0)
			render.DrawWireframeBox(pos, angle_zero, cylMins, cylMaxs, col, true)
			render.SetColorMaterial()
			render.DrawBox(pos, angle_zero, cylMins, cylMaxs, fillCol)
			render.DrawLine(pos + Vector(0, 0, 36), pos + Vector(0, 0, 36) + ang:Forward() * 44, col, true)

			local labelPos = pos + Vector(0, 0, 84)
			local labelAng = Angle(0, lp:EyeAngles().y - 90, 90)
			cam.Start3D2D(labelPos, labelAng, 0.2)
				draw.SimpleTextOutlined(facName .. " #" .. tostring(i), "HomigradFontSmall", 0, 0, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
			cam.End3D2D()
		end
	end
end)
