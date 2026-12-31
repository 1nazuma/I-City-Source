AddCSLuaFile()

SWEP.Base = "weapon_base"
SWEP.Spawnable = false
SWEP.AdminOnly = false

function SWEP:Ammo1()
    local owner = self:GetOwner()

    if not IsValid(owner) or not owner.GetAmmoCount then
        return 0
    end

    return owner:GetAmmoCount(self:GetPrimaryAmmoType())
end

function SWEP:Ammo2()
    local owner = self:GetOwner()

    if not IsValid(owner) or not owner.GetAmmoCount then
        return 0
    end

    return owner:GetAmmoCount(self:GetSecondaryAmmoType())
end

if CLIENT then
    hg = hg or {}

    local titleColor = "<color=230,230,230,255>"
    local textColor = "<color=180,180,180>"
    local defaultSelectIcon = surface.GetTextureID("weapons/swep")

    function hg.PrintZCityWeaponInfo(wep, x, y, alpha)
        if not IsValid(wep) or wep.DrawWeaponInfoBox == false then
            return
        end

        if isfunction(wep.UpdateLang) then
            local owner = IsValid(wep:GetOwner()) and wep:GetOwner() or LocalPlayer()

            if IsValid(owner) then
                wep:UpdateLang(owner)
            end
        end

        local curLang = (hg.Lang and hg.Lang.GetActive()) or "en"
        local cls = wep:GetClass()
        local usesLeft = (cls == "weapon_traitor_poison_consumable" and wep.GetUsesLeft) and wep:GetUsesLeft() or nil
        local isZombieHands = (cls == "weapon_hands_sh" and isstring(wep.Instructions) and string.find(wep.Instructions, "zombified", 1, true) ~= nil)

        local authorKey = "wep." .. cls .. ".author"
        local purposeKey = "wep." .. cls .. ".purpose"
        local hasDescLoc = hg.Lang and hg.Lang.Exists("wep." .. cls .. ".desc")
        local descKey = isZombieHands and "wep.weapon_hands_sh.desc_zombie" or ("wep." .. cls .. ".desc")

        local authorText = (hg.Lang and hg.Lang.Exists(authorKey)) and hg.L(authorKey) or wep.Author
        local purposeText = (hg.Lang and hg.Lang.Exists(purposeKey)) and hg.L(purposeKey) or wep.Purpose
        local descText = (isZombieHands or hasDescLoc) and hg.L(descKey) or wep.Instructions
        local infoBody

        if cls == "weapon_traitor_poison_consumable" and hg.Lang and hg.Lang.Exists("wep.weapon_traitor_poison_consumable.desc_base") then
            infoBody = hg.L("wep.weapon_traitor_poison_consumable.desc_base")

            if usesLeft ~= nil then
                if usesLeft <= 0 then
                    infoBody = infoBody .. hg.L("wep.weapon_traitor_poison_consumable.empty")
                else
                    infoBody = infoBody .. hg.L("wep.weapon_traitor_poison_consumable.left", usesLeft * 140)
                end
            end
        elseif not hasDescLoc and not isZombieHands then
            local hasPurpose = isstring(purposeText) and purposeText ~= ""
            local hasDesc = isstring(descText) and descText ~= ""

            if hasPurpose and hasDesc and purposeText ~= descText then
                infoBody = purposeText .. "\n\n" .. descText
            elseif hasDesc then
                infoBody = descText
            else
                infoBody = purposeText
            end
        else
            infoBody = descText
        end

        local hasAuthor = isstring(authorText) and string.Trim(authorText) ~= ""
        local hasInfo = isstring(infoBody) and string.Trim(infoBody) ~= ""

        if not hasAuthor and not hasInfo then
            return
        end

        if wep._zcInfoMarkup == nil
            or wep._zcInfoMarkupLang ~= curLang
            or wep._zcInfoMarkupUses ~= usesLeft
            or wep._zcInfoMarkupZombie ~= isZombieHands
            or wep._zcInfoMarkupAuthor ~= authorText
            or wep._zcInfoMarkupBody ~= infoBody then

            wep._zcInfoMarkupLang = curLang
            wep._zcInfoMarkupUses = usesLeft
            wep._zcInfoMarkupZombie = isZombieHands
            wep._zcInfoMarkupAuthor = authorText
            wep._zcInfoMarkupBody = infoBody

            local mfgLabel = (hg.Lang and hg.Lang.Exists("wep.info.manufacturer")) and hg.L("wep.info.manufacturer") or "Manufacturer:"
            local infoLabel = (hg.Lang and hg.Lang.Exists("wep.info.information")) and hg.L("wep.info.information") or "Information:"
            local str = "<font=HomigradFontSmall>"

            if hasAuthor then
                str = str .. titleColor .. mfgLabel .. "</color>\t" .. textColor .. authorText .. "</color>\n"
            end

            if hasInfo then
                str = str .. titleColor .. infoLabel .. "</color>\n" .. textColor .. infoBody .. "</color>\n"
            end

            str = str .. "</font>"

            wep._zcInfoMarkup = markup.Parse(str, 250)
        end

        x = ScrW() * 0.85
        y = ScrH() * 0.055

        local bgAlpha = math.max(alpha - 15, 0)
        draw.RoundedBox(1, x - 5, y - 6, 260, wep._zcInfoMarkup:GetHeight() + 18, Color(0, 0, 0, bgAlpha))

        wep._zcInfoMarkup:Draw(x + 5, y + 5, nil, nil, alpha)
    end

    function hg.DrawZCityWeaponSelection(wep, x, y, wide, tall, alpha)
        if not IsValid(wep) then
            return
        end

        surface.SetDrawColor(255, 255, 255, alpha)

        if isnumber(wep.WepSelectIcon) then
            surface.SetTexture(wep.WepSelectIcon)
        elseif wep.WepSelectIcon ~= nil then
            surface.SetMaterial(wep.WepSelectIcon)
        else
            surface.SetTexture(defaultSelectIcon)
        end

        local fsin = 0

        if wep.BounceWeaponIcon == true then
            fsin = math.sin(CurTime() * 10) * 5
        end

        y = y + 10
        x = x + 10
        wide = wide - 20

        surface.DrawTexturedRect(x + fsin, y - fsin, wide - fsin * 2, (wide / 2) + fsin)

        if wep.PrintWeaponInfo then
            wep:PrintWeaponInfo(x + wide + 20, y + tall * 0.95, alpha)
        else
            hg.PrintZCityWeaponInfo(wep, x + wide + 20, y + tall * 0.95, alpha)
        end
    end

    function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
        hg.DrawZCityWeaponSelection(self, x, y, wide, tall, alpha)
    end

    function SWEP:PrintWeaponInfo(x, y, alpha)
        hg.PrintZCityWeaponInfo(self, x, y, alpha)
    end

    local nextHolsteredLangSync = 0

    hook.Add("Think", "ZCity_SyncExternalWeaponLang", function()
        local now = CurTime()

        if now < nextHolsteredLangSync then
            return
        end

        nextHolsteredLangSync = now + 0.5

        local ply = LocalPlayer()

        if not IsValid(ply) or not ply.GetWeapons then
            return
        end

        for _, wep in ipairs(ply:GetWeapons()) do
            if IsValid(wep) and isfunction(wep.UpdateLang) then
                wep:UpdateLang(ply)
            end
        end
    end)
end
