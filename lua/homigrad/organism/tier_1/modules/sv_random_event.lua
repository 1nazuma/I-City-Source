--local Organism = hg.organism
hg.organism.module.random_events = {}
local module = hg.organism.module.random_events
module[1] = function(org)
    org.timeToRandom = CurTime() + math.random(120, 320)
    org.pendingPunches = nil
    org.shakeUntil = 0
    org.shakeMag = 0
end

local RandomEvents = {
    ["Sneeze"] = function(owner, org)
        local snd = ThatPlyIsFemale(owner) and "zcitysnd/female/sneez_" .. math.random(1, 4) .. ".mp3" or "zcitysnd/male/sneez_" .. math.random(1, 4) .. ".mp3"
        if hg.VoicePacks and hg.VoicePacks.ResolveOrganismSound then
            snd = hg.VoicePacks.ResolveOrganismSound(owner, owner, "sneeze", snd)
        end
        owner:EmitSound(snd, nil, 100)

        if org then
            org.pendingPunches = {
                {At = CurTime() + 0.5, Ang = Angle(-2, 0, 0)},
                {At = CurTime() + 0.8, Ang = Angle(5, 0, 0)}
            }
        end
    end,
    ["Hungry"] = function(owner, org)
        owner:EmitSound("zcitysnd/uni/hungry_" .. math.random(1, 6) .. ".mp3", nil, 100)
    end,
    ["Burp"] = function(owner, org)
        owner:EmitSound("snd_jack_hmcd_burp.wav", nil, 100)

        if org then
            org.shakeUntil = CurTime() + 0.5
            org.shakeMag = 0.3
        end
    end,
    ["Fart"] = function(owner, org)
        owner:EmitSound("snd_jack_hmcd_fart.wav")

        if org then
            org.shakeUntil = CurTime() + 0.5
            org.shakeMag = 0.1
        end
    end,
    ["Cough"] = function(owner, org)
        local snd = ThatPlyIsFemale(owner) and "zcitysnd/female/cough_" .. math.random(1, 6) .. ".mp3" or "zcitysnd/male/cough_" .. math.random(1, 6) .. ".mp3"
        if hg.VoicePacks and hg.VoicePacks.ResolveOrganismSound then
            snd = hg.VoicePacks.ResolveOrganismSound(owner, owner, "cough", snd)
        end
        owner:EmitSound(snd, 75, 100, 1)

        if org then
            org.pendingPunches = {
                {At = CurTime() + 0.3, Ang = Angle(3, 0, 0)},
                {At = CurTime() + 0.6, Ang = Angle(2, 0, 0)}
            }
        end
    end,
}

function module.TriggerRandomEvent(owner, eventName)
    if RandomEvents[eventName] then
        if owner:IsRagdoll() then return end
        RandomEvents[eventName](owner, owner.organism)
    end
end

module[2] = function(owner, org, timeValue)
    if org.alive == false then return end

    if IsValid(owner) and owner:IsPlayer() and owner:Alive() then
        local now = CurTime()

        if org.pendingPunches then
            while org.pendingPunches[1] and now >= org.pendingPunches[1].At do
                owner:ViewPunch(org.pendingPunches[1].Ang)
                table.remove(org.pendingPunches, 1)
            end

            if #org.pendingPunches == 0 then
                org.pendingPunches = nil
            end
        end

        if (org.shakeUntil or 0) > now then
            owner:ViewPunch(AngleRand(-org.shakeMag, org.shakeMag))
        end
    end

    if org.timeToRandom < CurTime() and owner:IsPlayer() and owner:Alive() then
		if owner:GetPlayerClass() and owner:GetPlayerClass().CanEmitRNDSound ~= nil and not owner:GetPlayerClass().CanEmitRNDSound then
			return
		end

        if not org.otrub then
            table.Random(RandomEvents)(owner,org)
        end

        org.timeToRandom = CurTime() + math.random(120,320)
    end
end

hook.Add("Org Think", "VirusRandomEvents", function(owner, org, timeValue)
    if not owner:IsPlayer() or not owner:Alive() then return end
    if owner:IsPlayer() and owner.Virus and owner.Virus.Infected and (owner.Virus.Stage == 1 or owner.Virus.Stage == 2) then
        if not owner.NextVirusRandomEventTime or CurTime() >= owner.NextVirusRandomEventTime then
            local event = math.random(1, 2) == 1 and "Cough" or "Sneeze"
            module.TriggerRandomEvent(owner, event)
            owner.NextVirusRandomEventTime = CurTime() + math.random(10, 15)
        end
    end
end)

hook.Add("Org Think", "TemperatureSounds", function(owner, org, timeValue) -- добавил звуки при низкой температуре Ж))
    if not owner:IsPlayer() or not owner:Alive() or org.otrub then return end
    if owner:IsPlayer() and org.temperature > 24 and org.temperature < 35 then
        if not owner.ColdRandomEventTime or CurTime() >= owner.ColdRandomEventTime then
            local event = math.random(1, 2) == 1 and "Cough" or "Sneeze"
            module.TriggerRandomEvent(owner, event)
            owner.ColdRandomEventTime = CurTime() + math.random(math.Remap(org.temperature, 35, 24, 60, 15), math.Remap(org.temperature, 35, 24, 120, 30))
        end
    end
end)
