include("shared.lua")
function ENT:UpdateHudHintMarkup()
	local useKey = (hg and hg.GetUseBindDisplay and hg.GetUseBindDisplay()) or string.upper(input.LookupBinding("+use") or "E")
	local sub = useKey .. " - Enable motion trigger"

	if hg and hg.FormatHudHintMarkup then
		self.HudHintMarkup = hg.FormatHudHintMarkup("Claymore", sub, 520)
	else
		self.HudHintMarkup = markup.Parse("<font=ZCity_HudHintTitle>Claymore</font>\n<font=ZCity_HudHintSub><colour=185,185,185>" .. sub .. "</colour></font>", 520)
	end
end

function ENT:Initialize()
	self:UpdateHudHintMarkup()
end

function ENT:Draw()
	self:DrawModel()
end