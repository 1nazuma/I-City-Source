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

        if self.InfoMarkup == nil then
            local str = "<font=HomigradFontSmall>"

            if self.Author ~= "" then
                str = str .. titleColor .. "Manufacturer:</color>\t" .. textColor .. self.Author .. "</color>\n"
            end

            if self.Instructions ~= "" then
                str = str .. titleColor .. "Information:</color>\n" .. textColor .. self.Instructions .. "</color>\n"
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
