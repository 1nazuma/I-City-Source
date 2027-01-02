if not hg or not hg.AdminSystem then return end

local AS = hg.AdminSystem
local ESP = {}

ESP.Enabled = false
ESP.InAdminMode = false
ESP.AllESP = false

local ESPEye = CreateClientConVar("zb_espeye", "0", true, false, "Show admin ESP eye trace line", 0, 1)
local ESPBox = CreateClientConVar("hg_admin_esp_box", "1", true, false, "Show 2D bounding boxes in admin ESP", 0, 1)
local ESPCoords = CreateClientConVar("hg_admin_esp_coords", "1", true, false, "Show world coordinates in admin ESP", 0, 1)
local ESPOffscreen = CreateClientConVar("hg_admin_esp_offscreen", "1", true, false, "Show off-screen directional markers in admin ESP", 0, 1)
local ESPDead = CreateClientConVar("hg_admin_esp_dead", "1", true, false, "Show dead and spectating players in admin ESP", 0, 1)

local ESP_FLAG_ALIVE = 1
local ESP_FLAG_RAGDOLL = 2
local ESP_FLAG_UNCONSCIOUS = 4
local ESP_FLAG_VEHICLE = 8
local ESP_FLAG_SPEC = 16

local serverSnapshots = {}

local col_default = Color(255, 95, 95)
local col_gray = Color(185, 185, 195)
local col_dead = Color(145, 145, 155, 220)
local col_ragdoll = Color(255, 165, 60)
local col_steamid = Color(145, 220, 255)
local col_weapon = Color(255, 210, 110)
local col_coords = Color(195, 200, 210)
local col_box_outline = Color(0, 0, 0, 210)
local col_badge_bg = Color(14, 14, 18, 215)
local col_badge_accent = Color(210, 45, 45, 235)
local col_badge_sub = Color(205, 210, 220)

local teamColors = {
	[0] = Color(200, 200, 200),
	[1] = Color(255, 100, 100),
	[2] = Color(100, 150, 255),
	[3] = Color(100, 255, 100),
	[4] = Color(255, 255, 100),
	[1001] = Color(150, 150, 150),
}

local function GetPlayerTeamColor(target)
	if not IsValid(target) then return col_default end

	local tm = target:Team()

	local teamCol = team.GetColor(tm)
	if teamCol and (teamCol.r ~= 255 or teamCol.g ~= 255 or teamCol.b ~= 255) then
		return Color(teamCol.r, teamCol.g, teamCol.b, 255)
	end

	if zb and zb.Points then
		for _, pointData in pairs(zb.Points) do
			if pointData.Color and pointData.Team == tm then
				return Color(pointData.Color.r, pointData.Color.g, pointData.Color.b, 255)
			end
		end
	end

	if teamColors[tm] then
		return teamColors[tm]
	end

	return col_default
end

local weaponClasses = {
	["weapon_pistol"] = "Pistol",
	["weapon_357"] = "Revolver",
	["weapon_smg1"] = "SMG",
	["weapon_ar2"] = "Rifle",
	["weapon_shotgun"] = "Shotgun",
	["weapon_crossbow"] = "Crossbow",
	["weapon_rpg"] = "RPG",
	["weapon_frag"] = "Grenade",
	["weapon_crowbar"] = "Melee",
	["weapon_stunstick"] = "Melee",
	["weapon_physcannon"] = "PhysCannon",
	["weapon_physgun"] = "Physgun",
	["gmod_tool"] = "Toolgun",
	["gmod_camera"] = "Camera",
}

local function GetWeaponClass(wep)
	if not IsValid(wep) then return "None" end

	local class = wep:GetClass()
	if weaponClasses[class] then
		return weaponClasses[class]
	end

	local printName = wep.GetPrintName and wep:GetPrintName() or ""
	if isstring(printName) and printName ~= "" then
		return printName
	end

	local lclass = string.lower(class)
	if string.find(lclass, "pistol") or string.find(lclass, "glock") or string.find(lclass, "deagle") or string.find(lclass, "usp") then
		return "Pistol"
	elseif string.find(lclass, "smg") or string.find(lclass, "mp5") or string.find(lclass, "mac10") or string.find(lclass, "p90") then
		return "SMG"
	elseif string.find(lclass, "rifle") or string.find(lclass, "ak") or string.find(lclass, "m4") or string.find(lclass, "ar15") then
		return "Rifle"
	elseif string.find(lclass, "sniper") or string.find(lclass, "awp") or string.find(lclass, "scout") then
		return "Sniper"
	elseif string.find(lclass, "shotgun") or string.find(lclass, "spas") or string.find(lclass, "nova") then
		return "Shotgun"
	elseif string.find(lclass, "knife") or string.find(lclass, "melee") or string.find(lclass, "axe") then
		return "Melee"
	elseif string.find(lclass, "grenade") or string.find(lclass, "flash") or string.find(lclass, "smoke") then
		return "Grenade"
	end

	return class
end

local function GetTargetSnapshot(target)
	local snap = serverSnapshots[target:EntIndex()]
	local dormant = target:IsDormant()
	local charEnt = (not dormant and hg.GetCurrentCharacter and hg.GetCurrentCharacter(target)) or target
	local pos = (not dormant and IsValid(charEnt)) and charEnt:GetPos() or (snap and snap.pos) or target:GetPos()
	local alive = snap and snap.alive or (not dormant and target:Alive())
	local hp = snap and snap.hp or target:Health()
	local inRagdoll = snap and snap.inRagdoll or IsValid(target.FakeRagdoll)
	local unconscious = snap and snap.unconscious or false
	local inVehicle = snap and snap.inVehicle or target:InVehicle()
	local isSpec = snap and snap.isSpec or (target:Team() == TEAM_SPECTATOR or target:GetNWBool("ICitySandboxSpec", false))

	return {
		charEnt = charEnt,
		dormant = dormant,
		pos = pos,
		alive = alive,
		hp = hp,
		inRagdoll = inRagdoll,
		unconscious = unconscious,
		inVehicle = inVehicle,
		isSpec = isSpec,
	}
end

local function ShouldShowPlayer(ply, target, info)
	if not IsValid(target) or target == ply then return false end
	if not info then
		info = GetTargetSnapshot(target)
	end
	if not info.alive or info.isSpec then
		return ESPDead:GetBool()
	end
	return true
end

local function Get2DBox(ent)
	if not IsValid(ent) then return nil end

	local mins = ent:OBBMins()
	local maxs = ent:OBBMaxs()
	local pos = ent:GetPos()
	local ang = Angle(0, ent:GetAngles().y, 0)

	local corners = {
		Vector(mins.x, mins.y, mins.z),
		Vector(mins.x, maxs.y, mins.z),
		Vector(maxs.x, maxs.y, mins.z),
		Vector(maxs.x, mins.y, mins.z),
		Vector(mins.x, mins.y, maxs.z),
		Vector(mins.x, maxs.y, maxs.z),
		Vector(maxs.x, maxs.y, maxs.z),
		Vector(maxs.x, mins.y, maxs.z),
	}

	local sw, sh = ScrW(), ScrH()
	local minX, minY = sw, sh
	local maxX, maxY = 0, 0

	for i = 1, 8 do
		local worldPos = LocalToWorld(corners[i], angle_zero, pos, ang)
		local screen = worldPos:ToScreen()
		if not screen.visible then return nil end

		if screen.x < minX then minX = screen.x end
		if screen.y < minY then minY = screen.y end
		if screen.x > maxX then maxX = screen.x end
		if screen.y > maxY then maxY = screen.y end
	end

	if maxX < 0 or minX > sw or maxY < 0 or minY > sh then return nil end
	return minX, minY, maxX - minX, maxY - minY
end

local function DrawOffscreenMarker(targetPos, eyePos, eyeAng, col, label)
	local sw, sh = ScrW(), ScrH()
	local cx, cy = sw * 0.5, sh * 0.5
	local dir = targetPos - eyePos
	local fwd = eyeAng:Forward()
	local right = eyeAng:Right()
	local up = eyeAng:Up()

	local rx = dir:Dot(right)
	local ry = -dir:Dot(up)
	if dir:Dot(fwd) < 0 and math.abs(rx) < 0.001 and math.abs(ry) < 0.001 then
		ry = 1
	end

	local len = math.sqrt(rx * rx + ry * ry)
	if len < 0.001 then
		rx, ry = 0, 1
	else
		rx, ry = rx / len, ry / len
	end

	local marginX = 56
	local marginY = 44
	local maxRX = math.max(1, cx - marginX)
	local maxRY = math.max(1, cy - marginY)

	local scaleX = (math.abs(rx) > 0.001) and (maxRX / math.abs(rx)) or math.huge
	local scaleY = (math.abs(ry) > 0.001) and (maxRY / math.abs(ry)) or math.huge
	local scale = math.min(scaleX, scaleY)

	local px = math.Clamp(cx + rx * scale, marginX, sw - marginX)
	local py = math.Clamp(cy + ry * scale, marginY, sh - marginY)

	local tipX = px + rx * 9
	local tipY = py + ry * 9
	local perpX, perpY = -ry * 5, rx * 5

	draw.NoTexture()
	surface.SetDrawColor(col)
	surface.DrawPoly({
		{ x = tipX, y = tipY },
		{ x = px - rx * 4 + perpX, y = py - ry * 4 + perpY },
		{ x = px - rx * 4 - perpX, y = py - ry * 4 - perpY },
	})

	draw.SimpleTextOutlined(label, "TargetIDSmall", px, py + 13, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, color_black)
end

function ESP:Init()
	self:SetupNetworking()
	self:SetupHooks()
end

function ESP:SetupNetworking()
	net.Receive("AS_Sync", function()
		ESP.Enabled = net.ReadBool()
		ESP.InAdminMode = net.ReadBool()
		ESP.AllESP = net.ReadBool()
		if not ESP.Enabled then
			serverSnapshots = {}
		end
	end)

	net.Receive("AS_ESP_Positions", function()
		local count = net.ReadUInt(8)
		local fresh = {}
		for i = 1, count do
			local entIdx = net.ReadUInt(12)
			local pos = net.ReadVector()
			local hp = net.ReadInt(16)
			local flags = net.ReadUInt(8)
			if entIdx > 0 then
				fresh[entIdx] = {
					pos = pos,
					hp = hp,
					alive = bit.band(flags, ESP_FLAG_ALIVE) ~= 0,
					inRagdoll = bit.band(flags, ESP_FLAG_RAGDOLL) ~= 0,
					unconscious = bit.band(flags, ESP_FLAG_UNCONSCIOUS) ~= 0,
					inVehicle = bit.band(flags, ESP_FLAG_VEHICLE) ~= 0,
					isSpec = bit.band(flags, ESP_FLAG_SPEC) ~= 0,
				}
			end
		end
		serverSnapshots = fresh
	end)
end

function ESP:SetupHooks()
	hook.Add("SetupOutlines", "AS_ESP_Outlines", function()
		if not ESP.Enabled then return end

		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:IsAdmin() then return end

		local teamTargets = {}
		for _, target in player.Iterator() do
			local info = GetTargetSnapshot(target)
			if not ShouldShowPlayer(ply, target, info) then continue end
			if info.dormant or not info.alive or info.isSpec then continue end
			local drawEnt = IsValid(info.charEnt) and info.charEnt or target
			local tm = target:Team()
			teamTargets[tm] = teamTargets[tm] or {}
			teamTargets[tm][#teamTargets[tm] + 1] = drawEnt
		end

		for _, targets in pairs(teamTargets) do
			if #targets > 0 then
				local firstOwner = targets[1]
				if firstOwner.IsRagdoll and firstOwner:IsRagdoll() then
					outline.Add(targets, col_ragdoll, OUTLINE_MODE_BOTH)
				else
					outline.Add(targets, GetPlayerTeamColor(firstOwner), OUTLINE_MODE_BOTH)
				end
			end
		end
	end)

	hook.Add("PreDrawHUD", "AS_ESP_EyeTrace", function()
		if not ESP.Enabled then return end
		if not ESPEye:GetBool() then return end

		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:IsAdmin() then return end

		cam.Start3D()
		for _, target in player.Iterator() do
			local info = GetTargetSnapshot(target)
			if not ShouldShowPlayer(ply, target, info) or info.dormant or not info.alive then continue end

			local col = (info.inRagdoll or info.unconscious) and col_ragdoll or GetPlayerTeamColor(target)
			local eyePos = target:EyePos()
			local eyeDir = target:EyeAngles():Forward()
			render.DrawLine(eyePos, eyePos + eyeDir * 10000, col, true)
		end
		cam.End3D()
	end)

	hook.Add("HUDPaint", "AS_ESP_Draw", function()
		if not ESP.Enabled then return end

		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:IsAdmin() then return end

		local sw, sh = ScrW(), ScrH()
		local eyePos = ply:EyePos()
		local eyeAng = ply:EyeAngles()
		local myPos = ply:GetPos()
		local drawBox = ESPBox:GetBool()
		local drawCoords = ESPCoords:GetBool()
		local drawOffscreen = ESPOffscreen:GetBool()

		local totalPlayers = 0
		local alivePlayers = 0

		for _, target in player.Iterator() do
			totalPlayers = totalPlayers + 1
			local info = GetTargetSnapshot(target)
			if info.alive and not info.isSpec then
				alivePlayers = alivePlayers + 1
			end

			if not ShouldShowPlayer(ply, target, info) then continue end

			local col
			if not info.alive or info.isSpec then
				col = col_dead
			elseif info.inRagdoll or info.unconscious then
				col = col_ragdoll
			else
				col = GetPlayerTeamColor(target)
			end

			local drawEnt = IsValid(info.charEnt) and info.charEnt or target
			local targetPos = info.pos
			local distMeters = math.floor(myPos:Distance(targetPos) / 52.49)
			local nick = target:Nick()
			local userId = target:UserID()
			local steamId = target:SteamID()

			local bx, by, bw, bh
			if drawBox and not info.dormant and info.alive and not info.isSpec then
				bx, by, bw, bh = Get2DBox(drawEnt)
				if bx then
					surface.SetDrawColor(col_box_outline)
					surface.DrawOutlinedRect(bx - 1, by - 1, bw + 2, bh + 2, 1)
					surface.DrawOutlinedRect(bx + 1, by + 1, bw - 2, bh - 2, 1)
					surface.SetDrawColor(col)
					surface.DrawOutlinedRect(bx, by, bw, bh, 2)
				end
			end

			local headOffset = info.inRagdoll and 30 or 80
			local anchorPos = targetPos + Vector(0, 0, headOffset)
			local screenPos = anchorPos:ToScreen()
			local isOnScreen = screenPos.visible and screenPos.x >= 0 and screenPos.x <= sw and screenPos.y >= 0 and screenPos.y <= sh

			if not isOnScreen then
				if drawOffscreen then
					DrawOffscreenMarker(targetPos + Vector(0, 0, 40), eyePos, eyeAng, col, nick .. " [#" .. tostring(userId) .. "]  " .. tostring(distMeters) .. "m")
				end
				continue
			end

			local sx = screenPos.x
			local topY = by and (by - 6) or (screenPos.y - 6)
			local bottomY = by and (by + bh + 4) or (screenPos.y + 20)

			local charName = (target.GetPlayerName and target:GetPlayerName()) or ""
			local nameLine = nick .. " [#" .. tostring(userId) .. "]"
			if isstring(charName) and charName ~= "" and charName ~= nick then
				nameLine = nameLine .. " (" .. charName .. ")"
			end

			draw.SimpleTextOutlined(steamId, "TargetIDSmall", sx, topY, col_steamid, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, color_black)
			draw.SimpleTextOutlined(nameLine, "TargetIDSmall", sx, topY - 14, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, color_black)

			local statusParts = {}
			if info.isSpec then
				statusParts[#statusParts + 1] = "[SPEC]"
			elseif not info.alive then
				statusParts[#statusParts + 1] = "[DEAD]"
			else
				statusParts[#statusParts + 1] = "HP:" .. tostring(info.hp)
				if info.inRagdoll then statusParts[#statusParts + 1] = "[RAGDOLL]" end
				if info.unconscious then statusParts[#statusParts + 1] = "[KO]" end
				if info.inVehicle then statusParts[#statusParts + 1] = "[VEH]" end
			end
			if info.dormant then
				statusParts[#statusParts + 1] = "[PVS]"
			end

			local wep = (not info.dormant and info.alive and target.GetActiveWeapon) and target:GetActiveWeapon() or nil
			local wepLine = table.concat(statusParts, " ")
			if IsValid(wep) then
				wepLine = wepLine .. "  |  " .. GetWeaponClass(wep)
			end
			draw.SimpleTextOutlined(wepLine, "TargetIDSmall", sx, bottomY, IsValid(wep) and col_weapon or col_gray, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, color_black)

			local locLine = tostring(distMeters) .. " m"
			if drawCoords then
				locLine = locLine .. string.format("  (%.0f, %.0f, %.0f)", targetPos.x, targetPos.y, targetPos.z)
			end
			draw.SimpleTextOutlined(locLine, "TargetIDSmall", sx, bottomY + 14, col_coords, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, color_black)
		end

		local badgeW = 280
		local badgeH = 44
		local badgeX = sw - badgeW - 16
		local badgeY = 16
		surface.SetDrawColor(col_badge_bg)
		surface.DrawRect(badgeX, badgeY, badgeW, badgeH)
		surface.SetDrawColor(col_badge_accent)
		surface.DrawRect(badgeX, badgeY, 3, badgeH)
		surface.DrawOutlinedRect(badgeX, badgeY, badgeW, badgeH, 1)

		local titleText = (hg.Lang and hg.Lang.Exists("admin_esp.badge")) and hg.L("admin_esp.badge", tostring(alivePlayers), tostring(totalPlayers)) or ("[ADMIN VIEW]  Alive: " .. tostring(alivePlayers) .. " / " .. tostring(totalPlayers))
		local hintText = (hg.Lang and hg.Lang.Exists("admin_esp.hint")) and hg.L("admin_esp.hint") or "!admesp toggle  |  zb_espeye 0/1"
		draw.SimpleText(titleText, "TargetIDSmall", badgeX + 12, badgeY + 14, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(hintText, "TargetIDSmall", badgeX + 12, badgeY + 30, col_badge_sub, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end)
end

AS:RegisterModule("esp", ESP)
