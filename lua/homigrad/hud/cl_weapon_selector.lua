--
hg = hg or {}
hg.WeaponSelector = hg.WeaponSelector or {}
local WS = hg.WeaponSelector

function WS.GetPrintName(self)
	local class = self:GetClass()
	if hg and hg.Lang and hg.Lang.Exists("wep." .. class .. ".name") then
		return hg.L("wep." .. class .. ".name")
	end

	if isfunction(self.UpdateLang) then
		local owner = IsValid(self:GetOwner()) and self:GetOwner() or LocalPlayer()
		if IsValid(owner) then
			self:UpdateLang(owner)
		end

		if isstring(self.PrintName) and self.PrintName ~= "" then
			return self.PrintName
		end
	end

	local phrase = language.GetPhrase(class)

	return phrase ~= class and phrase or self:GetPrintName()
end

WS.Show = 0
WS.Transparent = 0
WS.LastSelectedSlot = 0
WS.LastSelectedSlotPos = 0

WS.SelectedSlot = 0
WS.SelectedSlotPos = 0

function WS.DrawText(text, font, posX, posY, color, textAlign)
    draw.DrawText( text, font, posX + 2, posY + 2, ColorAlpha(color_black,WS.Transparent*255) ,textAlign )
    draw.DrawText( text, font, posX, posY, ColorAlpha(color,WS.Transparent*255) ,textAlign )
end

function WS.GetSelectedWeapon()
    if not IsValid( LocalPlayer() ) or not LocalPlayer():Alive() then return end
    local Weapons = WS.GetWeaponTable( LocalPlayer() )
    return Weapons[WS.SelectedSlot] and Weapons[WS.SelectedSlot][WS.SelectedSlotPos] or Weapons[WS.LastSelectedSlot][WS.LastSelectedSlotPos] or Weapons[0][0]
end

function WS.GetWeaponTable( ply )
    if not IsValid( ply ) or not ply:Alive() then return end
    local WeaponsGet = ply:GetWeapons()
    local FormatedTable = {
        [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {},
    }

    table.sort(WeaponsGet, function(a, b) return (a.SlotPos or 0) > (b.SlotPos or 0) end)

    for k,wep in ipairs(WeaponsGet) do
        local tTbl = FormatedTable[wep.Slot or 0]
        local iMinPos = math.min( (wep.SlotPos and wep.SlotPos) or 1, ((#tTbl or 0) + 1)) - 1
        local iPos = tTbl[ iMinPos ] and #tTbl + 1 or iMinPos
        tTbl[ iPos ] = wep
    end
    return FormatedTable
end

local scrW, scrH = ScrW(), ScrH()

local AcsentColor = Color(155,0,0)
local gradient_u = Material("vgui/gradient-d")

function WS.WeaponSelectorDraw( ply )
    if not IsValid( ply ) or not ply:Alive() or GetGlobalBool("RadialInventory", false) then return end
    scrW, scrH = ScrW(), ScrH()
    if WS.Show < CurTime() then 
        WS.SelectedSlot = WS.LastSelectedSlot 
        WS.SelectedSlotPos = -1
        
        return 
    end
    local Weapons = WS.GetWeaponTable( ply )
    local SelectedWep = WS.GetSelectedWeapon()
    if not IsValid(SelectedWep) then return end
    WS.Transparent = LerpFT( 0.2, WS.Transparent, math.min( WS.Show - CurTime(), 1 ) )
    --draw.RoundedBox(0,(scrW / 2)-10,(scrH *0.15),20,20, color_red )
    local SuperAmmout = 0
    local AmmoutSlots = 0
    for i = 0, #Weapons do
        local slotTbl = Weapons[i]
        if table.Count(slotTbl) < 1 then continue end
        AmmoutSlots = AmmoutSlots + 1
    end


    for i = 0, #Weapons do
        local slotTbl = Weapons[i]
        if table.Count(slotTbl) < 1 then continue end
        local sizeX = scrW*0.1
        local position = scrW/2 + ( ( SuperAmmout -  (AmmoutSlots/2)) * sizeX )
        
        WS.DrawText( i+1, "HomigradFontMedium", position + sizeX/2, scrH*0.02, ColorAlpha(color_white,WS.Transparent*255) ,TEXT_ALIGN_CENTER )
        
        --  draw.RoundedBox(
        --      1,
        --      position,
        --      (scrH *0.01),
        --      sizeX,
        --      (scrH *0.02), 
        --      ColorAlpha(color_black,WS.Transparent*255) 
        --  )
        --if slotTbl and table.Count(slotTbl) < 0 then continue end
        local Ammout = 0
        local lastPos = 0
        for Id = 0, #slotTbl do
            local wepId = Id
            local wep = slotTbl[wepId]
            if not wep then continue end
            --print(wepId,wep)
            local sizeH = SelectedWep == wep and (scrH *0.12) or (scrH *0.025)
            local LastSelected = 0
            if slotTbl[wepId-1] and SelectedWep == slotTbl[wepId-1] then
                lastPos = (scrH *0.095) 
            end
            draw.RoundedBox(
                0,
                position,
                (scrH * 0.025) * (Ammout) + (scrH * 0.05) + lastPos,
                sizeX,
                sizeH, 
                ColorAlpha(color_black,WS.Transparent*205) 
            )
            draw.RoundedBox(
                0,
                position,
                ((scrH * 0.025) * (Ammout) + (scrH * 0.05) + lastPos) + sizeH-2,
                sizeX,
                2, 
                ColorAlpha(color_black,WS.Transparent*205) 
            )
            surface.SetDrawColor( 155, 0, 0, WS.Transparent*( SelectedWep == wep and 200 or 0 )  )
            surface.SetMaterial( gradient_u )
            surface.DrawTexturedRect( position, (scrH * 0.025) * (Ammout) + (scrH * 0.05) + lastPos, sizeX, sizeH )
            if SelectedWep == wep then
                surface.SetDrawColor( 255, 0, 0, WS.Transparent*155 )
	            surface.DrawOutlinedRect( position, (scrH * 0.025) * (Ammout) + (scrH * 0.05) + lastPos, sizeX, sizeH, 2 )
            end
            local sizeHi = (scrH *0.025) * (Ammout) + (scrH * 0.05) + lastPos
            sizeHi = sizeHi + 2.5
            WS.DrawText( WS.GetPrintName(wep), "HomigradFontSmall", position + sizeX/2, sizeHi, ColorAlpha(color_white,WS.Transparent*255) ,TEXT_ALIGN_CENTER )
            Ammout = Ammout + 1

            if SelectedWep == wep and wep.DrawWeaponSelection then
                local drawX = position + 5
                local drawY = (scrH * 0.025) * Ammout + (scrH * 0.055) + lastPos
                local drawW = sizeX - 10
                local drawH = sizeH
                local drawAlpha = WS.Transparent * 255

                local baseSwep = weapons.GetStored("weapon_base")
                local isBaseDraw = baseSwep and wep.DrawWeaponSelection == baseSwep.DrawWeaponSelection
                local isBaseInfo = baseSwep and wep.PrintWeaponInfo == baseSwep.PrintWeaponInfo

                if isBaseDraw and hg.DrawZCityWeaponSelection then
                    local wepTbl = wep:GetTable()
                    local hadOwnInfo = rawget(wepTbl, "PrintWeaponInfo") ~= nil
                    local prevInfo = wepTbl.PrintWeaponInfo

                    if isBaseInfo and hg.PrintZCityWeaponInfo then
                        wepTbl.PrintWeaponInfo = hg.PrintZCityWeaponInfo
                    end

                    hg.DrawZCityWeaponSelection(wep, drawX, drawY, drawW, drawH, drawAlpha)

                    if isBaseInfo then
                        if hadOwnInfo then
                            wepTbl.PrintWeaponInfo = prevInfo
                        else
                            rawset(wepTbl, "PrintWeaponInfo", nil)
                        end
                    end
                elseif isBaseInfo and hg.PrintZCityWeaponInfo then
                    local wepTbl = wep:GetTable()
                    local hadOwnInfo = rawget(wepTbl, "PrintWeaponInfo") ~= nil
                    local prevInfo = wepTbl.PrintWeaponInfo
                    wepTbl.PrintWeaponInfo = hg.PrintZCityWeaponInfo

                    wep:DrawWeaponSelection(drawX, drawY, drawW, drawH, drawAlpha)

                    if hadOwnInfo then
                        wepTbl.PrintWeaponInfo = prevInfo
                    else
                        rawset(wepTbl, "PrintWeaponInfo", nil)
                    end
                else
                    wep:DrawWeaponSelection(drawX, drawY, drawW, drawH, drawAlpha)
                end
            end
        end
        SuperAmmout = SuperAmmout + 1
    end
end

-- Changer
local tAcceptKeys = {
    ["slot1"] = 1,
    ["slot2"] = 2,
    ["slot3"] = 3,
    ["slot4"] = 4,
    ["slot5"] = 5,
    ["slot6"] = 6,
}

--[[
    Table:
        [1]	=	Weapon [52][weapon_hands_sh]
        [2]	=	Weapon [117][weapon_bigconsumable]
        [3]	=	Weapon [121][weapon_handcuffs_key]
        [4]	=	Weapon [122][weapon_handcuffs]
        [5]	=	Weapon [123][weapon_traitor_poison1]
        [6]	=	Weapon [124][weapon_traitor_suit]
        [7]	=	Weapon [125][weapon_matches]

    TableFormated:
    [0]:
		[0]	=	Weapon [126][weapon_physgun]
		[1]	=	Weapon [52][weapon_hands_sh]
    [1]:
    [2]:
    [3]:
		[1]	=	Weapon [117][weapon_bigconsumable]
		[2]	=	Weapon [121][weapon_handcuffs_key]
		[3]	=	Weapon [122][weapon_handcuffs]
		[4]	=	Weapon [123][weapon_traitor_poison1]
		[5]	=	Weapon [125][weapon_matches]
    [4]:
    [5]:
		[1]	=	Weapon [124][weapon_traitor_suit]
--]]

local function GetUpper(Weapons)
    if #LocalPlayer():GetWeapons() < 1 then return end
    WS.SelectedSlot = WS.SelectedSlot < 0 and #Weapons or WS.SelectedSlot - 1
    WS.SelectedSlotPos = Weapons[WS.SelectedSlot] and #Weapons[WS.SelectedSlot] or 0

    --print(WS.SelectedSlot, WS.SelectedSlotPos)

    if Weapons[WS.SelectedSlot] == nil or Weapons[WS.SelectedSlot][WS.SelectedSlotPos] == nil then
        GetUpper(Weapons)
    end
end

local function GetDown(Weapons)
    if #LocalPlayer():GetWeapons() < 1 then return end
    WS.SelectedSlot = WS.SelectedSlot > #Weapons and 0 or WS.SelectedSlot + 1
    WS.SelectedSlotPos = 0

    --print(WS.SelectedSlot, WS.SelectedSlotPos)

    if Weapons[WS.SelectedSlot] == nil or Weapons[WS.SelectedSlot][WS.SelectedSlotPos] == nil then
        GetDown(Weapons)
    end
end

local LastSelected = 0

local function get_active_tool(ply, tool)
    local activeWep = ply:GetActiveWeapon()
    if not IsValid(activeWep) or activeWep:GetClass() ~= "gmod_tool" or activeWep.Mode ~= tool then return end
    return activeWep:GetToolObject(tool)
end

local function canUseSelector(ply)
    local wep = ply:GetActiveWeapon()
    local tool = get_active_tool(ply, "submaterial")
    if tool and IsValid(ply:GetEyeTraceNoCursor().Entity) then
        return true
    end

    return hg.IsAiming(ply) or (IsValid(wep) and wep:GetClass() == "weapon_physgun" and ply:KeyDown(IN_ATTACK)) or (lply.organism and lply.organism.pain and lply.organism.pain > 100) or GetGlobalBool("RadialInventory", false)
end

function WS.ChangeSelectionWep( ply, key, pressed, code )
    if hg.Keybinds and hg.Keybinds.ShouldSuppressEngineBind and hg.Keybinds.ShouldSuppressEngineBind(key, code) then
        return true
    end

    if not IsValid( ply ) or not ply:Alive() or GetGlobalBool("RadialInventory", false) then return end
    if ply.organism and ply.organism.otrub then return end
    if canUseSelector( ply ) then return end
    --print(canUseSelector( ply ))
    --print("Table")
    --PrintTable( WS.GetWeaponTable( ply ) )
    local iPos = tAcceptKeys[ key ]
    if iPos or key == "invnext" or key == "invprev" or key == "lastinv" then

        local Weapons = WS.GetWeaponTable( ply )

        WS.Show = CurTime() + 4
        --print(key)
        surface.PlaySound("arc9_eft_shared/weapon_generic_rifle_spin"..math.random(10)..".ogg")
        if iPos then
            iPos = iPos - 1
            if LastSelected ~= iPos then 
                WS.SelectedSlotPos = -1
            end
            WS.SelectedSlotPos = (Weapons[iPos] and LastSelected == iPos and WS.SelectedSlotPos + 1 > #Weapons[iPos] and 0 or math.min( WS.SelectedSlotPos + 1, #Weapons[iPos] )) or 0
            WS.SelectedSlot = iPos
            LastSelected = iPos
            --print(WS.SelectedSlotPos)
            --print(iPos)
            --print( Weapons[WS.SelectedSlot][WS.SelectedSlotPos] )
        elseif key == "invprev" then
            WS.SelectedSlotPos = WS.SelectedSlotPos - 1
            --print(WS.SelectedSlotPos)
            if Weapons[WS.SelectedSlot] and WS.SelectedSlotPos < 0  then
                GetUpper(Weapons)
            end
            --WS.SelectedSlot = Weapons[WS.SelectedSlot] and #Weapons[WS.SelectedSlot] > (WS.SelectedSlotPos + 1) and WS.SelectedSlot + 1 or WS.SelectedSlot + 1 > #Weapons - 1 and 0 or 0
        elseif key == "invnext" then
            WS.SelectedSlotPos = WS.SelectedSlotPos + 1
            --print(WS.SelectedSlotPos)
            if Weapons[WS.SelectedSlot] and WS.SelectedSlotPos > #Weapons[WS.SelectedSlot] then
                GetDown(Weapons)
            end
        elseif key == "lastinv" and IsValid(WS.LastInv) then
            WS.Show = 0
            WS.LastInv = WS.LastInv or "weapon_hands_sh"
            local oldwep = ply:GetActiveWeapon()
            input.SelectWeapon( WS.LastInv )
            WS.LastInv = oldwep
        end

    end
end

function WS.SetActuallyWeapon( ply, cmd )
    if not IsValid( ply ) or not ply:Alive() or GetGlobalBool("RadialInventory", false) then return end
    if WS.Show > CurTime() then
        if cmd:KeyDown( IN_ATTACK2 ) then
            WS.Show = 0
            WS.SelectedSlot = WS.LastSelectedSlot
            WS.SelectedSlotPos = -1

            return
        end

        if cmd:KeyDown( IN_ATTACK ) then
            if WS.Selected and WS.Selected > CurTime() then
                cmd:RemoveKey(IN_ATTACK)
            else
                cmd:RemoveKey(IN_ATTACK)

                local selWep = WS.GetSelectedWeapon()
                if IsValid(selWep) then
                    WS.LastInv = WS.LastInv ~= ply:GetActiveWeapon() and WS.LastInv or ply:GetActiveWeapon()
                    input.SelectWeapon( selWep )
                end

                WS.LastSelectedSlot = WS.SelectedSlot
                WS.LastSelectedSlotPos = WS.SelectedSlotPos
                WS.Selected = CurTime() + 0.2
                WS.Show = CurTime() + 0.2
                surface.PlaySound("arc9_eft_shared/weapon_generic_spin"..math.random(1,10)..".ogg")
            end
        end
    end
end

concommand.Add("hg_hands", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then
        return
    end

    if ply.organism and ply.organism.otrub then
        return
    end

    local hands = ply:GetWeapon("weapon_hands_sh")
    if not IsValid(hands) then
        return
    end

    local active = ply:GetActiveWeapon()
    WS.Show = 0

    if IsValid(active) and active:GetClass() ~= "weapon_hands_sh" then
        WS.LastNonHandsWep = active
        input.SelectWeapon(hands)
    elseif IsValid(WS.LastNonHandsWep) and ply:HasWeapon(WS.LastNonHandsWep:GetClass()) then
        input.SelectWeapon(WS.LastNonHandsWep)
    end
end)

hook.Add( "PlayerBindPress", "WeaponSelector_PlayerBindPress", WS.ChangeSelectionWep )

hook.Add( "HUDPaint", "WeaponSelector_Draw", function()
    WS.WeaponSelectorDraw( LocalPlayer() )
end)

hook.Add( "StartCommand", "WeaponSelector_StartCommand", WS.SetActuallyWeapon )

local tHideElements = {
    ["CHudWeaponSelection"] = true
}

hook.Add("HUDShouldDraw", "WeaponSelector_HUDShouldDraw", function(sElementName)
    if tHideElements[sElementName] then return false end
end)

-- Я ТАК ЗАДОЛБАЛСЯ ПРОСТО УБЕЙТЕ МЕНЯ ХАХАХАХАХАХАХАХАХАХААХАХАХАХАХАХА
-- ПОЛЧАСА Я ПЫТАЛСЯ СДЕЛАТЬ НОРМЛАЬНОЕ ПЕРЕКЛЮЧЕНИЕ ГОВНА!!!
-- ЗАТО ПОЛУЧИЛОСЬ!!!!
-- УЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭЭ
--[[
    /\_/\
    |_ _|
    |   |__
   /_|_____\ -- IT'S SO OVER
--]]