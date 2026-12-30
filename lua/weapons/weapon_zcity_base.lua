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
    local titleColor = "<color=230,230,230,255>"
    local textColor = "<color=180,180,180>"

    function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
        surface.SetDrawColor(255, 255, 255, alpha)

        if isnumber(self.WepSelectIcon) then
            surface.SetTexture(self.WepSelectIcon)
        else
            surface.SetMaterial(self.WepSelectIcon)
        end

        local fsin = 0

        if self.BounceWeaponIcon == true then
            fsin = math.sin(CurTime() * 10) * 5
        end

        y = y + 10
        x = x + 10
        wide = wide - 20

        surface.DrawTexturedRect(x + fsin, y - fsin, wide - fsin * 2, (wide / 2) + fsin)

        self:PrintWeaponInfo(x + wide + 20, y + tall * 0.95, alpha)
    end

    function SWEP:PrintWeaponInfo(x, y, alpha)
        if self.DrawWeaponInfoBox == false then
            return
        end

        local curLang = (hg and hg.Lang and hg.Lang.GetActive()) or "en"
        local cls = self:GetClass()
        local usesLeft = (cls == "weapon_traitor_poison_consumable" and self.GetUsesLeft) and self:GetUsesLeft() or nil
        local isZombieHands = (cls == "weapon_hands_sh" and isstring(self.Instructions) and string.find(self.Instructions, "zombified", 1, true) ~= nil)

        if self.InfoMarkup == nil or self._infoMarkupLang ~= curLang or self._infoMarkupUses ~= usesLeft or self._infoMarkupZombie ~= isZombieHands then
            self._infoMarkupLang = curLang
            self._infoMarkupUses = usesLeft
            self._infoMarkupZombie = isZombieHands

            local authorKey = "wep." .. cls .. ".author"
            local descKey = isZombieHands and "wep.weapon_hands_sh.desc_zombie" or ("wep." .. cls .. ".desc")
            local authorText = (hg and hg.Lang and hg.Lang.Exists(authorKey)) and hg.L(authorKey) or self.Author
            local descText = (hg and hg.Lang and hg.Lang.Exists(descKey)) and hg.L(descKey) or self.Instructions

            if cls == "weapon_traitor_poison_consumable" and hg and hg.Lang and hg.Lang.Exists("wep.weapon_traitor_poison_consumable.desc_base") then
                descText = hg.L("wep.weapon_traitor_poison_consumable.desc_base")

                if usesLeft ~= nil then
                    if usesLeft <= 0 then
                        descText = descText .. hg.L("wep.weapon_traitor_poison_consumable.empty")
                    else
                        descText = descText .. hg.L("wep.weapon_traitor_poison_consumable.left", usesLeft * 140)
                    end
                end
            end

            local mfgLabel = (hg and hg.Lang and hg.Lang.Exists("wep.info.manufacturer")) and hg.L("wep.info.manufacturer") or "Manufacturer:"
            local infoLabel = (hg and hg.Lang and hg.Lang.Exists("wep.info.information")) and hg.L("wep.info.information") or "Information:"
            local str = "<font=HomigradFontSmall>"

            if authorText and authorText ~= "" then
                str = str .. titleColor .. mfgLabel .. "</color>\t" .. textColor .. authorText .. "</color>\n"
            end

            if descText and descText ~= "" then
                str = str .. titleColor .. infoLabel .. "</color>\n" .. textColor .. descText .. "</color>\n"
            end

            str = str .. "</font>"

            self.InfoMarkup = markup.Parse(str, 250)
        end

        x = ScrW() * 0.85
        y = ScrH() * 0.055

        local bgAlpha = math.max(alpha - 15, 0)
        draw.RoundedBox(1, x - 5, y - 6, 260, self.InfoMarkup:GetHeight() + 18, Color(0, 0, 0, bgAlpha))

        self.InfoMarkup:Draw(x + 5, y + 5, nil, nil, alpha)
    end
end
