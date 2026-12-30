-- Hand-tuned TPIK1 base (restored & hardened for external addons like weapon_medical_pda)
-- Inherits weapon_zcity_base for IMaterial-safe DrawWeaponSelection and localized weapon info.
if SERVER then
    AddCSLuaFile()
end

SWEP.Base = "weapon_zcity_base"
SWEP.PrintName = "TPIK Base 1"
SWEP.Instructions = "TPIK Base 1"
SWEP.Category = "ZCity Anims items"
SWEP.Spawnable = false
SWEP.AdminOnly = true
SWEP.Slot = 1

SWEP.Weight = 0
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Ammo = "none"

SWEP.WorldModel = "models/nirrti/tablet/tablet_sfm.mdl"
SWEP.ViewModel = ""
SWEP.HoldType = "normal"

SWEP.setrhik = true
SWEP.setlhik = true

SWEP.LHPos = Vector(0, -6.6, 0)
SWEP.LHAng = Angle(0, 0, 180)

SWEP.visualweight = 1.2

SWEP.RHPosOffset = Vector(0, 0, -7.6)
SWEP.RHAngOffset = Angle(0, 0, -90)

SWEP.LHPosOffset = Vector(0, 0, 0)
SWEP.LHAngOffset = Angle(0, 0, 0)

SWEP.handPos = Vector(0, 0, 0)
SWEP.handAng = Angle(0, 0, 0)

SWEP.UsePistolHold = false

SWEP.offsetVec = Vector(6, -7, 0)
SWEP.offsetAng = Angle(0, 90, 180)
SWEP.offsetVec2 = Vector(0, 0, 0)
SWEP.offsetAng2 = Angle(0, 0, 0)

SWEP.HeadPosOffset = Vector(15, 1.7, -5)
SWEP.HeadAngOffset = Angle(-90, 0, -90)

SWEP.BaseBone = "ValveBiped.Bip01_Head1"

SWEP.HoldLH = "pistol_hold2"
SWEP.HoldRH = "pistol_hold2"

SWEP.HoldClampMax = 25
SWEP.HoldClampMin = -25

function SWEP:Think()
    if self:GetHoldType() ~= self.HoldType then
        self:SetHoldType(self.HoldType)
    end

    self:AddThink()
end

function SWEP:AddThink()
end

function SWEP:GetWeaponEntity()
    return IsValid(self.model) and self.model or self
end

function SWEP:CleanupModels()
    if IsValid(self.model) then
        self.model:Remove()
        self.model = nil
    end

    if IsValid(self.model2) then
        self.model2:Remove()
        self.model2 = nil
    end
end

function SWEP:OnRemove()
    if CLIENT then
        self:CleanupModels()
    end
end

function SWEP:SetHandPos(noset)
    self.rhandik = self.setrhik
    self.lhandik = self.setlhik

    local ply = self:GetOwner()

    if not IsValid(ply) or not ply:IsPlayer() or not IsValid(self:GetWeaponEntity()) then
        return
    end

    if not ply.shouldTransmit or ply.NotSeen then
        return
    end

    local ent = IsValid(ply.FakeRagdoll) and ply.FakeRagdoll or ply

    if ent ~= ply and not (ply:KeyDown(IN_USE) or (ply:GetNetVar("lastFake", 0) - CurTime() + 5 > 0)) then
        return
    end

    local rh = hg.LookupBoneCached(ent, "ValveBiped.Bip01_R_Hand")
    local lh = hg.LookupBoneCached(ent, "ValveBiped.Bip01_L_Hand")
    local base = hg.LookupBoneCached(ent, self.BaseBone)

    if not rh or not lh or not base then
        return
    end

    local rhmat = ent:GetBoneMatrix(rh)
    local lhmat = ent:GetBoneMatrix(lh)
    local headhmat = ent:GetBoneMatrix(base)

    if not rhmat or not lhmat or not headhmat then
        return
    end

    local headAng = ply:EyeAngles()
    headAng[1] = math.max(math.min(headAng[1], self.HoldClampMax), self.HoldClampMin)

    local headPos
    headPos, headAng = LocalToWorld(self.HeadPosOffset, self.HeadAngOffset, headhmat:GetTranslation(), headAng)

    self.handPos = headPos
    self.handAng = headAng

    if not self.handPos or not self.handAng then
        return
    end

    local vec1, ang1 = -(-self.handPos), -(-self.handAng)
    vec1:Add(ang1:Up() * -1)

    local lhang = -(-ang1)
    lhang:RotateAroundAxis(ang1:Forward(), -90)

    local vec2, ang2 = LocalToWorld(self.LHPos, self.LHAng, vec1, lhang)

    vec1, ang1 = LocalToWorld(self.RHPosOffset, self.RHAngOffset, vec1, ang1)
    vec2, ang2 = LocalToWorld(self.LHPosOffset, self.LHAngOffset, vec2, ang2)

    rhmat:SetTranslation(vec1)
    rhmat:SetAngles(ang1)

    lhmat:SetTranslation(vec2)
    lhmat:SetAngles(ang2)

    hg.set_hold(ent, self.HoldLH)
    hg.set_holdrh(ent, self.HoldRH)

    hg.bone_apply_matrix(ent, rh, rhmat)

    if hg.CanUseLeftHand(ply) and self.lhandik then
        hg.bone_apply_matrix(ent, lh, lhmat)
    end

    self.rhmat = rhmat
    self.lhmat = lhmat

    return rhmat, lhmat
end

if CLIENT then
    function SWEP:DrawWorldModel()
        if not IsValid(self.model) then
            local mdl = ClientsideModel(self.WorldModel)

            if not IsValid(mdl) then
                return
            end

            self.model = mdl
            mdl:SetNoDraw(true)

            self:CallOnRemove("tpik1_models_cleanup", function(ent)
                if IsValid(ent) and ent.CleanupModels then
                    ent:CleanupModels()
                end
            end)
        end

        local worldModel = self.model
        worldModel:SetNoDraw(true)

        local owner = self:GetOwner()

        if not IsValid(owner) or owner.NotSeen or not owner.shouldTransmit then
            local pos, ang = self:GetPos(), self:GetAngles()
            worldModel:SetPos(pos)
            worldModel:SetAngles(ang)
            worldModel:SetRenderOrigin(pos)
            worldModel:SetRenderAngles(ang)
            worldModel:DrawModel()

            return
        end

        if not worldModel.Modificators then
            worldModel:SetSkin(self.Skin or 0)
            worldModel.Modificators = true
        end

        worldModel:SetModelScale(self.ModelScale or 1)

        local rhmat = self:SetHandPos()

        if not rhmat then
            return
        end

        local newPos, newAng = LocalToWorld(self.offsetVec, self.offsetAng, rhmat:GetTranslation(), rhmat:GetAngles())
        worldModel:SetPos(newPos)
        worldModel:SetAngles(newAng)
        worldModel:SetRenderOrigin(newPos)
        worldModel:SetRenderAngles(newAng)
        worldModel:SetupBones()
        worldModel:DrawModel()

        if self.lefthandmodel then
            if not IsValid(self.model2) then
                local mdl2 = ClientsideModel(self.lefthandmodel)

                if IsValid(mdl2) then
                    self.model2 = mdl2
                    mdl2:SetNoDraw(true)
                end
            end

            local leftModel = self.model2

            if IsValid(leftModel) then
                leftModel:SetNoDraw(true)
                leftModel:SetModelScale(self.ModelScale2 or 1)

                local matrix = self.lhmat

                if matrix and not IsValid(owner.FakeRagdoll) and (not IsValid(owner:GetActiveWeapon()) or owner:GetActiveWeapon() == self) then
                    local lPos, lAng = LocalToWorld(self.offsetVec2 or vector_origin, self.offsetAng2 or angle_zero, matrix:GetTranslation(), matrix:GetAngles())
                    leftModel:SetPos(lPos)
                    leftModel:SetAngles(lAng)
                    leftModel:SetRenderOrigin(lPos)
                    leftModel:SetRenderAngles(lAng)
                    leftModel:SetupBones()
                    leftModel:DrawModel()
                end
            end
        end

        self:AddDrawModel(worldModel)
    end

    function SWEP:Camera(eyePos, eyeAng, view, vellen)
        self:SetHandPos()
        self:DrawWorldModel()

        view.origin = eyePos - (angle_difference_localvec * 150) - (position_difference * 0.5)

        return view
    end

    function SWEP:AddDrawModel(ent)
    end

    function SWEP:PreDrawViewModel()
        return true
    end

    function SWEP:ViewModelDrawn()
        return false
    end
end
