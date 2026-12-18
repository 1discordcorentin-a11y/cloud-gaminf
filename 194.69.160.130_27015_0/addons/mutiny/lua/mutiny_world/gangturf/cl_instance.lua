-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_instance.lua
GANGTURF.InstanceCache = GANGTURF.InstanceCache or {}

local hiddenPlayers = {}
local gracePeriodPlayers = {}
local metaOverridden = false
local instanceStates = {}

local meta = FindMetaTable("Player")
local entMeta = FindMetaTable("Entity")

local oldAlive = meta.Alive
local oldGetPos = entMeta.GetPos
local oldTraceLine = util.TraceLine
local oldEffect = util.Effect
local oldSoundPlay = sound.Play

net.Receive("GANGTURF.FilteredSound", function()
    local snd = net.ReadString()
    local pos = net.ReadVector()
    local level = net.ReadUInt(9)
    local pitch = net.ReadUInt(8)
    local volume = net.ReadFloat()
    oldSoundPlay(snd, pos, level, pitch, volume)
end)

local function GetInstanceState(ply)
    if not IsValid(ply) then return false, 0 end
    local state = instanceStates[ply]
    if state then
        return state.inInstance, state.gangID
    end
    return false, 0
end

local function SetInstanceState(ply, inInstance, gangID)
    if not IsValid(ply) then return end
    instanceStates[ply] = { inInstance = inInstance, gangID = gangID }
end

local _cachedInInstance = false
local _cachedInInstanceTime = 0

function GANGTURF:IsLocalPlayerInInstance()
    local ct = CurTime()
    if ct == _cachedInInstanceTime then return _cachedInInstance end
    _cachedInInstanceTime = ct

    local lp = LocalPlayer()
    if not IsValid(lp) then _cachedInInstance = false return false end
    local inInstance, _ = GetInstanceState(lp)
    _cachedInInstance = inInstance
    return inInstance
end

function GANGTURF:GetLocalPlayerInstanceGang()
    local lp = LocalPlayer()
    if not IsValid(lp) then return nil end
    local _, gangID = GetInstanceState(lp)
    return gangID > 0 and gangID or nil
end

function GANGTURF:ShouldHidePlayer(ply)
    if not IsValid(ply) or ply == LocalPlayer() then return false end
    local localIn, _ = GetInstanceState(LocalPlayer())
    local theirIn, _ = GetInstanceState(ply)
    return localIn ~= theirIn
end

local function ApplyMetaOverrides()
    if metaOverridden then return end
    metaOverridden = true

    meta.Alive = function(self, ...)
        local alive = oldAlive(self, ...)
        if hiddenPlayers[self] then return false end
        return alive
    end

    local hiddenPosVec = Vector(-99999, -99999, -99999)

    entMeta.GetPos = function(self, ...)
        if not hiddenPlayers[self] then return oldGetPos(self, ...) end
        return hiddenPosVec
    end

    util.TraceLine = function(tr)
        if next(hiddenPlayers) == nil then return oldTraceLine(tr) end

        local oldFilter = tr.filter
        tr.filter = function(ent)
            if hiddenPlayers[ent] then return false end
            if oldFilter then
                if isfunction(oldFilter) then return oldFilter(ent)
                elseif istable(oldFilter) then return not table.HasValue(oldFilter, ent)
                elseif IsValid(oldFilter) then return ent ~= oldFilter end
            end
            return true
        end
        return oldTraceLine(tr)
    end

    util.Effect = function(name, data, allowOverride, ignorePrediction)
        if next(hiddenPlayers) ~= nil then
            local ent = data:GetEntity()
            if IsValid(ent) then
                local owner = ent:IsPlayer() and ent or ent:GetOwner()
                if hiddenPlayers[owner] then return end
            end
        end
        return oldEffect(name, data, allowOverride, ignorePrediction)
    end

    sound.Play = function(snd, pos, level, pitch, volume)
        if pos and next(hiddenPlayers) ~= nil then
            for ply in pairs(hiddenPlayers) do
                if IsValid(ply) and oldGetPos(ply):DistToSqr(pos) < 250000 then
                    return
                end
            end
        end
        return oldSoundPlay(snd, pos, level, pitch, volume)
    end
end

local function RemoveMetaOverrides()
    if not metaOverridden then return end
    metaOverridden = false
    meta.Alive = oldAlive
    entMeta.GetPos = oldGetPos
    util.TraceLine = oldTraceLine
    util.Effect = oldEffect
    sound.Play = oldSoundPlay
end

local function SetPlayerHidden(ply, hidden)
    if not IsValid(ply) or ply == LocalPlayer() then return end

    if hidden then
        if hiddenPlayers[ply] then return end
        hiddenPlayers[ply] = true
        ply.GANGTURF_OldRenderOverride = ply.RenderOverride
        ply.RenderOverride = function(self)
            self:DrawShadow(false)
            local wep = self:GetActiveWeapon()
            if IsValid(wep) then
                if not wep.GANGTURF_Hidden then
                    wep.GANGTURF_Hidden = true
                    wep.GANGTURF_OldRenderMode = wep:GetRenderMode()
                    wep.GANGTURF_OldColor = wep:GetColor()
                end
                wep:SetRenderMode(RENDERMODE_TRANSALPHA)
                wep:SetColor(Color(0, 0, 0, 0))
                wep:DrawShadow(false)
            end
        end
    else
        if not hiddenPlayers[ply] then return end
        hiddenPlayers[ply] = nil
        ply.RenderOverride = ply.GANGTURF_OldRenderOverride
        ply.GANGTURF_OldRenderOverride = nil
        ply:DrawShadow(true)
        for _, wep in ipairs(ply:GetWeapons()) do
            if IsValid(wep) and wep.GANGTURF_Hidden then
                wep:SetRenderMode(wep.GANGTURF_OldRenderMode or RENDERMODE_NORMAL)
                wep:SetColor(wep.GANGTURF_OldColor or color_white)
                wep:DrawShadow(true)
                wep.GANGTURF_Hidden = nil
                wep.GANGTURF_OldRenderMode = nil
                wep.GANGTURF_OldColor = nil
            end
        end
    end
end

local function UpdatePlayerVisibility(ply)
    if not IsValid(ply) or ply == LocalPlayer() then return end
    SetPlayerHidden(ply, GANGTURF:ShouldHidePlayer(ply))
end

local function UpdateAllVisibility()
    for _, ply in ipairs(player.GetAll()) do
        UpdatePlayerVisibility(ply)
    end
end

local function OnInstanceStarted()
    ApplyMetaOverrides()
    UpdateAllVisibility()
end

local function OnInstanceEnded()
    RemoveMetaOverrides()
    instanceStates = {}
    for ply, _ in pairs(hiddenPlayers) do
        if IsValid(ply) then
            ply.RenderOverride = ply.GANGTURF_OldRenderOverride
            ply.GANGTURF_OldRenderOverride = nil
            ply:DrawShadow(true)
            for _, wep in ipairs(ply:GetWeapons()) do
                if IsValid(wep) and wep.GANGTURF_Hidden then
                    wep:SetRenderMode(wep.GANGTURF_OldRenderMode or RENDERMODE_NORMAL)
                    wep:SetColor(wep.GANGTURF_OldColor or color_white)
                    wep:DrawShadow(true)
                    wep.GANGTURF_Hidden = nil
                    wep.GANGTURF_OldRenderMode = nil
                    wep.GANGTURF_OldColor = nil
                end
            end
        end
    end
    hiddenPlayers = {}
    gracePeriodPlayers = {}
end

net.Receive("GANGTURF.InstanceSync", function()
    local ply = net.ReadEntity()
    local inInstance = net.ReadBool()
    local gangID = net.ReadUInt(16)

    if IsValid(ply) then
        SetInstanceState(ply, inInstance, gangID)
        UpdatePlayerVisibility(ply)
    end
end)

net.Receive("GANGTURF.InstanceFullSync", function()
    local count = net.ReadUInt(8)
    instanceStates = {}

    for i = 1, count do
        local ply = net.ReadEntity()
        local inInstance = net.ReadBool()
        local gangID = net.ReadUInt(16)
        if IsValid(ply) then
            SetInstanceState(ply, inInstance, gangID)
        end
    end

    UpdateAllVisibility()
end)

net.Receive("GANGTURF.EventStart", function()
    local territoryID = net.ReadUInt(8)
    local territoryName = net.ReadString()
    local endTime = net.ReadFloat()
    local participants = net.ReadTable()
    local gangInfo = net.ReadTable()

    GANGTURF.State.status = GANGTURF_ACTIVE
    GANGTURF.State.targetTerritory = territoryID
    GANGTURF.State.endTime = endTime
    GANGTURF.State.participants = participants

    local scores = {}
    for gangID, data in pairs(gangInfo) do
        gangID = tonumber(gangID) or gangID
        scores[gangID] = data.score or 0
        GANGTURF.GangCache[gangID] = { name = data.name or "Unknown", icon = data.icon }
    end
    GANGTURF.State.scores = scores

    GANGTURF:CloseJoinPopup()
    OnInstanceStarted()
    GANGTURF:OnEventStart(territoryID, territoryName)
end, true)

net.Receive("GANGTURF.EventEnd", function()
    local territoryID = net.ReadUInt(8)
    local territoryName = net.ReadString()
    local winnerGangID = net.ReadUInt(16)
    local winnerGangName = net.ReadString()
    local finalScores = net.ReadTable()

    local wasInInstance = GANGTURF:IsLocalPlayerInInstance()

    OnInstanceEnded()

    GANGTURF.State.status = GANGTURF_INACTIVE
    GANGTURF.State.targetTerritory = nil
    GANGTURF.State.participants = {}
    GANGTURF.State.scores = {}

    GANGTURF:OnEventEnd(territoryID, territoryName, winnerGangID, winnerGangName, finalScores, wasInInstance)
end, true)

net.Receive("GANGTURF.EventCancelled", function()
    local reason = net.ReadString()

    local wasInInstance = GANGTURF:IsLocalPlayerInInstance()

    OnInstanceEnded()

    GANGTURF:CloseJoinPopup()

    GANGTURF.State.status = GANGTURF_INACTIVE
    GANGTURF.State.targetTerritory = nil
    GANGTURF.State.participants = {}
    GANGTURF.State.scores = {}

    if wasInInstance then
        GANGTURF:OnEventCancelled(reason)
    end
end, true)

net.Receive("GANGTURF.GracePeriod", function()
    local ply = net.ReadEntity()
    local inGracePeriod = net.ReadBool()
    local duration = net.ReadFloat()

    if not IsValid(ply) then return end
    gracePeriodPlayers[ply] = inGracePeriod and (CurTime() + duration) or nil
end)

function GANGTURF:IsInGracePeriod(ply)
    if not IsValid(ply) then return false end
    local endTime = gracePeriodPlayers[ply]
    if not endTime then return false end
    if CurTime() > endTime then
        gracePeriodPlayers[ply] = nil
        return false
    end
    return true
end

function GANGTURF:GetGracePeriodRemaining(ply)
    if not IsValid(ply) then return 0 end
    local endTime = gracePeriodPlayers[ply]
    if not endTime then return 0 end
    return math.max(0, endTime - CurTime())
end

hook.Add("ShouldCollide", "GANGTURF.ClientCollision", function(ent1, ent2)
    if not ent1:IsPlayer() or not ent2:IsPlayer() then return end
    local in1, _ = GetInstanceState(ent1)
    local in2, _ = GetInstanceState(ent2)
    if in1 ~= in2 then return false end
end)

hook.Add("PrePlayerDraw", "GANGTURF.PreDraw", function(ply)
    if hiddenPlayers[ply] then return true end
end)

hook.Add("PlayerFootstep", "GANGTURF.Footsteps", function(ply)
    if hiddenPlayers[ply] then return true end
end)

hook.Add("EntityEmitSound", "GANGTURF.MuteInstanceSounds", function(data)
    local ent = data.Entity
    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local owner
    if IsValid(ent) then
        if ent:IsPlayer() then
            owner = ent
        elseif ent:IsWeapon() or ent:GetClass() == "predicted_viewmodel" then
            owner = ent:GetOwner()
            if not IsValid(owner) or not owner:IsPlayer() then
                owner = ent:GetParent()
            end
        else
            owner = ent:GetOwner()
            if not IsValid(owner) or not owner:IsPlayer() then
                owner = ent:GetParent()
            end
        end
    end

    if not IsValid(owner) or not owner:IsPlayer() then return end
    if owner == lp then return end

    if hiddenPlayers[owner] then return false end

    local localIn, _ = GetInstanceState(lp)
    local theirIn, _ = GetInstanceState(owner)

    if localIn ~= theirIn then return false end
end)

hook.Add("HUDDrawTargetID", "GANGTURF.TargetID", function()
    if next(hiddenPlayers) == nil then return end
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local target = lp:GetEyeTrace().Entity
    if IsValid(target) and hiddenPlayers[target] then return false end
end)

hook.Add("OnEntityCreated", "GANGTURF.NewEntity", function(ent)
    if not ent:IsPlayer() then return end
    timer.Simple(0.5, function()
        if IsValid(ent) then UpdatePlayerVisibility(ent) end
    end)
end)

hook.Add("NotifyShouldTransmit", "GANGTURF.Transmit", function(ent, shouldTransmit)
    if not ent:IsPlayer() or not shouldTransmit then return end
    timer.Simple(0, function()
        if IsValid(ent) then UpdatePlayerVisibility(ent) end
    end)
end)

hook.Add("InitPostEntity", "GANGTURF.Init", function()
    timer.Simple(2, function()
        net.Start("GANGTURF.InstanceFullSync")
        net.SendToServer()
    end)
end)

hook.Add("PreDrawHalos", "GANGTURF.Halos", function()
    if not GANGTURF:IsLocalPlayerInInstance() then return end

    local enemies = {}
    local myGang = GANGTURF:GetLocalPlayerInstanceGang()
    if not myGang then return end

    for _, ply in ipairs(player.GetAll()) do
        if ply ~= LocalPlayer() and not hiddenPlayers[ply] then
            local theirIn, theirGang = GetInstanceState(ply)
            if theirIn and theirGang > 0 and theirGang ~= myGang then
                enemies[#enemies + 1] = ply
            end
        end
    end

    if #enemies > 0 then
        halo.Add(enemies, GANGTURF.Colors.enemy, 2, 2, 1, true, false)
    end
end)

concommand.Add("gangturf_cl_debug", function()
    print("=== GANGTURF CLIENT DEBUG ===")
    print("Status: " .. tostring(GANGTURF.State and GANGTURF.State.status))
    print("LocalPlayer in instance: " .. tostring(GANGTURF:IsLocalPlayerInInstance()))
    print("Meta overridden: " .. tostring(metaOverridden))
    print("Hidden: " .. table.Count(hiddenPlayers))
    for _, ply in ipairs(player.GetAll()) do
        local inInst, gang = GetInstanceState(ply)
        print(ply:Nick() .. " | In:" .. tostring(inInst) .. " | Gang:" .. tostring(gang) .. " | Hidden:" .. tostring(hiddenPlayers[ply] or false))
    end
end)

concommand.Add("gangturf_cl_reset", function()
    OnInstanceEnded()
    print("Reset complete")
end)

