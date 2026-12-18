-- oink.industries
-- lua source: addons/mutiny/lua/autorun/mutiny_snow.lua
local previous = MutinySnow
if previous and previous.Shutdown then previous.Shutdown() end
local Snow = {Version = "1.0.2", Stats = {}}
MutinySnow = Snow
local clamp, min, max = math.Clamp, math.min, math.max
local function smooth(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local stages = {{0, 0}, {5/60, .018}, {12/60, .12}, {24/60, .5}, {35/60, 1}, {42/60, 1}, {51/60, .38}, {1, 0}}

function Snow.Intensity(progress)
    if progress <= 0 or progress >= 1 then return 0 end
    for i = 2, #stages do
        local a, b = stages[i-1], stages[i]
        if progress <= b[1] then return Lerp(smooth((progress-a[1])/(b[1]-a[1])), a[2], b[2]) end
    end
    return 0
end

if SERVER then
    AddCSLuaFile()
    local packedSource
    function Snow.PushClient(ply)
        if not IsValid(ply) or ply:IsBot() then return false end
        if not packedSource then
            local source = file.Read("autorun/mutiny_snow.lua", "LUA")
            if not source then return false end
            packedSource = util.Base64Encode(util.Compress(source))
        end
        for offset = 1, #packedSource, 3500 do
            local chunk = string.format("%q", packedSource:sub(offset, offset+3499))
            ply:SendLua("_MutinySnowBootstrap=" .. (offset == 1 and chunk or "_MutinySnowBootstrap.." .. chunk))
        end
        ply:SendLua("local src=util.Decompress(util.Base64Decode(_MutinySnowBootstrap)) _MutinySnowBootstrap=nil local fn=CompileString(src,'autorun/mutiny_snow.lua',false) if isfunction(fn) then fn() else ErrorNoHalt(tostring(fn)) end")
        return true
    end
    local pending, pendingCount = {}, 0
    hook.Add("PlayerInitialSpawn", "MutinySnow.Join", function(ply)
        if ply:IsBot() or pending[ply] then return end
        pending[ply], pendingCount = true, pendingCount + 1
        hook.Add("SetupMove", "MutinySnow.JoinReady", function(p, _, cmd)
            if not pending[p] or cmd:IsForced() then return end
            pending[p], pendingCount = nil, pendingCount - 1
            Snow.PushClient(p)
            if pendingCount == 0 then hook.Remove("SetupMove", "MutinySnow.JoinReady") end
        end)
    end)
    hook.Add("PlayerDisconnected", "MutinySnow.JoinCleanup", function(ply)
        if not pending[ply] then return end
        pending[ply], pendingCount = nil, pendingCount - 1
        if pendingCount == 0 then hook.Remove("SetupMove", "MutinySnow.JoinReady") end
    end)
    local function arm()
        timer.Remove("MutinySnow.Expiry")
        local remaining = GetGlobalFloat("MutinySnow.End", 0) - CurTime()
        if remaining > 0 then timer.Create("MutinySnow.Expiry", remaining, 1, function() Snow.Stop() end) end
    end
    function Snow.Stop()
        SetGlobalFloat("MutinySnow.End", 0)
        SetGlobalFloat("MutinySnow.Start", 0)
        timer.Remove("MutinySnow.Expiry")
        Snow.EndUTC = nil
    end
    function Snow.Start(seconds)
        seconds = tonumber(seconds) or 3600
        if seconds ~= seconds or seconds == math.huge or seconds == -math.huge then return false end
        seconds = clamp(seconds, 30, 7200)
        SetGlobalFloat("MutinySnow.Start", CurTime())
        SetGlobalFloat("MutinySnow.End", CurTime() + seconds)
        Snow.EndUTC = os.time() + seconds
        arm()
        return true
    end
    function Snow.Shutdown()
        timer.Remove("MutinySnow.Expiry")
        hook.Remove("PlayerInitialSpawn", "MutinySnow.Join")
        hook.Remove("PlayerDisconnected", "MutinySnow.JoinCleanup")
        hook.Remove("SetupMove", "MutinySnow.JoinReady")
    end
    concommand.Add("mutiny_snow_start", function(ply, _, args)
        if IsValid(ply) then return end
        Snow.Start(args[1])
    end)
    concommand.Add("mutiny_snow_stop", function(ply)
        if IsValid(ply) then return end
        Snow.Stop()
    end)
    Snow.EndUTC = previous and previous.EndUTC or nil
    arm()
    return
end

local enabled = CreateClientConVar("mutiny_snow", "1", true, false, "Standalone snowfall: 0 off, 1 on", 0, 1)
local quality = CreateClientConVar("mutiny_snow_quality", "2", true, false, "Snow budget: 1 low, 2 adaptive, 3 high", 1, 3)
local material = Material("particle/snow")
local emitter, active, lastPosition
local nextStep, nextShelter, credit, frameAverage = 0, 0, 0, 1/60
local exposure, targetExposure, intensity = 1, 1, 0
local cells, cellCount, nextPrune = {}, 0, 0
local traceData = {mask = MASK_SOLID_BRUSHONLY}
local stats = Snow.Stats
stats.steps, stats.cpuTotalMS, stats.cpuMaxMS = 0, 0, 0
stats.spawned, stats.traces, stats.rejected, stats.activeParticles = 0, 0, 0, 0
local preview

local function times()
    if preview and RealTime() < preview.deadline then return preview.start, preview.finish end
    preview = nil
    return GetGlobalFloat("MutinySnow.Start", 0), GetGlobalFloat("MutinySnow.End", 0)
end

local function stopEmitter()
    if emitter and emitter:IsValid() then emitter:SetNoDraw(true) emitter:Finish() end
    emitter, lastPosition = nil, nil
    stats.activeParticles = 0
end

local function trace(a, b, mask)
    traceData.start, traceData.endpos, traceData.mask = a, b, mask or MASK_SOLID_BRUSHONLY
    stats.traces = stats.traces + 1
    return util.TraceLine(traceData)
end

local function openSky(pos, now)
    local key = math.floor(pos.x/64) .. ":" .. math.floor(pos.y/64) .. ":" .. math.floor(pos.z/64)
    if cells[key] and cells[key] > now then return false end
    local hit = trace(pos, pos + Vector(0, 0, 16384), MASK_SOLID)
    if hit.StartSolid or not hit.HitSky then
        if not cells[key] then cellCount = cellCount + 1 end
        cells[key] = now + 1.5
        return false
    end
    return true
end

local function ensureEmitter(pos)
    if emitter and emitter:IsValid() then return true end
    emitter = ParticleEmitter(pos, false)
    if not emitter or not emitter:IsValid() then emitter = nil return false end
    emitter:SetNoDraw(true)
    emitter:SetNearClip(0, 0)
    emitter:SetParticleCullRadius(1900)
    return true
end

local function spawn(pos, forward, now, remaining, strength, windX, windY, radius)
    local far = math.Rand(0, 1) > .68
    local side = Vector(-forward.y, forward.x, 0)
    local birth = pos + forward*math.Rand(far and 300 or 45, far and radius or 430)
        + side*math.Rand(far and -700 or -320, far and 700 or 320)
        + Vector(-windX*.35, -windY*.35, math.Rand(20, far and 850 or 480))
    if birth:DistToSqr(pos) < 70*70 then return false end
    if not openSky(birth, now) then stats.rejected = stats.rejected + 1 return false end
    local velocity = Vector(windX + math.Rand(-14, 14), windY + math.Rand(-18, 18), -math.Rand(65, 110) - 95*strength)
    local life = min(math.Rand(3.2, 5.6), remaining)
    local hit = trace(birth, birth + velocity * life, bit.bor(MASK_SOLID, CONTENTS_WATER))
    if hit.StartSolid then stats.rejected = stats.rejected + 1 return false end
    if hit.Hit then life = min(life, life * hit.Fraction - .06) end
    if life < .35 then stats.rejected = stats.rejected + 1 return false end
    local p = emitter:Add(material, birth)
    if not p then return false end
    local size = math.Rand(.85, 1.8) * (far and 1.2 or 1)
    p:SetVelocity(velocity)
    p:SetLifeTime(0)
    p:SetDieTime(life)
    p:SetStartAlpha(math.Rand(150, 220))
    p:SetEndAlpha(0)
    p:SetStartSize(size)
    p:SetEndSize(size*.8)
    p:SetRoll(math.Rand(-math.pi, math.pi))
    p:SetRollDelta(math.Rand(-1.3, 1.3))
    p:SetColor(231, 239, 245)
    p:SetLighting(false)
    p:SetCollide(false)
    stats.spawned = stats.spawned + 1
    return true
end

local function think()
    local now = CurTime()
    local start, finish = times()
    local remaining = finish - now
    if remaining <= 0 or finish <= start or not enabled:GetBool() then Snow.Deactivate() return end
    local dt = min(RealFrameTime(), .15)
    frameAverage = Lerp(min(dt*1.2, 1), frameAverage, dt)
    exposure = Lerp(min(dt*.7, 1), exposure, targetExposure)
    intensity = Snow.Intensity((now-start)/(finish-start))
    stats.intensity, stats.remaining = intensity, remaining
    if now < nextStep then return end
    local began = SysTime()
    local elapsed = min(max(now-nextStep+.05, 0), .1)
    nextStep = now + .05
    local pos = EyePos()
    if lastPosition and lastPosition:DistToSqr(pos) > 1200*1200 then
        stopEmitter() cells, cellCount, credit = {}, 0, 0
    end
    lastPosition = pos
    if now >= nextPrune then
        if cellCount > 512 then cells, cellCount = {}, 0 else
            for key, expires in pairs(cells) do if expires < now then cells[key] = nil cellCount = cellCount - 1 end end
        end
        nextPrune = now + 2
    end
    if now >= nextShelter then
        local hit = trace(pos, pos + Vector(0, 0, 16384), MASK_SOLID)
        targetExposure = hit.HitSky and not hit.StartSolid and 1 or 0
        nextShelter = now + .5
    end
    local q = quality:GetInt()
    local fps = 1/max(frameAverage, .001)
    local scale = q == 1 and .4 or clamp((fps-18)/42, .35, 1)
    if not system.HasFocus() then scale = min(scale, .35) end
    if preview and preview.fullBudget then scale = 1 end
    local cap = math.floor(900*scale)
    local radius = q == 3 and 1100 or 850
    local gust = .84 + .16*math.sin(now*.19) * math.sin(now*.37)
    local rate = (2 + 440*intensity) * scale * gust
    local giant=MutinyXmas and MutinyXmas.Giant
    if giant and giant.ArrivalWeather then
        rate=rate*giant.ArrivalWeather()
        if rate==0 then credit=0 end
    end
    credit = min(credit + elapsed*rate, 24)
    stats.budget, stats.fps, stats.scale, stats.rate = cap, fps, scale, rate
    stats.exposure = exposure
    if intensity > .0001 and ensureEmitter(pos) then
        emitter:SetPos(pos)
        local count = emitter:GetNumActiveParticles()
        local attempts = min(math.floor(credit), 24, max(0, cap-count))
        credit = credit - attempts
        local forward = EyeAngles():Forward()
        forward.z = 0
        forward:Normalize()
        local direction = .75 + .12*math.sin(now*.045)
        local speed = (18 + 240*intensity)*gust
        for _ = 1, attempts do
            if SysTime()-began > .00065 then credit = 0 break end
            spawn(pos, forward, now, remaining, intensity, math.cos(direction)*speed, math.sin(direction)*speed, radius)
        end
        stats.activeParticles = emitter:GetNumActiveParticles()
    end
    local cost = (SysTime()-began)*1000
    stats.steps = stats.steps + 1
    stats.cpuTotalMS = stats.cpuTotalMS + cost
    stats.cpuMaxMS = max(stats.cpuMaxMS, cost)
    stats.cpuMeanMS = stats.cpuTotalMS/stats.steps
end

local lastDraw = -1
local function draw(depth, skybox)
    if depth or skybox or render.GetRenderTarget() or lastDraw == FrameNumber() then return end
    if emitter and emitter:IsValid() then
        lastDraw = FrameNumber()
        emitter:Draw()
    end
end

local function fog(scale)
    if intensity < .015 then return end
    local weight = smooth((intensity-.015)/.985)
    local giant = MutinyXmas and MutinyXmas.Giant
    if giant and giant.ArrivalFogScale then weight = weight * giant.ArrivalFogScale() end
    local shelter = .2 + .8*exposure
    render.FogMode(MATERIAL_FOG_LINEAR)
    render.FogColor(210, 221, 231)
    render.FogStart(Lerp(weight, 2500, 170)*scale)
    render.FogEnd(Lerp(weight, 7500, 1550)*scale)
    render.FogMaxDensity(weight*.88*shelter)
    return true
end

function Snow.DrawsSky()
    return active and intensity >= .015
end

local farFrame = -10
local function tintSky(alpha, overDepth)
    render.OverrideDepthEnable(true, false)
    if overDepth then cam.IgnoreZ(true) end
    cam.Start2D()
    surface.SetDrawColor(210, 221, 231, alpha)
    surface.DrawRect(0, 0, ScrW(), ScrH())
    cam.End2D()
    if overDepth then cam.IgnoreZ(false) end
    render.OverrideDepthEnable(false, false)
end

local function sky()
    if intensity < .015 then return end
    tintSky(250 * smooth((intensity-.015)/.985), false)
    if FrameNumber() - farFrame > 1 then hook.Run("MutinySnow.PostDrawSky", true) end
end

local function skyFar()
    if intensity < .015 then return end
    farFrame = FrameNumber()
    local weight = smooth((intensity-.015)/.985)
    local giant = MutinyXmas and MutinyXmas.Giant
    if giant and giant.ArrivalFogScale then weight = weight * giant.ArrivalFogScale() end
    tintSky(255 * weight, true)
    render.ClearDepth()
    hook.Run("MutinySnow.PostDrawSky", true)
end

function Snow.Deactivate()
    active, intensity, credit = false, 0, 0
    stopEmitter()
    hook.Remove("Think", "MutinySnow.Update")
    hook.Remove("PostDrawTranslucentRenderables", "MutinySnow.Draw")
    hook.Remove("SetupWorldFog", "MutinySnow.Fog")
    hook.Remove("SetupSkyboxFog", "MutinySnow.SkyFog")
    hook.Remove("PostDraw2DSkyBox", "MutinySnow.Sky")
    hook.Remove("PostDrawSkyBox", "MutinySnow.SkyFar")
    cells, cellCount = {}, 0
end

local function poll()
    local start, finish = times()
    if not enabled:GetBool() or finish <= CurTime() or finish <= start or material:IsError() then
        if active then Snow.Deactivate() end
        return
    end
    if active then return end
    active = true
    nextStep, nextShelter, nextPrune, lastDraw = 0, 0, 0, -1
    hook.Add("Think", "MutinySnow.Update", think)
    hook.Add("PostDrawTranslucentRenderables", "MutinySnow.Draw", draw)
    hook.Add("SetupWorldFog", "MutinySnow.Fog", function() return fog(1) end)
    hook.Add("SetupSkyboxFog", "MutinySnow.SkyFog", function(scale) return fog(scale) end)
    hook.Add("PostDraw2DSkyBox", "MutinySnow.Sky", sky)
    hook.Add("PostDrawSkyBox", "MutinySnow.SkyFar", skyFar)
end

function Snow.Preview(progress, seconds, fullBudget)
    seconds = clamp(tonumber(seconds) or 20, 1, 45)
    progress = clamp(tonumber(progress) or .62, 0, .98)
    preview = {start = CurTime()-progress*3600, finish = CurTime()+(1-progress)*3600, deadline = RealTime()+seconds, fullBudget = fullBudget == true}
    poll()
end

function Snow.Status()
    local start, finish = times()
    return {version = Snow.Version, active = active or false, start = start, finish = finish, stats = table.Copy(stats), focus = system.HasFocus(), enabled = enabled:GetBool(), quality = quality:GetInt()}
end

function Snow.Shutdown()
    Snow.Deactivate()
    timer.Remove("MutinySnow.Watch")
    hook.Remove("ShutDown", "MutinySnow.Cleanup")
end

timer.Create("MutinySnow.Watch", 1, 0, poll)
hook.Add("ShutDown", "MutinySnow.Cleanup", Snow.Shutdown)
poll()

