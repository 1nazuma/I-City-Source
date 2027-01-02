-- 
util.AddNetworkString("Get_Appearance")
util.AddNetworkString("OnlyGet_Appearance")
util.AddNetworkString("ICity_CustomModels_Sync")
hg.Appearance = hg.Appearance or {}
local APmodule = hg.Appearance

hg.PointShop = hg.PointShop or {}
local PSmodule = hg.PointShop

local function CheckAttachments(ply,tbl)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    --print(ply:PS_HasItem(uid))
    if hg.Appearance.GetAccessToAll(ply) then return tbl end
    for i = 1, #tbl.AAttachments do
        local uid = tbl.AAttachments[i]
        if PSmodule.Items[uid] and (not ply:PS_HasItem(uid) and ply:IsPlayer()) then
            tbl.AAttachments[i] = ""
            ply:ChatPrint(uid .. " - not bought, removed")
        end

        if hg.Accessories[uid] and hg.Accessories[uid].disallowinappearance then
            tbl.AAttachments[i] = ""
            if ply.ChatPrint then ply:ChatPrint(uid .. " - is disallowed in default appearance, removed") end
        end
    end

    local tMdl = APmodule.PlayerModels[1][tbl.AModel] or APmodule.PlayerModels[2][tbl.AModel] or tbl.AModel
    tbl.ABodygroups = tbl.ABodygroups or {}
    for k,v in pairs(tbl.ABodygroups) do
        if not hg.Appearance.Bodygroups[k] then continue end
        if not hg.Appearance.Bodygroups[k][tMdl.sex and 2 or 1] then continue end
        local bodygroup = hg.Appearance.Bodygroups[k][tMdl.sex and 2 or 1][v]

        if not bodygroup then continue end

        local uid = bodygroup["ID"]
        --print(bodygroup[2],uid,PSmodule.Items[uid],ply:PS_HasItem(uid))
        if bodygroup[2] and uid and PSmodule.Items[uid] and (not ply:PS_HasItem(uid) and ply:IsPlayer()) then
            tbl.ABodygroups[k] = nil
            ply:ChatPrint(v .. " - not bought, removed")
        end
    end

    return tbl
end

local function ApplyCustomBodygroupsString(ent, bgStr)
    if not IsValid(ent) then return end
    local bodygroups = ent:GetBodyGroups() or {}
    local str = isstring(bgStr) and bgStr or ""

    for _, bg in ipairs(bodygroups) do
        local idx = bg.id
        local ch = tonumber(string.sub(str, idx + 1, idx + 1)) or 0
        local maxVal = math.max(0, (bg.num or 1) - 1)
        ent:SetBodygroup(idx, math.Clamp(math.floor(ch), 0, maxVal))
    end
end

local function ComputeCustomSexOverride(tbl)
    local sx = math.floor(tonumber(tbl.ACustomSex) or 0)
    if sx == 1 or sx == 2 then
        return sx
    end

    return 0
end

local function ForceApplyAppearance(ply, tbl, noModelChange)
    local useCustom = tbl.AUseCustomModel == true
        and isstring(tbl.ACustomModel) and tbl.ACustomModel ~= ""
        and APmodule.IsAllowedCustomModel and APmodule.IsAllowedCustomModel(tbl.ACustomModel)
        and APmodule.CanUseCustomModelNow and APmodule.CanUseCustomModelNow(ply, false)

    local clr = tbl.AColor or Color(255, 255, 255)
    local pVec = Vector((clr.r or 255) / 255, (clr.g or 255) / 255, (clr.b or 255) / 255)

    if useCustom then
        if tbl.ACustomModel ~= ply:GetModel() and not noModelChange then
            util.PrecacheModel(tbl.ACustomModel)
            ply:SetModel(tbl.ACustomModel)
        end

        if ply.SetPlayerColor then
            ply:SetPlayerColor(pVec)
        end
        ply:SetNWVector("PlayerColor", pVec)
        ply:SetSubMaterial()

        local maxSkin = math.max(0, (ply:SkinCount() or 1) - 1)
        ply:SetSkin(math.Clamp(math.floor(tonumber(tbl.ACustomSkin) or 0), 0, maxSkin))
        ApplyCustomBodygroupsString(ply, tbl.ACustomBodygroups)

        ply:SetNWString("PlayerName", tbl.AName)
        ply:SetNWBool("ICityCustomModel", true)
        ply:SetNWInt("ICitySexOverride", ComputeCustomSexOverride(tbl))
        ply.CahceModel = nil
        ply._icitySexCacheKey = nil

        if tbl.ACustomAccessories then
            ply:SetNetVar("Accessories", tbl.AAttachments)
        else
            ply:SetNetVar("Accessories", "none")
        end

        ply.CurAppearance = {}
        table.CopyFromTo(tbl, ply.CurAppearance)

        if hg.VoicePacks and hg.VoicePacks.RefreshPlayerNWPack then
            hg.VoicePacks.RefreshPlayerNWPack(ply)
        end

        return
    end

    ply:SetNWBool("ICityCustomModel", false)
    ply:SetNWInt("ICitySexOverride", 0)
    ply.CahceModel = nil
    ply._icitySexCacheKey = nil

    local tMdl = APmodule.PlayerModels[1][tbl.AModel] or APmodule.PlayerModels[2][tbl.AModel] or tbl.AModel
    local mdl = istable(tMdl) and tMdl.mdl or tMdl
    if mdl ~= ply:GetModel() and not noModelChange then
        ply:SetModel(mdl)
    end

    if ply.SetPlayerColor then
        ply:SetPlayerColor(pVec)
    end
    ply:SetNWVector( "PlayerColor", pVec )

    ply:SetSubMaterial()

    local mats = ply:GetMaterials()
    --PrintTable(mats)
    if istable(tMdl) then
        local clothesTbl = istable(tbl.AClothes) and tbl.AClothes or {}
        for k, v in pairs(tMdl.submatSlots) do
            --print(k)
            local slot = 1
            for i = 1, #mats do
                --print(mats[i], v,mats[i] == v, i)
                if mats[i] == v then slot = i-1 break end
            end
            ply:SetSubMaterial(slot, hg.Appearance.Clothes[tMdl.sex and 2 or 1][clothesTbl[k]] or hg.Appearance.Clothes[tMdl.sex and 2 or 1]["normal"] )
            ply:SetNWString("Colthes" .. k, clothesTbl[k] or "normal")
            --print("true")
        end
    end
    for i = 1, #mats do
        if hg.Appearance.FacemapsSlots[mats[i]] and hg.Appearance.FacemapsSlots[mats[i]][tbl.AFacemap] then
            ply:SetSubMaterial(i - 1, hg.Appearance.FacemapsSlots[mats[i]][tbl.AFacemap])
        end
    end

    ply:SetNWString("PlayerName", tbl.AName)
    ply:SetBodyGroups( "00000000000000000000" )

    local bodygroups = ply:GetBodyGroups()
    tbl.ABodygroups = tbl.ABodygroups or {}
    for k, v in ipairs(bodygroups) do
        if not v.name then continue end
        if not tbl.ABodygroups[v.name] then continue end
        if not hg.Appearance.Bodygroups[v.name] then continue end
        for i = 0, #v.submodels do
            local b = v.submodels[i]
            if not hg.Appearance.Bodygroups[v.name][tMdl.sex and 2 or 1][tbl.ABodygroups[v.name]] then continue end
            if hg.Appearance.Bodygroups[v.name][tMdl.sex and 2 or 1][tbl.ABodygroups[v.name]][1] ~= b then continue end
            ply:SetBodygroup(k-1,i)
        end
    end

    ply:SetNetVar("Accessories", tbl.AAttachments)

    ply.CurAppearance = {}
    table.CopyFromTo(tbl, ply.CurAppearance)

    if hg.VoicePacks and hg.VoicePacks.RefreshPlayerNWPack then
        hg.VoicePacks.RefreshPlayerNWPack(ply)
    end
end

function APmodule.ReapplyCustomModelOnly(ply)
    if not IsValid(ply) or not ply:IsPlayer() or not ply.CurAppearance then
        return false
    end

    local tbl = ply.CurAppearance
    if not tbl.AUseCustomModel or not isstring(tbl.ACustomModel) or tbl.ACustomModel == "" then
        return false
    end

    if not (APmodule.IsAllowedCustomModel and APmodule.IsAllowedCustomModel(tbl.ACustomModel)) then
        return false
    end

    if not (APmodule.CanUseCustomModelNow and APmodule.CanUseCustomModelNow(ply, true)) then
        return false
    end

    if tbl.ACustomModel ~= ply:GetModel() then
        util.PrecacheModel(tbl.ACustomModel)
        ply:SetModel(tbl.ACustomModel)
    end

    ply:SetSubMaterial()
    local maxSkin = math.max(0, (ply:SkinCount() or 1) - 1)
    ply:SetSkin(math.Clamp(math.floor(tonumber(tbl.ACustomSkin) or 0), 0, maxSkin))
    ApplyCustomBodygroupsString(ply, tbl.ACustomBodygroups)
    ply:SetNWBool("ICityCustomModel", true)
    ply:SetNWInt("ICitySexOverride", ComputeCustomSexOverride(tbl))
    ply.CahceModel = nil
    ply._icitySexCacheKey = nil

    if tbl.ACustomAccessories then
        ply:SetNetVar("Accessories", tbl.AAttachments)
    else
        ply:SetNetVar("Accessories", "none")
    end

    return true
end


local function WearAppearance(ply,tbl)
    local checked = CheckAttachments(ply,tbl)
    ForceApplyAppearance(ply,checked)
end

APmodule.ForceApplyAppearance = ForceApplyAppearance

local tWaitResponse = {}

function ApplyAppearance(Client,tAppearance,bRandom,bResponeIsValid,bUseCahsed)
    if not IsValid(Client) then return end
    if bRandom or (Client.IsBot and Client:IsBot()) or (Client.IsRagdoll and Client:IsRagdoll()) then
        tAppearance = APmodule.GetRandomAppearance()
        WearAppearance(Client,tAppearance)
        return
    end
    if bUseCahsed then
        tAppearance = APmodule.GetRandomAppearance()
        tAppearance = Client.CachedAppearance or tAppearance
        --Client:ChatPrint(tAppearance.AModel)
        if not APmodule.AppearanceValidater(tAppearance) then tAppearance = APmodule.GetRandomAppearance() end
        net.Start("OnlyGet_Appearance")
        net.Send(Client)
        WearAppearance(Client,tAppearance)
        return
    end

    if not bResponeIsValid then
        tWaitResponse[Client] = CurTime() + 3
        net.Start("Get_Appearance")
        net.Send(Client)
    return end
    if not tWaitResponse[Client] then return end
    if tWaitResponse[Client] > CurTime() then
        ApplyAppearance(Client,nil,true)
    return end

    if not tAppearance then ApplyAppearance(Client,nil,true) return end
    if not APmodule.AppearanceValidater(tAppearance) then ApplyAppearance(Client,nil,true) return end

    WearAppearance(Client,tAppearance)
end

net.Receive("Get_Appearance", function(len, client)
    if not IsValid(client) or (client._nextGetAppNet or 0) > CurTime() then return end
    client._nextGetAppNet = CurTime() + 0.5

    local tAppearance = net.ReadTable()
    local bRandom = net.ReadBool()
    if not APmodule.AppearanceValidater(tAppearance) then bRandom = true end

    ApplyAppearance(client, tAppearance, table.IsEmpty(tAppearance) and true or bRandom, true)
end)

net.Receive("OnlyGet_Appearance", function(len, client)
    if not IsValid(client) or (client._nextOnlyGetAppNet or 0) > CurTime() then return end
    client._nextOnlyGetAppNet = CurTime() + 0.5

    local tAppearance = net.ReadTable()
    local bRandom = not tAppearance or table.IsEmpty(tAppearance)
    client.CachedAppearance = bRandom and APmodule.GetRandomAppearance() or tAppearance
end)

APmodule.ApplyAppearance = ApplyAppearance

-- Ragdoll apply
function ApplyAppearanceRagdoll(ent, ply)
    local Appearance = ply.CurAppearance
    if not Appearance then return end
    ent:SetNWString("PlayerName", ply:GetNWString("PlayerName", Appearance.AName))
    ent:SetNetVar("Accessories", ply:GetNetVar("Accessories",""))

    if ply.GetNWBool then
        ent:SetNWBool("ICityCustomModel", ply:GetNWBool("ICityCustomModel", false))
    end
    if ply.GetNWInt then
        ent:SetNWInt("ICitySexOverride", ply:GetNWInt("ICitySexOverride", 0))
    end
    ent.CahceModel = nil
    ent._icitySexCacheKey = nil

    if IsValid(ply) and ply.GetSkin and ent.SetSkin then
        ent:SetSkin(ply:GetSkin() or 0)
    end
    if IsValid(ply) and ply.GetBodyGroups and ent.SetBodygroup then
        for _, bg in ipairs(ply:GetBodyGroups() or {}) do
            ent:SetBodygroup(bg.id, ply:GetBodygroup(bg.id))
        end
    end

    local tMdl = APmodule.PlayerModels[1][ent:GetModel()] or APmodule.PlayerModels[2][ent:GetModel()] or ent:GetModel()
    if istable(tMdl) then
        for k,v in pairs(tMdl.submatSlots) do
            ent:SetNWString("Colthes" .. k,ply:GetNWString("Colthes" .. k,"normal"))
        end
    end
end

-- Sandbox applyApperance 
if engine.ActiveGamemode() == "sandbox" then
    hook.Add("PlayerSpawn","SetAppearance",function(ply)
        if OverrideSpawn then return end
        timer.Simple(0, function()
            if not IsValid(ply) then return end
            ApplyAppearance(ply, nil, nil, nil, true)
        end)
    end)
end

local CUSTOM_MODELS_CHUNK_SIZE = 58000
local cachedCustomModelsCompressed = nil

local function GetCompressedCustomModelsPayload()
    if cachedCustomModelsCompressed ~= nil then
        return cachedCustomModelsCompressed
    end

    local models = APmodule.GetValidCustomModels and APmodule.GetValidCustomModels() or {}
    local compact = {}
    for i = 1, #models do
        local entry = models[i]
        compact[i] = {
            n = entry.Name,
            m = entry.Model,
        }
    end

    local json = util.TableToJSON(compact)
    if not isstring(json) or json == "" then
        return nil
    end

    local compressed = util.Compress(json)
    if not isstring(compressed) or compressed == "" then
        return nil
    end

    cachedCustomModelsCompressed = compressed
    return compressed
end

local function SendCustomModelsList(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local payload = GetCompressedCustomModelsPayload()
    if not payload then return end

    local totalLen = #payload
    local chunkTotal = math.max(1, math.ceil(totalLen / CUSTOM_MODELS_CHUNK_SIZE))
    if chunkTotal > 255 then return end

    for idx = 1, chunkTotal do
        local s = (idx - 1) * CUSTOM_MODELS_CHUNK_SIZE + 1
        local e = math.min(totalLen, idx * CUSTOM_MODELS_CHUNK_SIZE)
        local chunk = string.sub(payload, s, e)
        local chunkLen = #chunk

        net.Start("ICity_CustomModels_Sync")
        net.WriteUInt(idx, 8)
        net.WriteUInt(chunkTotal, 8)
        net.WriteUInt(chunkLen, 16)
        net.WriteData(chunk, chunkLen)
        net.Send(ply)
    end
end

net.Receive("ICity_CustomModels_Sync", function(_, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    local now = CurTime()
    if (ply._nextCustomModelSyncReq or 0) > now then return end
    ply._nextCustomModelSyncReq = now + 2

    SendCustomModelsList(ply)
end)

hook.Add("PlayerInitialSpawn", "ICity_CustomModels_InitialSync", function(ply)
    timer.Simple(2, function()
        if IsValid(ply) then
            SendCustomModelsList(ply)
        end
    end)
end)