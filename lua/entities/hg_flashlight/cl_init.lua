include("shared.lua")
ENT.PhysPos = Vector(0,0,0)
ENT.PhysAng = Angle(0,0,0)
local flpos,flang = Vector(4,-1,0),Angle(0,0,0)

local offsetVec,offsetAng = Vector(1,0,0),Angle(100,90,0)
local vecZero, angZero = Vector(0, 0, 0), Angle(0, 0, 0)
local mat = Material("sprites/rollermine_shock")
local mat2 = Material("sprites/light_glow02_add_noz")
	local mat3 = Material("effects/flashlight/soft")
	local mat4 = Material("sprites/light_ignorez", "alphatest")
	local FLASHLIGHT_UPDATE_INTERVAL = 0.033
function ENT:Draw()
	self:DrawModel()

	if self:GetNetVar("enabled") then
		local view = render.GetViewSetup(true)
		local deg = self:GetAngles():Forward():Dot(view.angles:Forward())
		if deg < 0 then
			local chekvisible = util.TraceLine({
				start = self:GetPos() + self:GetAngles():Forward() * 6,
				endpos = view.origin,
				filter = {ply, self, LocalPlayer()},
				mask = MASK_VISIBLE
			})
			if not chekvisible.Hit then
				render.SetMaterial(mat2)
				render.DrawSprite(self:GetPos() + self:GetAngles():Forward() * 6 + self:GetAngles():Right() * -0.5, 300 * math.min(deg, 0), 100 * math.min(deg, 0), color_white)
				render.DrawSprite(self:GetPos() + self:GetAngles():Forward() * 6 + self:GetAngles():Right() * -0.5, 100 * math.min(deg, 0), 200 * math.min(deg, 0), color_white)
			end
		end
	end
end

function ENT:Think()
	if self:GetNetVar("enabled") and hg.FlashlightInRange(self:GetPos()) then
		local useShadows = hg.FlashlightShadowsEnabled()
		if not (self.flashlight and self.flashlight:IsValid()) then
			self.flashlight = ProjectedTexture()
			local flash = self.flashlight
			flash:SetTexture(mat3:GetTexture("$basetexture"))
			flash:SetFarZ(1500)
			flash:SetHorizontalFOV(50)
			flash:SetVerticalFOV(50)
			flash:SetConstantAttenuation(1)
			flash:SetLinearAttenuation(50)
			flash:SetEnableShadows(useShadows)
			self.flashlightShadows = useShadows
			self.flashlightUpdateTime = nil
		elseif self.flashlightShadows ~= useShadows then
			self.flashlight:SetEnableShadows(useShadows)
			self.flashlightShadows = useShadows
			self.flashlightUpdateTime = nil
		end

		if self.flashlight and self.flashlight:IsValid() then
			if (self.flashlightUpdateTime or 0) < CurTime() then
				self.flashlightUpdateTime = CurTime() + FLASHLIGHT_UPDATE_INTERVAL
				self.flashlight:SetPos(self:GetPos() + self:GetAngles():Forward() * 20)
				self.flashlight:SetAngles(self:GetAngles())
				self.flashlight:Update()
			end
		end
	else
		if self.flashlight and self.flashlight:IsValid() then
			self.flashlight:Remove()
		end
		self.flashlight = nil
		self.flashlightShadows = nil
		self.flashlightUpdateTime = nil
	end
end

function ENT:Initialize()
end

function ENT:OnRemove()
	if self.flashlight and self.flashlight:IsValid() then
		self.flashlight:Remove()
	end
	self.flashlight = nil
	self.flashlightShadows = nil
end
