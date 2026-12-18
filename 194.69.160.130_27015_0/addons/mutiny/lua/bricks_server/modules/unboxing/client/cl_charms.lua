-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_charms.lua
BRS_CHARMS = BRS_CHARMS or {}

local previousCleanup = hook.GetTable().OnReloaded and hook.GetTable().OnReloaded["BRS.Charms.Cleanup"]
if previousCleanup then previousCleanup() end

local charmRigs = {}

local function NormalizeCharmData(c)
    if not c then return nil end
    return {
        id     = c.id,
        name   = c.name,
        wb     = c.wb,
        wp     = c.wp,
        wn     = c.wn,
        wr     = c.wr,
        vb     = c.vb,
        vp     = c.vp,
        vn     = c.vn,
        vr     = c.vr,
        pos    = c.pos,
        normal = c.normal,
        roll   = c.roll
    }
end

function BRS_CHARMS.GetCharmForGlobalKey(globalKey)
    if not globalKey then return nil end
    local invData = BRS_UNBOXING_INVENTORYDATA or {}
    local data = invData[globalKey]
    if not data then return nil end
    if not data.Charm then return nil end
    return NormalizeCharmData(data.Charm)
end

local function ParseCharm(raw)
    local t = util.JSONToTable(raw)
    if not istable(t) or not t.id then return nil end
    t._wp = BRS_CHARMS.ReadVec(t.wp, 0)
    t._wn = BRS_CHARMS.ReadVec(t.wn, 1)
    t._vp = BRS_CHARMS.ReadVec(t.vp, 0)
    t._vn = BRS_CHARMS.ReadVec(t.vn, 1)
    return t
end

local function GetWeaponCharm(wep)
    local raw = wep:GetNW2String("brs_charm", "")
    if raw == "" then
        wep.brsCharmRaw = nil
        wep.brsCharmData = nil
        return nil
    end
    if wep.brsCharmRaw ~= raw then
        wep.brsCharmRaw = raw
        wep.brsCharmData = ParseCharm(raw)
    end
    return wep.brsCharmData
end

local function GetRig(key, charmID)
    local rig = charmRigs[key]
    if rig and rig.id == charmID and IsValid(rig.base) and IsValid(rig.trinket) then
        rig.lastDraw = CurTime()
        return rig
    end
    if rig then BRS_CHARMS.RemoveRig(rig) end
    rig = BRS_CHARMS.CreateRig(charmID)
    if rig then rig.lastDraw = CurTime() end
    charmRigs[key] = rig
    return rig
end

hook.Add("PostDrawViewModel", "BRS.Charms.ViewModel", function(vm, ply, weapon)
    if not IsValid(weapon) or not IsValid(vm) then return end

    local charm = GetWeaponCharm(weapon)
    if not charm or not charm.vb or charm.vb == "" then return end

    local wpos, wnrm = BRS_CHARMS.ResolveCharmWorld(vm, charm.vb, charm._vp, charm._vn)
    if not wpos then return end

    local rig = GetRig("vm", charm.id)
    if not rig then return end

    BRS_CHARMS.DrawRigAt(rig, wpos, wnrm, tonumber(charm.vr) or 0)
end)

hook.Add("PostPlayerDraw", "BRS.Charms.WorldModel", function(ply, flags)
    if flags == 0 or not IsValid(ply) or not ply:Alive() then return end
    if halo.RenderedEntity() == ply and ply:isCP() then return end
    if ply == LocalPlayer() and not ply:ShouldDrawLocalPlayer() then return end

    local weapon = ply:GetActiveWeapon()
    if not IsValid(weapon) then return end

    local charm = GetWeaponCharm(weapon)
    if not charm or not charm.wb or charm.wb == "" then return end

    weapon:SetupBones()
    local anchorEnt = weapon
    local weSize
    local weGun = BRS_CHARMS.WEGunElement and BRS_CHARMS.WEGunElement(weapon:GetClass())
    if weGun and istable(weapon.WElements) then
        local el = weapon.WElements[weGun.name]
        local me = el and el.modelEnt
        if IsValid(me) then
            anchorEnt = me
            weSize = weGun.size
            me:SetupBones()
        end
    end
    local wpos, wnrm = BRS_CHARMS.ResolveCharmWorld(anchorEnt, charm.wb, charm._wp, charm._wn)
    if not wpos then return end
    if weSize and anchorEnt ~= weapon and (weSize.x ~= 1 or weSize.y ~= 1 or weSize.z ~= 1) then
        if math.abs(weSize.x) < 0.0001 or math.abs(weSize.y) < 0.0001 or math.abs(weSize.z) < 0.0001 then return end
        local mp = anchorEnt:WorldToLocal(wpos)
        local localNormal = anchorEnt:WorldToLocal(wpos + wnrm) - mp
        localNormal = Vector(localNormal.x / weSize.x, localNormal.y / weSize.y, localNormal.z / weSize.z)
        wnrm = anchorEnt:LocalToWorld(localNormal) - anchorEnt:LocalToWorld(vector_origin)
        wnrm:Normalize()
        wpos = anchorEnt:LocalToWorld(Vector(mp.x * weSize.x, mp.y * weSize.y, mp.z * weSize.z))
    end

    local rig = GetRig(ply, charm.id)
    if not rig then return end

    BRS_CHARMS.DrawRigAt(rig, wpos, wnrm, tonumber(charm.wr) or 0)
end)

local function CleanupAll()
    for _, rig in pairs(charmRigs) do
        BRS_CHARMS.RemoveRig(rig)
    end
    charmRigs = {}
end

hook.Add("OnReloaded", "BRS.Charms.Cleanup", CleanupAll)
hook.Add("ShutDown",   "BRS.Charms.Cleanup", CleanupAll)

timer.Create("BRS.Charms.RigPurge", 30, 0, function()
    for key, rig in pairs(charmRigs) do
        if (isentity(key) and not IsValid(key)) or CurTime() - (rig.lastDraw or 0) > 10 then
            BRS_CHARMS.RemoveRig(rig)
            charmRigs[key] = nil
        end
    end
end)

BRS_CHARMS.ClientVersion = 20261007

