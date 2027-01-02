local entMeta = FindMetaTable("Entity")
-- meow

AddCSLuaFile()

_G.ZC_UNWEAR_FIX_LOADED = true
_G.ZC_HIDEARMOR_FIX_LOADED = true
_G.ZC_NEWEQUIP_DROP_ANIM = true

ENT.Type = "anim"
ENT.PrintName = "Equipment base"
ENT.Category = "ZCity Equipment"
ENT.Spawnable = false
ENT.Model = "models/props_junk/cardboard_box003a.mdl"
ENT.IconOverride = ""

ENT.SlotOccupation = {
    --[zc_equipment_SLOT_TORSO] = true,
    --[zc_equipment_SLOT_PANTS] = true,
    --[zc_equipment_SLOT_BOOTS] = true,
}

ENT.Male = {}
ENT.Male.Model = ""
ENT.Male.HideSubMaterails = {}
ENT.Male.Skin = 0
ENT.Male.Bodygroups = "0000000000000"

ENT.FeMale = {}
ENT.FeMale.Model = ""
ENT.FeMale.HideSubMaterails = {}
ENT.FeMale.Skin = 0
ENT.FeMale.Bodygroups = "0000000000000"

ENT.PhysicsSounds = true

ENT.NamePos = Vector(12,1.5,4.6)
ENT.NameAng = Angle(0,-90,0)

local textcolor = Color(0, 0, 0)

function ENT:Draw()
    if self:GetMoveType() == MOVETYPE_NONE or self.GetEquiped and self:GetEquiped() then self:DrawShadow(false) return end
    self:DrawModel()

    local pos, ang = LocalToWorld(self.NamePos * self:GetModelScale(), self.NameAng, self:GetPos(), self:GetAngles())
    cam.Start3D2D(pos,ang, 0.10 * self:GetModelScale())
        local light1 = render.ComputeLighting(pos, ang:Up() * 1)
        local light2 = render.ComputeDynamicLighting(pos, ang:Up() * 1)

        local light = (light1 + light2) * 2
        textcolor.r = 255 * light[1]
        textcolor.g = 55 * light[2]
        textcolor.b = 55 * light[3]
        draw.SimpleText(self.PrintName, "HomigradFontSmall", 1, 1, color_black, TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
        draw.SimpleText(self.PrintName, "HomigradFontSmall", 0, 0, textcolor, TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
    cam.End3D2D()
end

function ENT:SetupDataTables()
    self:NetworkVar( "Bool", "Equiped" )
    if SERVER then
        self:SetEquiped(false)
    end
end

function ENT:Initialize()
    self:SetModel(self.Model)

    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    self:DrawShadow(true)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
    	phys:SetMass(15)
    	phys:Wake()
    	phys:EnableMotion(true)
    end

    if SERVER then
        self:SetUseType(SIMPLE_USE)
    end
end

--\\ CanWear
    function ENT:CanWear(entUser)
        local Equipment = entUser:GetNetVar("zc_equipment", {})
        if IsValid(self.WearOwner) then return false end

        local slotHead = ZC_ARMOR_SLOT_HEAD or 4
        local slotFace = ZC_ARMOR_SLOT_FACE or 5
        if istable(self.SlotOccupation) and (self.SlotOccupation[slotHead] or self.SlotOccupation[slotFace]) then
            if (entUser.ArmorCD or 0) > CurTime() or (entUser.GetNetVar and entUser:GetNetVar("headcrab")) then
                return false
            end
        end

        for _,v in ipairs(Equipment) do
            local Equip = Entity(v)
            if not IsValid(Equip) then continue end
            -- PrintTable(Equip.SlotOccupation)
            -- PrintTable(self.SlotOccupation)
            for slot, _ in pairs(Equip.SlotOccupation) do
                if isnumber(slot) and self.SlotOccupation[slot] then return false, slot end
            end

            for slot, _ in pairs(self.SlotOccupation) do
                if isnumber(slot) and Equip.SlotOccupation[slot] then return false, slot end
            end
        end

        return true
    end
--//
--\\ Use function
    function ENT:Use(entUser)
        if SERVER and IsValid(entUser) and entUser:IsPlayer() and hg and isfunction(hg.DropConflictingOldArmorForNewEquip) then
            local ok = hg.DropConflictingOldArmorForNewEquip(self, entUser)
            if ok == false then return end
        end

        local CanWear, Slot = self:CanWear(entUser) 
        if not CanWear then
            if Slot and entUser.GetEquipmentBySlot then
                local existing = entUser:GetEquipmentBySlot(Slot)
                if IsValid(existing) then existing:Unwear(entUser) end
            end
            return
        end

        self:Wear(entUser)
    end
--//
--\\ Wear Unwear functions
    function ENT:Wear(entUser, bDontChangeMaterials, noChange)
        if not self.Respawned then -- I'M VERRY SORRY FOR THIS SILLY SHIT, BUT GMOD IS BULLSHIT I CAN'T REMOVE ENT FROM PLAYERS CLEANUP ACTUALY I CAN BUT IS MORE JANKY THAN THAT!!!
            local class = self:GetClass()
            local ent = ents.Create(class)
            if not IsValid(ent) then return end
            ent.Respawned = true
            ent:Spawn()
            ent:Wear(entUser, bDontChangeMaterials, noChange)

            SafeRemoveEntity(self)
            return
        end

        if not noChange then
            local Equipment = entUser:GetNetVar("zc_equipment", {})
            Equipment[#Equipment + 1] = self:EntIndex()
            entUser:SetNetVar("zc_equipment", Equipment)

            local EquipmentBySlot = entUser:GetNetVar("zc_equipment_slot", {})
            for k,v in pairs(self.SlotOccupation) do
                EquipmentBySlot[k] = self:EntIndex()
            end
            entUser:SetNetVar("zc_equipment_slot", EquipmentBySlot)
            
            self:OnWearNetVars(entUser)
        end

        local fem = ThatPlyIsFemale(entUser)
        local data = fem and self.FeMale or self.Male
        if not bDontChangeMaterials then
            for k,v in ipairs(data.HideSubMaterails) do
                local mat = entUser:GetSubMaterialIdByName(v)
                if not mat then continue end
                self.OldSubMaterials = self.OldSubMaterials or {}
                self.OldSubMaterials[mat] = entUser:GetSubMaterial(mat)

                entUser:SetSubMaterial(mat,"NULL")
                local curchar = hg.GetCurrentCharacter(entUser)
                if IsValid(curchar) and curchar:IsRagdoll() then
                    curchar:SetSubMaterial(mat,"NULL")
                end
            end
        end

        self:SetPos(entUser:GetPos())
        self:SetParent(entUser, 0)
        self.WearOwner = entUser

        self:SetNoDraw(false)
        self:SetMoveType(MOVETYPE_NONE)
        self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        self:AddSolidFlags(FSOLID_NOT_SOLID)
        self:SetSolid(SOLID_NONE)
        self:AddEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)
        self:DrawShadow(false)
        self:SetEquiped(true)

        self:OnWear(entUser)
    end

    function ENT:OnWearNetVars(entUser)
		--// Write your code here
	end

    function ENT:OnWear(entUser)
		--// Write your code here
	end
---------------------------------------------------------------
    local DROP_COLLISION_RESTORE_DELAY = 0.60
    local dropSequence = 0

    local function GetPhysicsObjectSafe(ent)
        if not IsValid(ent) then return nil end
        local ok, phys = pcall(ent.GetPhysicsObject, ent)
        if ok and IsValid(phys) then return phys end
        return nil
    end

    local function EnablePhysicsMotion(ent)
        local phys = GetPhysicsObjectSafe(ent)
        if not phys then return end
        pcall(phys.EnableMotion, phys, true)
        if isfunction(phys.EnableGravity) then
            pcall(phys.EnableGravity, phys, true)
        end
        pcall(phys.Wake, phys)
    end

    local function MarkDropReady(ent)
        if SERVER and IsValid(ent) and isfunction(ent.SetNWBool) then
            ent:SetNWBool("zc_safedrop_ready", true)
        end
    end

    local function ReassertDropState(ent, token, pos, ang, velocity)
        if not IsValid(ent) or ent.__zcDropToken ~= token then return end
        if ent.GetEquiped and ent:GetEquiped() then return end

        ent:SetParent(nil)
        ent:SetMoveType(MOVETYPE_VPHYSICS)
        ent:RemoveSolidFlags(FSOLID_NOT_SOLID)
        ent:SetSolid(SOLID_VPHYSICS)
        EnablePhysicsMotion(ent)
        ent:SetPos(pos)
        if ang then ent:SetAngles(ang) end

        local phys = GetPhysicsObjectSafe(ent)
        if phys and velocity then
            pcall(phys.AddVelocity, phys, velocity)
        end
    end

    local function DropEquipmentSafe(ent, pos, dir, ang)
        if not IsValid(ent) then return end
        if not isvector(pos) then pos = ent:GetPos() end
        if not isvector(dir) or dir:IsZero() then dir = vector_origin end

        local token = {}
        ent.__zcDropToken = token
        ent:SetParent(nil)
        ent:SetNoDraw(false)
        ent:SetMoveType(MOVETYPE_VPHYSICS)
        ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        ent:RemoveSolidFlags(FSOLID_NOT_SOLID)
        ent:SetSolid(SOLID_VPHYSICS)
        EnablePhysicsMotion(ent)
        ent:SetPos(pos)
        if ang then ent:SetAngles(ang) end
        ent:DrawShadow(true)
        ent:RemoveEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)
        if isfunction(ent.SetEquiped) then ent:SetEquiped(false) end
        MarkDropReady(ent)

        dropSequence = dropSequence + 1
        local theta = math.rad((dropSequence * 137.508) % 360)
        local right = vector_origin
        if ang then
            local ok, r = pcall(function() return ang:Right() end)
            if ok and isvector(r) then right = r end
        end
        local forwardSpeed = 55 + ((dropSequence - 1) % 5) * 5
        local lateralSpeed = math.cos(theta) * 26
        local liftSpeed = 12 + math.sin(theta) * 12
        local velocity = dir * forwardSpeed + right * lateralSpeed + Vector(0, 0, liftSpeed)

        timer.Simple(0, function()
            ReassertDropState(ent, token, pos, ang, velocity)
        end)

        timer.Simple(DROP_COLLISION_RESTORE_DELAY, function()
            if not IsValid(ent) or ent.__zcDropToken ~= token then return end
            if ent.GetEquiped and ent:GetEquiped() then return end
            if ent:GetMoveType() ~= MOVETYPE_VPHYSICS then return end

            ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
            EnablePhysicsMotion(ent)
        end)
    end

    local function FallbackUnwearCleanup(self, entUser)
        if not IsValid(self) then return end

        self:SetParent(nil)
        self:SetNoDraw(false)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
        self:RemoveSolidFlags(FSOLID_NOT_SOLID)
        self:SetSolid(SOLID_VPHYSICS)
        self:DrawShadow(true)
        self:RemoveEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)

        if isfunction(self.SetEquiped) then self:SetEquiped(false) end
        MarkDropReady(self)
        EnablePhysicsMotion(self)

        if IsValid(entUser) and entUser:IsPlayer() then
            local phys = GetPhysicsObjectSafe(self)
            if phys then
                pcall(phys.AddVelocity, phys, entUser:GetAimVector() * 65)
            end
            pcall(self.SetAngles, self, entUser:EyeAngles())
        end

        self.WearOwner = nil
        if isfunction(self.OnUnwear) then
            pcall(self.OnUnwear, self, entUser)
        end
    end

    local function SafeEyeInfo(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return nil, nil end
        local ok, tr = pcall(hg.eyeTrace, ply)
        if ok and istable(tr) and tr.StartPos then
            return tr.StartPos, tr.Normal
        end
        return ply:EyePos(), nil
    end

    local function DoSafeUnwear(self, entUser, bDontChangeMaterials, noChange)
        if not IsValid(self) or not IsValid(entUser) then return end

        if not noChange then
            local Equipment = entUser:GetNetVar("zc_equipment", {})
            if istable(Equipment) then
                table.RemoveByValue(Equipment, self:EntIndex())
                entUser:SetNetVar("zc_equipment", Equipment)
            end

            local EquipmentBySlot = entUser:GetNetVar("zc_equipment_slot", {})
            if istable(EquipmentBySlot) and istable(self.SlotOccupation) then
                for k in pairs(self.SlotOccupation) do
                    EquipmentBySlot[k] = nil
                end
                entUser:SetNetVar("zc_equipment_slot", EquipmentBySlot)
            end

            if isfunction(self.OnUnwearNetVars) then
                self:OnUnwearNetVars(entUser)
            end
        end

        if not bDontChangeMaterials and self.OldSubMaterials then
            for k, v in pairs(self.OldSubMaterials) do
                entUser:SetSubMaterial(k, v)
                local curchar = hg.GetCurrentCharacter and hg.GetCurrentCharacter(entUser)
                if IsValid(curchar) and curchar:IsRagdoll() then
                    curchar:SetSubMaterial(k, v)
                end
            end
            table.Empty(self.OldSubMaterials)
        end

        self:SetParent(nil)
        self:SetNoDraw(false)
        self:RemoveEFlags(EFL_KEEP_ON_RECREATE_ENTITIES)
        self:DrawShadow(true)

        if noChange then
            self:SetMoveType(MOVETYPE_VPHYSICS)
            self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
            self:RemoveSolidFlags(FSOLID_NOT_SOLID)
            self:SetSolid(SOLID_VPHYSICS)
            self:SetEquiped(false)
            self.WearOwner = nil
            if isfunction(self.OnUnwear) then self:OnUnwear(entUser) end
            return
        end

        self:SetEquiped(false)
        self.WearOwner = nil

        local startPos, normal = SafeEyeInfo(entUser)
        if not isvector(startPos) then
            startPos = entUser:IsPlayer() and entUser:EyePos() or entUser:GetPos()
        end

        local dir = normal
        if not isvector(dir) or dir:IsZero() then
            dir = entUser:IsPlayer() and entUser:GetAimVector() or vector_origin
        end

        DropEquipmentSafe(self, startPos, dir, entUser:EyeAngles())

        if isfunction(self.OnUnwear) then
            self:OnUnwear(entUser)
        end
    end

    function ENT:Unwear(entUser, bDontChangeMaterials, noChange)
        if not IsValid(self) then return end
        if not IsValid(entUser) then
            FallbackUnwearCleanup(self, entUser)
            return
        end

        local ok, err = pcall(DoSafeUnwear, self, entUser, bDontChangeMaterials, noChange)
        if not ok then
            ErrorNoHalt("[equipment] Unwear error: " .. tostring(err) .. "\n")
            FallbackUnwearCleanup(self, entUser)
        end
    end

    if SERVER then
        hook.Add("PlayerDisconnected", "ZC_EquipmentWearOwnerClear", function(ply)
            if not IsValid(ply) or not ply.GetNetVar then return end
            local list = ply:GetNetVar("zc_equipment")
            if not istable(list) then return end
            for i = 1, #list do
                local ent = Entity(list[i])
                if IsValid(ent) then
                    ent.WearOwner = nil
                end
            end
        end)
    end

    function ENT:OnUnwearNetVars(entUser)
		--// Write your code here
	end

    function ENT:OnUnwear(entUser)
		--// Write your code here
	end
--//

--\\
    function ENT:OnRemove()
        if not IsValid(self.WearOwner) then return end

        self:Unwear(self.WearOwner)
    end
--//

--\\ Render Equipment
    local vec = Vector(1,1,1)
    function ENT:RenderOnBody(entDrawOn)
    end
--//

--\\ Render hook
    local function ResolveEquipOwner(holder)
        if not IsValid(holder) then return nil end
        if holder:IsPlayer() then return holder end
        if hg and hg.RagdollOwner then
            local owner = hg.RagdollOwner(holder)
            if IsValid(owner) then return owner end
        end
        return nil
    end

    local function IsEquipArmorSlot(equip)
        local slots = equip.SlotOccupation
        if not istable(slots) then return false end
        local minSlot = ZC_ARMOR_SLOT_HEAD or 4
        for slot in pairs(slots) do
            if isnumber(slot) and slot >= minSlot then
                return true
            end
        end
        return false
    end

    local equipRenderErrTimes = {}

    hook.Add("CoolPostDrawAppearance", "zc_equipmentDraw", function(ent, ply)
        if not IsValid(ply) then return end
        local Equipment = ply:GetNetVar("zc_equipment", {})
        if not istable(Equipment) or #Equipment < 1 then return end

        local owner = ResolveEquipOwner(ply) or ResolveEquipOwner(ent)
        local hideArmor = IsValid(owner) and owner:Alive() and owner:GetNetVar("HideArmorRender", false)

        for i = 1, #Equipment do
            local Equip = Entity(Equipment[i])
            if not IsValid(Equip) or not Equip.RenderOnBody then continue end
            if hideArmor and IsEquipArmorSlot(Equip) then continue end
            local ok, err = pcall(Equip.RenderOnBody, Equip, ent)
            if not ok then
                local cls = Equip.GetClass and Equip:GetClass() or tostring(Equip)
                local now = CurTime()
                local last = equipRenderErrTimes[cls] or 0
                if now - last >= 10 then
                    equipRenderErrTimes[cls] = now
                    ErrorNoHalt("[zc_equipmentDraw] RenderOnBody failed for " .. cls .. ": " .. tostring(err) .. "\n")
                end
            end
        end
    end)
--//

--\\ Transfer items
    hook.Add("ItemsTransfered", "TransferEquipment", function(ply, ragdoll)
        local Equipment = ply:GetNetVar("zc_equipment", {})
        local EquipmentBySlot = ply:GetNetVar("zc_equipment_slot", {})
        if Equipment and #Equipment < 1 then return end

        for i = 1, #Equipment do
            local Equip = Entity(Equipment[i])
            if not IsValid(Equip) then continue end
            Equip:Unwear(ply, true, true)
            Equip:Wear(ragdoll, true, true)
        end
        ragdoll:SetNetVar("zc_equipment",Equipment)
        ragdoll:SetNetVar("zc_equipment_slot", EquipmentBySlot)
        ply:SetNetVar("zc_equipment", {})
        ply:SetNetVar("zc_equipment_slot", {})
    end)
--//

--\\ Die items
    hook.Add("ItemsRemoved", "TransferEquipment", function(ply, ragdoll)
        local Equipment = ply:GetNetVar("zc_equipment", {})
        local EquipmentBySlot = ply:GetNetVar("zc_equipment_slot", {})
        if Equipment and #Equipment < 1 then return end

        for i = 1, #Equipment do
            local Equip = Entity(Equipment[i])
            if not IsValid(Equip) then continue end
            Equip:Remove()
        end
    end)
--//

--\\
    function entMeta:GetEquipmentBySlot(slot)
        local EquipmentBySlot = self:GetNetVar("zc_equipment_slot",{})

        return EquipmentBySlot[slot] and Entity(EquipmentBySlot[slot]) or nil
    end

    function entMeta:GetEquipments(slot)

        return self:GetNetVar("zc_equipment", {})
    end
--//

--\\ Equipment drop command
    if SERVER then
        local function IsHeadLikeEquip(equip)
            local slots = equip.SlotOccupation
            if not istable(slots) then return false end
            return (slots[ZC_ARMOR_SLOT_HEAD or 4]
                or slots[ZC_ARMOR_SLOT_FACE or 5]
                or slots[ZC_ARMOR_SLOT_EYES or 6]
                or slots[ZC_ARMOR_SLOT_EARS or 7]) and true or false
        end

        concommand.Add("hg_drop_new_equipment", function(ply, cmd, args)
            if not IsValid(ply) then return end
            if not ply:Alive() or not ply.organism or ply.organism.otrub then return end
            local idx = tonumber(args and args[1])
            if not idx then return end
            local Equipment = ply:GetNetVar("zc_equipment", {})
            if not istable(Equipment) or not Equipment[idx] then return end
            local Equip = Entity(Equipment[idx])
            if not IsValid(Equip) or not isfunction(Equip.Unwear) then return end

            pcall(function()
                ply:DoAnimationEvent(IsHeadLikeEquip(Equip) and ACT_GMOD_GESTURE_MELEE_SHOVE_1HAND or ACT_GMOD_GESTURE_MELEE_SHOVE_2HAND)
                ply:ViewPunch(Angle(1, -2, 1))
            end)
            ply.DropCD = CurTime() + 0.35

            Equip:Unwear(ply)
        end)
    end
--//