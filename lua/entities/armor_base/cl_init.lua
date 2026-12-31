include("shared.lua")
ENT.HowToUseInstructions = nil

function ENT:UpdateHudHintMarkup()
	local useKey = (hg and hg.GetUseBindDisplay and hg.GetUseBindDisplay()) or string.upper(input.LookupBinding("+use") or "E")
	local sub = rawget(self:GetTable(), "HowToUseInstructions") or (useKey .. " to wear")

	if hg and hg.FormatHudHintMarkup then
		self.HudHintMarkup = hg.FormatHudHintMarkup(self.PrintName, sub, 520)
	else
		self.HudHintMarkup = markup.Parse("<font=ZCity_Tiny>" .. tostring(self.PrintName or "") .. "</font>\n<font=ZCity_SuperTiny><colour=185,185,185>" .. tostring(sub) .. "</colour></font>", 520)
	end
end

function ENT:Draw()
	if not self.PhysModel then
		self:DrawModel()
		return
	end

	local model = self.model
	local pos, ang = LocalToWorld(self.PhysPos, self.PhysAng, self:GetPos(), self:GetAngles())
	model:SetRenderOrigin(pos)
	model:SetRenderAngles(ang)
	model:DrawModel()
end

function ENT:Think()
end

function ENT:Initialize()
	self:UpdateHudHintMarkup()
	self.model = ClientsideModel(self.Model, RENDERGROUP_OPAQUE)
	if not IsValid(self.model) then return end
	self.model:SetNoDraw(true)
end

function ENT:OnRemove()
	if IsValid(self.model) then
		self.model:Remove()
		self.model = nil
	end
end

hook.Add("RagdollPerdiction","TransferMats",function(ragdoll, ply)
	local armors = ragdoll.PredictedArmor
	for k,v in pairs(armors) do
		ragdoll:SetNWString("ArmorMaterials" .. v, ply:GetNWString("ArmorMaterials" .. v))
		ragdoll:SetNWInt("ArmorSkins" .. v, ply:GetNWInt("ArmorSkins" .. v))
	end
end)