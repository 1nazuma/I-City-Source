if CLIENT then
	concommand.Add("hg_unload_ammo", function(ply, cmd, args)
		local wep = ply:GetActiveWeapon()
		if wep and ishgweapon(wep) and wep:Clip1() > 0 and wep:CanUse() then
			net.Start("unload_ammo")
			net.WriteEntity(wep)
			net.SendToServer()
			wep:SetClip1(0)
			wep.drawBullet = nil
		end
	end)

	local nextMagCheckSnd = 0
	concommand.Add("hg_check_ammo", function(ply)
		if not IsValid(ply) or not ply:Alive() then return end

		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or not ishgweapon(wep) or not wep:CanUse() or wep.reload then return end

		wep.hudinspect = CurTime() + 3.2

		local now = CurTime()
		if now >= nextMagCheckSnd then
			nextMagCheckSnd = now + 0.6
			ply:EmitSound("snd_jack_hmcd_ammotake.wav", 45, math.random(97, 103), 0.3)
		end
	end)

	concommand.Add("hg_change_ammotype", function(ply, cmd, args)
		if not args or not tonumber(args[1]) then return end
		local wep = ply:GetActiveWeapon()
		local type_ = math.Round(args[1])
		if wep and ishgweapon(wep) and (wep:Clip1() == 0 or wep.AllwaysChangeAmmo) and wep:CanUse() and wep.AmmoTypes and wep.AmmoTypes[type_] then
			local rawAmmo = wep.AmmoTypes[type_][1]
			local dispAmmo = (hg and hg.Lang and hg.Lang.GetItemName(rawAmmo)) or rawAmmo
			ply:ChatPrint(hg.L("radial.changed_ammotype", dispAmmo))
			net.Start("changeAmmoType")
			net.WriteEntity(wep)
			net.WriteInt(type_, 4)
			net.SendToServer()
		end
	end)

	net.Receive("unload_ammo", function()
		local wep = net.ReadEntity()
		if not IsValid(wep) then return end

		if wep.AnimList and wep.AnimList["unload"] then
			wep:PlayAnim("unload", wep.UnloadAnimTime)
		else
			wep:AttachAnim()
		end

		if wep.Unload then
			wep:Unload()
		end
	end)
else
	util.AddNetworkString("unload_ammo")
	util.AddNetworkString("changeAmmoType")

	net.Receive("unload_ammo", function(len, ply)
		local wep = net.ReadEntity()
		if not IsValid(ply) or ply:GetNWFloat("willsuicide", 0) > 0 then return end -- you cant escape.

		if IsValid(wep) and wep:GetOwner() == ply and ishgweapon(wep) and wep:Clip1() > 0 and wep:CanUse() then
			wep.drawBullet = nil
			ply:GiveAmmo(wep:Clip1(), wep:GetPrimaryAmmoType(), true)
			wep:SetClip1(0)

			if wep.Unload then
				wep:Unload()
			end

			net.Start("unload_ammo")
			net.WriteEntity(wep)
			net.Broadcast()
			hg.GetCurrentCharacter(ply):EmitSound("snd_jack_hmcd_ammotake.wav")
		end
	end)

	net.Receive("changeAmmoType", function(len, ply)
	    local wep = net.ReadEntity()
	    local type_ = net.ReadInt(4)
	    if not IsValid(wep) then return end
	    if wep:GetOwner() ~= ply then return end
	    if not ishgweapon(wep) then return end
	    if not wep:CanUse() then return end
	    if not wep.AmmoTypes or not wep.AmmoTypes[type_] then return end
	    if not wep.AllwaysChangeAmmo and wep:Clip1() ~= 0 then return end
	    wep:ApplyAmmoChanges(type_)
	end)
end

hg.postures = {
    [0] = "Regular hold",
    [1] = "Hipfire",
    [2] = "Left shoulder",
    [3] = "High ready",
    [4] = "Low ready",
    [5] = "Point shooting",
    [6] = "Shooting from cover",
    [7] = {"Gangsta",isPistolOnly = true},
    [8] = {"One-handed",isPistolOnly = true},
	[9] = "Somalian",
}

if CLIENT then
	local printed

	concommand.Add("hg_change_posture", function(ply, cmd, args)
		if not args[1] and not isnumber(args[1]) and not printed then print([[Change your gun posture:
0 - regular hold
1 - hipfire
2 - left shoulder
3 - high ready
4 - low ready
5 - point shooting
6 - shooting from cover
7 - gangsta shooting
8 - one-handed shooting
9 - somalian shooting
]]) printed = true end
		local pos = math.Round(args[1] or -1)
		net.Start("change_posture")
		net.WriteInt(pos, 8)
		net.SendToServer()
	end)

	hook.Add("Think", "hg_semi_trigger_reset", function()
		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:Alive() then return end

		local wep = ply:GetActiveWeapon()
		if IsValid(wep) and wep._hgSemiTriggerHeld and not ply:KeyDown(IN_ATTACK) then
			wep._hgSemiTriggerHeld = nil
		end
	end)

	concommand.Add("hg_firemode", function()
		local ply = LocalPlayer()
		if not IsValid(ply) or not ply:Alive() then return end

		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) then return end

		if (wep.icfFMReady or istable(wep.FireModes)) and concommand.GetTable()["icf_firemode"] then
			RunConsoleCommand("icf_firemode")

			return
		end

		if wep.SupportsVanillaSelectFire and wep:SupportsVanillaSelectFire() then
			net.Start("hg_firemode_toggle")
			net.SendToServer()
		end
	end)

	net.Receive("hg_firemode_toggle", function()
		local isSemi = net.ReadBool()
		local key = isSemi and "weapons.fm_semi" or "weapons.fm_auto"
		local label = (hg and hg.Lang and hg.Lang.Exists(key)) and hg.L(key) or (isSemi and "SEMI" or "AUTO")
		local ply = LocalPlayer()
		local wep = IsValid(ply) and ply:GetActiveWeapon() or nil
		if IsValid(wep) then
			wep._hgFiremodeToastText = label
			wep._hgFiremodeToastUntil = CurTime() + 1.4
		end
	end)

	net.Receive("change_posture", function()
		local ply = net.ReadEntity()
		local pos = net.ReadInt(8)
		if not IsValid(ply) then return end

		ply.posture = pos
	end)
else
	util.AddNetworkString("change_posture")
	util.AddNetworkString("hg_firemode_toggle")

	hook.Add("PlayerPostThink", "hg_semi_trigger_reset_sv", function(ply)
		if not ply:Alive() then return end

		local wep = ply:GetActiveWeapon()
		if IsValid(wep) and wep._hgSemiTriggerHeld and not ply:KeyDown(IN_ATTACK) then
			wep._hgSemiTriggerHeld = nil
		end
	end)

	net.Receive("hg_firemode_toggle", function(len, ply)
		if not IsValid(ply) or not ply:Alive() then return end
		if (ply._hgNextFiremode or 0) > CurTime() then return end

		ply._hgNextFiremode = CurTime() + 0.25

		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or not ishgweapon(wep) then return end
		if not wep.SupportsVanillaSelectFire or not wep:SupportsVanillaSelectFire() then return end

		local newSemi = not wep:GetNW2Bool("HG_SemiMode", false)
		wep:SetNW2Bool("HG_SemiMode", newSemi)
		wep._hgSemiTriggerHeld = nil

		ply:EmitSound(newSemi and "weapons/smg1/switch_single.wav" or "weapons/smg1/switch_burst.wav", 55, math.random(96, 104))

		net.Start("hg_firemode_toggle")
		net.WriteBool(newSemi)
		net.Send(ply)
	end)

	net.Receive("change_posture", function(len, ply)
		local pos = net.ReadInt(8)
		if not IsValid(ply) then return end
		if pos ~= -1 and not hg.postures[pos] then return end

		if (ply.change_posture_cooldown or 0) > CurTime() then return end
		ply.change_posture_cooldown = CurTime() + 0.1

		local gun = ply:GetActiveWeapon()
		local isPistol = IsValid(gun) and ishgweapon(gun) and gun.IsPistolHoldType and gun:IsPistolHoldType()
		if IsValid(gun) and ishgweapon(gun) then
			ply:EmitSound("weapons/zmirli/shared/foley_light" .. math.random(1, 4) .. ".wav", 45, math.random(95, 105))
		end

		if pos ~= -1 then
			local targetEntry = hg.postures[pos]
			if istable(targetEntry) and targetEntry.isPistolOnly and not isPistol then
				return
			end

			if pos == ply.posture then
				ply.posture = 0
			else
				ply.posture = pos
			end
		else
			local cur = ply.posture or 0
			local maxPos = #hg.postures
			local nextPos = cur

			for _ = 1, maxPos + 1 do
				nextPos = (nextPos + 1) > maxPos and 0 or (nextPos + 1)
				local entry = hg.postures[nextPos]
				if istable(entry) and entry.isPistolOnly and not isPistol then
					continue
				end

				break
			end

			ply.posture = nextPos
		end

		net.Start("change_posture")
		net.WriteEntity(ply)
		net.WriteInt(ply.posture, 8)
		net.Broadcast()
	end)
end

if SERVER then
	util.AddNetworkString("hg_viewgun")

	concommand.Add("hg_inspect", function(ply, cmd, args)
		local gun = ply:GetActiveWeapon()
		if not IsValid(gun) or not gun or not gun.AllowedInspect then return end
		gun.inspect = CurTime() + 5
		net.Start("hg_viewgun")
		net.WriteEntity(gun)
		net.WriteFloat(gun.inspect)
		net.Broadcast()
	end)
else
	net.Receive("hg_viewgun", function()
		local ent = net.ReadEntity()
		local time = net.ReadFloat()
		if not IsValid(ent) then return end

		ent.inspect = time
		ent.hudinspect = time
	end)
end

if CLIENT then
	hook.Add("radialOptions", "weapon_manipulations", function()
		local wep = lply:GetActiveWeapon()
		local organism = lply.organism or {}
		
		if not lply:Alive() or not organism or organism.otrub or not organism.canmove then return end
		
		local attmenu = {
			[1] = function()
				RunConsoleCommand("hg_get_attachments", 0)

				return 0
			end,
			[2] = hg.L("radial.attachments_menu")
		}

        if not IsValid(wep) or not ishgweapon(wep) then
			if #hg.GetAttachmentsInv() > 0 then
				hg.radialOptions[#hg.radialOptions + 1] = attmenu
			end

			return
		end
		
        local tbl = {
            [1] = {
                [1] = function(mouseClick)
                    if mouseClick == 1 then
                        RunConsoleCommand("hg_change_posture", -1)
                    else
                        local tbl2 = {}

                        for i, str in pairs(hg.postures) do -- DO. NOT. CHANGE. TO. IPAIRS. kthxbye
							if istable(str) then
								if str.isPistolOnly and not wep:IsPistolHoldType() then continue end
							end
                            tbl2[#tbl2 + 1] = {
                                [1] = function()
                                    RunConsoleCommand("hg_change_posture", i)

                                end,
                                [2] = (hg.Lang and hg.Lang.Exists("posture." .. i)) and hg.L("posture." .. i) or (istable(str) and str[1] or str)
                            }
                        end

                        hg.CreateRadialMenu(tbl2)
                    end

                    return -1
                end,
                [2] = "Change Posture\nRMB - Menu"
            },
            [2] = {
                [1] = function()
                    RunConsoleCommand("hg_change_posture", 0)
                end,
                [2] = "Reset Posture"
            },
			[3] = attmenu,
        }

        if wep.GetDrum then
            local tbl3 = {function() RunConsoleCommand("hg_rolldrum") end, hg.L("radial.roll_drum")}
            tbl[#tbl + 1] = tbl3
        
            --if wep:Clip1() > 0 then return end
            --if primaryAmmoCount <= 0 then return end
        
            local drum = wep:GetDrum()
            
            local drum1 = {}
            for i = 1, #drum do
                drum1[i] = hg.L("radial.slot_num", tostring(i))
            end
        
            local tbl4 = {
                function(mouseClick, val)
                    RunConsoleCommand("hg_insertbullet", val)
                end,
                hg.L("radial.load_one_bullet"),
                true,
                drum1
            }
            
            tbl[#tbl + 1] = tbl4
        end

        if wep.AllowedInspect then
            tbl[#tbl + 1] = {
                [1] = function()
                    RunConsoleCommand("hg_inspect")
                end,
                [2] = "Inspect"
            }
        end

        if wep.SupportsVanillaSelectFire and wep:SupportsVanillaSelectFire() then
            local fmSemi = wep:GetNW2Bool("HG_SemiMode", false)
            local fmKey = fmSemi and "weapons.fm_switch_auto" or "weapons.fm_switch_semi"
            local fmLabel = (hg and hg.Lang and hg.Lang.Exists(fmKey)) and hg.L(fmKey) or (fmSemi and "Switch to Auto" or "Switch to Semi")
            tbl[#tbl + 1] = {
                [1] = function()
                    RunConsoleCommand("hg_firemode")
                end,
                [2] = fmLabel
            }
        end

        if wep:Clip1() > 0 then
            tbl[#tbl + 1] = {
                [1] = function()
                    RunConsoleCommand("hg_unload_ammo", 0)
                end,
                [2] = "Unload"
            }
        elseif (wep:Clip1() == 0 or wep.AllwaysChangeAmmo) and wep.AmmoTypes and not wep.reload then
            local ammotypes = {}
            
            for k, ammotype in ipairs(wep.AmmoTypes) do
                ammotypes[k] = (hg and hg.Lang and hg.Lang.GetItemName(ammotype[1])) or ammotype[1]
            end 

            tbl[#tbl + 1] = {
                function(mouseClick, chosen)
                    RunConsoleCommand("hg_change_ammotype", chosen) 
                end,
                hg.L("radial.change_ammo_type"),
                true,
                ammotypes
            }
        end

        local laser = wep.attachments and wep.attachments.underbarrel
        if (laser and not table.IsEmpty(laser)) or wep.laser then
			tbl[#tbl + 1] = {
                [1] = function()
                    RunConsoleCommand("hmcd_togglelaser")
                end,
                [2] = "Toggle Laser"
            }
		end

        hg.radialOptions[#hg.radialOptions + 1] = {
            [1] = function(mouseClick)
                hg.CreateRadialMenu(tbl)

                return -1
            end,
            [2] = hg.L("radial.weapon_menu")
        }
    end)

    -- Silent bottom-right HUD toast when ICF tactical laser/light mode changes (Auto / White / IR)
    local TD_MODE_KEYS = {
        [0] = { "weapons.td_toast.mode_auto", "AUTO" },
        [1] = { "weapons.td_toast.mode_white", "WHITE" },
        [2] = { "weapons.td_toast.mode_ir", "IR" },
    }

    local function GetTDModeText(mode)
        local entry = TD_MODE_KEYS[mode] or TD_MODE_KEYS[0]
        if hg and hg.Lang and hg.Lang.Exists(entry[1]) then
            return hg.L(entry[1])
        end
        return entry[2]
    end

    local function GetTDToastText(prefixKey, prefixFallback, mode)
        local prefix = (hg and hg.Lang and hg.Lang.Exists(prefixKey)) and hg.L(prefixKey) or prefixFallback
        return string.Replace(prefix, "{1}", GetTDModeText(mode))
    end

    hook.Add("Think", "hg_td_mode_toast_watcher", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end

        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) or not ishgweapon(wep) then return end

        local curLaser = wep:GetNWInt("hg_td_laserMode", 0)
        local curFlash = wep:GetNWInt("hg_td_flashlightMode", 0)

        if wep._hgSeenLaserMode == nil then
            wep._hgSeenLaserMode = curLaser
            wep._hgSeenFlashMode = curFlash
            return
        end

        if curLaser ~= wep._hgSeenLaserMode then
            wep._hgSeenLaserMode = curLaser
            wep._hgFiremodeToastText = GetTDToastText("weapons.td_toast.laser", "LASER: {1}", curLaser)
            wep._hgFiremodeToastUntil = CurTime() + 1.4
        end

        if curFlash ~= wep._hgSeenFlashMode then
            wep._hgSeenFlashMode = curFlash
            wep._hgFiremodeToastText = GetTDToastText("weapons.td_toast.light", "LIGHT: {1}", curFlash)
            wep._hgFiremodeToastUntil = CurTime() + 1.4
        end
    end)

    -- Bridge REMORSE UI localized Weapon Menu labels <-> canonical English for ICF radial wrappers
    local SENTINEL_LABELS = {
        { "radial.reset_posture", "Reset Posture" },
        { "radial.change_posture", "Change Posture\nRMB - Menu" },
        { "radial.inspect", "Inspect" },
        { "radial.unload", "Unload" },
        { "radial.toggle_laser", "Toggle Laser" },
    }

    local function BuildSentinelReverseMap()
        local map = {}
        if not hg.Lang or not hg.Lang.Exists then return map end
        for i = 1, #SENTINEL_LABELS do
            local key, canonical = SENTINEL_LABELS[i][1], SENTINEL_LABELS[i][2]
            if hg.Lang.Exists(key) then
                local loc = hg.L(key)
                if isstring(loc) and loc ~= "" and loc ~= canonical then
                    map[loc] = canonical
                end
            end
        end
        return map
    end

    local function MapRadialTableLabels(tbl, mapFn)
        if not istable(tbl) then return tbl end
        local changed = false
        local out = {}
        for i = 1, #tbl do
            local opt = tbl[i]
            if istable(opt) and isstring(opt[2]) then
                local nextLabel = mapFn(opt[2])
                if nextLabel ~= opt[2] then
                    local copy = {}
                    for k, v in pairs(opt) do
                        copy[k] = v
                    end
                    copy[2] = nextLabel
                    out[i] = copy
                    changed = true
                else
                    out[i] = opt
                end
            else
                out[i] = opt
            end
        end
        return changed and out or tbl
    end

    hook.Add("InitPostEntity", "!00_ICity_RemorseICFRadialBridge", function()
        if not ConVarExists("hg_oldradialmenu") then return end

        timer.Simple(0, function()
            if not isfunction(hg.CreateRadialMenu) or hg._icityRemorseInnerWrapped then return end
            hg._icityRemorseInnerWrapped = true
            local innerPrev = hg.CreateRadialMenu
            hg.CreateRadialMenu = function(tbl, ...)
                if istable(tbl) and isfunction(hg.TranslateRadialLabel) then
                    tbl = MapRadialTableLabels(tbl, hg.TranslateRadialLabel)
                end
                return innerPrev(tbl, ...)
            end
        end)

        timer.Simple(0.05, function()
            if not isfunction(hg.CreateRadialMenu) or hg._icityRemorseOuterWrapped then return end
            hg._icityRemorseOuterWrapped = true
            local outerPrev = hg.CreateRadialMenu
            hg.CreateRadialMenu = function(tbl, ...)
                if istable(tbl) then
                    local rev = BuildSentinelReverseMap()
                    if next(rev) then
                        tbl = MapRadialTableLabels(tbl, function(txt)
                            return rev[txt] or txt
                        end)
                    end
                end
                return outerPrev(tbl, ...)
            end
        end)
    end)
end
