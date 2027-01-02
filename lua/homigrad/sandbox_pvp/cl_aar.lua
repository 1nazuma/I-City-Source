if engine.ActiveGamemode() ~= "sandbox" then return end

hg = hg or {}
hg.SandboxPVP = hg.SandboxPVP or {}
local PVP = hg.SandboxPVP

local function PVPL(key, fallback, ...)
	if hg.Lang and hg.Lang.Exists(key) then
		return hg.L(key, ...)
	end
	return fallback
end

local MAP_RT_SIZE = 768
local aarMapRT = GetRenderTarget("ICity_SBPVP_AAR_MapRT", MAP_RT_SIZE, MAP_RT_SIZE)
local aarMapMat = CreateMaterial("ICity_SBPVP_AAR_MapMat", "UnlitGeneric", {
	["$basetexture"] = aarMapRT:GetName(),
})

local aarRounds = {}
local chunkBuffers = {}
local activeRoundIdx = 1
local currentAAR = nil

local playbackTime = 0
local isPlaying = false
local playbackSpeed = 1.0
local overviewMode = false
local selectedSlot = 0
local aar3DActive = false
local aarFrame = nil

local layerMap = true
local layerPaths = true
local layerShots = true
local layerFOV = true
local layerEvents = true

local mapBounds = { cx = 0, cy = 0, halfSpan = 512, sliceZ = 200, minZ = 0, maxZ = 200 }
local pendingCapture = false
local capturingRT = false
local hasMapTexture = false

local viewPanX, viewPanY = 0, 0
local viewZoom = 1.0

local colBg = Color(14, 15, 19, 245)
local colCard = Color(22, 24, 30, 238)
local colBorder = Color(68, 72, 84, 210)
local colFacA = Color(75, 145, 245, 255)
local colFacB = Color(225, 75, 75, 255)
local colSub = Color(190, 194, 206, 235)
local colDim = Color(128, 132, 144, 220)
local colWarn = Color(255, 182, 72, 255)
local colKill = Color(240, 68, 68, 255)
local colCuff = Color(72, 210, 235, 255)
local colGood = Color(80, 214, 118, 255)
local colGren = Color(255, 132, 52, 255)

local SPEED_OPTIONS = { 0.5, 1.0, 2.0, 4.0 }
local speedIdx = 2

local function FormatClock(sec)
	sec = math.max(0, math.floor(sec or 0))
	return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

local function ComputeMapBounds(aar)
	local b = aar and aar.bounds or {}
	local minX = b.minX or -512
	local maxX = b.maxX or 512
	local minY = b.minY or -512
	local maxY = b.maxY or 512
	local minZ = b.minZ or 0
	local maxZ = b.maxZ or 128
	local medZ = b.medianZ or minZ

	local cx = (minX + maxX) * 0.5
	local cy = (minY + maxY) * 0.5
	local halfX = (maxX - minX) * 0.5 + 320
	local halfY = (maxY - minY) * 0.5 + 320
	local halfSpan = math.max(450, halfX, halfY)

	mapBounds.cx = cx
	mapBounds.cy = cy
	mapBounds.halfSpan = halfSpan
	mapBounds.minZ = minZ
	mapBounds.maxZ = maxZ
	mapBounds.sliceZ = medZ + 115
end

local function RequestCapture(sliceZ)
	if sliceZ then
		mapBounds.sliceZ = sliceZ
	end
	if currentAAR then
		pendingCapture = true
	end
end

local function SelectAARRound(idx)
	if #aarRounds == 0 then
		currentAAR = nil
		activeRoundIdx = 1
		return
	end
	activeRoundIdx = math.Clamp(idx or 1, 1, #aarRounds)
	currentAAR = aarRounds[activeRoundIdx]
	playbackTime = 0
	isPlaying = true
	overviewMode = false
	selectedSlot = 0
	viewPanX, viewPanY, viewZoom = 0, 0, 1.0
	hasMapTexture = false
	ComputeMapBounds(currentAAR)
	RequestCapture(mapBounds.sliceZ)
end

local function GetPlayerMeta(aar, slot)
	if not aar or not aar.players or slot == 0 then return nil end
	return aar.players[slot]
end

local function GetFactionColor(fac, alpha)
	local c = (fac == 1) and colFacA or ((fac == 2) and colFacB or colSub)
	if alpha then
		return Color(c.r, c.g, c.b, alpha)
	end
	return c
end

local function GetEventColor(kind)
	if kind == "kill" then return colKill end
	if kind == "ko" then return colWarn end
	if kind == "cuff" or kind == "uncuff" then return colCuff end
	if kind == "cpr" or kind == "revive" then return colGood end
	if kind == "grenade" then return colGren end
	if kind == "reveal" then return colWarn end
	return colSub
end

local function FormatEventText(aar, ev)
	local aMeta = GetPlayerMeta(aar, ev.a or 0)
	local vMeta = GetPlayerMeta(aar, ev.v or 0)
	local aName = aMeta and aMeta.nick or "?"
	local vName = vMeta and vMeta.nick or "?"
	local k = ev.k
	local w = (ev.w and ev.w ~= "") and (" (" .. ev.w .. ")") or ""

	if k == "kill" then
		if ev.a and ev.a > 0 then
			return PVPL("sbpvp.aar.ev_kill", aName .. " -> " .. vName .. w, aName, vName, w)
		end
		return PVPL("sbpvp.aar.ev_died", vName .. " died" .. w, vName, w)
	elseif k == "hit" then
		return PVPL("sbpvp.aar.ev_hit", aName .. " hit " .. vName .. w, aName, vName, w)
	elseif k == "ko" then
		return PVPL("sbpvp.aar.ev_ko", vName .. " incapacitated", vName)
	elseif k == "revive" then
		return PVPL("sbpvp.aar.ev_revive", vName .. " recovered", vName)
	elseif k == "cuff" then
		return PVPL("sbpvp.aar.ev_cuff", aName .. " cuffed " .. vName, aName, vName)
	elseif k == "uncuff" then
		return PVPL("sbpvp.aar.ev_uncuff", aName .. " uncuffed " .. vName, aName, vName)
	elseif k == "cpr" then
		return PVPL("sbpvp.aar.ev_cpr", aName .. " CPR -> " .. vName, aName, vName)
	elseif k == "grenade" then
		return PVPL("sbpvp.aar.ev_grenade", aName .. " threw" .. w, aName, w)
	elseif k == "reveal" then
		return PVPL("sbpvp.aar.ev_reveal", "Soft limit: positions revealed")
	end
	return tostring(k)
end

local function SamplePlayerAtTime(aar, slot, tSec)
	local track = aar and aar.tracks and (aar.tracks[slot] or aar.tracks[tostring(slot)])
	if not track or #track == 0 then return nil end

	local targetT10 = tSec * 10
	local n = #track
	if targetT10 <= track[1][1] then
		local p = track[1]
		return p[2], p[3], p[4], p[5], p[6]
	end
	if targetT10 >= track[n][1] then
		local p = track[n]
		return p[2], p[3], p[4], p[5], p[6]
	end

	-- Binary search for largest i with track[i][1] <= targetT10
	local lo, hi = 1, n
	while lo < hi do
		local mid = math.floor((lo + hi + 1) * 0.5)
		if track[mid][1] <= targetT10 then
			lo = mid
		else
			hi = mid - 1
		end
	end

	local p0 = track[lo]
	local p1 = track[math.min(n, lo + 1)]
	local dt = p1[1] - p0[1]
	local f = dt > 0 and math.Clamp((targetT10 - p0[1]) / dt, 0, 1) or 0

	local x = p0[2] + (p1[2] - p0[2]) * f
	local y = p0[3] + (p1[3] - p0[3]) * f
	local z = p0[4] + (p1[4] - p0[4]) * f
	local yaw = p0[5] + math.AngleDifference(p1[5], p0[5]) * f
	return x, y, z, yaw, p0[6]
end

local function WorldToMapUV(wx, wy)
	local inv = 1.0 / (2.0 * mapBounds.halfSpan)
	local u = 0.5 + (wx - mapBounds.cx) * inv
	local v = 0.5 - (wy - mapBounds.cy) * inv
	return u, v
end

local function IsLiveRound()
	local cs = PVP.GetClientState and PVP.GetClientState()
	return cs and cs.state == PVP.STATE_ACTIVE
end

function PVP.HasAARData()
	return #aarRounds > 0
end

function PVP.OnActiveRoundStarted()
	aar3DActive = false
	if IsValid(aarFrame) then
		aarFrame:Close()
		aarFrame = nil
	end
end

function PVP.ToggleAAR3D(enable)
	if IsLiveRound() then
		aar3DActive = false
		return
	end
	if not currentAAR then
		net.Start("ICity_SBPVP_AAR_Req")
		net.WriteUInt(1, 4)
		net.SendToServer()
		return
	end
	if enable == nil then
		aar3DActive = not aar3DActive
	else
		aar3DActive = enable == true
	end
	if aar3DActive and IsValid(aarFrame) then
		aarFrame:Close()
		aarFrame = nil
	end
end

net.Receive("ICity_SBPVP_AAR_Chunk", function()
	local roundId = net.ReadUInt(16)
	local chunkIdx = net.ReadUInt(8)
	local totalChunks = net.ReadUInt(8)
	local chunkLen = net.ReadUInt(16)
	local chunkData = net.ReadData(chunkLen)

	local buf = chunkBuffers[roundId]
	if not buf or buf.total ~= totalChunks then
		buf = { total = totalChunks, got = 0, parts = {} }
		chunkBuffers[roundId] = buf
	end

	if not buf.parts[chunkIdx] then
		buf.parts[chunkIdx] = chunkData
		buf.got = buf.got + 1
	end

	if buf.got >= buf.total then
		local assembled = table.concat(buf.parts, "", 1, buf.total)
		chunkBuffers[roundId] = nil

		local json = util.Decompress(assembled)
		local parsed = json and util.JSONToTable(json) or nil
		if not istable(parsed) then return end

		-- Normalize numeric keys that JSON turns into strings
		local normTracks = {}
		if istable(parsed.tracks) then
			for k, v in pairs(parsed.tracks) do
				normTracks[tonumber(k) or k] = v
			end
		end
		parsed.tracks = normTracks

		local normStats = {}
		if istable(parsed.stats) then
			for k, v in pairs(parsed.stats) do
				normStats[tonumber(k) or k] = v
			end
		end
		parsed.stats = normStats

		local normPlayers = {}
		if istable(parsed.players) then
			for k, v in pairs(parsed.players) do
				normPlayers[tonumber(k) or k] = v
			end
		end
		parsed.players = normPlayers

		local normFactions = {}
		if istable(parsed.factions) then
			for k, v in pairs(parsed.factions) do
				normFactions[tonumber(k) or k] = v
			end
		end
		parsed.factions = normFactions

		-- Replace if roundId already present, else prepend
		local replaced = false
		for i = 1, #aarRounds do
			if aarRounds[i].roundId == parsed.roundId then
				aarRounds[i] = parsed
				replaced = true
				break
			end
		end
		if not replaced then
			table.insert(aarRounds, 1, parsed)
			while #aarRounds > 3 do
				table.remove(aarRounds)
			end
		end

		if not IsValid(aarFrame) and not aar3DActive then
			SelectAARRound(1)
		elseif activeRoundIdx == 1 then
			SelectAARRound(1)
		end

		if IsValid(aarFrame) and aarFrame._RebuildLists then
			aarFrame:_RebuildLists()
		end
	end
end)

-- Safe one-shot offscreen ortho floor-slice capture
hook.Add("PreRender", "ICity_SBPVP_AAR_CaptureRT", function()
	if not pendingCapture or capturingRT or not currentAAR then return end
	if hg and hg._aarCapturing then return end
	pendingCapture = false
	capturingRT = true
	hg._aarCapturing = true

	render.PushRenderTarget(aarMapRT)
	render.Clear(14, 16, 20, 255, true, true)
	local ok = pcall(render.RenderView, {
		origin = Vector(mapBounds.cx, mapBounds.cy, mapBounds.sliceZ),
		angles = Angle(90, 90, 0),
		x = 0,
		y = 0,
		w = MAP_RT_SIZE,
		h = MAP_RT_SIZE,
		ortho = {
			left = -mapBounds.halfSpan,
			right = mapBounds.halfSpan,
			top = -mapBounds.halfSpan,
			bottom = mapBounds.halfSpan,
		},
		znear = 1,
		zfar = 8192,
		drawhud = false,
		drawviewmodel = false,
		dopostprocess = false,
		bloomtone = false,
	})
	render.PopRenderTarget()

	hg._aarCapturing = false
	capturingRT = false
	hasMapTexture = ok
end)

local function StyleMiniBtn(btn, activeFn, labelFn, accentCol)
	btn:SetText("")
	btn.Paint = function(self, w, h)
		local active = isfunction(activeFn) and activeFn() or false
		local bg = active and Color(46, 56, 72, 245) or (self:IsHovered() and Color(42, 46, 56, 240) or Color(28, 30, 38, 240))
		surface.SetDrawColor(bg)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(active and (accentCol or colWarn) or colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		local txt = isfunction(labelFn) and labelFn() or tostring(labelFn or "")
		draw.SimpleText(txt, "ZCity_Tiny", w * 0.5, h * 0.5, active and color_white or colSub, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

function PVP.OpenAARMenu()
	if IsLiveRound() then
		chat.AddText(colWarn, PVPL("sbpvp.aar.blocked_active", "[AAR] Disabled during an active round."))
		return
	end

	if IsValid(aarFrame) then
		aarFrame:Close()
		aarFrame = nil
	end

	if #aarRounds == 0 then
		net.Start("ICity_SBPVP_AAR_Req")
		net.WriteUInt(1, 4)
		net.SendToServer()
	end

	if currentAAR and not hasMapTexture then
		RequestCapture(mapBounds.sliceZ)
	end

	aar3DActive = false

	local sw, sh = ScrW(), ScrH()
	local fw = math.min(1180, sw - 28)
	local fh = math.min(760, sh - 28)

	local frame = vgui.Create("DFrame")
	frame:SetSize(fw, fh)
	frame:Center()
	frame:SetTitle("")
	frame:MakePopup()
	frame:ShowCloseButton(true)
	aarFrame = frame

	frame.Paint = function(self, w, h)
		surface.SetDrawColor(colBg)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colWarn)
		surface.DrawRect(0, 0, w, 3)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local title = PVPL("sbpvp.aar.title", "After-Action Replay (AAR)")
		local sub = ""
		if currentAAR then
			local f1 = (currentAAR.factions[1] and currentAAR.factions[1].name) or "Alpha"
			local f2 = (currentAAR.factions[2] and currentAAR.factions[2].name) or "Bravo"
			sub = string.format("%s  %d : %d  %s   |   %s   |   %s", f1, currentAAR.scores[1] or 0, currentAAR.scores[2] or 0, f2, currentAAR.map or "", FormatClock(currentAAR.duration or 0))
		else
			sub = PVPL("sbpvp.aar.no_data", "No recorded rounds yet.")
		end
		draw.SimpleText(title, "HomigradFont", 14, 19, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(sub, "HomigradFontSmall", w - 46, 19, colSub, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	-- Top Toolbar
	local topBar = vgui.Create("DPanel", frame)
	topBar:SetPos(10, 38)
	topBar:SetSize(fw - 20, 34)
	topBar.Paint = function(self, w, h)
		surface.SetDrawColor(colCard)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end

	local roundCombo = vgui.Create("DComboBox", topBar)
	roundCombo:SetPos(6, 5)
	roundCombo:SetSize(160, 24)
	roundCombo:SetFont("ZCity_Tiny")
	roundCombo:SetSortItems(false)
	roundCombo.OnSelect = function(_, idx)
		SelectAARRound(idx)
		if frame._RebuildLists then frame:_RebuildLists() end
	end

	local lx = 174
	local layerDefs = {
		{ get = function() return layerMap end, toggle = function() layerMap = not layerMap end, k = "sbpvp.aar.layer_map", fb = "Map" },
		{ get = function() return layerPaths end, toggle = function() layerPaths = not layerPaths end, k = "sbpvp.aar.layer_paths", fb = "Paths" },
		{ get = function() return layerShots end, toggle = function() layerShots = not layerShots end, k = "sbpvp.aar.layer_shots", fb = "Shots" },
		{ get = function() return layerFOV end, toggle = function() layerFOV = not layerFOV end, k = "sbpvp.aar.layer_fov", fb = "FOV" },
		{ get = function() return layerEvents end, toggle = function() layerEvents = not layerEvents end, k = "sbpvp.aar.layer_events", fb = "Events" },
	}
	for _, ld in ipairs(layerDefs) do
		local b = vgui.Create("DButton", topBar)
		b:SetPos(lx, 5)
		b:SetSize(64, 24)
		StyleMiniBtn(b, ld.get, function() return PVPL(ld.k, ld.fb) end, colFacA)
		b.DoClick = function()
			ld.toggle()
			surface.PlaySound("shitty/tap-resonant.wav")
		end
		lx = lx + 68
	end

	local sliceLbl = vgui.Create("DLabel", topBar)
	sliceLbl:SetPos(lx + 8, 6)
	sliceLbl:SetSize(68, 22)
	sliceLbl:SetFont("ZCity_Tiny")
	sliceLbl:SetTextColor(colSub)
	sliceLbl:SetText(PVPL("sbpvp.aar.slice_z", "Slice Z:"))

	local sliceSlider = vgui.Create("DSlider", topBar)
	sliceSlider:SetPos(lx + 72, 7)
	sliceSlider:SetSize(130, 20)
	sliceSlider:SetLockY(0.5)
	sliceSlider.Paint = function(self, w, h)
		surface.SetDrawColor(48, 52, 64, 255)
		surface.DrawRect(0, h * 0.5 - 2, w, 4)
		local kx = self:GetSlideX() * w
		surface.SetDrawColor(colWarn)
		surface.DrawRect(kx - 4, 2, 8, h - 4)
	end
	sliceSlider.OnValueChanged = function(_, fx)
		if currentAAR then
			local minZ = (mapBounds.minZ or 0) + 40
			local maxZ = (mapBounds.maxZ or 128) + 600
			mapBounds.sliceZ = minZ + (maxZ - minZ) * fx
		end
	end

	local recBtn = vgui.Create("DButton", topBar)
	recBtn:SetPos(lx + 210, 5)
	recBtn:SetSize(96, 24)
	StyleMiniBtn(recBtn, nil, function() return PVPL("sbpvp.aar.recapture", "Re-capture") end, colWarn)
	recBtn.DoClick = function()
		RequestCapture(mapBounds.sliceZ)
		surface.PlaySound("buttons/button14.wav")
	end

	local view3DBtn = vgui.Create("DButton", topBar)
	view3DBtn:SetPos(topBar:GetWide() - 148, 4)
	view3DBtn:SetSize(142, 26)
	StyleMiniBtn(view3DBtn, function() return true end, function() return PVPL("sbpvp.aar.view_3d", "3D World Replay") end, colGood)
	view3DBtn.DoClick = function()
		PVP.ToggleAAR3D(true)
		surface.PlaySound("buttons/button14.wav")
	end

	-- Body Layout
	local bodyY = 78
	local bodyH = fh - bodyY - 56
	local leftW = 212
	local rightW = 266
	local mapX = 10 + leftW + 8
	local mapW = fw - 20 - leftW - rightW - 16

	-- Left Roster
	local rosterPanel = vgui.Create("DPanel", frame)
	rosterPanel:SetPos(10, bodyY)
	rosterPanel:SetSize(leftW, bodyH)
	rosterPanel.Paint = function(self, w, h)
		surface.SetDrawColor(colCard)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		draw.SimpleText(PVPL("sbpvp.aar.players", "Players"), "HomigradFontSmall", 10, 14, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local rosterScroll = vgui.Create("DScrollPanel", rosterPanel)
	rosterScroll:SetPos(6, 28)
	rosterScroll:SetSize(leftW - 12, bodyH - 34)

	-- Center 2D Map Canvas
	local mapCanvas = vgui.Create("DPanel", frame)
	mapCanvas:SetPos(mapX, bodyY)
	mapCanvas:SetSize(mapW, bodyH)
	mapCanvas:SetCursor("hand")

	local dragging = false
	local dragLastX, dragLastY = 0, 0

	mapCanvas.OnMousePressed = function(self, code)
		if code == MOUSE_LEFT then
			dragging = true
			dragLastX, dragLastY = self:CursorPos()
		elseif code == MOUSE_RIGHT then
			viewPanX, viewPanY, viewZoom = 0, 0, 1.0
		end
	end

	mapCanvas.OnMouseReleased = function(self, code)
		if code == MOUSE_LEFT then
			dragging = false
		end
	end

	mapCanvas.OnCursorMoved = function(self, mx, my)
		if dragging then
			viewPanX = viewPanX + (mx - dragLastX)
			viewPanY = viewPanY + (my - dragLastY)
			dragLastX, dragLastY = mx, my
		end
	end

	mapCanvas.OnMouseWheeled = function(self, delta)
		local mx, my = self:CursorPos()
		local w, h = self:GetWide(), self:GetTall()
		local oldZoom = viewZoom
		viewZoom = math.Clamp(viewZoom * (delta > 0 and 1.2 or 0.83), 0.6, 8.0)
		local ratio = viewZoom / oldZoom
		viewPanX = (mx - w * 0.5) - ((mx - w * 0.5) - viewPanX) * ratio
		viewPanY = (my - h * 0.5) - ((my - h * 0.5) - viewPanY) * ratio
	end

	mapCanvas.Paint = function(self, w, h)
		surface.SetDrawColor(12, 14, 18, 255)
		surface.DrawRect(0, 0, w, h)

		local baseSide = math.min(w, h) * 0.96
		local side = baseSide * viewZoom
		local ox = w * 0.5 + viewPanX - side * 0.5
		local oy = h * 0.5 + viewPanY - side * 0.5

		if not currentAAR then
			draw.SimpleText(PVPL("sbpvp.aar.no_data", "No recorded rounds yet."), "HomigradFont", w * 0.5, h * 0.5, colDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			surface.SetDrawColor(colBorder)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
			return
		end

		local function ToScreen(wx, wy)
			local u, v = WorldToMapUV(wx, wy)
			return ox + u * side, oy + v * side
		end

		if layerMap and hasMapTexture then
			surface.SetDrawColor(235, 238, 244, 235)
			surface.SetMaterial(aarMapMat)
			surface.DrawTexturedRect(ox, oy, side, side)
			surface.SetDrawColor(10, 12, 16, 70)
			surface.DrawRect(ox, oy, side, side)
		end

		-- Subtle grid
		surface.SetDrawColor(85, 92, 110, 32)
		for g = 0, 8 do
			local frac = g / 8
			surface.DrawLine(ox + side * frac, oy, ox + side * frac, oy + side)
			surface.DrawLine(ox, oy + side * frac, ox + side, oy + side * frac)
		end

		local limitT10 = overviewMode and ((currentAAR.duration or 0) * 10) or (playbackTime * 10)
		local curT = overviewMode and (currentAAR.duration or 0) or playbackTime

		-- Movement Paths
		if layerPaths and currentAAR.tracks then
			for slot, pMeta in pairs(currentAAR.players) do
				local track = currentAAR.tracks[slot]
				if not track or #track < 2 then continue end
				local isSolo = (selectedSlot == 0 or selectedSlot == slot)
				local col = GetFactionColor(pMeta.fac, isSolo and 205 or 42)
				surface.SetDrawColor(col)

				local prevX, prevY
				for i = 1, #track do
					local pt = track[i]
					if pt[1] > limitT10 then break end
					local sx, sy = ToScreen(pt[2], pt[3])
					if prevX then
						surface.DrawLine(prevX, prevY, sx, sy)
					end
					prevX, prevY = sx, sy
				end

				if not overviewMode then
					local ix, iy = SamplePlayerAtTime(currentAAR, slot, curT)
					if ix and prevX then
						local sx, sy = ToScreen(ix, iy)
						surface.DrawLine(prevX, prevY, sx, sy)
					end
				end
			end
		end

		-- Shots
		if layerShots and currentAAR.shots then
			for i = 1, #currentAAR.shots do
				local sh = currentAAR.shots[i]
				local st = sh[1] / 10
				if st > curT then break end
				local age = curT - st
				if overviewMode or age <= 1.4 then
					local isSolo = (selectedSlot == 0 or selectedSlot == sh[2])
					local alpha = overviewMode and (isSolo and 90 or 20) or (math.Clamp(1 - age / 1.4, 0, 1) * (isSolo and 235 or 55))
					local x1, y1 = ToScreen(sh[3], sh[4])
					local x2, y2 = ToScreen(sh[6], sh[7])
					local hit = (sh[10] or 0) > 0
					if hit then
						surface.SetDrawColor(255, 224, 92, alpha)
					else
						surface.SetDrawColor(255, 190, 120, alpha * 0.75)
					end
					surface.DrawLine(x1, y1, x2, y2)
					if hit and not overviewMode then
						surface.DrawRect(x2 - 2, y2 - 2, 4, 4)
					end
				end
			end
		end

		-- Events
		local hoverTip = nil
		local mx, my = self:CursorPos()
		if layerEvents and currentAAR.events then
			for i = 1, #currentAAR.events do
				local ev = currentAAR.events[i]
				if ev.k == "reveal" or ev.k == "hit" then continue end
				if (ev.t10 / 10) > curT and not overviewMode then continue end
				if selectedSlot ~= 0 and ev.a ~= selectedSlot and ev.v ~= selectedSlot then continue end

				local sx, sy = ToScreen(ev.x, ev.y)
				local ec = GetEventColor(ev.k)
				local tag = (ev.k == "kill" and "X")
					or (ev.k == "ko" and "KO")
					or (ev.k == "cuff" and "C")
					or (ev.k == "cpr" and "+")
					or (ev.k == "grenade" and "G")
					or "!"
				local r = (ev.k == "kill") and 7 or 6
				surface.SetDrawColor(12, 14, 18, 220)
				surface.DrawRect(sx - r, sy - r, r * 2, r * 2)
				surface.SetDrawColor(ec)
				surface.DrawOutlinedRect(sx - r, sy - r, r * 2, r * 2, 1)
				draw.SimpleText(tag, "ZCity_Tiny", sx, sy, ec, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

				if math.abs(mx - sx) < 10 and math.abs(my - sy) < 10 then
					hoverTip = "[" .. FormatClock(ev.t10 / 10) .. "] " .. FormatEventText(currentAAR, ev)
				end
			end
		end

		-- Players
		if currentAAR.players then
			for slot, pMeta in pairs(currentAAR.players) do
				local px, py, _, yaw, pst = SamplePlayerAtTime(currentAAR, slot, curT)
				if not px then continue end
				local sx, sy = ToScreen(px, py)
				local isSolo = (selectedSlot == 0 or selectedSlot == slot)
				local pCol = GetFactionColor(pMeta.fac, isSolo and 255 or 75)

				-- FOV Wedge
				if layerFOV and pst ~= 4 then
					local rad = math.rad(yaw)
					local dirX = math.cos(rad)
					local dirY = -math.sin(rad)
					local fovLen = math.max(18, math.min(48, 26 * viewZoom))
					local leftAng = math.rad(yaw + 30)
					local rightAng = math.rad(yaw - 30)
					local lx = sx + math.cos(leftAng) * fovLen
					local ly = sy - math.sin(leftAng) * fovLen
					local rx = sx + math.cos(rightAng) * fovLen
					local ry = sy - math.sin(rightAng) * fovLen
					surface.SetDrawColor(pCol.r, pCol.g, pCol.b, isSolo and 95 or 20)
					surface.DrawLine(sx, sy, lx, ly)
					surface.DrawLine(sx, sy, rx, ry)
					surface.DrawLine(lx, ly, rx, ry)
					surface.DrawLine(sx, sy, sx + dirX * (fovLen * 0.7), sy + dirY * (fovLen * 0.7))
				end

				local dotR = (pst == 4) and 4 or 5
				local dotCol = (pst == 4) and colDim or ((pst == 2) and colWarn or ((pst == 3) and colCuff or pCol))
				surface.SetDrawColor(10, 12, 16, 235)
				surface.DrawRect(sx - dotR - 1, sy - dotR - 1, dotR * 2 + 2, dotR * 2 + 2)
				surface.SetDrawColor(dotCol)
				surface.DrawRect(sx - dotR, sy - dotR, dotR * 2, dotR * 2)

				if isSolo then
					draw.SimpleTextOutlined(pMeta.nick, "ZCity_Tiny", sx, sy - 12, dotCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, color_black)
				end
			end
		end

		-- Compass & Scale Bar
		draw.SimpleTextOutlined("N ▲", "ZCity_Tiny", w - 18, 18, colSub, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER, 1, color_black)
		local worldW = 2 * mapBounds.halfSpan
		local meterUnits = 200 -- ~5m
		local barPx = (meterUnits / worldW) * side
		if barPx >= 24 and barPx <= 220 then
			surface.SetDrawColor(colSub)
			surface.DrawRect(14, h - 18, barPx, 2)
			draw.SimpleTextOutlined("200u", "ZCity_Tiny", 14 + barPx * 0.5, h - 28, colSub, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
		end

		if hoverTip then
			surface.SetFont("ZCity_Tiny")
			local tw, th = surface.GetTextSize(hoverTip)
			local tx = math.Clamp(mx + 14, 8, w - tw - 18)
			local ty = math.Clamp(my - th - 12, 8, h - th - 14)
			surface.SetDrawColor(14, 16, 22, 240)
			surface.DrawRect(tx, ty, tw + 12, th + 8)
			surface.SetDrawColor(colWarn)
			surface.DrawOutlinedRect(tx, ty, tw + 12, th + 8, 1)
			draw.SimpleText(hoverTip, "ZCity_Tiny", tx + 6, ty + 4, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		end

		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end

	-- Right Event Feed
	local evPanel = vgui.Create("DPanel", frame)
	evPanel:SetPos(fw - 10 - rightW, bodyY)
	evPanel:SetSize(rightW, bodyH)
	evPanel.Paint = function(self, w, h)
		surface.SetDrawColor(colCard)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		draw.SimpleText(PVPL("sbpvp.aar.events", "Events"), "HomigradFontSmall", 10, 14, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	local evScroll = vgui.Create("DScrollPanel", evPanel)
	evScroll:SetPos(6, 28)
	evScroll:SetSize(rightW - 12, bodyH - 34)

	-- Bottom Timeline Playback Bar
	local botBar = vgui.Create("DPanel", frame)
	botBar:SetPos(10, fh - 48)
	botBar:SetSize(fw - 20, 38)
	botBar.Paint = function(self, w, h)
		surface.SetDrawColor(colCard)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
	end

	local playBtn = vgui.Create("DButton", botBar)
	playBtn:SetPos(8, 6)
	playBtn:SetSize(74, 26)
	StyleMiniBtn(playBtn, function() return isPlaying end, function()
		return isPlaying and PVPL("sbpvp.aar.pause", "Pause") or PVPL("sbpvp.aar.play", "Play")
	end, colGood)
	playBtn.DoClick = function()
		if currentAAR and playbackTime >= (currentAAR.duration or 1) then
			playbackTime = 0
		end
		isPlaying = not isPlaying
		overviewMode = false
	end

	local spdBtn = vgui.Create("DButton", botBar)
	spdBtn:SetPos(88, 6)
	spdBtn:SetSize(56, 26)
	StyleMiniBtn(spdBtn, nil, function() return tostring(playbackSpeed) .. "x" end, colWarn)
	spdBtn.DoClick = function()
		speedIdx = (speedIdx % #SPEED_OPTIONS) + 1
		playbackSpeed = SPEED_OPTIONS[speedIdx]
	end

	local ovBtn = vgui.Create("DButton", botBar)
	ovBtn:SetPos(150, 6)
	ovBtn:SetSize(86, 26)
	StyleMiniBtn(ovBtn, function() return overviewMode end, function() return PVPL("sbpvp.aar.overview", "Overview") end, colWarn)
	ovBtn.DoClick = function()
		overviewMode = not overviewMode
		if overviewMode then isPlaying = false end
	end

	local scrubX = 248
	local scrubW = botBar:GetWide() - scrubX - 110
	local scrubber = vgui.Create("DPanel", botBar)
	scrubber:SetPos(scrubX, 6)
	scrubber:SetSize(scrubW, 26)
	scrubber:SetCursor("hand")

	local scrubbing = false
	local function ScrubToCursor(pnl)
		if not currentAAR then return end
		local mx = pnl:CursorPos()
		local f = math.Clamp(mx / math.max(1, pnl:GetWide()), 0, 1)
		playbackTime = f * (currentAAR.duration or 1)
		overviewMode = false
	end

	scrubber.OnMousePressed = function(self, code)
		if code == MOUSE_LEFT then
			scrubbing = true
			isPlaying = false
			ScrubToCursor(self)
		end
	end
	scrubber.OnMouseReleased = function(self, code)
		if code == MOUSE_LEFT then
			scrubbing = false
		end
	end
	scrubber.Think = function(self)
		if scrubbing then
			if not input.IsMouseDown(MOUSE_LEFT) then
				scrubbing = false
				return
			end
			ScrubToCursor(self)
		end
	end
	scrubber.Paint = function(self, w, h)
		surface.SetDrawColor(16, 18, 24, 255)
		surface.DrawRect(0, 0, w, h)
		surface.SetDrawColor(colBorder)
		surface.DrawOutlinedRect(0, 0, w, h, 1)

		local dur = currentAAR and math.max(1, currentAAR.duration or 1) or 1
		local prog = math.Clamp(playbackTime / dur, 0, 1)
		surface.SetDrawColor(colWarn.r, colWarn.g, colWarn.b, 85)
		surface.DrawRect(1, 1, math.floor((w - 2) * prog), h - 2)

		if currentAAR and currentAAR.events then
			for i = 1, #currentAAR.events do
				local ev = currentAAR.events[i]
				if ev.k == "hit" then continue end
				local ef = math.Clamp((ev.t10 / 10) / dur, 0, 1)
				local ex = math.floor(ef * (w - 4)) + 2
				surface.SetDrawColor(GetEventColor(ev.k))
				surface.DrawRect(ex, 2, 2, h - 4)
			end
		end

		local px = math.floor(prog * (w - 2)) + 1
		surface.SetDrawColor(color_white)
		surface.DrawRect(px - 1, 0, 2, h)
	end

	local timeLbl = vgui.Create("DLabel", botBar)
	timeLbl:SetPos(botBar:GetWide() - 104, 6)
	timeLbl:SetSize(96, 26)
	timeLbl:SetFont("HomigradFontSmall")
	timeLbl:SetTextColor(color_white)
	timeLbl:SetContentAlignment(5)
	timeLbl.Think = function(self)
		local dur = currentAAR and (currentAAR.duration or 0) or 0
		self:SetText(FormatClock(playbackTime) .. " / " .. FormatClock(dur))
	end

	frame._RebuildLists = function()
		roundCombo:Clear()
		for i = 1, #aarRounds do
			local r = aarRounds[i]
			local lbl = PVPL("sbpvp.aar.round_label", "Round #" .. tostring(r.roundId), tostring(r.roundId)) .. "  (" .. FormatClock(r.duration or 0) .. ")"
			roundCombo:AddChoice(lbl, i, i == activeRoundIdx)
		end

		if currentAAR then
			local minZ = (mapBounds.minZ or 0) + 40
			local maxZ = (mapBounds.maxZ or 128) + 600
			sliceSlider:SetSlideX(math.Clamp((mapBounds.sliceZ - minZ) / math.max(1, maxZ - minZ), 0, 1))
		end

		rosterScroll:Clear()
		evScroll:Clear()
		if not currentAAR then return end

		local ry = 2
		for fac = 1, 2 do
			local fName = (currentAAR.factions[fac] and currentAAR.factions[fac].name) or (fac == 1 and "Alpha" or "Bravo")
			local hdr = vgui.Create("DPanel", rosterScroll)
			hdr:SetPos(0, ry)
			hdr:SetSize(leftW - 22, 22)
			hdr.Paint = function(_, w, h)
				surface.SetDrawColor(GetFactionColor(fac, 45))
				surface.DrawRect(0, 0, w, h)
				draw.SimpleText(fName, "ZCity_Tiny", 6, h * 0.5, GetFactionColor(fac), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
			ry = ry + 24

			for slot, pMeta in pairs(currentAAR.players) do
				if pMeta.fac ~= fac then continue end
				local stTbl = currentAAR.stats[slot] or { kills = 0, dmg = 0 }
				local btn = vgui.Create("DButton", rosterScroll)
				btn:SetPos(0, ry)
				btn:SetSize(leftW - 22, 30)
				btn:SetText("")
				btn.Paint = function(self, w, h)
					local sel = (selectedSlot == slot)
					surface.SetDrawColor(sel and Color(58, 66, 86, 245) or (self:IsHovered() and Color(38, 42, 54, 240) or Color(28, 30, 38, 220)))
					surface.DrawRect(0, 0, w, h)
					surface.SetDrawColor(GetFactionColor(fac))
					surface.DrawRect(0, 0, 3, h)
					local _, _, _, _, pst = SamplePlayerAtTime(currentAAR, slot, overviewMode and (currentAAR.duration or 0) or playbackTime)
					local dotC = (pst == 4) and colDim or ((pst == 2) and colWarn or ((pst == 3) and colCuff or colGood))
					surface.SetDrawColor(dotC)
					surface.DrawRect(w - 10, h * 0.5 - 3, 6, 6)
					draw.SimpleText(pMeta.nick, "ZCity_Tiny", 8, 9, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
					draw.SimpleText("K:" .. tostring(stTbl.kills or 0) .. "  DMG:" .. tostring(stTbl.dmg or 0), "ZCity_Tiny", 8, 21, colDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				end
				btn.DoClick = function()
					selectedSlot = (selectedSlot == slot) and 0 or slot
					surface.PlaySound("shitty/tap-resonant.wav")
				end
				ry = ry + 32
			end
			ry = ry + 6
		end

		local ey = 2
		for i = 1, #(currentAAR.events or {}) do
			local ev = currentAAR.events[i]
			if ev.k == "hit" then continue end
			local ec = GetEventColor(ev.k)
			local txt = FormatEventText(currentAAR, ev)
			local btn = vgui.Create("DButton", evScroll)
			btn:SetPos(0, ey)
			btn:SetSize(rightW - 22, 34)
			btn:SetText("")
			btn.Paint = function(self, w, h)
				surface.SetDrawColor(self:IsHovered() and Color(42, 46, 60, 245) or Color(28, 30, 38, 225))
				surface.DrawRect(0, 0, w, h)
				surface.SetDrawColor(ec)
				surface.DrawRect(0, 0, 3, h)
				draw.SimpleText("[" .. FormatClock(ev.t10 / 10) .. "]", "ZCity_Tiny", 8, 9, ec, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				draw.SimpleText(txt, "ZCity_Tiny", 8, 23, colSub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
			btn.DoClick = function()
				playbackTime = ev.t10 / 10
				overviewMode = false
				isPlaying = false
				if ev.k ~= "reveal" then
					local baseSide = math.min(mapCanvas:GetWide(), mapCanvas:GetTall()) * 0.96
					local side = baseSide * viewZoom
					local u, v = WorldToMapUV(ev.x, ev.y)
					viewPanX = -(u - 0.5) * side
					viewPanY = -(v - 0.5) * side
				end
				surface.PlaySound("shitty/tap-resonant.wav")
			end
			ey = ey + 36
		end
	end

	frame:_RebuildLists()
end

net.Receive("ICity_SBPVP_AAR_Open", function()
	PVP.OpenAARMenu()
end)

concommand.Add("hg_pvp_aar", function()
	PVP.OpenAARMenu()
end)

concommand.Add("hg_pvp_aar_3d", function()
	PVP.ToggleAAR3D(nil)
end)

-- Playback clock & non-conflicting 3D replay hotkeys
local keyDownCache = {}
local function KeyJustPressed(code)
	local down = input.IsKeyDown(code)
	local was = keyDownCache[code] or false
	keyDownCache[code] = down
	return down and not was
end

hook.Add("Think", "ICity_SBPVP_AAR_Think", function()
	if not currentAAR then return end
	if IsLiveRound() then
		if aar3DActive or IsValid(aarFrame) then
			PVP.OnActiveRoundStarted()
		end
		return
	end

	if (IsValid(aarFrame) or aar3DActive) and isPlaying and not overviewMode then
		local dur = currentAAR.duration or 1
		playbackTime = playbackTime + FrameTime() * playbackSpeed
		if playbackTime >= dur then
			playbackTime = dur
			isPlaying = false
		end
	end

	if aar3DActive then
		local lp = LocalPlayer()
		if vgui.CursorVisible() or gui.IsGameUIVisible() or (IsValid(lp) and lp:IsTyping()) then return end
		local dur = currentAAR.duration or 1
		if KeyJustPressed(KEY_P) then
			if playbackTime >= dur then playbackTime = 0 end
			isPlaying = not isPlaying
			overviewMode = false
		elseif KeyJustPressed(KEY_LBRACKET) then
			playbackTime = math.max(0, playbackTime - 5)
			overviewMode = false
		elseif KeyJustPressed(KEY_RBRACKET) then
			playbackTime = math.min(dur, playbackTime + 5)
			overviewMode = false
		elseif KeyJustPressed(KEY_O) then
			overviewMode = not overviewMode
			if overviewMode then isPlaying = false end
		elseif KeyJustPressed(KEY_M) then
			PVP.OpenAARMenu()
		elseif KeyJustPressed(KEY_BACKSPACE) then
			aar3DActive = false
		end
	end
end)

-- In-World 3D Scene Replay
local boxMins = Vector(-14, -14, 0)
local boxMaxs = Vector(14, 14, 68)
local boxMaxsDown = Vector(14, 14, 24)
local zTrailOff = Vector(0, 0, 20)

hook.Add("PostDrawTranslucentRenderables", "ICity_SBPVP_AAR_3D", function()
	if not aar3DActive or not currentAAR or IsLiveRound() then return end

	local lp = LocalPlayer()
	local eyeAng = IsValid(lp) and lp:EyeAngles() or angle_zero
	local limitT10 = overviewMode and ((currentAAR.duration or 0) * 10) or (playbackTime * 10)
	local curT = overviewMode and (currentAAR.duration or 0) or playbackTime

	-- 3D Trails
	if layerPaths and currentAAR.tracks then
		for slot, pMeta in pairs(currentAAR.players) do
			local track = currentAAR.tracks[slot]
			if not track or #track < 2 then continue end
			local isSolo = (selectedSlot == 0 or selectedSlot == slot)
			local col = GetFactionColor(pMeta.fac, isSolo and 220 or 55)

			local prevVec
			for i = 1, #track do
				local pt = track[i]
				if pt[1] > limitT10 then break end
				local curVec = Vector(pt[2], pt[3], pt[4] + 20)
				if prevVec then
					render.DrawLine(prevVec, curVec, col, true)
				end
				prevVec = curVec
			end

			if not overviewMode then
				local ix, iy, iz = SamplePlayerAtTime(currentAAR, slot, curT)
				if ix and prevVec then
					render.DrawLine(prevVec, Vector(ix, iy, iz + 20), col, true)
				end
			end
		end
	end

	-- 3D Shot Beams
	if layerShots and currentAAR.shots then
		for i = 1, #currentAAR.shots do
			local sh = currentAAR.shots[i]
			local st = sh[1] / 10
			if st > curT then break end
			local age = curT - st
			if overviewMode or age <= 1.4 then
				local alpha = overviewMode and 75 or math.floor(math.Clamp(1 - age / 1.4, 0, 1) * 240)
				local hit = (sh[10] or 0) > 0
				local col = hit and Color(255, 224, 92, alpha) or Color(255, 175, 95, alpha)
				local p1 = Vector(sh[3], sh[4], sh[5])
				local p2 = Vector(sh[6], sh[7], sh[8])
				render.DrawLine(p1, p2, col, true)
			end
		end
	end

	-- 3D Ghost Combatants
	if not overviewMode and currentAAR.players then
		for slot, pMeta in pairs(currentAAR.players) do
			local px, py, pz, yaw, pst = SamplePlayerAtTime(currentAAR, slot, curT)
			if not px then continue end
			local pos = Vector(px, py, pz)
			local isSolo = (selectedSlot == 0 or selectedSlot == slot)
			local col = (pst == 4) and colDim or ((pst == 2) and colWarn or ((pst == 3) and colCuff or GetFactionColor(pMeta.fac, isSolo and 235 or 80)))
			local maxs = (pst == 1 or pst == 2 or pst == 4) and boxMaxsDown or boxMaxs
			render.DrawWireframeBox(pos, angle_zero, boxMins, maxs, col, true)

			if pst ~= 4 then
				local lookAng = Angle(0, yaw, 0)
				render.DrawLine(pos + Vector(0, 0, 52), pos + Vector(0, 0, 52) + lookAng:Forward() * 44, col, true)
			end

			local stLbl = (pst == 4 and "DEAD") or (pst == 2 and "KO") or (pst == 3 and "CUFFED") or ""
			local labelAng = Angle(0, eyeAng.y - 90, 90)
			cam.Start3D2D(pos + Vector(0, 0, maxs.z + 14), labelAng, 0.16)
				draw.SimpleTextOutlined(pMeta.nick .. (stLbl ~= "" and (" [" .. stLbl .. "]") or ""), "HomigradFontSmall", 0, 0, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
			cam.End3D2D()
		end
	end

	-- 3D Event Pins
	if layerEvents and currentAAR.events then
		local labelAng = Angle(0, eyeAng.y - 90, 90)
		for i = 1, #currentAAR.events do
			local ev = currentAAR.events[i]
			if ev.k == "reveal" or ev.k == "hit" then continue end
			if (ev.t10 / 10) > curT and not overviewMode then continue end
			local base = Vector(ev.x, ev.y, ev.z)
			local top = Vector(ev.x, ev.y, ev.z + 58)
			local ec = GetEventColor(ev.k)
			render.DrawLine(base, top, ec, true)
			cam.Start3D2D(top + Vector(0, 0, 10), labelAng, 0.15)
				draw.SimpleTextOutlined("[" .. FormatClock(ev.t10 / 10) .. "] " .. FormatEventText(currentAAR, ev), "HomigradFontSmall", 0, 0, ec, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, color_black)
			cam.End3D2D()
		end
	end
end)

hook.Add("HUDPaint", "ICity_SBPVP_AAR_3DHUD", function()
	if not aar3DActive or not currentAAR or IsLiveRound() then return end

	local sw, sh = ScrW(), ScrH()
	local bw = math.min(760, sw - 40)
	local bh = 58
	local bx = (sw - bw) * 0.5
	local by = sh - bh - 16
	local dur = math.max(1, currentAAR.duration or 1)
	local prog = math.Clamp(playbackTime / dur, 0, 1)

	surface.SetDrawColor(12, 14, 18, 225)
	surface.DrawRect(bx, by, bw, bh)
	surface.SetDrawColor(colGood)
	surface.DrawRect(bx, by, bw, 2)
	surface.SetDrawColor(colBorder)
	surface.DrawOutlinedRect(bx, by, bw, bh, 1)

	local modeTxt = overviewMode and PVPL("sbpvp.aar.overview", "Overview") or (isPlaying and PVPL("sbpvp.aar.play", "Play") or PVPL("sbpvp.aar.pause", "Pause"))
	draw.SimpleText(PVPL("sbpvp.aar.title_3d", "3D Scene Replay") .. "  |  " .. modeTxt .. "  " .. tostring(playbackSpeed) .. "x", "HomigradFontSmall", bx + 12, by + 16, colGood, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(FormatClock(playbackTime) .. " / " .. FormatClock(dur), "HomigradFontSmall", bx + bw - 12, by + 16, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	surface.SetDrawColor(36, 40, 50, 255)
	surface.DrawRect(bx + 12, by + 29, bw - 24, 6)
	surface.SetDrawColor(colWarn)
	surface.DrawRect(bx + 12, by + 29, math.floor((bw - 24) * prog), 6)

	draw.SimpleText(PVPL("sbpvp.aar.hint_3d", "[P] Play/Pause  |  [ [ / ] ] -5s/+5s  |  [O] Overview  |  [M] 2D Map  |  [Backspace] Exit"), "ZCity_Tiny", bx + bw * 0.5, by + 46, colSub, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
