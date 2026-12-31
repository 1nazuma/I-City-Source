include("shared.lua")

function ENT:Draw()
	self:DrawModel()
end

function ENT:UpdateHudHintMarkup()
	if hg and hg.FormatHudHintMarkup then
		self.HudHintMarkup = hg.FormatHudHintMarkup("Grenade", "<colour=220,40,40>RUN IDIOT!</colour>", 520)
	else
		self.HudHintMarkup = markup.Parse("<font=ZCity_HudHintTitle>Grenade</font>\n<font=ZCity_HudHintSub><colour=220,40,40>RUN IDIOT!</colour></font>", 520)
	end
end

function ENT:Initialize()
	self:UpdateHudHintMarkup()
end