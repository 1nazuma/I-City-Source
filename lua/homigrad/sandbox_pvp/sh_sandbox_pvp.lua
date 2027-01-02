if engine.ActiveGamemode() ~= "sandbox" then return end

hg = hg or {}
hg.SandboxPVP = hg.SandboxPVP or {}
local PVP = hg.SandboxPVP

PVP.STATE_IDLE = 0
PVP.STATE_PREP = 1
PVP.STATE_COUNTDOWN = 2
PVP.STATE_ACTIVE = 3
PVP.STATE_ENDED = 4

PVP.FACTION_SPEC = 0
PVP.FACTION_A = 1
PVP.FACTION_B = 2

PVP.COUNTDOWN_SECONDS = 5
PVP.ENDED_HOLD_SECONDS = 6

PVP.DefaultFactions = {
	[1] = {
		name = "Alpha",
		color = Color(75, 145, 245),
		className = "default",
	},
	[2] = {
		name = "Bravo",
		color = Color(225, 75, 75),
		className = "default",
	},
}

function PVP.ResolveFactionClass(className)
	if isstring(className) and className ~= "" and player.classList and player.classList[className] ~= nil then
		return className
	end
	return "default"
end

function PVP.GetAvailableClasses()
	local out = { "default" }
	local seen = { ["default"] = true }
	if istable(player.classList) then
		local extras = {}
		for clsName in pairs(player.classList) do
			if isstring(clsName) and clsName ~= "" and clsName ~= "none" and not seen[clsName] then
				seen[clsName] = true
				extras[#extras + 1] = clsName
			end
		end
		table.sort(extras, function(a, b)
			return string.lower(a) < string.lower(b)
		end)
		for i = 1, #extras do
			out[#out + 1] = extras[i]
		end
	end
	return out
end
