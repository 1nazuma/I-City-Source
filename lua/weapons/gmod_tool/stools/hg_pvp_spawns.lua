TOOL.Category = "I-City"
TOOL.Name = "#tool.hg_pvp_spawns.name"

if CLIENT then
	language.Add("tool.hg_pvp_spawns.name", "PVP Spawn Placer")
	language.Add("tool.hg_pvp_spawns.desc", "Place and remove Sandbox Custom PVP faction spawn points (Admin only).")
	language.Add("tool.hg_pvp_spawns.0", "Left Click: Add Faction A spawn  |  Right Click: Add Faction B spawn  |  Reload: Remove nearest spawn")
end

function TOOL:LeftClick(trace)
	if not trace or not trace.HitPos then return false end
	if CLIENT then return true end
	local ply = self:GetOwner()
	if not IsValid(ply) or not ply:IsAdmin() then return false end
	if not (hg and hg.SandboxPVP and hg.SandboxPVP.AddSpawnPoint) then return false end

	return hg.SandboxPVP.AddSpawnPoint(1, trace.HitPos + Vector(0, 0, 4), Angle(0, ply:EyeAngles().y, 0), ply)
end

function TOOL:RightClick(trace)
	if not trace or not trace.HitPos then return false end
	if CLIENT then return true end
	local ply = self:GetOwner()
	if not IsValid(ply) or not ply:IsAdmin() then return false end
	if not (hg and hg.SandboxPVP and hg.SandboxPVP.AddSpawnPoint) then return false end

	return hg.SandboxPVP.AddSpawnPoint(2, trace.HitPos + Vector(0, 0, 4), Angle(0, ply:EyeAngles().y, 0), ply)
end

function TOOL:Reload(trace)
	if not trace or not trace.HitPos then return false end
	if CLIENT then return true end
	local ply = self:GetOwner()
	if not IsValid(ply) or not ply:IsAdmin() then return false end
	if not (hg and hg.SandboxPVP and hg.SandboxPVP.RemoveNearestSpawnPoint) then return false end

	return hg.SandboxPVP.RemoveNearestSpawnPoint(trace.HitPos, 180, ply)
end

function TOOL.BuildCPanel(panel)
	panel:AddControl("Header", {
		Description = "Admin-only Sandbox PVP spawn placer.\nLeft Click: Add Faction A spawn\nRight Click: Add Faction B spawn\nReload: Remove nearest spawn (180u radius)"
	})
	panel:AddControl("Button", {
		Label = "Open PVP Control Panel (F4)",
		Command = "hg_pvp_menu",
	})
	panel:AddControl("CheckBox", {
		Label = "Show 3D Spawn Beacons",
		Command = "hg_pvp_show_spawns",
	})
end
