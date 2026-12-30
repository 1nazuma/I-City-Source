if SERVER then
    AddCSLuaFile()
end

SWEP.Base = "weapon_tpik_base"
SWEP.PrintName = "Big Consumable"
SWEP.Instructions = "A snack is always useful, regardless of the situation. Having a snack and waiting and regaining your well-being."
SWEP.Category = "ZCity Anims items"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.Primary.Wait = 1
SWEP.Primary.Next = 0
SWEP.HoldType = "normal"
SWEP.ViewModel = ""
SWEP.WorldModel = "models/jordfood/canned_burger.mdl"
SWEP.WorldModelReal = "models/weapons/sweps/stalker2/bread/v_item_bread.mdl"
SWEP.WorldModelExchange = "models/jordfood/canned_burger.mdl"
SWEP.weaponPos = Vector(0, 0, 0)
SWEP.weaponAng = Angle(180, 90, 90)
SWEP.modelscale = 0.9
SWEP.modelscale2 = 1

SWEP.basebone = 56

if CLIENT then
    SWEP.WepSelectIcon = Material("vgui/wep_jack_hmcd_fooddrink")
    SWEP.IconOverride = "vgui/wep_jack_hmcd_fooddrink.png"
    SWEP.BounceWeaponIcon = false
end

SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 3
SWEP.SlotPos = 1
SWEP.WorkWithFake = true

SWEP.FoodModelsKCNNeutralizers = {
    ["models/foodnhouseholditems/juice.mdl"] = 10,
    ["models/foodnhouseholditems/cola.mdl"] = 10
}

SWEP.FoodModels = {
    "models/jordfood/canned_burger.mdl",
    "models/jorddrink/the_bottle_of_water.mdl",
    "models/foodnhouseholditems/milk.mdl",
    "models/jordfood/can.mdl",
    "models/foodnhouseholditems/juice.mdl",
    "models/foodnhouseholditems/cola.mdl",
    "models/foodnhouseholditems/bagette.mdl",
    "models/jordfood/prongleclosedfilledgreen.mdl"
}

SWEP.DoNotDropModels = {
    ["models/foodnhouseholditems/bagette.mdl"] = true
}

SWEP.WaterModel = {
    ["models/foodnhouseholditems/juice.mdl"] = true,
    ["models/foodnhouseholditems/cola.mdl"] = true,
    ["models/foodnhouseholditems/milk.mdl"] = true,
    ["models/jorddrink/the_bottle_of_water.mdl"] = true
}

SWEP.FallSnd = "snd_jack_hmcd_foodbounce.wav"
SWEP.DeploySnd = "snd_jack_hmcd_foodbounce.wav"
SWEP.SatietyGain = 25

SWEP.HoldClampMax = 50
SWEP.HoldClampMin = -50

SWEP.setlh = true
SWEP.setrh = false
SWEP.HoldPos = Vector(1, 0, 2)
SWEP.HoldAng = Angle(0, 0, 0)
SWEP.CallbackTimeAdjust = 1.8
SWEP.showstats = false

SWEP.AnimList = {
    ["deploy"] = {"idle", 1, false},
    ["attack"] = {"use", 5, false, false, function(self)
        if CLIENT then return end

        self.isConsuming = false
        self:Heal(self.PendingTarget or self:GetOwner())
        self.PendingTarget = nil
    end},
    ["idle"] = {"idle", 5, true}
}

function SWEP:SetupDataTables()
    self:NetworkVar("String", 0, "CurModel")
    self:NetworkVar("Float", 0, "Holding")
end

function SWEP:ApplyConsumableModel(mdl)
    if not isstring(mdl) or mdl == "" then
        return
    end

    self.WorldModel = mdl
    self:SetModel(mdl)

    if self._hasRealAnimModel then
        self.WorldModelExchange = mdl
    else
        self.WorldModelReal = mdl
        self.WorldModelExchange = false
    end

    if CLIENT and IsValid(self.worldModel2) and self.worldModel2:GetModel() ~= mdl then
        self.worldModel2:SetModel(mdl)
    end
end

function SWEP:InitAdd()
    self:SetHold(self.HoldType)
    self._hasRealAnimModel = util.IsValidModel(self.WorldModelReal)

    local sharedrand = math.Round(util.SharedRandom("rand" .. self:EntIndex() .. math.floor(CurTime()), 1, #self.FoodModels))
    local model = self.FoodModels[sharedrand]

    if SERVER then
        self:SetCurModel(model)
        self:ApplyConsumableModel(model)
        self:PhysicsInit(SOLID_VPHYSICS)

        if IsValid(self:GetPhysicsObject()) then
            self:GetPhysicsObject():Wake()
        end
    else
        local cur = self:GetCurModel()
        self:ApplyConsumableModel((cur ~= "" and cur) or model)
    end
end

function SWEP:OnRemove()
    if IsValid(self.worldModel) then
        self.worldModel:Remove()
        self.worldModel = nil
    end

    if IsValid(self.worldModel2) then
        self.worldModel2:Remove()
        self.worldModel2 = nil
    end
end

function SWEP:ThinkAdd()
    if CLIENT then
        local curModel = self:GetCurModel()

        if curModel ~= "" and self._syncedCurModel ~= curModel then
            self._syncedCurModel = curModel
            self:ApplyConsumableModel(curModel)
        end

        return
    end

    if self._fallbackHealTime and CurTime() >= self._fallbackHealTime then
        self._fallbackHealTime = nil
        self.isConsuming = false

        local target = self.PendingTarget or self:GetOwner()
        self.PendingTarget = nil

        if IsValid(target) then
            self:Heal(target)
        end
    end
end

function SWEP:SpawnGarbage(mdl_custom, snd_custom)
    if CLIENT then return end

    local owner = self:GetOwner()

    if not IsValid(owner) then return end

    local boneid

    if owner:IsPlayer() then
        local chr = hg.GetCurrentCharacter(owner)
        boneid = chr:LookupBone(((owner.organism and owner.organism.rarmamputated) or (owner.zmanipstart ~= nil and owner.zmanipseq == "interact" and not owner.organism.larmamputated)) and "ValveBiped.Bip01_L_Hand" or "ValveBiped.Bip01_R_Hand")
    else
        boneid = owner:LookupBone("ValveBiped.Bip01_R_Hand") or 1
    end

    local pos = owner:GetPos() + Vector(0, 0, 40)

    if boneid then
        local matrix = owner:GetBoneMatrix(boneid)

        if matrix then
            pos = matrix:GetTranslation()
        end
    end

    local ent = ents.Create("prop_physics")

    if not IsValid(ent) then return end

    local model = (isstring(mdl_custom) and mdl_custom ~= "") and mdl_custom or self.WorldModel
    ent:SetModel(Model(model))
    ent:SetPos(pos)
    ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    ent:SetAngles(AngleRand(-180, 180))
    ent:Activate()
    ent:Spawn()
    ent:SetOwner(owner)
    ent.FallSnd = Sound(snd_custom or self.FallSnd)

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

        if not (self.DoNotDropModels and self.DoNotDropModels[self:GetCurModel()]) then
            self:SpawnGarbage(self:GetCurModel())
        end

        owner:SetHealth(math.min(owner:Health() + owner:GetMaxHealth() * 0.2, owner:GetMaxHealth()))
        owner:EmitSound("snd_jack_hmcd_eat" .. math.random(4) .. ".wav", 60, math.random(95, 105))
        self:Remove()
    else
        timer.Simple(0, function()
            if IsValid(self) then
                self.picked = nil
            end
        end)
    end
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

        if not org or not IsValid(org.owner) then
            return
        end

        local organismOwner = org.owner
        local mdl = self:GetCurModel() ~= "" and self:GetCurModel() or self:GetModel()

        if self.FoodModelsKCNNeutralizers and self.FoodModelsKCNNeutralizers[mdl] then
            self.ConsumePoisoned_KCN = math.max((self.ConsumePoisoned_KCN or 0) - self.FoodModelsKCNNeutralizers[mdl], 0)
        end

        if (self.ConsumePoisoned_KCN or 0) <= 0 then
            return
        end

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
            if not (self.DoNotDropModels and self.DoNotDropModels[self:GetCurModel()]) then
                self:SpawnGarbage(self:GetCurModel())
            end

            ent:SetHealth(math.min(ent:Health() + ent:GetMaxHealth() * 0.2, ent:GetMaxHealth()))
            ent:EmitSound("snd_jack_hmcd_eat" .. math.random(4) .. ".wav", 60, math.random(95, 105))
            self:Remove()

            return true
        end

        local org = ent.organism

        if not org then
            return false
        end

        local owner = self:GetOwner()
        local isDrink = self.WaterModel and self.WaterModel[self:GetCurModel()] or self.WaterModel and self.WaterModel[self.WorldModel]

        ent:EmitSound(isDrink and ("snd_jack_hmcd_drink" .. math.random(3) .. ".wav") or ("snd_jack_hmcd_eat" .. math.random(4) .. ".wav"), 60, math.random(95, 105))
        org.satiety = (org.satiety or 0) + (self.SatietyGain or 25)

        if IsValid(owner) then
            owner:ViewPunch(Angle(6, 0, 0))
            owner:SelectWeapon("weapon_hands_sh")
        end

        self:PostHeal(ent)

        if not (self.DoNotDropModels and self.DoNotDropModels[self:GetCurModel()]) then
            self:SpawnGarbage(self:GetCurModel())
        end

        self:Remove()

        return true
    end
end
