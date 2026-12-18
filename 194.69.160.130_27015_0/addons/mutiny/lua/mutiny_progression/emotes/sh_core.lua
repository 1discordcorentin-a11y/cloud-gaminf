-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/sh_core.lua
MUTINY_EMOTES = MUTINY_EMOTES or {}
local E = MUTINY_EMOTES
E.Version = 1
E.Slots = 8
E.Release = "halloween_day_2026"
E.Active = E.Active or {}
E.SequenceCache = {}
E.MaxDuration = 90

function E.Owns(ply, id)
    local entry = E.Catalog[id]
    if not entry or not IsValid(ply) or not ply.GetUnboxingInventory or ply.BRS_UNBOXING_INVENTORY_LOADING then return false end
    return (tonumber(ply:GetUnboxingInventory()[entry.key]) or 0) > 0
end

function E.Sequence(ply, id)
    local entry = E.Catalog[id]
    if not entry then return -1 end
    local model = ply:GetModel()
    local cache = E.SequenceCache[model]
    if not cache then cache = {} E.SequenceCache[model] = cache end
    if cache[id] == nil then cache[id] = ply:LookupSequence(entry.sequence) or -1 end
    return cache[id]
end

function E.CleanWheel(ply, wheel)
    local clean, seen = {}, {}
    for slot = 1, E.Slots do
        local id = tonumber(wheel[slot] or wheel[tostring(slot)]) or 0
        if id == math.floor(id) and not seen[id] and E.Owns(ply, id) then
            clean[slot], seen[id] = id, true
        else
            clean[slot] = 0
        end
    end
    return clean
end

local function restricted(ply)
    if ply.isInArena or ply.KnockedOut or (ply.isArrested and ply:isArrested()) or (ply.IsHandcuffed and ply:IsHandcuffed()) then return true end
    local backrooms = MutinyBackrooms
    return backrooms and backrooms.InBounds and backrooms.Config and backrooms.Config.Areas and backrooms.InBounds(ply:GetPos()) or false
end

function E.CanPlay(ply, id)
    if not E.Owns(ply, id) then return false, "You no longer own this emote." end
    if not ply:Alive() or ply:InVehicle() or not ply:OnGround() or ply:Crouching() or ply:GetMoveType() ~= MOVETYPE_WALK or ply:GetObserverMode() ~= OBS_MODE_NONE or ply:IsFrozen() then return false, "Stand still on the ground to emote." end
    if ply:GetVelocity():LengthSqr() > 100 or restricted(ply) then return false, "You cannot emote right now." end
    if not ply:LookupBone("ValveBiped.Bip01_Pelvis") or CLIENT and E.Sequence(ply, id) < 0 then return false, "This player model is missing the emote animation." end
    if hook.Run("MutinyEmotes.CanPlay", ply, id) == false then return false, "You cannot emote right now." end
    return true
end

local function state(ply)
    if SERVER then return E.Active[ply] end
    local id = ply:GetNW2Int("MTY.Emote", 0)
    if id == 0 then
        if E.Active[ply] then E.Active[ply] = nil end
        return
    end
    local started = ply:GetNW2Float("MTY.EmoteStart", 0)
    if CurTime() - started >= E.MaxDuration then E.Active[ply] = nil return end
    local current = E.Active[ply]
    local model = ply:GetModel()
    if not current or current.id ~= id or current.started ~= started or current.model ~= model then
        if not E.Catalog[id] then E.Active[ply] = nil return end
        current = {id = id, started = started, model = model, sequence = E.Sequence(ply, id)}
        E.Active[ply] = current
    end
    return current
end
E.GetState = state

hook.Add("CalcMainActivity", "MutinyEmotes.Animation", function(ply)
    local current = state(ply)
    if not current or current.sequence < 0 then return end
    local entry = E.Catalog[current.id]
    if not entry then return end
    local elapsed = math.max(0, CurTime() - current.started)
    if elapsed >= E.MaxDuration or not entry.loop and elapsed >= entry.duration then return end
    ply:SetCycle(entry.loop and (elapsed % entry.duration) / entry.duration or math.min(elapsed / entry.duration, .999))
    return ACT_INVALID, current.sequence
end)

hook.Add("UpdateAnimation", "MutinyEmotes.Animation", function(ply)
    local current = state(ply)
    if not current or current.sequence < 0 then return end
    local entry = E.Catalog[current.id]
    if not entry or CurTime() - current.started >= (entry.loop and E.MaxDuration or math.min(E.MaxDuration, entry.duration)) then return end
    ply:SetPlaybackRate(1)
    if CLIENT then
        local gm = GAMEMODE
        if gm and gm.GrabEarAnimation then gm:GrabEarAnimation(ply) end
        if gm and gm.MouthMoveAnimation then gm:MouthMoveAnimation(ply) end
    end
    return true
end)

function E.RefreshSequences()
    E.SequenceCache = {}
    for ply, current in pairs(E.Active) do
        if IsValid(ply) then current.sequence = E.Sequence(ply, current.id) else E.Active[ply] = nil end
    end
end

hook.Add("EntityRemoved", "MutinyEmotes.Cleanup", function(ent) E.Active[ent] = nil end)
hook.Add("OnReloaded", "MutinyEmotes.Sequences", E.RefreshSequences)

