if SERVER then
    AddCSLuaFile()
end

SWEP.Base = "weapon_tpik_base"
SWEP.PrintName = "Painkillers"
SWEP.Instructions = "Can be used to relieve pain (thanks Mr. Obvious). RMB to use on someone else."
SWEP.Category = "ZCity Medicine"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Primary.Wait = 1
SWEP.Primary.Next = 0
SWEP.HoldType = "slam"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/weapons/nmrih/items/phalanx/w_phalanx.mdl"
SWEP.WorldModelReal = "models/weapons/nmrih/items/phalanx/v_item_phalanx.mdl"
SWEP.WorldModelExchange = false

if CLIENT then
    SWEP.WepSelectIcon = Material("vgui/wep_jack_hmcd_painpills")
    SWEP.IconOverride = "vgui/wep_jack_hmcd_painpills.png"
    SWEP.BounceWeaponIcon = false
end

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 3
SWEP.SlotPos = 1
SWEP.WorkWithFake = true

SWEP.modeNames = {
    [1] = "painkiller"
}

SWEP.modeValuesdef = {
    [1] = 1
}

SWEP.setlh = true
SWEP.setrh = true
SWEP.HoldPos = Vector(-5, 0, -1)
SWEP.HoldAng = Angle(0, 0, 0)
SWEP.CallbackTimeAdjust = 1.8
SWEP.showstats = false

SWEP.DeploySnd = "snd_jack_hmcd_pillsbounce.wav"
SWEP.FallSnd = "snd_jack_hmcd_pillsbounce.wav"

SWEP.AnimList = {
    ["deploy"] = {"anim_draw", 1, false},
    ["attack"] = {"pills", 5, false, false, function(self)
        if CLIENT then return end

        self.isConsuming = false
        self:Heal(self.PendingTarget or self:GetOwner())
        self.PendingTarget = nil
    end},
    ["idle"] = {"anim_idle", 5, true}
}

function SWEP:InitAdd()
    self:SetHold(self.HoldType)
    self.modeValues = {
        [1] = 1
    }

    self._hasRealAnimModel = util.IsValidModel(self.WorldModelReal)

    if not self._hasRealAnimModel then
        local fallbackModel = "models/bloocobalt/l4d/items/w_eq_pills.mdl"

        if util.IsValidModel(fallbackModel) then
            self.WorldModel = fallbackModel
            self.WorldModelReal = fallbackModel
        else
            self.WorldModelReal = self.WorldModel
        end

        self.WorldModelExchange = false
        self:SetModel(self.WorldModel)
    end
end

function SWEP:ThinkAdd()
    if SERVER and self._fallbackHealTime and CurTime() >= self._fallbackHealTime then
        self._fallbackHealTime = nil
        self.isConsuming = false

        local target = self.PendingTarget or self:GetOwner()
        self.PendingTarget = nil

        if IsValid(target) then
            self:Heal(target)
        end
    end
end

function SWEP:OwnerChanged()
    if IsValid(self:GetOwner()) and self:GetOwner():IsPlayer() then
        self:PlayAnim("deploy")
        self:SetHold(self.HoldType)

        timer.Simple(0, function()
            if IsValid(self) then
                self.picked = true
            end
        end)
    elseif SERVER and IsValid(self:GetOwner()) and self:GetOwner():IsNPC() then
        local owner = self:GetOwner()
        owner:SetHealth(math.min(owner:Health() + owner:GetMaxHealth() * 0.2, owner:GetMaxHealth()))
        owner:EmitSound("snd_jack_hmcd_pillsuse.wav", 60, math.random(95, 105))
        self:Remove()
    else
        timer.Simple(0, function()
            if IsValid(self) then
                self.picked = nil
            end
        end)
    end
end

function SWEP:SpawnEmptyBottle()
    if CLIENT then return end

    local owner = self:GetOwner()

    if not IsValid(owner) then return end

    local ent = ents.Create("prop_physics")

    if not IsValid(ent) then return end

    ent:SetModel(Model(self.WorldModel))
    ent:SetPos(owner:GetPos() + Vector(0, 0, 42))
    ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    ent:SetAngles(AngleRand(-180, 180))
    ent:Activate()
    ent:Spawn()
    ent:SetOwner(owner)
    ent.FallSnd = Sound(self.FallSnd)

    local phys = ent:GetPhysicsObject()

    if IsValid(phys) then
        phys:Wake()
    end

    timer.Simple(60, function()
        if IsValid(ent) then
            ent:Remove()
        end
    end)
end

if SERVER then
    function SWEP:StartConsume(target)
        if self.isConsuming or not IsValid(target) then
            return
        end

        self.isConsuming = true
        self.PendingTarget = target
        self:SetNextPrimaryFire(CurTime() + 5)
        self:SetNextSecondaryFire(CurTime() + 5)

        if self._hasRealAnimModel then
            self:PlayAnim("attack")
        else
            self._fallbackHealTime = CurTime() + 1.0
        end
    end

    function SWEP:PrimaryAttack()
        self:StartConsume(self:GetOwner())
    end

    function SWEP:SecondaryAttack()
        local owner = self:GetOwner()

        if not IsValid(owner) or IsValid(self:GetNWEntity("fakeGun")) then
            return
        end

        local tr = hg.eyeTrace(owner, 75)

        if not tr or not IsValid(tr.Entity) then
            return
        end

        local target = tr.Entity
        local ragOwner = hg.RagdollOwner and hg.RagdollOwner(target) or nil

        if IsValid(ragOwner) then
            target = ragOwner
        end

        if target == owner or not target.organism then
            return
        end

        if target:IsPlayer() and not target:Alive() then
            return
        end

        self:StartConsume(target)
    end

    function SWEP:PoisonKCNOrganism(org)
        if org and self.ConsumePoisoned_KCN then
            org.Poison_KCN = org.Poison_KCN or {}
            org.Poison_KCN.StartTime = org.Poison_KCN.StartTime or CurTime()
            org.Poison_KCN.Potency = (org.Poison_KCN.Potency or 0) + self.ConsumePoisoned_KCN
            self.ConsumePoisoned_KCN = nil
        end
    end

    function SWEP:PostHeal(ent)
        local org = ent.organism

        if not org or not IsValid(org.owner) or (self.ConsumePoisoned_KCN or 0) <= 0 then
            return
        end

        local organismOwner = org.owner

        if organismOwner.SubRole == "traitor_chemist" and hg.Chemicals and hg.Chemicals.Add then
            local accumulated = hg.Chemicals.Add(organismOwner, "KCN", 50 * self.ConsumePoisoned_KCN)

            if accumulated > 100 then
                self:PoisonKCNOrganism(org)
            end

            if MODE and MODE.NetworkChemicalResistanceOfPlayer then
                MODE.NetworkChemicalResistanceOfPlayer(organismOwner)
            end

            organismOwner.PassiveAbility_ChemicalAccumulation_NextNetworkTime = CurTime() + 1
        else
            self:PoisonKCNOrganism(org)
        end
    end

    function SWEP:Heal(ent)
        if not IsValid(ent) then
            return false
        end

        if ent:IsNPC() then
            ent:SetHealth(math.min(ent:Health() + ent:GetMaxHealth() * 0.2, ent:GetMaxHealth()))
            ent:EmitSound("snd_jack_hmcd_pillsuse.wav", 60, math.random(95, 105))
            self:Remove()

            return true
        end

        local org = ent.organism

        if not org or not org.analgesiaAdd then
            return false
        end

        self.modeValues = self.modeValues or {[1] = 1}
        self:SetBodygroup(1, 1)

        local owner = self:GetOwner()
        local entOwner = (IsValid(owner) and IsValid(owner.FakeRagdoll)) and owner.FakeRagdoll or owner

        if IsValid(entOwner) then
            entOwner:EmitSound("snd_jack_hmcd_pillsuse.wav", 60, math.random(95, 105))
        end

        org.analgesiaAdd = math.min(org.analgesiaAdd + (self.modeValues[1] or 1) * 0.4, 4)
        self:PostHeal(ent)
        self.modeValues[1] = 0

        if IsValid(owner) then
            owner:SelectWeapon("weapon_hands_sh")
        end

        self:SpawnEmptyBottle()
        self:Remove()

        return true
    end
end
