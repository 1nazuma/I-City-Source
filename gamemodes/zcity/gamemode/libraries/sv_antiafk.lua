local AfkToSpectTime = 300
local AfkDeadToSpectTime = 180
local zb_afk_kick_spectators = ConVarExists("zb_afk_kick_spectators") and GetConVar("zb_afk_kick_spectators")
    or CreateConVar("zb_afk_kick_spectators", "0", {FCVAR_ARCHIVE, FCVAR_NOTIFY}, "Seconds before kicking idle spectators (0 = never kick)", 0, 7200)

local function stopAFK(ply)
    if not IsValid(ply) then return end

    ply.afkTime = 0
    ply.afkTime2 = 0
    ply.afkWarned = nil
    ply.afkSpectWarned = nil
    ply.afkIsIdle = nil
end

local function MovePlayerAfkToSpec(ply)
    if not IsValid(ply) or ply:Team() == TEAM_SPECTATOR then return end

    if ply:Alive() then
        ply:Kill()
    end

    ply:SetTeam(TEAM_SPECTATOR)
    ply.afkTime = 0
    ply.afkTime2 = 0
    ply.afkWarned = nil

    if hg and hg.Lang and hg.Lang.SendChat then
        hg.Lang.SendChat(nil, "afk.moved_spectators", ply:Name())
    else
        PrintMessage(HUD_PRINTTALK, ply:Name() .. " joined the spectators (AFK).")
    end
end

hook.Add("PlayerInitialSpawn", "ZB_AnitAfk", function(ply)
    ply.afkTime = 0
    ply.afkTime2 = 0
    ply.afkIsIdle = true
    ply._lastAfkEyeAng = ply:EyeAngles()
end)

hook.Add("ZB_PreRoundStart", "ZB_AntiAfkDeadCheck", function()
    if GetConVar("zb_dev") and GetConVar("zb_dev"):GetBool() then return end

    for _, ply in player.Iterator() do
        if not IsValid(ply) or ply:IsBot() then continue end

        if ply.PendingSpectator and ply:Team() ~= TEAM_SPECTATOR then
            ply.PendingSpectator = nil
            ply:SetTeam(TEAM_SPECTATOR)
            if hg and hg.Lang and hg.Lang.SendChat then
                hg.Lang.SendChat(nil, "common.joined_spectators", ply:Name())
            end
            continue
        end

        if (ply.afkTime2 or 0) >= AfkDeadToSpectTime and ply:Team() ~= TEAM_SPECTATOR then
            MovePlayerAfkToSpec(ply)
        end
    end
end)

timer.Create("ZB_AntiAfkThink", 10, 0, function()
    if GetConVar("zb_dev") and GetConVar("zb_dev"):GetBool() then return end

    local specKickTime = zb_afk_kick_spectators:GetInt()

    for _, ply in player.Iterator() do
        if not IsValid(ply) or ply:IsBot() then continue end

        local curAng = ply:EyeAngles()
        if ply._lastAfkEyeAng then
            local diff = math.abs(math.AngleDifference(curAng.p, ply._lastAfkEyeAng.p)) + math.abs(math.AngleDifference(curAng.y, ply._lastAfkEyeAng.y))
            if diff > 1.5 then
                stopAFK(ply)
            end
        end
        ply._lastAfkEyeAng = curAng

        local org = ply.organism
        local isOtrub = org and org.otrub

        if ply:Alive() and not isOtrub and ply:Team() ~= TEAM_SPECTATOR then
            ply.afkTime = (ply.afkTime or 0) + 10
        elseif not ply:Alive() and ply:Team() ~= TEAM_SPECTATOR then
            ply.afkTime2 = (ply.afkTime2 or 0) + 10
        end

        if isOtrub then
            ply.afkTime = 0
        end

        if ply:Team() ~= TEAM_SPECTATOR and ply:Alive() then
            if ply.afkTime >= AfkToSpectTime - 30 and not ply.afkWarned then
                ply.afkWarned = true
                if ply.Notify then
                    ply:Notify((hg and hg.Lang and hg.Lang.Exists("afk.warn_spectator")) and hg.L("afk.warn_spectator") or "AFK warning: moving to spectators in 30s!", 4)
                end
            end

            if ply.afkTime > AfkToSpectTime then
                MovePlayerAfkToSpec(ply)
            end
        end

        if ply:Team() == TEAM_SPECTATOR and not ply:IsAdmin() and specKickTime > 0 then
            ply.afkTime = (ply.afkTime or 0) + 10

            if ply.afkTime >= specKickTime - 30 and not ply.afkSpectWarned then
                ply.afkSpectWarned = true
                if ply.Notify then
                    ply:Notify((hg and hg.Lang and hg.Lang.Exists("afk.warn_kick")) and hg.L("afk.warn_kick") or "AFK warning: disconnecting in 30s!", 4)
                end
            end

            if ply.afkTime > specKickTime then
                ply:Kick("AFK")
            end
        end
    end
end)

hook.Add("KeyPress", "ZB_AnitAfk", stopAFK)
hook.Add("HG_PlayerSay", "ZB_AnitAfk", stopAFK)
