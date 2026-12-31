-- need to rewrite this shit, make cool gui, also rewrite serverside -- who will make cool gui :-(

-- items what player hides better, they take longer to find
hg.TraitorLoot = {
	["weapon_sogknife"] = 10,
	["weapon_buck200knife"] = 10,
	["weapon_hg_shuriken"] = 9,
	["weapon_p22"] = 9,
	["weapon_traitor_ied"] = 8,
	["weapon_traitor_poison1"] = 7,
	["weapon_traitor_poison2"] = 6,
	["weapon_traitor_poison3"] = 5,
	["weapon_hg_smokenade_tpik"] = 4,
	["weapon_hg_rgd_tpik"] = 3,
	["weapon_walkie_talkie"] = 2,
	["weapon_adrenaline"] = 1,
	["hg_flashlight"] = 1,
}

if SERVER then return end

--\\ Loot menu, server side is in sv_inventory.lua
    local Tabs = {"Weapons", "Ammo", "Attachments", "Armor", "Equipment"}

    local plyMenu
    local cooldown = 0
    local clr_text = Color(255, 255, 255, 45)
    local clr_search = Color(255, 255, 255, 15)

    hook.Add("Player_Death", "foundloot", function(ply)
        if IsValid(ply.FakeRagdoll) then ply.FakeRagdoll.foundloot = table.Copy(ply.foundloot) end
        ply.foundloot = {}
    end)

    --\\ Item info
        local function GetName(tab, key, thing)
            local getItem = hg and hg.Lang and hg.Lang.GetItemName

            if tab == "Ammo" then
                local ammoName = game.GetAmmoName(key) or tostring(key)
                return getItem and getItem(ammoName) or ammoName
            end

            if tab == "Armor" or tab == "Attachments" then
                return getItem and getItem(thing) or language.GetPhrase(thing)
            end

            if tab == "Equipment" then
                local Equip = Entity(thing)
                if not IsValid(Equip) then return "" end

                local cls = Equip:GetClass()
                if cls and hg and hg.Lang and hg.Lang.Exists("wep." .. cls .. ".name") then
                    return hg.L("wep." .. cls .. ".name")
                end

                return getItem and getItem(cls) or language.GetPhrase(Equip.PrintName)
            end

            if getItem and isstring(key) then
                return getItem(key)
            end

            local stored = weapons.Get(key) or scripted_ents.Get(key)
            return language.GetPhrase(stored and stored.PrintName or key)
        end

        -- Icon, bOverride (Icon is texture id), bQuad
        local function GetIcon(tab, key, thing)
            if tab == "Weapons" then
                local stored = weapons.Get(key)
                if not stored then return end

                return stored.WepSelectIcon2 or stored.WepSelectIcon, stored.WepSelectIcon2 == nil, stored.WepSelectIcon2box
            end

            if tab == "Equipment" then
                local Equip = Entity(thing)
                local Icon = IsValid(Equip) and Equip.IconOverride
                if not isstring(Icon) or Icon == "" then return end

                return Icon, false, true
            end

            if tab == "Attachments" then return hg.attachmentsIcons[thing], false, true end
            if tab == "Armor" then return hg.armorIcons[thing], false, true end
        end

        local function CanSee(ent, tab, key, thing)
            if tab == "Armor" then
                local armorData = hg.armor[key] and hg.armor[key][thing]
                return not (armorData and armorData.nodrop)
            end

            if tab == "Weapons" and ent:IsPlayer() then
                local wep = ent:GetActiveWeapon()
                return not (IsValid(wep) and wep:GetClass() == key)
            end

            return true
        end

        local function CanTake(tab, key)
            if tab == "Armor" then return not LocalPlayer():GetNetVar("Armor", {})[key] end

            return true
        end
    --//

    local function TakeItem(tab, key, ent)
        net.Start("ply_take_item")
            net.WriteString(tab)
            net.WriteString(tostring(key))
            net.WriteEntity(ent)
        net.SendToServer()
    end

    local function OpenInv(ent)
        if IsValid(plyMenu) then plyMenu:Remove() end
        if not IsValid(ent) then return end

        local inv = ent:GetNetVar("Inventory")
        if not inv then return end

        -- don't write in inv, it's a netvar table
        local Items = {
            ["Weapons"] = inv.Weapons,
            ["Ammo"] = inv.Ammo,
            ["Attachments"] = inv.Attachments,
            ["Armor"] = ent:GetNetVar("Armor"),
            ["Equipment"] = ent:GetEquipments(),
        }

        local isPlayer = ent:IsPlayer()
        local isBody = isPlayer or ent:IsRagdoll()

        ent.foundloot = ent.foundloot or {}

        --\\ Search time, not found items take time
            local searchTime = 0
            for _, tab in ipairs(Tabs) do
                if not istable(Items[tab]) then continue end

                for key in pairs(Items[tab]) do
                    if ent.foundloot[key] then continue end

                    searchTime = searchTime + (isBody and ((isPlayer and hg.TraitorLoot[key]) and 2 or 0.5) or 1)
                end
            end
        --//

        local name = isBody and hg.L("inv.owner_title", ent:GetPlayerName() or string.NiceName(ent:GetClass())) or hg.L("inv.container")
        local sizeX, sizeY = ScrW() / 3, ScrH() / 2.5

        --\\ Frame
            plyMenu = vgui.Create("ZFrame")
            plyMenu.ent = ent
            plyMenu:SetTitle("")
            plyMenu:SetSize(sizeX, sizeY)
            plyMenu:Center()
            plyMenu:MakePopup()
            plyMenu:SetKeyBoardInputEnabled(false)
            plyMenu:ShowCloseButton(true)
            plyMenu:SetVisible(true)
            plyMenu.Created = CurTime()

            function plyMenu:PaintOver(w, h)
                draw.DrawText(name, "HomigradFontSmall", w / 2, 10, color_white, TEXT_ALIGN_CENTER)
                draw.DrawText(hg.L("inv.controls_hint"), "HomigradFontSmall", w / 2, h - h * 0.055, clr_text, TEXT_ALIGN_CENTER)
            end

            function plyMenu:Think()
                local lply = LocalPlayer()
                local ent = self.ent

                if not IsValid(ent) then self:Close() return end
                if not lply:Alive() or (lply.organism and lply.organism.otrub) then self:Remove() return end
                if (ent:GetPos() - lply:GetPos()):LengthSqr() > 125 ^ 2 then self:Remove() return end
                if ent:IsPlayer() and not IsValid(ent.FakeRagdoll) then self:Remove() return end
                if input.IsKeyDown(KEY_R) then self:Close() end
            end

            local DScrollPanel = vgui.Create("DScrollPanel", plyMenu)
            DScrollPanel:Dock(FILL)
            DScrollPanel:DockMargin(2, 8, 2, 20)

            local time = CurTime() + 3
            function DScrollPanel:Paint(w, h)
                if plyMenu.Created + searchTime + 3 < CurTime() then return end
                if time < CurTime() then time = CurTime() + 3 end

                draw.DrawText(hg.L("inv.searching", string.rep(".", 3 - math.Round(time - CurTime()))), "ZCity_Small", w / 2, h / 2.8, clr_search, TEXT_ALIGN_CENTER)
            end

            local grid = vgui.Create("DGrid", DScrollPanel)
            grid:Dock(FILL)
            grid:DockMargin(12, 10, 0, 0)
            grid:SetCols(5)
            grid:SetColWide(sizeX / 5 - sizeX / 16 / 9)
            grid:SetRowHeight(sizeY / 6.5 + sizeY / 32)
        --//

        local function TryTake(tab, key)
            if cooldown > CurTime() then return false end
            cooldown = CurTime() + 0.5

            if not CanTake(tab, key) then
                local OptionsMenu = DermaMenu()
                OptionsMenu:AddOption(hg.L("inv.already_have"), function() end)
                OptionsMenu:Open()
                return false
            end

            surface.PlaySound("arc9_eft_shared/generic_mag_pouch_in" .. math.random(7) .. ".ogg")
            grid.SoundKD = CurTime() + 0.2

            return true
        end

        --\\ Item buttons, found items first, not found appear one by one
            local buttWidth = sizeX / 5.8
            local function WrapLabelByWidth(raw, maxW)
                surface.SetFont("ZCity_VerySuperTiny")
                local tw = surface.GetTextSize(raw)
                if tw <= maxW then
                    return raw, false
                end

                local line1 = ""
                local line2 = ""
                local len = utf8.len(raw) or #raw
                local splitIdx = len

                for i = 1, len do
                    local ch = utf8.GetChar(raw, i)
                    if surface.GetTextSize(line1 .. ch) > maxW then
                        splitIdx = i
                        break
                    end

                    line1 = line1 .. ch
                end

                for i = splitIdx, len do
                    local ch = utf8.GetChar(raw, i)
                    if surface.GetTextSize(line2 .. ch .. "...") > maxW then
                        line2 = line2 .. "..."
                        break
                    end

                    line2 = line2 .. ch
                end

                return line1 .. "\n" .. line2, true
            end

            local delay = 0
            for _, tab in ipairs(Tabs) do
                local things = Items[tab]
                if not istable(things) then continue end

                local keys = table.GetKeys(things)
                table.sort(keys, function(a, b)
                    return (ent.foundloot[a] and 1 or 0) > (ent.foundloot[b] and 1 or 0)
                end)

                for _, key in ipairs(keys) do
                    local thing = things[key]
                    if not CanSee(ent, tab, key, thing) then continue end

                    local found = ent.foundloot[key]
                    if not found then delay = delay + 1 end

                    local Icon, Override, Quad = GetIcon(tab, key, thing)
                    if isstring(Icon) then Icon = Material(Icon) end

                    local rawText = GetName(tab, key, thing)
                    local Text, isTwoLine = WrapLabelByWidth(rawText, buttWidth - 8)
                    local TextDiv = Icon and (isTwoLine and 1.65 or 1.3) or 3

                    local button = vgui.Create("DButton", plyMenu)
                    button:SetText("")
                    button:DockMargin(5, 0, 2, 0)
                    button:SetSize(0, 0)
                    button.Created = CurTime() + (found and 0 or 2) + delay
                    button.col1 = 100

                    function button:Think()
                        if not self.Created or self.Created > CurTime() then return end
                        self.Created = nil

                        self:SetSize(sizeX / 5.8, sizeY / 5.8)
                        self:SetAlpha(0)
                        self:AlphaTo(255, 0.3, 0)
                        surface.PlaySound("arc9_eft_shared/generic_mag_pouch_in" .. math.random(7) .. ".ogg")

                        if IsValid(ent) then ent.foundloot[key] = true end
                    end

                    function button:DoClick()
                        if not TryTake(tab, key) then return end

                        self:Remove()
                        TakeItem(tab, key, ent)
                    end

                    function button:DoRightClick()
                        if not TryTake(tab, key) then return end

                        local OptionsMenu = DermaMenu()
                        OptionsMenu:AddOption(hg.L("inv.take"), function()
                            if IsValid(self) then self:Remove() end
                            TakeItem(tab, key, ent)
                        end)
                        OptionsMenu:Open()
                    end

                    function button:Paint(w, h)
                        local hovered = self:IsHovered()
                        self.col1 = Lerp(0.1, self.col1, hovered and 255 or 100)

                        if hovered then
                            if (grid.SoundKD or 0) < CurTime() and (self.SoundKD or 0) < CurTime() then
                                surface.PlaySound("arc9_eft_shared/generic_mag_pouch_out" .. math.random(7) .. ".ogg")
                            end
                            self.SoundKD = CurTime() + 0.1
                        end

                        surface.SetDrawColor(self.col1, 0, 0, 15)
                        surface.DrawRect(0, 0, w, h)

                        if Icon then
                            if Override and isnumber(Icon) then
                                surface.SetTexture(Icon)
                            else
                                surface.SetMaterial(Icon)
                            end

                            surface.SetDrawColor(255, 255, 255)
                            surface.DrawTexturedRect(Quad and w / 5 + 5 or -5, 5, Quad and (w / 2 + 2.5) or (w + 10), Quad and h / 1.3 or h - 10)
                        end

                        surface.SetDrawColor(self.col1, 0, 0, self.col1)
                        surface.DrawOutlinedRect(0, 0, w, h, 1)

                        draw.DrawText(Text, "ZCity_VerySuperTiny", w / 2, h / TextDiv, color_white, TEXT_ALIGN_CENTER)
                    end

                    grid:AddItem(button)
                end
            end
        --//
    end

    hook.Add("OnShowZCityPause", "HG_LootInventory_EscClose", function()
        if IsValid(plyMenu) and not plyMenu.Closing then
            plyMenu:Close()

            return false
        end
    end)

    net.Receive("should_open_inv", function()
        OpenInv(net.ReadEntity())
    end)
--//
