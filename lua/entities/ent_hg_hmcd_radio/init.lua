AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    self:SetModel(self.Model)
    self:PhysicsInit(SOLID_VPHYSICS)
    if SERVER then
        self:SetMoveType(MOVETYPE_VPHYSICS)
    end
    self:SetSolid(SOLID_VPHYSICS)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    self:DrawShadow(true)
    self:AddEFlags(EFL_IN_SKYBOX)
    
    local phys = self:GetPhysicsObject()

    if SERVER and IsValid(phys) then
        phys:SetMass(10)
        phys:Wake()
        phys:EnableMotion(true)
    end
end

hook.Add("OnEntityCreated", "radioCreate", function( ent )
	if ent:GetClass() == "ent_hg_hmcd_radio" then
		SetGlobalEntity("radio",ent)
	end
end)

util.AddNetworkString("RadioURLInput")
util.AddNetworkString("PlayRadioSound")
util.AddNetworkString("RadioChangeValue")
util.AddNetworkString("RadioChangeVolume")
util.AddNetworkString("RadioPause")
util.AddNetworkString("RadioStop")
util.AddNetworkString("RadioLooping")
util.AddNetworkString("paint_radio")

local function RadioNotify(ply, msg)
	if not IsValid(ply) then return end
	ply:ChatPrint(msg)
	ply:PrintMessage(HUD_PRINTCONSOLE, msg)
end

net.Receive("RadioURLInput", function(len, ply)
	local url = string.Trim(net.ReadString() or "")
	local ent = net.ReadEntity()
	
	if not IsValid(ent) then return end
	if ent:GetClass() != "ent_hg_hmcd_radio" then return end
	if ent:GetPos():Distance(ply:EyePos()) > 75 then
		RadioNotify(ply, "[Radio] You are too far away from the radio.")
		return
	end
	if url == "" then
		RadioNotify(ply, "[Radio] Enter a URL or a sound path.")
		return
	end

	local lower = string.lower(url)
	-- A NetEase share message can contain the URL in the middle of the text.
	if not string.StartWith(lower, "http://") and not string.StartWith(lower, "https://") then
		local extracted = string.match(url, "https?://[%w%.%-_~:/%?#%%&=%+]+")
		if extracted then
			url = extracted
			lower = string.lower(url)
		end
	end

	if string.StartWith(lower, "file://") or string.match(lower, "^[a-z]:") then
		RadioNotify(ply, "[Radio] Local Windows paths are not accessible. Copy the audio into garrysmod/sound/ (with an ASCII filename) and enter e.g. sound/radio/song.mp3, or use a direct http(s) URL.")
		return
	end
	if lower:find("://", 1, true) and not string.StartWith(lower, "http://") and not string.StartWith(lower, "https://") then
		RadioNotify(ply, "[Radio] Only direct http(s) audio URLs and local sound paths are supported.")
		return
	end

	local resolved = ent.ResolveMusicURL and ent:ResolveMusicURL(url) or url
	local isNetEase = lower:find("music.163.com", 1, true) ~= nil
	local isDirectNetEase = lower:find("/song/media/outer/url", 1, true) ~= nil
	if resolved ~= url then
		url = resolved
	elseif isNetEase and not isDirectNetEase then
		RadioNotify(ply, "[Radio] Only single-song NetEase links are supported (playlist, album, artist and short links are not).")
		return
	elseif lower:find("163cn.tv", 1, true) then
		RadioNotify(ply, "[Radio] NetEase short share links are not supported. Paste the full song page link.")
		return
	end

	net.Start("PlayRadioSound")
	net.WriteString(url)
	net.WriteInt(ent:EntIndex(),32)
	net.Broadcast()
end)

net.Receive("paint_radio", function(len, ply)
	local url = net.ReadString()
	local ent = net.ReadEntity()

	if ent:GetClass() != "ent_hg_hmcd_radio" or (ent:GetPos():Distance(ply:EyePos()) > 75) then return end

	ent:SetTextureURL( url )

	
	net.Start("paint_radio")
		net.WriteString( url )
		net.WriteEntity( ent )
	net.Broadcast()
end)

net.Receive("RadioChangeValue", function(len, ply)
	local val = net.ReadFloat()
	local index = net.ReadInt(32)
	local ent = Entity(index)

	if ent:GetClass() != "ent_hg_hmcd_radio" or (ent:GetPos():Distance(ply:EyePos()) > 75) then return end

	net.Start("RadioChangeValue")
	net.WriteFloat(val)
	net.WriteInt(index,32)
	net.Broadcast()
end)

net.Receive("RadioChangeVolume", function(len, ply)
	local val = net.ReadFloat()
	local index = net.ReadInt(32)
	local ent = Entity(index)
	
	if ent:GetClass() != "ent_hg_hmcd_radio" or (ent:GetPos():Distance(ply:EyePos()) > 75) then return end

	net.Start("RadioChangeVolume")
	net.WriteFloat(val)
	net.WriteInt(index,32)
	net.Broadcast()
end)

net.Receive("RadioPause", function(len, ply)
	local bool = net.ReadBool()
	local ent = net.ReadEntity()
	
	if ent:GetClass() != "ent_hg_hmcd_radio" or (ent:GetPos():Distance(ply:EyePos()) > 75) then return end
	
	net.Start("RadioPause")
		net.WriteBool(bool)
		net.WriteInt(ent:EntIndex(),32)
	net.Broadcast()
end)

net.Receive("RadioLooping", function(len, ply)
	local bool = net.ReadBool()
	local ent = net.ReadEntity()

	if ent:GetClass() != "ent_hg_hmcd_radio" or (ent:GetPos():Distance(ply:EyePos()) > 75) then return end

	net.Start("RadioLooping")
		net.WriteBool(bool)
		net.WriteInt(ent:EntIndex(),32)
	net.Broadcast()
end)

net.Receive("RadioStop", function(len, ply)
	local ent = net.ReadEntity()

	if ent:GetClass() != "ent_hg_hmcd_radio" or (ent:GetPos():Distance(ply:EyePos()) > 75) then return end

	net.Start("RadioStop")
		net.WriteInt(ent:EntIndex(),32)
	net.Broadcast()
end)
