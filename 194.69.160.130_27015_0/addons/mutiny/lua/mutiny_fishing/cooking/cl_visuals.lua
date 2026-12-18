-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/cooking/cl_visuals.lua
local MFC = MUTINY_FISH_COOKING
if MFC.ResetSmokerVisuals then MFC.ResetSmokerVisuals() end
MFC.VisualRevision = "smoke-20261203"
local visuals = setmetatable({}, {__mode = "k"})
local present = {}
local glow = Material("sprites/light_glow02_add")
local smoke = CreateMaterial("mutiny_fish_smoker_smoke", "UnlitGeneric", {
    ["$basetexture"] = "particle/particle_smokegrenade",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
    ["$translucent"] = "1",
    ["$alpha"] = "1",
    ["$ignorez"] = "0"
})
local flames = {}
for index = 1, 5 do flames[index] = Material("particles/flamelet" .. index) end
local anchors = {
    Vector(-11, -1, 33), Vector(0, -1, 33), Vector(11, -1, 33),
    Vector(-11, -1, 43), Vector(0, -1, 43), Vector(11, -1, 43),
    Vector(-11, -1, 53), Vector(0, -1, 53), Vector(11, -1, 53)
}
local smokeAnchor = Vector(11, 7, 84)
local fireAnchor = Vector(0, -17.5, 19.1)
local GROUP_GETTERS = {"GetDisplayFishGroup1", "GetDisplayFishGroup2", "GetDisplayFishGroup3"}
local spriteColor = Color(255, 255, 255, 255)
local mathMin = math.min

local function Tint(r, g, b, a)
    spriteColor.r, spriteColor.g, spriteColor.b, spriteColor.a = mathMin(r, 255), mathMin(g, 255), mathMin(b, 255), mathMin(a, 255)
    return spriteColor
end

local function bounded(value, default)
    return MFC.Finite(value) and value or default
end

local function seenFromFront(ent)
    return ent:WorldToLocal(EyePos()).y < -17
end

local function stateFor(ent)
    local state = visuals[ent]
    if state then return state end
    state = {fish = {}, door = 0, heat = 0, lastParticle = 0, sampleStrings = {}, samples = {}}
    visuals[ent] = state
    return state
end

function MFC.ReleaseSmokerVisual(ent)
    local state = visuals[ent]
    if not state then return end
    for _, fish in pairs(state.fish) do if IsValid(fish.entity) then fish.entity:Remove() end end
    if state.emitter then state.emitter:Finish() end
    visuals[ent] = nil
end

function MFC.SmokerWorldSnapshot(ent)
    local state = stateFor(ent)
    local snapshot = state.snapshot or {}
    snapshot.state = ent.GetCookingState and ent:GetCookingState() or ent:GetNW2String("MFC.State", "empty")
    snapshot.count = ent.GetCookingCount and ent:GetCookingCount() or ent:GetNW2Int("MFC.Count", 0)
    snapshot.remaining = ent.GetCookingRemaining and ent:GetCookingRemaining() or ent:GetNW2Float("MFC.Remaining", 3600)
    snapshot.pauseReason = ent.GetCookingPaused and (ent:GetCookingPaused() and "Cooking paused" or "") or ent:GetNW2String("MFC.PauseReason", "")
    snapshot.cookSeconds = MFC.Config.CookSeconds
    snapshot.maxFish = MFC.Config.MaxFish
    for index = 1, 3 do
        local getter = ent[GROUP_GETTERS[index]]
        local text = getter and getter(ent) or ""
        if text ~= state.sampleStrings[index] then
            state.sampleStrings[index] = text
            local group = text ~= "" and util.JSONToTable(text) or nil
            for offset = 1, 3 do
                local pair = istable(group) and group[offset]
                state.samples[(index - 1) * 3 + offset] = istable(pair) and isstring(pair[1]) and {name = pair[1], weight = pair[2]} or nil
            end
        end
    end
    snapshot.previewFish = state.samples
    state.snapshot = snapshot
    return snapshot
end

local function shade(pos)
    local light = render.GetLightColor(pos)
    return math.Clamp((light.x + light.y + light.z) * 0.7, 0.4, 1)
end

local function emitter(state, pos)
    state.emitter = state.emitter or ParticleEmitter(pos)
    if state.emitter then state.emitter:SetPos(pos) end
    return state.emitter
end

local function particle(ent, state)
    local now = RealTime()
    if now < state.lastParticle then return end
    state.lastParticle = now + 0.12
    local pos = ent:LocalToWorld(smokeAnchor + Vector(0, 0, 1))
    if not emitter(state, pos) then return end
    local puff = state.emitter:Add(smoke, pos)
    if not puff then return end
    local grey = math.Rand(170, 195) * shade(pos)
    puff:SetVelocity(ent:GetUp() * math.Rand(15, 21) + VectorRand() * 2.5)
    puff:SetDieTime(math.Rand(3.6, 4.6))
    puff:SetStartAlpha(math.random(80, 100))
    puff:SetEndAlpha(0)
    puff:SetStartSize(math.Rand(4, 6))
    puff:SetEndSize(math.Rand(24, 32))
    puff:SetRoll(math.Rand(0, 360))
    puff:SetRollDelta(math.Rand(-0.25, 0.25))
    puff:SetColor(grey, grey * 0.98, grey * 0.95)
    puff:SetAirResistance(16)
    puff:SetGravity(Vector(2.5, 1, 7))
    puff:SetCollide(false)
end

local function burst(ent, state)
    if EyePos():DistToSqr(ent:GetPos()) > 1000000 then return end
    local origin = ent:LocalToWorld(Vector(0, -18, 48))
    if not emitter(state, origin) then return end
    local out = ent:LocalToWorld(Vector(0, -1, 0)) - ent:GetPos()
    local light = shade(origin)
    for _ = 1, 14 do
        local puff = state.emitter:Add(smoke, ent:LocalToWorld(Vector(math.Rand(-15, 15), -18, math.Rand(32, 64))))
        if puff then
            local grey = math.Rand(175, 200) * light
            puff:SetVelocity(out * math.Rand(18, 34) + ent:GetUp() * math.Rand(6, 16) + VectorRand() * 4)
            puff:SetDieTime(math.Rand(2.4, 3.6))
            puff:SetStartAlpha(math.random(70, 100))
            puff:SetEndAlpha(0)
            puff:SetStartSize(math.Rand(8, 12))
            puff:SetEndSize(math.Rand(30, 42))
            puff:SetRoll(math.Rand(0, 360))
            puff:SetRollDelta(math.Rand(-0.4, 0.4))
            puff:SetColor(grey, grey * 0.98, grey * 0.95)
            puff:SetAirResistance(40)
            puff:SetGravity(Vector(0, 0, 9))
            puff:SetCollide(false)
        end
    end
end

function MFC.UpdateSmokerVisual(ent, snapshot, options)
    if not IsValid(ent) then return end
    options = options or {}
    local state = stateFor(ent)
    snapshot = snapshot or MFC.SmokerWorldSnapshot(ent)
    state.current = snapshot
    local paused = isstring(snapshot.pauseReason) and snapshot.pauseReason ~= ""
    local running = snapshot.state == "cooking" and not paused
    local open = options.open
    if not MFC.Finite(open) then open = snapshot.state == "cooking" and 0 or 1 end
    open = math.Clamp(open, 0, 1)
    local frame = FrameNumber()
    if state.lastFrame ~= frame then
        state.lastFrame = frame
        local dt = math.min(FrameTime(), 0.1)
        state.door = math.Approach(state.door, open, dt * 1.25)
        state.heat = math.Approach(state.heat, running and 1 or 0, dt * 0.6)
        local sequence = ent:LookupSequence("open")
        if sequence and sequence >= 0 then
            if ent:GetSequence() ~= sequence then ent:ResetSequence(sequence) end
            ent:SetPlaybackRate(0)
            ent:SetCycle(state.door)
            ent:InvalidateBoneCache()
        end
    end
    if not options.preview then
        if state.lastState == "cooking" and snapshot.state == "ready" then burst(ent, state) end
        state.lastState = snapshot.state
    end
    if options.preview or not running or EyePos():DistToSqr(ent:GetPos()) > 1000000 then return end
    particle(ent, state)
    if EyePos():DistToSqr(ent:GetPos()) < 360000 then
        local light = DynamicLight(ent:EntIndex(), true)
        if light then
            light.pos = ent:LocalToWorld(Vector(0, -20, 23))
            light.r, light.g, light.b = 255, 110, 35
            light.brightness = 1.2 + math.sin(CurTime() * 5.3) * 0.15
            light.Decay, light.Size, light.DieTime = 220, 130, CurTime() + 0.25
        end
    end
end

local function modelFor(sample)
    local info = FISHING and FISHING.FishIndex and FISHING.FishIndex[sample.name]
    local path = sample.model or info and info.model or FISHING and FISHING.DefaultFishModel
    if not isstring(path) or path == "" then return nil end
    if not present[path] and file.Exists(path, "GAME") then present[path] = true end
    if not present[path] then return nil end
    return path
end

local function fishFor(state, index, sample)
    local path = modelFor(sample)
    local fish = state.fish[index]
    if fish and fish.model ~= path then
        if IsValid(fish.entity) then fish.entity:Remove() end
        state.fish[index], fish = nil, nil
    end
    if not path then return end
    if fish and IsValid(fish.entity) then return fish end
    local model = ClientsideModel(path, RENDERGROUP_OPAQUE)
    if not IsValid(model) then return end
    model:SetNoDraw(true)
    model:SetPlaybackRate(0)
    model:SetCycle(0)
    local mins, maxs = model:GetModelBounds()
    local size = maxs - mins
    local yaw = size.y > size.x and 90 or 0
    local length, width = math.max(size.x, size.y, 0.01), math.max(math.min(size.x, size.y), 0.01)
    local scale = math.min(9.5 / length, 8 / width, 6 / math.max(size.z, 0.01))
    scale = math.Clamp(scale, 0.001, 4)
    model:SetModelScale(scale, 0)
    fish = {entity = model, model = path, scale = scale, center = (mins + maxs) * 0.5, yaw = yaw, halfHeight = size.z * scale * 0.5}
    state.fish[index] = fish
    return fish
end

function MFC.DrawSmokerContents(ent, snapshot, options)
    if not IsValid(ent) then return end
    options = options or {}
    if not options.preview and (EyePos():DistToSqr(ent:GetPos()) > 360000 or not seenFromFront(ent)) then return end
    local state = stateFor(ent)
    snapshot = snapshot or state.current or MFC.SmokerWorldSnapshot(ent)
    local samples = snapshot.previewFish or {}
    local duration = math.max(1, bounded(snapshot.cookSeconds, 3600))
    local progress = snapshot.state == "ready" and 1 or snapshot.state == "cooking" and math.Clamp(1 - bounded(snapshot.remaining, duration) / duration, 0, 1) or 0
    for index = 1, 9 do
        local sample = samples[index]
        if istable(sample) then
            local fish = fishFor(state, index, sample)
            if fish then
                local ang = ent:LocalToWorldAngles(Angle(0, fish.yaw + (index % 2 == 0 and 180 or 0), 0))
                local center = fish.center * fish.scale
                center:Rotate(ang)
                fish.entity:SetPos(ent:LocalToWorld(anchors[index] + Vector(0, 0, fish.halfHeight + 0.05)) - center)
                fish.entity:SetAngles(ang)
                fish.entity:SetupBones()
                render.SetColorModulation(1 - progress * 0.12, 1 - progress * 0.32, 1 - progress * 0.52)
                fish.entity:DrawModel()
            end
        elseif state.fish[index] then
            if IsValid(state.fish[index].entity) then state.fish[index].entity:Remove() end
            state.fish[index] = nil
        end
    end
    render.SetColorModulation(1, 1, 1)
    if options.effects ~= false then MFC.DrawSmokerEffects(ent, snapshot, options) end
end

function MFC.DrawSmokerEffects(ent, snapshot, options)
    if not IsValid(ent) then return end
    options = options or {}
    local distance = options.preview and 0 or EyePos():DistToSqr(ent:GetPos())
    if distance > 360000 then return end
    local state = stateFor(ent)
    snapshot = snapshot or state.current or MFC.SmokerWorldSnapshot(ent)
    local running = snapshot.state == "cooking" and (not isstring(snapshot.pauseReason) or snapshot.pauseReason == "")
    if state.heat > 0.01 then
        local time = RealTime()
        for index = 1, 7 do
            local wave = math.sin(time * 7.2 + index * 2.1)
            local height = 5.6 + (wave + 1) * 1.3
            local x = (index - 4) * 2 + math.sin(time * 3.4 + index) * 0.35
            local pos = ent:LocalToWorld(fireAnchor + Vector(x, 0, height * 0.5))
            render.SetMaterial(flames[(math.floor(time * 13 + index * 1.7) % 5) + 1])
            render.DrawSprite(pos, 3.8 + wave * 0.5, height, Tint(255, 185 + wave * 25, 80, math.floor(245 * state.heat)))
        end
        for index = 1, 3 do
            local height = 3.6 + math.sin(time * 9.1 + index * 1.8) * 0.7
            local pos = ent:LocalToWorld(fireAnchor + Vector((index - 2) * 4, -0.15, height * 0.5))
            render.SetMaterial(flames[(math.floor(time * 17 + index) % 5) + 1])
            render.DrawSprite(pos, 3.6, height, Tint(255, 245, 180, math.floor(220 * state.heat)))
        end
        render.SetMaterial(glow)
        local pulse = 0.88 + math.sin(RealTime() * 6.7) * 0.07 + math.sin(RealTime() * 10.3) * 0.05
        local alpha = math.floor(115 * state.heat * pulse)
        render.DrawSprite(ent:LocalToWorld(fireAnchor + Vector(0, -0.2, 2)), 18, 7, Tint(255, 86, 18, alpha))
        if running and (options.preview or seenFromFront(ent)) then
            render.SetMaterial(smoke)
            for index = 1, 18 do
                local phase = (time * 0.18 + index / 18) % 1
                local lift = math.sin(phase * math.pi)
                local drift = phase * phase
                local x = ((index - 1) % 3 - 1) * 8 * (1 - drift) + 11 * drift + math.sin(phase * 5 + index) * 1.2
                local y = -7 + phase * 10 + math.cos(phase * 4 + index) * 1.2
                local z = 35.5 + phase * 27
                local clearance = math.min(19.2 - math.abs(x), y + 16.2, 14.9 - y, z - 29.8, 67.7 - z)
                local pos = ent:LocalToWorld(Vector(x, y, z))
                local size = math.min(7 + lift * 5, clearance * 2 / math.sqrt(2.69))
                local opacity = math.floor(lift * 80 * state.heat)
                local warm = (1 - phase) * state.heat
                render.DrawSprite(pos, size, size * 1.3, Tint(196 + 24 * warm, 194 - 14 * warm, 188 - 48 * warm, opacity))
            end
        end
        if running and options.preview then
            render.SetMaterial(smoke)
            for index = 1, 6 do
                local phase = (RealTime() * 0.3 + index / 6) % 1
                local pos = ent:LocalToWorld(smokeAnchor + Vector(math.sin(phase * 4 + index) * 2, 0, phase * 21))
                render.DrawSprite(pos, 5 + phase * 12, 5 + phase * 12, Tint(185, 182, 174, math.floor((1 - phase) * 100 * state.heat)))
            end
        end
    end
end

hook.Add("EntityRemoved", "MFC.ReleaseSmokerVisual", MFC.ReleaseSmokerVisual)
function MFC.ResetSmokerVisuals()
    for ent in pairs(visuals) do MFC.ReleaseSmokerVisual(ent) end
end
hook.Add("ShutDown", "MFC.ReleaseSmokerVisuals", MFC.ResetSmokerVisuals)

