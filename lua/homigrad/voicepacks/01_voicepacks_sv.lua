if not SERVER then
    return
end

hg = hg or {}
hg.VoicePacks = hg.VoicePacks or {}

local VP = hg.VoicePacks
local mClamp, mRandom = math.Clamp, math.random

util.AddNetworkString("hg_voicepack_sync")

function VP.RefreshPlayerNWPack(ply)
    if not IsValid(ply) or not ply:IsPlayer() then
        return
    end

    local effective = VP.GetEffectivePackId(ply)
    ply:SetNWString("ICityVoicePack", effective)
    ply:SetNWString("ICityVoiceOrgFallback", VP.GetEffectiveOrgFallbackId(ply))
end

local function RefreshAllPlayersNWPack()
    for _, ply in player.Iterator() do
        VP.RefreshPlayerNWPack(ply)
    end
end

cvars.AddChangeCallback("hg_voicepack_enable", RefreshAllPlayersNWPack, "ICity_VP_Enable")
cvars.AddChangeCallback("hg_voicepack_allow_builtin_tactical", RefreshAllPlayersNWPack, "ICity_VP_Tactical")
cvars.AddChangeCallback("hg_voicepack_override_human_classes", RefreshAllPlayersNWPack, "ICity_VP_Human")

hook.Add("PlayerSpawn", "ICity_VP_RefreshOnSpawn", function(ply)
    timer.Simple(0.05, function()
        if IsValid(ply) then
            VP.RefreshPlayerNWPack(ply)
        end
    end)
end)

net.Receive("hg_voicepack_sync", function(len, ply)
    if not IsValid(ply) or not ply:IsPlayer() then
        return
    end

    if (ply._nextVPSync or 0) > CurTime() then
        return
    end

    ply._nextVPSync = CurTime() + 0.3

    local rawPackId = net.ReadString() or ""
    local rawPitchMode = net.ReadString() or "auto"
    local rawPitch = net.ReadInt(16) or 100
    local rawOrgFallback = net.ReadString() or "auto"

    local packId = VP.SanitizePackId(string.sub(rawPackId, 1, VP.MAX_ID_LEN))
    if packId == "" then
        packId = "default"
    end

    local orgFb = VP.SanitizePackId(string.sub(rawOrgFallback, 1, VP.MAX_ID_LEN))
    if orgFb == "" or orgFb == "default" then
        orgFb = "auto"
    end

    ply._icityRequestedPackId = packId
    ply._icityVoicePitchMode = (rawPitchMode == "custom") and "custom" or "auto"
    ply._icityVoiceCustomPitch = mClamp(math.Round(rawPitch), VP.MIN_PITCH, VP.MAX_PITCH)
    ply._icityOrgFallbackPackId = orgFb

    VP.RefreshPlayerNWPack(ply)
end)

function VP.GetSafeSoundDuration(sndPath)
    if not isstring(sndPath) or sndPath == "" then
        return 1.5
    end

    local lower = string.lower(sndPath)
    local dur = SoundDuration(sndPath) or 0

    if dur <= 0 or string.EndsWith(lower, ".ogg") then
        dur = 2.0
    end

    return mClamp(dur, 0.85, 10.0)
end

function VP.GetVoicePitchForPlayer(ply, pack)
    if pack and pack.LockPitch then
        return 100
    end

    if IsValid(ply) and ply._icityVoicePitchMode == "custom" then
        return mClamp(ply._icityVoiceCustomPitch or 100, VP.MIN_PITCH, VP.MAX_PITCH)
    end

    if pack and VP.CitizenPackIds[pack.Id] then
        return IsValid(ply) and (ply.VoicePitch or 100) or 100
    end

    return (pack and pack.DefaultPitch) or 100
end

local function PickSlotSound(pack, slotId, explicitIdx)
    if not pack or not pack.Slots then
        return nil
    end

    local list = pack.Slots[slotId]
    if not list or #list == 0 then
        return nil
    end

    if isnumber(explicitIdx) and explicitIdx >= 1 and explicitIdx <= #list then
        return list[math.floor(explicitIdx)]
    end

    return list[mRandom(#list)]
end

local function PickFirstAvailable(pack, slotOrder)
    for _, slotId in ipairs(slotOrder) do
        local snd = PickSlotSound(pack, slotId)
        if snd then
            return snd, slotId
        end
    end

    return nil, nil
end

function VP.EmitServerVoice(ply, sndPath, opts)
    if not IsValid(ply) or not isstring(sndPath) or sndPath == "" then
        return false
    end

    opts = opts or {}

    local ent = hg.GetCurrentCharacter(ply)
    if not IsValid(ent) then
        ent = ply
    end

    local muffed = opts.muffed
    if muffed == nil then
        muffed = ply.armors and ply.armors["face"] == "mask2" or false
    end

    local pitchFlag = opts.pitchFlag or nil
    local finalPath = sndPath
    local finalMuffed = muffed
    local finalPitchFlag = pitchFlag

    local prevSkip = ply._icitySkipBraindeadCitizenOverride
    if opts.skipBraindeadCitizen then
        ply._icitySkipBraindeadCitizenOverride = true
    end

    local ok, ovPly, ovPhrase, ovMuffed, ovPitch = pcall(hook.Run, "HG_ReplacePhrase", ply, finalPath, finalMuffed, finalPitchFlag)
    ply._icitySkipBraindeadCitizenOverride = prevSkip

    if ok and ovPly ~= nil then
        if isstring(ovPhrase) and ovPhrase ~= "" then
            finalPath = ovPhrase
        end

        finalMuffed = ovMuffed
        finalPitchFlag = ovPitch
    end

    local pack = VP.GetPack(VP.GetEffectivePackId(ply))
    local numericPitch = opts.numericPitch or VP.GetVoicePitchForPlayer(ply, pack)
    local sndLevel = opts.sndLevel or (finalMuffed and 68 or 78)
    local volume = opts.volume or 1
    local dsp = opts.dsp
    if dsp == nil then
        dsp = finalPitchFlag and 56 or (finalMuffed and 14 or 0)
    end

    if opts.stopPrev ~= false and isstring(ply.lastPhr) and ply.lastPhr ~= "" then
        ent:StopSound(ply.lastPhr)
    end

    ent:EmitSound(finalPath, sndLevel, numericPitch, volume, CHAN_AUTO, 0, dsp)

    if not opts.noPhraseCooldown then
        ply.phrCld = CurTime() + VP.GetSafeSoundDuration(finalPath)
    end

    ply.lastPhr = finalPath

    return true
end

local function PickDefaultCitizenTrauma(ply, kind)
    local fem = ThatPlyIsFemale(ply)
    local gIdx = fem and 2 or 1

    if kind == "pain_heavy" then
        return "vo/npc/" .. (fem and "female" or "male") .. "01/moan0" .. mRandom(1, 5) .. ".wav"
    elseif kind == "pain_mid" then
        local src = hg.DefaultBigPainPhrases and hg.DefaultBigPainPhrases[gIdx]
        if src and #src > 0 then
            local entry = src[mRandom(#src)]
            local num = mRandom(entry[3], entry[4])
            local pad = num < 10 and "0" or ""

            return entry[1] .. pad .. num .. entry[2]
        end

        return "vo/npc/" .. (fem and "female" or "male") .. "01/pain0" .. mRandom(7, 9) .. ".wav"
    elseif kind == "burn" then
        local cnt = fem and 10 or 14

        return "zcitysnd/" .. (fem and "fe" or "") .. "male/burn/death_burn" .. mRandom(1, cnt) .. ".mp3"
    elseif kind == "laugh" then
        local src = fem and hg.DefaultFemaleLaugh or hg.DefaultMaleLaugh
        if src and #src > 0 then
            return src[mRandom(#src)]
        end
    end

    return nil
end

function VP.HandleVoluntaryPhrase(ply)
    local packId = VP.GetEffectivePackId(ply)
    local pack = VP.Packs[packId]
    if not pack then
        return false
    end

    local org = ply.organism or {}
    local brain = org.brain or 0
    local pain = org.pain or 0

    if brain >= 0.1 then
        local snd = PickFirstAvailable(pack, {"mumble", "pain_heavy", "idle"})
        if not snd then
            return false
        end

        return VP.EmitServerVoice(ply, snd, {
            pitchFlag = true,
            skipBraindeadCitizen = true
        })
    end

    local snd = nil
    if pain > 100 then
        snd = PickFirstAvailable(pack, {"pain_heavy", "pain_mid"})
        if not snd then
            snd = PickDefaultCitizenTrauma(ply, "pain_heavy")
        end
    elseif pain > 60 then
        snd = PickFirstAvailable(pack, {"pain_mid", "pain_heavy", "idle"})
        if not snd then
            snd = PickDefaultCitizenTrauma(ply, "pain_mid")
        end
    else
        snd = PickSlotSound(pack, "idle")
    end

    if not snd then
        return false
    end

    return VP.EmitServerVoice(ply, snd, {
        skipBraindeadCitizen = true
    })
end

function VP.HandleContextPhrase(ply, contextName, explicitIdx)
    local packId = VP.GetEffectivePackId(ply)
    local pack = VP.Packs[packId]
    if not pack then
        return false
    end

    local slotId = VP.ContextToSlot[contextName or ""]
    local snd = slotId and PickSlotSound(pack, slotId, explicitIdx) or nil

    if not snd then
        snd = PickSlotSound(pack, "idle")
    end

    if not snd then
        return false
    end

    return VP.EmitServerVoice(ply, snd, {
        skipBraindeadCitizen = true
    })
end

function VP.ResolveTraumaSound(ply, slotId, defaultSound)
    if not IsValid(ply) or not VP.HasActiveCustomPack(ply) then
        return defaultSound, IsValid(ply) and (ply.VoicePitch or 100) or 100
    end

    local pack = VP.Packs[VP.GetEffectivePackId(ply)]
    if not pack then
        return defaultSound, ply.VoicePitch or 100
    end

    local snd = nil
    if slotId == "burn" then
        snd = PickFirstAvailable(pack, {"burn", "pain_heavy", "pain_mid"})
    elseif slotId == "pain_heavy" then
        snd = PickFirstAvailable(pack, {"pain_heavy", "pain_mid"})
    elseif slotId == "pain_mid" then
        snd = PickFirstAvailable(pack, {"pain_mid", "pain_heavy"})
    elseif slotId == "laugh" then
        snd = PickSlotSound(pack, "laugh")
    end

    if snd then
        return snd, VP.GetVoicePitchForPlayer(ply, pack)
    end

    -- Preserve PvP audio cues when a pack ships zero trauma sounds
    return defaultSound, ply.VoicePitch or 100
end

function VP.PlayTacticalCallout(ply, slotId)
    if not IsValid(ply) or not ply:Alive() then
        return false
    end

    if ply.organism and (ply.organism.otrub or (ply.organism.brain or 0) >= 0.1) then
        return false
    end

    if (ply.phrCld or 0) > CurTime() then
        return false
    end

    if not VP.HasActiveCustomPack(ply) then
        return false
    end

    local pack = VP.Packs[VP.GetEffectivePackId(ply)]
    local snd = PickSlotSound(pack, slotId)
    if not snd then
        return false
    end

    return VP.EmitServerVoice(ply, snd, {
        sndLevel = 82,
        skipBraindeadCitizen = true
    })
end

function VP.ScheduleGrenadeCallout(ply)
    if not IsValid(ply) or not ply:IsPlayer() then
        return
    end

    timer.Simple(0.1, function()
        if IsValid(ply) then
            VP.PlayTacticalCallout(ply, "grenade_throw")
        end
    end)
end

local function AreRealTeammates(witness, victim)
    if not IsValid(witness) or not IsValid(victim) or witness == victim then
        return false
    end

    if witness.PlayerClassName and victim.PlayerClassName and witness.PlayerClassName == victim.PlayerClassName and witness.PlayerClassName ~= "default" then
        return true
    end

    local curRound = CurrentRound and CurrentRound() or nil
    if curRound and curRound.Teams and not curRound.isFFA then
        local rname = curRound.name or ""
        if rname ~= "hmcd" and rname ~= "dm" then
            if witness:Team() == victim:Team() then
                return true
            end
        end
    end

    return false
end

hook.Add("HarmDone", "ICity_VP_KillAndMate", function(attacker, victim, amt)
    if not IsValid(victim) or not victim:IsPlayer() then
        return
    end

    if amt < 0.8 then
        return
    end

    if IsValid(attacker) and attacker:IsPlayer() and attacker ~= victim and VP.HasActiveCustomPack(attacker) then
        timer.Simple(0.5, function()
            if IsValid(attacker) and IsValid(victim) and not victim:Alive() then
                VP.PlayTacticalCallout(attacker, "kill")
            end
        end)
    end

    timer.Simple(0.2, function()
        if not IsValid(victim) or victim:Alive() then
            return
        end

        local vicPos = victim:GetPos()
        for _, ply in player.Iterator() do
            if not IsValid(ply) or not ply:Alive() or ply == victim then continue end
            if not VP.HasActiveCustomPack(ply) then continue end
            if not AreRealTeammates(ply, victim) then continue end
            if ply:GetPos():Distance(vicPos) > 1000 then continue end

            local tr = util.TraceLine({
                start = ply:EyePos(),
                endpos = vicPos + Vector(0, 0, 50),
                filter = ply,
                mask = MASK_OPAQUE
            })

            if not tr.Hit or tr.Entity == victim then
                timer.Simple(math.Rand(0.4, 1.6), function()
                    if IsValid(ply) and ply:Alive() then
                        VP.PlayTacticalCallout(ply, "teammate_death")
                    end
                end)
            end
        end
    end)
end)

hook.Add("HGReloading", "ICity_VP_Reload", function(wep)
    if not IsValid(wep) then
        return
    end

    local ply = wep:GetOwner()
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then
        return
    end

    if ply.organism and ply.organism.otrub then
        return
    end

    if not VP.HasActiveCustomPack(ply) then
        return
    end

    ply._vpReloadCD = ply._vpReloadCD or 0
    if ply._vpReloadCD > CurTime() then
        return
    end

    if mRandom(1, 100) <= 25 then
        if VP.PlayTacticalCallout(ply, "reload") then
            ply._vpReloadCD = CurTime() + 3
        end
    end
end)
