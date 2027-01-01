-- Native integration of Z-City new equipment / armor system fixes
-- (without global aaa_hook_guard / aaa_include_guard overrides)

-- Prevent standalone Workshop patch from double-running if mounted alongside I-City-Source
_G.ZC_EARLY_FONTS_LOADED = true
_G.ZC_ARMOR_RELOAD_LOADED = true
_G.ZC_WORN_FIX_LOADED = true
_G.ZC_SLOT_CONFLICT_FIX_LOADED = true
_G.ZC_EXFIL_SHIELD_RING_LOADED = true
_G.ZC_NVG_RING_FIX_LOADED = true
_G.ZC_EQUIPWINDOW_TAKEOVER = true
_G.ZC_HEADCRAB_FIX_LOADED = true
_G.ZC_UNWEAR_FIX_LOADED = true
_G.ZC_HIDEARMOR_FIX_LOADED = true
_G.ZC_NEWEQUIP_DROP_ANIM = true
_G.ZC_LEAN_SOUND_FIX_LOADED = true
_G.ZC_WEIGHT_FIX_LOADED = true
_G.ZC_LPLY_GUARD_LOADED = true

hg = hg or {}

local function EqL(key, fallback)
    if hg.Lang and hg.Lang.Exists and hg.Lang.Exists(key) then
        return hg.Lang.Get(key)
    end
    return fallback or key
end

local SLOT_BACKPACK = ZC_CLOTHES_SLOT_BACKPACK or 3
local SLOT_HEAD     = ZC_ARMOR_SLOT_HEAD or 4
local SLOT_FACE     = ZC_ARMOR_SLOT_FACE or 5
local SLOT_EYES     = ZC_ARMOR_SLOT_EYES or 6
local SLOT_EARS     = ZC_ARMOR_SLOT_EARS or 7
local SLOT_TORSO    = ZC_ARMOR_SLOT_TORSO or 8
local SLOT_BELLY    = ZC_ARMOR_SLOT_BELLY or 13

-- ============================================================================
-- 1. Armor Hitbox Hot-Reload (zc_reload_armor)
-- ============================================================================
local ARMOR_PATH = "homigrad/equipment_system/entities/"

local function SanitizeArmorFileName(name)
    if not isstring(name) or name == "" then return nil end
    local trimmed = string.Trim(name)
    if string.find(trimmed, "..", 1, true) or string.find(trimmed, "/", 1, true) or string.find(trimmed, "\\", 1, true) then
        return nil
    end
    trimmed = string.GetFileFromFilename(trimmed)
    if not trimmed or trimmed == "" then return nil end
    if not string.EndsWith(trimmed, ".lua") then
        trimmed = trimmed .. ".lua"
    end
    return trimmed
end

local function ReloadArmorFiles(only)
    local prev = load_from_armor_file
    load_from_armor_file = true

    local files = file.Find(ARMOR_PATH .. "*.lua", "LUA") or {}
    for _, name in ipairs(files) do
        if (not only) or name == only then
            local ok, err = pcall(include, ARMOR_PATH .. name)
            if not ok then
                ErrorNoHalt("[zc_reload_armor] " .. tostring(name) .. ": " .. tostring(err) .. "\n")
            end
        end
    end

    load_from_armor_file = prev

    if CLIENT and hg.NVG and isfunction(hg.NVG.InstallEntityHooks) then
        hg.NVG.InstallEntityHooks()
    end
end

if SERVER then
    util.AddNetworkString("ZC_ReloadArmor")

    net.Receive("ZC_ReloadArmor", function(_, ply)
        if not IsValid(ply) or (not game.SinglePlayer() and not ply:IsAdmin()) then return end
        if (ply._nextReloadArmorNet or 0) > CurTime() then return end
        ply._nextReloadArmorNet = CurTime() + 1

        local only = SanitizeArmorFileName(net.ReadString())
        ReloadArmorFiles(only)

        net.Start("ZC_ReloadArmor")
            net.WriteString(only or "")
        net.Broadcast()
    end)
else
    net.Receive("ZC_ReloadArmor", function()
        ReloadArmorFiles(SanitizeArmorFileName(net.ReadString()))
    end)
end

concommand.Add("zc_reload_armor", function(ply, cmd, args)
    local only = SanitizeArmorFileName(args and args[1])

    if CLIENT then
        ReloadArmorFiles(only)
        if IsValid(LocalPlayer()) then
            net.Start("ZC_ReloadArmor")
                net.WriteString(only or "")
            net.SendToServer()
        end
        return
    end

    if IsValid(ply) and not game.SinglePlayer() and not ply:IsAdmin() then return end
    ReloadArmorFiles(only)
    net.Start("ZC_ReloadArmor")
        net.WriteString(only or "")
    net.Broadcast()
end)

-- ============================================================================
-- 2. Cross-System Slot Conflict Auto-Swap (old hg.armor <-> new zc_equipment)
-- ============================================================================
local NEW_TO_OLD = {
    [SLOT_BACKPACK] = { "back" },
    [SLOT_HEAD]     = { "head" },
    [SLOT_FACE]     = { "face" },
    [SLOT_EYES]     = { "face" },
    [SLOT_EARS]     = { "ears" },
    [SLOT_TORSO]    = { "torso" },
    [SLOT_BELLY]    = { "torso" },
}

local OLD_TO_NEW = {
    back  = { SLOT_BACKPACK },
    head  = { SLOT_HEAD },
    face  = { SLOT_FACE, SLOT_EYES },
    ears  = { SLOT_EARS },
    torso = { SLOT_TORSO, SLOT_BELLY },
}

if SERVER then
    local function FindOldArmorPlacement(equipment)
        if not istable(hg.armor) or not isstring(equipment) then return nil, nil end
        local name = string.Replace(equipment, "ent_armor_", "")
        for placement, tbl in pairs(hg.armor) do
            if istable(tbl) and tbl[name] then
                return placement, name
            end
        end
        return nil, nil
    end

    local function DropOldArmorSlot(ply, placement)
        if not isfunction(hg.DropArmor) then return true end
        local armors = ply.armors
        if not istable(armors) then
            armors = ply:GetNetVar("Armor", {})
            ply.armors = armors
        end
        if not istable(armors) then return true end

        local name = armors[placement]
        if not name or name == "__zc_new_nvg__" then return true end

        ply.DropCD = nil
        local ok, dropped = pcall(hg.DropArmor, ply, name)
        if not ok then
            ErrorNoHalt("[equipment] DropArmor error: " .. tostring(dropped) .. "\n")
            return false
        end
        return dropped ~= false
    end

    local function UnwearNewEquipSlot(ply, slot)
        if not ply.GetEquipmentBySlot then return true end
        local ent = ply:GetEquipmentBySlot(slot)
        if not IsValid(ent) then return true end
        if not isfunction(ent.Unwear) then return true end

        local ok, err = pcall(ent.Unwear, ent, ply)
        if not ok then
            ErrorNoHalt("[equipment] Unwear error: " .. tostring(err) .. "\n")
            return false
        end
        return true
    end

    function hg.DropConflictingOldArmorForNewEquip(equipEnt, ply)
        if not IsValid(equipEnt) or not IsValid(ply) or not ply:IsPlayer() then return true end
        local slots = equipEnt.SlotOccupation
        if not istable(slots) then return true end

        local armors = ply.armors
        if not istable(armors) then armors = ply:GetNetVar("Armor", {}) end
        if not istable(armors) then return true end

    local targetOldSet = {}
    for slot in pairs(slots) do
        local placements = isnumber(slot) and NEW_TO_OLD[slot]
        if placements then
            for i = 1, #placements do
                targetOldSet[placements[i]] = true
            end
        end
    end

    if not next(targetOldSet) then return true end

    -- 新 NVG 只占用 EYES 槽。旧系统把夜视仪和面罩一起放在 "face" 槽里，
    -- 所以这里不能因为 NVG 占用 EYES 就把旧 face 槽里的普通面罩(mask1/2/3)
    -- 全部挤掉。只有旧系统夜视仪(nightvision1，带 NVGRender)才是真正冲突。
    -- 如果装备本身还显式占用 FACE(例如新面罩/封闭头盔)，仍按原逻辑全部清理。
    local eyesOnlyConflictsOldFaceNVG = slots[SLOT_EYES] == true and slots[SLOT_FACE] ~= true

    local toDrop = {}
    local seen = {}
    for plc, oldName in pairs(armors) do
        if not isstring(oldName) or oldName == "__zc_new_nvg__" then continue end
        local conflict = targetOldSet[plc] == true

        if conflict and plc == "face" and eyesOnlyConflictsOldFaceNVG then
            local faceData = hg.armor and hg.armor.face and hg.armor.face[oldName]
            conflict = istable(faceData) and faceData.NVGRender ~= nil
        end

        if not conflict and hg.armor and hg.armor[plc] and hg.armor[plc][oldName] then
                local restr = hg.armor[plc][oldName].restricted
                if istable(restr) then
                    for i = 1, #restr do
                        if targetOldSet[restr[i]] then
                            conflict = true
                            break
                        end
                    end
                end
            end

            if conflict and not seen[plc] then
                seen[plc] = true
                toDrop[#toDrop + 1] = plc
            end
        end

        for i = 1, #toDrop do
            if not DropOldArmorSlot(ply, toDrop[i]) then
                ply:ChatPrint(EqL("armor.err.cannot_swap_old", "[Armor] Cannot remove the old-system gear on the same slot."))
                return false
            end
        end

        return true
    end

    hook.Add("CanEquipArmor", "ZC_CrossSystemSwapOld", function(ply, equipment)
        if not IsValid(ply) or not isstring(equipment) or not istable(hg.armor) then return end
        local placement, name = FindOldArmorPlacement(equipment)
        if not placement then return end

        local targetPlacements = { [placement] = true }
        local itemData = hg.armor[placement] and hg.armor[placement][name]
        if itemData and istable(itemData.restricted) then
            for i = 1, #itemData.restricted do
                targetPlacements[itemData.restricted[i]] = true
            end
        end

        local newSlotsSeen = {}
        for plc in pairs(targetPlacements) do
            local slots = OLD_TO_NEW[plc]
            if slots then
                for i = 1, #slots do
                    local s = slots[i]
                    if not newSlotsSeen[s] then
                        newSlotsSeen[s] = true
                        if not UnwearNewEquipSlot(ply, s) then
                            ply:ChatPrint(EqL("armor.err.cannot_swap_new", "[Armor] Cannot remove the new-system gear on the same slot."))
                            return false
                        end
                    end
                end
            end
        end
    end)
end

-- ============================================================================
-- 3. Face Shield Toggle (EXFIL / FAST / Altyn / Maska)
-- ============================================================================
local function IsNewFaceShield(ent)
    return IsValid(ent) and isfunction(ent.ToggleShield)
end

function hg.GetEquippedNewFaceShield(ply)
    if not IsValid(ply) or not ply.GetNetVar then return nil end
    local list = ply:GetNetVar("zc_equipment", {})
    if not istable(list) then return nil end

    for i = 1, #list do
        local ent = Entity(list[i])
        if IsNewFaceShield(ent) then
            return ent
        end
    end
    return nil
end

if SERVER then
    util.AddNetworkString("ZC_ToggleExfilShield")

    function hg.ToggleNewFaceShield(ply)
        if not IsValid(ply) or not ply:Alive() then return false end
        if ply.organism and ply.organism.otrub then return false end

        local shield = hg.GetEquippedNewFaceShield(ply)
        if not IsValid(shield) then return false end

        local ok, err = pcall(shield.ToggleShield, shield, ply)
        if not ok then
            ErrorNoHalt("[equipment] ToggleShield error: " .. tostring(err) .. "\n")
            return false
        end
        return true
    end

    net.Receive("ZC_ToggleExfilShield", function(_, ply)
        if not IsValid(ply) or (ply._nextFaceShieldCD or 0) > CurTime() then return end
        ply._nextFaceShieldCD = CurTime() + 0.35
        hg.ToggleNewFaceShield(ply)
    end)

    concommand.Add("hg_toggle_faceshield", function(ply)
        if not IsValid(ply) or (ply._nextFaceShieldCD or 0) > CurTime() then return end
        ply._nextFaceShieldCD = CurTime() + 0.35
        hg.ToggleNewFaceShield(ply)
    end)
else
    concommand.Add("hg_toggle_faceshield", function()
        net.Start("ZC_ToggleExfilShield")
        net.SendToServer()
    end)

    hook.Add("radialOptions", "9NVG_ExfilShield", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        if ply.organism and ply.organism.otrub then return end
        if not istable(hg.radialOptions) then return end

        local shield = hg.GetEquippedNewFaceShield(ply)
        if not IsValid(shield) then return end

        local lowered = isfunction(shield.IsLowered) and shield:IsLowered() and true or false
        local label = lowered and EqL("radial.raise_faceshield", "Raise Face Shield") or EqL("radial.lower_faceshield", "Lower Face Shield")

        hg.radialOptions[#hg.radialOptions + 1] = {
            function()
                net.Start("ZC_ToggleExfilShield")
                net.SendToServer()
            end,
            label,
        }
    end)
end

-- ============================================================================
-- 4. New NVG / Thermal System (Brightness, IR Light, Clean Reset, Non-Destructive Sentinel)
-- ============================================================================
local NVG_BRIGHTNESS_CLASSES = {
    ent_new_armor_nvg_gpnvg18_blk = true,
    ent_new_armor_nvg_gpnvg18_tan = true,
    ent_new_armor_nvg_pvs31a = true,
    ent_new_armor_nvg_tatm_pvs14 = true,
    ent_new_armor_nvg_tatm_n15 = true,
    ent_new_armor_nvg_tatm_pnv10t = true,
    ent_new_armor_thermal_tatm_spit7 = true,
}

local NVG_IR_CLASSES = {
    ent_new_armor_nvg_gpnvg18_blk = true,
    ent_new_armor_nvg_gpnvg18_tan = true,
    ent_new_armor_nvg_pvs31a = true,
    ent_new_armor_nvg_tatm_pvs14 = true,
}

local NVG_SENTINEL = "__zc_new_nvg__"

function hg.GetToggleableNewNVG(ply)
    if not IsValid(ply) then return nil end

    if ply.GetEquipmentBySlot then
        local eyes = ply:GetEquipmentBySlot(SLOT_EYES)
        if IsValid(eyes) and isfunction(eyes.Enable) then
            return eyes
        end
    end

    if ply.GetNetVar then
        local list = ply:GetNetVar("zc_equipment", {})
        if istable(list) then
            for i = 1, #list do
                local ent = Entity(list[i])
                if IsValid(ent) and isfunction(ent.Enable) then
                    return ent
                end
            end
        end
    end

    return nil
end

function hg.IsNewNVGActive(ply)
    local nvg = hg.GetToggleableNewNVG(ply)
    return IsValid(nvg) and isfunction(nvg.GetEnabled) and nvg:GetEnabled() and true or false
end

if SERVER then
    util.AddNetworkString("ZC_ToggleNVG")
    util.AddNetworkString("ZC_SetNVGIRLight")

    net.Receive("ZC_ToggleNVG", function(_, ply)
        if not IsValid(ply) or not ply:Alive() then return end
        if ply.organism and ply.organism.otrub then return end
        if (ply.NVG_CD or 0) > CurTime() then return end

        local nvg = hg.GetToggleableNewNVG(ply)
        if IsValid(nvg) then
            ply.NVG_CD = CurTime() + 1
            nvg:Enable(ply)
        end
    end)

    net.Receive("ZC_SetNVGIRLight", function(_, ply)
        local enabled = net.ReadBool()
        if not IsValid(ply) or not ply:Alive() then return end
        if ply.organism and ply.organism.otrub then return end
        if not ply.GetEquipmentBySlot then return end

        local nvg = ply:GetEquipmentBySlot(SLOT_EYES)
        if not IsValid(nvg) then return end
        if not NVG_IR_CLASSES[nvg:GetClass()] then return end
        if not isfunction(nvg.SetNVGIRLightOn) then return end

        nvg:SetNVGIRLightOn(enabled == true)
    end)

    timer.Create("ZC_NewNVG_SyncOldFlag", 0.10, 0, function()
        for _, ply in player.Iterator() do
            if not IsValid(ply) then continue end

            local nvg = hg.GetToggleableNewNVG(ply)
            if IsValid(nvg) then
                local cls = nvg:GetClass()
                local prof = hg.NVG and hg.NVG.DeviceProfiles and hg.NVG.DeviceProfiles[cls]
                local isThermal = (prof and prof.thermal == true) or (not prof and not string.find(string.lower(cls), "nvg", 1, true))
                local on = (not isThermal) and isfunction(nvg.GetEnabled) and nvg:GetEnabled() and true or false
                ply._zcNewNVGSyncActive = on
                if ply:GetNWBool("NVG_Enabled", false) ~= on then
                    ply:SetNWBool("NVG_Enabled", on)
                end
            elseif ply._zcNewNVGSyncActive then
                ply._zcNewNVGSyncActive = nil
                local rawArmors = ply:GetNetVar("Armor", {})
                local face = istable(rawArmors) and rawArmors["face"]
                local hasOldNVG = face and face ~= NVG_SENTINEL and hg.armor and hg.armor.face and hg.armor.face[face] and hg.armor.face[face].NVGRender
                if not hasOldNVG and ply:GetNWBool("NVG_Enabled", false) then
                    ply:SetNWBool("NVG_Enabled", false)
                end
            end
        end
    end)
else
    -- Client worn-equipment physics restore scan
    local DROP_COLLISION_RESTORE_DELAY = 0.60
    local forcedNonSolid = {}

    local function ForceClientNonSolid(ent)
        ent:SetSolid(SOLID_NONE)
        ent:AddSolidFlags(FSOLID_NOT_SOLID)
        ent:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
        ent:SetMoveType(MOVETYPE_NONE)
        forcedNonSolid[ent] = true
    end

    local function ApplyClientPhysicsState(ent, token, collisionGroup, force)
        if not IsValid(ent) or ent.__zcWornRestoreToken ~= token then return end
        if not force and ent.GetEquiped and ent:GetEquiped() then return end

        ent:SetParent(nil)
        ent:SetNoDraw(false)
        ent:SetMoveType(MOVETYPE_VPHYSICS)
        ent:SetCollisionGroup(collisionGroup)
        ent:RemoveSolidFlags(FSOLID_NOT_SOLID)
        ent:SetSolid(SOLID_VPHYSICS)

        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(true)
            if isfunction(phys.EnableGravity) then pcall(phys.EnableGravity, phys, true) end
            phys:Wake()
        end
    end

    local function RestoreClientPhysics(ent)
        if not IsValid(ent) then return end
        local token = {}
        ent.__zcWornRestoreToken = token

        ApplyClientPhysicsState(ent, token, COLLISION_GROUP_DEBRIS, true)
        timer.Simple(0, function()
            ApplyClientPhysicsState(ent, token, COLLISION_GROUP_DEBRIS)
        end)
        timer.Simple(DROP_COLLISION_RESTORE_DELAY, function()
            if not IsValid(ent) or ent.__zcWornRestoreToken ~= token then return end
            if ent.GetEquiped and ent:GetEquiped() then return end
            ApplyClientPhysicsState(ent, token, COLLISION_GROUP_WEAPON)
        end)
    end

    local trackedRagdolls = {}
    local ragTrackedInited = false

    local function EnsureRagdollTracked()
        if ragTrackedInited then return end
        ragTrackedInited = true
        for _, rag in ipairs(ents.FindByClass("prop_ragdoll")) do
            if IsValid(rag) then trackedRagdolls[rag] = true end
        end
    end

    hook.Add("OnEntityCreated", "ZC_TrackRagdollsForArmor", function(ent)
        timer.Simple(0, function()
            if IsValid(ent) and ent:GetClass() == "prop_ragdoll" then
                trackedRagdolls[ent] = true
            end
        end)
    end)

    hook.Add("EntityRemoved", "ZC_UntrackRagdollsForArmor", function(ent)
        trackedRagdolls[ent] = nil
    end)

    local nextWornScan = 0
    hook.Add("Think", "ZC_WornArmorNoSolid", function()
        local now = CurTime()
        if now < nextWornScan then return end
        nextWornScan = now + 0.15

        EnsureRagdollTracked()

        local worn = {}
        local function scanHolder(holder)
            if IsValid(holder) and holder.GetNetVar then
                local list = holder:GetNetVar("zc_equipment")
                if istable(list) then
                    for i = 1, #list do
                        local ent = Entity(list[i])
                        if IsValid(ent) and ent.GetEquiped and ent:GetEquiped() then
                            worn[ent] = true
                            ent.__zcWornRestoreToken = nil
                            if ent:GetSolid() ~= SOLID_NONE then
                                ForceClientNonSolid(ent)
                            end
                            forcedNonSolid[ent] = true
                        end
                    end
                end
            end
        end

        for _, ply in player.Iterator() do
            scanHolder(ply)
        end
        for rag in pairs(trackedRagdolls) do
            if not IsValid(rag) then
                trackedRagdolls[rag] = nil
            else
                scanHolder(rag)
            end
        end

        for ent in pairs(forcedNonSolid) do
            if not IsValid(ent) then
                forcedNonSolid[ent] = nil
            elseif not worn[ent] then
                RestoreClientPhysics(ent)
                forcedNonSolid[ent] = nil
            end
        end
    end)

    -- 不再往 ply.armors["face"] 注入 "__zc_new_nvg__" 哨兵。
    -- 旧做法会让 sh_equiprender.lua 的 face 面甲 / viewmaterial 阴影在
    -- "真正的面罩"和"哨兵"之间切换，第一人称面罩阴影就会频闪，同时还会
    -- 顶掉玩家脸上的面罩饰品。新 NVG 的旧系统兼容现在走 EYES 槽直接检测：
    --   · Z-City 自身的 sh_equiprender.lua 用 hg.IsNewNVGActive 维护 NVGEnabled；
    --   · ICF 的 IR 判定直接检查 EYES 槽设备的 GetEnabled()。
    -- 这里只清理旧版本/热重载可能残留在本地表中的哨兵。
    hook.Add("Think", "ZC_ClearLegacyNVGSentinel", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply.GetNetVar then return end
        if istable(ply.armors) and ply.armors["face"] == NVG_SENTINEL then
            local rawArmors = ply:GetNetVar("Armor", {})
            if istable(rawArmors) then
                ply.armors = rawArmors
            else
                ply.armors["face"] = nil
            end
        end
        hook.Remove("Think", "ZC_ClearLegacyNVGSentinel")
    end)

    -- Remote players' IR illuminators (visible only when local player wears active NVG)
    local NVG_IR_REMOTE_INTERVAL = 0.033
    local nvgIRRemoteLights = {}
    hg.NVG = hg.NVG or {}
    hg.NVG.RemoteIRLamps = nvgIRRemoteLights
    local nvgIRRemoteNextUpdate = 0

    local hgThirdPersonCvar

    local function IsLocalNVGActiveForIR()
        local ply = LocalPlayer()
        if hg.IsNVGActiveForIR then
            return hg.IsNVGActiveForIR(ply)
        end

        if not IsValid(ply) or not ply:Alive() then return false end
        if ply.organism and ply.organism.otrub then return false end
        if GetViewEntity() ~= ply then return false end
        hgThirdPersonCvar = hgThirdPersonCvar or GetConVar("hg_thirdperson")
        if hgThirdPersonCvar and hgThirdPersonCvar:GetBool() then return false end

        local nvg = hg.GetToggleableNewNVG(ply)
        if IsValid(nvg) and isfunction(nvg.GetEnabled) and nvg:GetEnabled() then
            local cls = string.lower(nvg:GetClass() or "")
            if string.find(cls, "thermal", 1, true) or string.find(cls, "spit7", 1, true) or nvg.NVGIsThermal == true then
                return false
            end
            if string.find(cls, "nvg", 1, true) then
                return true
            end
        end

        local rawArmors = ply:GetNetVar("Armor", {})
        local face = istable(rawArmors) and rawArmors["face"]
        if face and face ~= NVG_SENTINEL and hg.armor and hg.armor.face then
            local data = hg.armor.face[face]
            if data and data.NVGRender and ply:GetNWBool("NVG_Enabled", false) then
                return true
            end
        end

        return false
    end

    local function GetRemoteNVGIRConfig(ply)
        if not IsValid(ply) or ply == LocalPlayer() or not ply:Alive() then return nil end
        if not ply.GetEquipmentBySlot then return nil end

        local nvg = ply:GetEquipmentBySlot(SLOT_EYES)
        if not IsValid(nvg) or not NVG_IR_CLASSES[nvg:GetClass()] then return nil end
        if not isfunction(nvg.GetEnabled) or not nvg:GetEnabled() then return nil end
        if not isfunction(nvg.IsNVGIRLightOn) or not nvg:IsNVGIRLightOn() then return nil end
        if not isfunction(nvg.GetNVGIRLightConfig) then return nil end

        local config = nvg:GetNVGIRLightConfig()
        if not istable(config) then return nil end

        if isfunction(hg.FlashlightInRange) then
            local eyePos = ply:EyePos()
            if not isvector(eyePos) or not hg.FlashlightInRange(eyePos, ply) then return nil end
        end

        return config
    end

    local function RemoveAllRemoteNVGIRLights()
        for ply, entry in pairs(nvgIRRemoteLights) do
            if IsValid(entry.lamp) then entry.lamp:Remove() end
            nvgIRRemoteLights[ply] = nil
        end
    end

    hook.Add("Think", "ZC_NVGIR_RemoteLights", function()
        local now = CurTime()
        if now < nvgIRRemoteNextUpdate then return end
        nvgIRRemoteNextUpdate = now + NVG_IR_REMOTE_INTERVAL

        if not IsLocalNVGActiveForIR() then
            if next(nvgIRRemoteLights) then
                RemoveAllRemoteNVGIRLights()
            end
            return
        end

        local wanted = {}
        for _, ply in player.Iterator() do
            local cfg = GetRemoteNVGIRConfig(ply)
            if cfg then
                local nvg = ply.GetEquipmentBySlot and ply:GetEquipmentBySlot(SLOT_EYES)
                wanted[ply] = { cfg = cfg, cls = IsValid(nvg) and nvg:GetClass() or nil }
            end
        end

        for ply, entry in pairs(nvgIRRemoteLights) do
            if not wanted[ply] then
                if IsValid(entry.lamp) then entry.lamp:Remove() end
                nvgIRRemoteLights[ply] = nil
            end
        end

        for ply, info in pairs(wanted) do
            local config = info.cfg
            local nvgClass = info.cls
            local entry = nvgIRRemoteLights[ply]
            if not entry or not IsValid(entry.lamp) then
                local lamp = ProjectedTexture()
                if IsValid(lamp) then
                    entry = { lamp = lamp, config = nil }
                    nvgIRRemoteLights[ply] = entry
                end
            end

            if entry and IsValid(entry.lamp) then
                local lamp = entry.lamp
                local fov = 90
                if ply.GetFOV then
                    local remoteFOV = tonumber(ply:GetFOV())
                    if remoteFOV and remoteFOV > 0 then fov = remoteFOV end
                end

                local irScale = (hg.NVG and isfunction(hg.NVG.GetIRBrightnessScale)) and hg.NVG.GetIRBrightnessScale() or 1
                local remoteBright = math.max(tonumber(config.brightness) or 0.2, 0.2) * 2.5 * irScale
                if entry.config ~= config or entry.irScale ~= irScale then
                    lamp:SetTexture(config.texture or "effects/flashlight001")
                    lamp:SetBrightness(remoteBright)
                    lamp:SetEnableShadows(config.shadows == true)
                    if config.color then lamp:SetColor(config.color) end
                    lamp:SetNearZ(tonumber(config.near_z) or 15)
                    lamp:SetConstantAttenuation(tonumber(config.attenuation) or 0.10)
                    lamp:SetLinearAttenuation(tonumber(config.linear_attenuation) or 0)
                    entry.config = config
                    entry.irScale = irScale
                end

                local eyePos = ply:EyePos()
                local eyeAngles = ply:EyeAngles()
                if isvector(eyePos) and isangle(eyeAngles) then
                    if hg.NVG and isfunction(hg.NVG.GetIRLampConeForClass) then
                        local hFov, vFov, farZ = hg.NVG.GetIRLampConeForClass(nvgClass, fov)
                        lamp:SetHorizontalFOV(hFov)
                        lamp:SetVerticalFOV(vFov)
                        lamp:SetFarZ(farZ)
                    else
                        local hFov = math.Clamp(fov * 0.80, 50, 76)
                        local vFov = math.Clamp(fov * 0.60, 38, 56)
                        lamp:SetHorizontalFOV(hFov)
                        lamp:SetVerticalFOV(vFov)
                        lamp:SetFarZ(1200)
                    end
                    lamp:SetPos(eyePos)
                    lamp:SetAngles(eyeAngles)
                    lamp:Update()
                end
            end
        end
    end)

    -- Unified 9NVG radial menu (old NVG masks + new NVG/Thermal + RMB brightness/IR submenu)
    local function HasNVGBrightnessControls(ent)
        return IsValid(ent)
            and NVG_BRIGHTNESS_CLASSES[ent:GetClass()] == true
            and isfunction(ent.GetNVGViewBrightness)
            and isfunction(ent.SetNVGViewBrightness)
            and isfunction(ent.AdjustNVGViewBrightness)
    end

    local function HasNVGIRControls(ent)
        return IsValid(ent)
            and NVG_IR_CLASSES[ent:GetClass()] == true
            and isfunction(ent.IsNVGIRLightOn)
            and isfunction(ent.ToggleNVGIRLight)
            and isfunction(ent.GetNVGIRLightConfig)
    end

    local function HasNVGFusionControls(ent)
        return IsValid(ent)
            and hg.NVG
            and isfunction(hg.NVG.SupportsThermalFusion)
            and hg.NVG.SupportsThermalFusion(ent)
    end

    local function GetNVGBrightnessText(ent)
        local level = tonumber(ent:GetNVGViewBrightness()) or 0.5
        return math.floor(math.Clamp(level, 0, 1) * 100 + 0.5) .. "%"
    end

    local BuildNVGViewMenu
    local function RefreshNVGViewMenu(ent)
        if not (HasNVGBrightnessControls(ent) or HasNVGIRControls(ent) or HasNVGFusionControls(ent)) then return end
        hg.CreateRadialMenu(BuildNVGViewMenu(ent))
    end

    BuildNVGViewMenu = function(ent)
        local menu = {}
        if HasNVGBrightnessControls(ent) then
            local pct = "\n" .. GetNVGBrightnessText(ent)
            menu[#menu + 1] = {
                function()
                    if not HasNVGBrightnessControls(ent) then return end
                    ent:AdjustNVGViewBrightness(-1)
                    RefreshNVGViewMenu(ent)
                    return -1
                end,
                EqL("radial.nvg_brightness_down", "Decrease brightness") .. pct,
            }
            menu[#menu + 1] = {
                function()
                    if not HasNVGBrightnessControls(ent) then return end
                    ent:AdjustNVGViewBrightness(1)
                    RefreshNVGViewMenu(ent)
                    return -1
                end,
                EqL("radial.nvg_brightness_up", "Increase brightness") .. pct,
            }
        end

        if HasNVGIRControls(ent) then
            menu[#menu + 1] = {
                function()
                    if not HasNVGIRControls(ent) then return end
                    local ply = LocalPlayer()
                    if not IsValid(ply) or not ply.GetEquipmentBySlot or ply:GetEquipmentBySlot(SLOT_EYES) ~= ent then
                        return
                    end
                    local enabled = ent:ToggleNVGIRLight()
                    net.Start("ZC_SetNVGIRLight")
                        net.WriteBool(enabled == true)
                    net.SendToServer()
                    RefreshNVGViewMenu(ent)
                    return -1
                end,
                ent:IsNVGIRLightOn()
                    and EqL("radial.nvg_ir_on", "IR Illuminator: ON")
                    or EqL("radial.nvg_ir_off", "IR Illuminator: OFF"),
            }
        end

        if HasNVGFusionControls(ent) then
            local isOn = hg.NVG.IsFusionActive(ent)
            local mode = hg.NVG.GetFusionMode(ent)
            local modeKey = "radial.nvg_fusion_mode_" .. mode
            local modeFallback = (mode == "full") and "Full" or ((mode == "highlight") and "Highlight" or "Outline")
            local modeText = EqL(modeKey, modeFallback)
            local statusLabel = isOn
                and string.Replace(EqL("radial.nvg_fusion_on", "Thermal Fusion: {1}"), "{1}", modeText)
                or EqL("radial.nvg_fusion_off", "Thermal Fusion: OFF")
            local label = statusLabel .. "\n" .. EqL("radial.nvg_fusion_rmb_mode", "RMB - Mode")

            menu[#menu + 1] = {
                function(mouseClick)
                    if not HasNVGFusionControls(ent) then return end
                    if mouseClick == 2 then
                        hg.NVG.CycleFusionMode(true)
                    else
                        hg.NVG.ToggleFusion()
                    end
                    RefreshNVGViewMenu(ent)
                    return -1
                end,
                label,
            }
        end

        return menu
    end

    hook.Add("radialOptions", "9NVG", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        if ply.organism and ply.organism.otrub then return end
        if not istable(hg.radialOptions) then return end

        local rawArmors = ply:GetNetVar("Armor", {})
        local face = istable(rawArmors) and rawArmors["face"]
        if face and face ~= NVG_SENTINEL and hg.armor and hg.armor.face then
            local data = hg.armor.face[face]
            if data and data.NVGRender then
                local label = ply:GetNWBool("NVG_Enabled", false)
                    and EqL("radial.disable_nvg", "Disable NVG")
                    or EqL("radial.enable_nvg", "Enable NVG")
                hg.radialOptions[#hg.radialOptions + 1] = {
                    function() RunConsoleCommand("hg_enable_nvg") end,
                    label,
                }
                return
            end
        end

        local nvg = hg.GetToggleableNewNVG(ply)
        if not IsValid(nvg) then return end

        local on = isfunction(nvg.GetEnabled) and nvg:GetEnabled()
        local label = on and EqL("radial.disable_nvg", "Disable NVG") or EqL("radial.enable_nvg", "Enable NVG")
        local hasControls = HasNVGBrightnessControls(nvg) or HasNVGIRControls(nvg) or HasNVGFusionControls(nvg)
        if hasControls then
            label = label .. "\n" .. EqL("radial.rmb_menu", "RMB - Menu")
        end

        hg.radialOptions[#hg.radialOptions + 1] = {
            function(mouseClick)
                if not IsValid(nvg) then return end
                if mouseClick == 2 and hasControls then
                    hg.CreateRadialMenu(BuildNVGViewMenu(nvg))
                    return -1
                end
                net.Start("ZC_ToggleNVG")
                net.SendToServer()
            end,
            label,
        }
    end)

    -- ========================================================================
    -- 5. REMORSE UI Equipment Window Augment (auto-enabled only if REMORSE UI is active)
    -- ========================================================================
    local REM_FILL_IDLE  = Color(20, 20, 20, 235)
    local REM_FILL_HOVER = Color(34, 34, 34, 235)
    local REM_TINT       = Color(40, 40, 40, 55)
    local REM_OUTLINE    = Color(255, 255, 255, 255)
    local remGradMat     = Material("homigrad/vgui/gradient_left.png")

    local function RemorseFallbackPaint(self, w, h)
        surface.SetDrawColor(self:IsHovered() and REM_FILL_HOVER or REM_FILL_IDLE)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(REM_TINT)
        surface.SetMaterial(remGradMat)
        surface.DrawTexturedRect(0, 0, w, h)
        surface.SetDrawColor(REM_OUTLINE)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local function AppendRemorseEquipmentRows(panel)
        if not IsValid(panel) or not IsValid(panel.scroll) then return end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply.GetNetVar then return end

        local list = ply:GetNetVar("zc_equipment", {})
        if not istable(list) or #list < 1 then return end

        local scroll = panel.scroll

        -- 该窗口已经原生列出新装备（例如核心自带的旧菜单）时不要重复追加。
        for _, child in ipairs(scroll:GetChildren()) do
            if IsValid(child) and child.__zcNewEquipRow then return end
        end

        local btnPaint = RemorseFallbackPaint
        for _, child in ipairs(scroll:GetChildren()) do
            if IsValid(child) and isfunction(child.Paint) then
                btnPaint = child.Paint
                break
            end
        end

        for i = 1, #list do
            local eqEnt = Entity(list[i])
            if not IsValid(eqEnt) then continue end

            local eqIndex = i
            local but = vgui.Create("DButton")
            but:SetText(eqEnt.PrintName or eqEnt:GetClass())
            but:SetFont("ZCity_Tiny")
            but:SetTextColor(color_white)
            but:Dock(TOP)
            but:DockMargin(6, 6, 6, 0)
            but:SetSize(0, ScreenScaleH(24))
            but.Paint = btnPaint

            if isstring(eqEnt.IconOverride) and eqEnt.IconOverride ~= "" then
                local img = vgui.Create("DImage", but)
                img:SetSize(ScreenScaleH(22), ScreenScaleH(22))
                img:Dock(LEFT)
                img:DockMargin(8, 1, 0, 1)
                img:SetImage(eqEnt.IconOverride)
            end

            but.DoClick = function()
                RunConsoleCommand("hg_drop_new_equipment", eqIndex)
            end

            but.__zcNewEquipRow = true
            scroll:AddItem(but)
        end
    end

    -- REMORSE UI 在 timer.Simple(0, InstallPatch) 里才创建 hg_oldradialmenu 并
    -- 注册 7_modern 轮盘钩子，可能晚于 InitPostEntity。以前只在 InitPostEntity
    -- 检测一次，会误判成“没有 REMORSE UI”，导致它的装备窗口只画出旧护甲、
    -- 新系统装备一行都不补（列表为空）。这里改为常驻 Think 惰性处理：
    -- 对任何已经建好的装备窗口（原版菜单或 REMORSE 窗口）都检查一次，
    -- 窗口里已有带标记的新装备行就跳过，没有则补上。
    hook.Add("Think", "ZC_EquipWindowRemorseAugment", function()
        local panel = hg and hg.armorMenuPanel
        if not IsValid(panel) or panel.__zcAugmented then return end
        if not isfunction(panel.RefreshTbl) or not IsValid(panel.scroll) then return end

        panel.__zcAugmented = true

        local oldRefresh = panel.RefreshTbl
        panel.RefreshTbl = function(self, ...)
            oldRefresh(self, ...)
            pcall(AppendRemorseEquipmentRows, self)
        end

        pcall(AppendRemorseEquipmentRows, panel)
    end)
end
