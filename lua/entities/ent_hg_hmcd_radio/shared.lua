ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Radio"
ENT.Author = "Deka"
ENT.Category = "ZCity Other" -- deka/uzelezz/salat - shit
ENT.Spawnable = true
ENT.Model = "models/props/cs_office/radio.mdl"
ENT.IconOverride = "vgui/wep_jack_hmcd_walkietalkie.png"

playingents = playingents or {}

function ENT:SetupDataTables()
	self:NetworkVar("String", 1, "TextureURL")
	if SERVER then
		self:SetTextureURL("")
	end
end

function ENT:Use(activator, caller)
    if IsValid(caller) and caller:IsPlayer() then
        caller:SetNWEntity("Radio", self)
        net.Start("RadioURLInput")
        net.WriteEntity(self)
        net.Send(caller)
    end
end

function ENT:ResolveMusicURL(url)
    local lower = string.lower(url or "")
    local host = string.match(lower, "^https?://([^/]+)")
    local isNetEase = host and (host == "music.163.com" or host == "y.music.163.com" or host == "m.music.163.com")
    if not isNetEase then return url end
    if lower:find("/playlist", 1, true) or lower:find("/album", 1, true) or lower:find("/artist", 1, true) then
        return url
    end
    if not lower:find("/song", 1, true) then
        return url
    end

    local id = string.match(lower, "[?&#]id=(%d+)") or string.match(lower, "/song/(%d+)")
    if id then
        return "https://music.163.com/song/media/outer/url?id=" .. id .. ".mp3"
    end
    return url
end

function ENT:PlayURL(url,timespend)
    timespend = timespend or 0
    url = tostring(url or "")
    if self.ResolveMusicURL then
        url = self:ResolveMusicURL(url)
    end
    local lower = string.lower(url)

    if url == "" then return end
    if string.StartWith(lower, "file://") or string.match(lower, "^[a-z]:") then
        print("[Radio] Local Windows paths are not accessible. Copy the audio into garrysmod/sound/ (with an ASCII filename) and enter e.g. sound/radio/song.mp3, or use a direct http(s) URL.")
        return
    end

    if IsValid(self.sound) then
        self.sound:Stop()
    end

    local isURL = string.StartWith(lower, "http://") or string.StartWith(lower, "https://")
    if not isURL and lower:find("://", 1, true) then
        print("[Radio] Only direct http(s) audio URLs and local sound paths are supported.")
        return
    end

    local path = url
    if not isURL then
        path = string.Replace(path, "\\", "/")
        if not string.StartWith(string.lower(path), "sound/") then
            path = "sound/" .. path
        end
        if path:find("[\128-\255]") then
            print("[Radio] sound.PlayFile does not support Unicode file names. Rename the file using ASCII characters.")
        end
    end

    print("[Radio] Loading " .. (isURL and "URL: " or "file: ") .. tostring(path))
    local play = isURL and sound.PlayURL or sound.PlayFile
    play(path, "3d noblock", function(station, errCode, errName)
        if IsValid(station) then
            if not IsValid(self) then
                station:Stop()
                return
            end
            self.sound = station
            self.sound:SetPos(self:GetPos())
            self.sound:Play()
            if not station:IsBlockStreamed() then
                self.sound:SetTime(timespend)
            end
            local slot = playingents[self:EntIndex()]
            if slot then
                slot[3] = station
            end
        else
            print("[Radio] Unable to play the sound: " .. tostring(path)
                .. " (" .. tostring(errCode) .. " " .. tostring(errName) .. ")")
        end
    end)
end

function ENT:OnRemove()
    if CLIENT then
        playingents[self:EntIndex()] = nil
    end
    if self.sound and IsValid(self.sound) then
        self.sound:Stop()
        self.sound = nil
    end
end
