-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/tracers/cl_tracers.lua
local definitions = {
    { flag = "HaloEff", state = "HasHalo", suffix = "Halo", effects = { "AR2Tracer" } },
    { flag = "ChristEff", state = "HasChrist", suffix = "Christ", effects = { "AR3Tracer", "AR4Tracer", "AR5Tracer" } },
    { flag = "CandyEff", state = "HasCandy", suffix = "Candy", effects = { "AR6Tracer", "AR7Tracer" } },
    { flag = "SumEff", state = "HasSum", suffix = "Sum", effects = { "AR8Tracer" } },
    { flag = "AnEff", state = "HasAn", suffix = "An", effects = { "AR9Tracer", "AR10Tracer", "AR11Tracer", "AR12Tracer", "AR13Tracer" } },
    { flag = "SkullEff", state = "HasSkull", suffix = "Et", effects = { "AR14Tracer" } },
    { flag = "RoyalEff", state = "HasRoyal", suffix = "Royal", effects = { "AR15Tracer" } }
}
local sequences = setmetatable({}, { __mode = "k" })
local muzzleNames = { "muzzle", "muzzle_flash", "1" }
local function TracerStart(shooter, weapon, fallback)
    local model = weapon
    if shooter == LocalPlayer() and not shooter:ShouldDrawLocalPlayer() and weapon == shooter:GetActiveWeapon() then
        model = shooter:GetViewModel()
    end
    if IsValid(model) then
        for _, name in ipairs(muzzleNames) do
            local attachmentID = model:LookupAttachment(name)
            local attachment = attachmentID and attachmentID > 0 and model:GetAttachment(attachmentID)
            if attachment and isvector(attachment.Pos) and attachment.Pos:DistToSqr(fallback) < 65536 then
                return attachment.Pos
            end
        end
    end
    return fallback
end
local function DrawTracer(definition, shooter, weapon, start, finish, normal, useMuzzle)
    if not IsValid(shooter) or not shooter:IsPlayer() then return end
    if shooter == LocalPlayer() and playerHoptions and playerHoptions.owntracers == false then return end
    local sequence = sequences[shooter]
    if not sequence then sequence = {} sequences[shooter] = sequence end
    local index = (sequence[definition.suffix] or 0) % #definition.effects + 1
    sequence[definition.suffix] = index
    local data = EffectData()
    data:SetOrigin(finish)
    data:SetStart(useMuzzle and TracerStart(shooter, weapon, start) or start)
    data:SetEntity(NULL)
    data:SetFlags((normal and 1 or 0) + (shooter == LocalPlayer() and 2 or 0))
    if normal then data:SetNormal(normal) end
    data:SetScale(3500)
    util.Effect(definition.effects[index], data, true, true)
end

net.Receive("MUTINY.TracerImpactV2", function()
    local definition = definitions[net.ReadUInt(3)]
    local shooter, weapon = net.ReadEntity(), net.ReadEntity()
    local start, finish = net.ReadVector(), net.ReadVector()
    local normal = net.ReadBool() and net.ReadNormal() or nil
    local useMuzzle = net.ReadBool()
    if definition then DrawTracer(definition, shooter, weapon, start, finish, normal, useMuzzle) end
end)

for _, definition in ipairs(definitions) do
    _G[definition.flag] = _G[definition.flag] or false
    net.Receive(definition.state, function()
        local enabled = net.ReadBool()
        if enabled then
            for _, entry in ipairs(definitions) do _G[entry.flag] = false end
        end
        _G[definition.flag] = enabled
    end)
end
net.Receive("HasNoneTrace", function()
    for _, definition in ipairs(definitions) do _G[definition.flag] = false end
end)

if MUTINY_ClearDeathEffects then MUTINY_ClearDeathEffects() end
local deathEffects = {}
local function ClearDeathEffects()
    for i = #deathEffects, 1, -1 do
        local entry = deathEffects[i]
        if IsValid(entry.ghost) then entry.ghost:Remove() end
        deathEffects[i] = nil
    end
end
MUTINY_ClearDeathEffects = ClearDeathEffects
local function AddDeathEffect(ghost, expires, draw)
    if #deathEffects >= 24 then
        if IsValid(ghost) then ghost:Remove() end
        return
    end
    deathEffects[#deathEffects + 1] = { ghost = ghost, expires = expires, draw = draw }
end
hook.Add("Think", "MUTINY.DeathEffectCleanup", function()
    local now = CurTime()
    for i = #deathEffects, 1, -1 do
        local entry = deathEffects[i]
        if now >= entry.expires then
            if IsValid(entry.ghost) then entry.ghost:Remove() end
            table.remove(deathEffects, i)
        end
    end
end)
hook.Add("PostDrawTranslucentRenderables", "MUTINY.DeathEffects", function(depth, skybox)
    if depth or skybox then return end
    for _, entry in ipairs(deathEffects) do entry.draw(false, false) end
end)
hook.Add("PreCleanupMap", "MUTINY.DeathEffects", ClearDeathEffects)
hook.Add("ShutDown", "MUTINY.DeathEffects", ClearDeathEffects)

local function SmoothFade(remaining, duration)
    local t = math.Clamp(remaining / math.max(1.6, duration * 0.65), 0, 1)
    return t * t * (3 - 2 * t)
end
local function DeathParticle(name, pos, angle)
    if zclib and zclib.Convar and zclib.Convar.Get("zclib_cl_particleeffects") == 0 then return end
    local effect = CreateParticleSystemNoEntity(name, pos, angle)
    if not IsValid(effect) then return end
    timer.Simple(0.6, function()
        if IsValid(effect) then effect:StopEmission(false, false) end
    end)
end

local matLampBeam = Material("effects/lamp_beam")
local matLightGlow = Material("sprites/light_glow02_add")
local matCrownBeam = Material("trails/plasma")
    net.Receive("HaloDeath", function()
        local player = net.ReadEntity()
        local pos = net.ReadVector()
        local pitch = net.ReadFloat()
        local yaw = net.ReadFloat()
        local roll = net.ReadFloat()
        local angs = Angle(pitch, yaw, roll)
        DeathParticle("zpn_ppp", pos, angs)
        DeathParticle("zpn_pumbkin_shot", pos, angs)
        sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 100, 0.5)
    end)
    net.Receive("ChristDeath", function()
        local player = net.ReadEntity()
        local pos = net.ReadVector()
        local pitch = net.ReadFloat()
        local yaw = net.ReadFloat()
        local roll = net.ReadFloat()
        local angs = Angle(pitch, yaw, roll)
        DeathParticle("zpn_ipp", pos, angs)
        sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 100, 0.5)
    end)
    net.Receive("CandyDeath", function()
        local player = net.ReadEntity()
        local pos = net.ReadVector()
        local pitch = net.ReadFloat()
        local yaw = net.ReadFloat()
        local roll = net.ReadFloat()
        local angs = Angle(pitch, yaw, roll)
        DeathParticle("zpn_candycorn_shot", pos, angs)
        sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 100, 0.5)
    end)
    net.Receive("SumDeath", function()
        local player = net.ReadEntity()
        local pos = net.ReadVector()
        local pitch = net.ReadFloat()
        local yaw = net.ReadFloat()
        local roll = net.ReadFloat()
        local angs = Angle(pitch, yaw, roll)
        DeathParticle("zmb_vgui_destroy", pos, angs)
        DeathParticle("zcm_warpping", pos, angs)
        DeathParticle("zpn_ppp_burst", pos, angs)
        sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 100, 0.5)
    end)
    net.Receive("AnDeath", function()
        local player = net.ReadEntity()
        if not IsValid(player) then return end
        local pos = net.ReadVector()
        local pitch = net.ReadFloat()
        local yaw = net.ReadFloat()
        local roll = net.ReadFloat()
        local angs = Angle(pitch, yaw, roll)

        DeathParticle("zpn_ppp_burst", pos, angs)
        DeathParticle("zpn_ipp_burst", pos, angs)
        sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 100, 0.6)

        local effectDuration = 4
        local effectEndTime = CurTime() + effectDuration
        local startTime = CurTime()

        local baseYaw = player:GetAngles().y
        local ghost = ClientsideModel(player:GetModel(), RENDERGROUP_TRANSLUCENT)
        if not IsValid(ghost) then return end
        ghost:SetRenderMode(RENDERMODE_TRANSCOLOR)
        ghost:SetPos(pos)
        ghost:SetAngles(Angle(0, baseYaw, 0))
        ghost:SetNoDraw(true)
        ghost:SetMaterial("models/debug/debugwhite")
        local sequence = ghost:LookupSequence("idle_all_01")
        if sequence < 0 then sequence = ghost:LookupSequence("idle") end
        ghost:SetSequence(math.max(sequence, 0))

        local beamTop = pos + Vector(0, 0, 1500)
        local glowPos = pos + Vector(0, 0, 5)
        local tmpColor = Color(255, 255, 255, 255)
        local tmpVec = Vector(0, 0, 0)

        local confetti = {}
        local confettiColors = {
            Color(255, 80, 80), Color(80, 255, 80), Color(80, 80, 255),
            Color(255, 255, 80), Color(255, 80, 255), Color(80, 255, 255),
            Color(255, 150, 50), Color(255, 255, 255)
        }
        for i = 1, 60 do
            table.insert(confetti, {
                angle = math.Rand(0, math.pi * 2),
                radius = math.Rand(20, 80),
                height = math.Rand(0, 50),
                speed = math.Rand(0.8, 1.5),
                rotSpeed = math.Rand(2, 5) * (math.random() > 0.5 and 1 or -1),
                size = math.Rand(8, 16),
                color = confettiColors[math.random(#confettiColors)],
                wobble = math.Rand(0, math.pi * 2),
                wobbleSpeed = math.Rand(3, 8)
            })
        end

        AddDeathEffect(ghost, effectEndTime, function(depth, skybox)
            if CurTime() >= effectEndTime then return end

            if depth or skybox then return end

            local elapsed = CurTime() - startTime
            local timeLeft = effectEndTime - CurTime()
            local alpha = SmoothFade(timeLeft, effectDuration)

            local ghostHeight = elapsed * 180

            local tornadoIntensity = math.min(elapsed / 1.5, 1)
            local baseRotation = elapsed * 3

            render.SetMaterial(matLampBeam)
            render.StartBeam(2)
            tmpColor:SetUnpacked(255, 220, 100, 0)
            render.AddBeam(beamTop, 60, 0, tmpColor)
            tmpColor:SetUnpacked(255, 220, 100, alpha * 120)
            render.AddBeam(pos, 25, 1, tmpColor)
            render.EndBeam()

            render.SetMaterial(matLightGlow)

            for _, c in ipairs(confetti) do
                local heightProgress = ((elapsed * c.speed + c.height / 500) % 1)
                local currentHeight = heightProgress * 700

                local tornadoRadius = c.radius * (1 - heightProgress * 0.6) * tornadoIntensity
                local currentAngle = c.angle + baseRotation * c.rotSpeed

                local wobbleX = math.sin(elapsed * c.wobbleSpeed + c.wobble) * 8
                local wobbleY = math.cos(elapsed * c.wobbleSpeed + c.wobble) * 8

                tmpVec:SetUnpacked(
                    pos.x + math.cos(currentAngle) * tornadoRadius + wobbleX,
                    pos.y + math.sin(currentAngle) * tornadoRadius + wobbleY,
                    pos.z + currentHeight
                )

                local confettiAlpha = math.sin(heightProgress * math.pi) * alpha
                local pulseSize = c.size + math.sin(elapsed * 10 + c.wobble) * 3

                tmpColor:SetUnpacked(c.color.r, c.color.g, c.color.b, confettiAlpha * 220)
                render.DrawSprite(tmpVec, pulseSize, pulseSize, tmpColor)
            end

            tmpColor:SetUnpacked(255, 200, 100, alpha * 100)
            render.DrawSprite(glowPos, 200, 200, tmpColor)
            tmpColor:SetUnpacked(255, 255, 200, alpha * 150)
            render.DrawSprite(glowPos, 120, 120, tmpColor)

            local spiralSegments = 40
            render.SetMaterial(matLightGlow)
            for i = 0, spiralSegments do
                local spiralProgress = i / spiralSegments
                local spiralHeight = spiralProgress * 600
                local spiralAngle = baseRotation * 2 + spiralProgress * math.pi * 6
                local spiralRadius = 50 * (1 - spiralProgress * 0.7)
                tmpVec:SetUnpacked(
                    pos.x + math.cos(spiralAngle) * spiralRadius,
                    pos.y + math.sin(spiralAngle) * spiralRadius,
                    pos.z + spiralHeight
                )
                local spiralAlpha = math.sin(spiralProgress * math.pi) * alpha * 0.6
                local hue = (elapsed * 60 + spiralProgress * 180) % 360
                local spiralColor = HSVToColor(hue, 0.7, 1)
                tmpColor:SetUnpacked(spiralColor.r, spiralColor.g, spiralColor.b, spiralAlpha * 180)
                render.DrawSprite(tmpVec, 15, 15, tmpColor)
            end

            if IsValid(ghost) then
                local ghostAlpha = SmoothFade(timeLeft, effectDuration)
                local ghostSpin = elapsed * 60
                tmpVec:SetUnpacked(pos.x, pos.y, pos.z + ghostHeight)
                ghost:SetPos(tmpVec)
                ghost:SetAngles(Angle(0, baseYaw + ghostSpin, 0))

                render.SetBlend(ghostAlpha * 0.6)
                render.SetColorModulation(1, 0.95, 0.8)
                ghost:DrawModel()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            end
        end)
    end)
net.Receive("SkullDeath", function()
    local player = net.ReadEntity()
    if not IsValid(player) then return end
    local pos = net.ReadVector()

    local pitch = net.ReadFloat()
    local yaw = net.ReadFloat()
    local roll = net.ReadFloat()
    local angs = Angle(pitch, yaw, roll)

    sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 100, 0.5)

    local beamDuration = 3
    local beamEndTime = CurTime() + beamDuration
    local startTime = CurTime()

    local ghost = ClientsideModel(player:GetModel(), RENDERGROUP_TRANSLUCENT)
        if not IsValid(ghost) then return end
        ghost:SetRenderMode(RENDERMODE_TRANSCOLOR)
    ghost:SetPos(pos)
    ghost:SetAngles(Angle(0, player:GetAngles().y, 0))
    ghost:SetNoDraw(true)
    ghost:SetMaterial("models/debug/debugwhite")
    local sequence = ghost:LookupSequence("idle_all_01")
        if sequence < 0 then sequence = ghost:LookupSequence("idle") end
        ghost:SetSequence(math.max(sequence, 0))

    local skyPos = pos + Vector(0, 0, 2000)
    local groundPos = pos
    local glowPos = pos + Vector(0, 0, 5)
    local tmpColor = Color(255, 255, 255, 255)
    local tmpVec = Vector(0, 0, 0)

    AddDeathEffect(ghost, beamEndTime, function(depth, skybox)
        if CurTime() >= beamEndTime then return end

        if depth or skybox then return end

        local timeLeft = beamEndTime - CurTime()
        local alpha = SmoothFade(timeLeft, beamDuration)
        local elapsed = CurTime() - startTime

        render.SetMaterial(matLampBeam)
        render.StartBeam(2)
        tmpColor:SetUnpacked(255, 255, 230, 0)
        render.AddBeam(skyPos, 100, 0, tmpColor)
        tmpColor:SetUnpacked(255, 255, 200, alpha * 220)
        render.AddBeam(groundPos, 40, 1, tmpColor)
        render.EndBeam()

        render.StartBeam(2)
        tmpColor:SetUnpacked(255, 255, 255, 0)
        render.AddBeam(skyPos, 200, 0, tmpColor)
        tmpColor:SetUnpacked(255, 255, 230, alpha * 100)
        render.AddBeam(groundPos, 80, 1, tmpColor)
        render.EndBeam()

        render.SetMaterial(matLightGlow)
        tmpColor:SetUnpacked(255, 255, 230, alpha * 150)
        render.DrawSprite(glowPos, 200, 200, tmpColor)

        if IsValid(ghost) then
            local ghostHeight = elapsed * 200
            local ghostAlpha = SmoothFade(timeLeft, beamDuration)
            tmpVec:SetUnpacked(pos.x, pos.y, pos.z + ghostHeight)
            ghost:SetPos(tmpVec)

            render.SetBlend(ghostAlpha * 0.6)
            render.SetColorModulation(1, 1, 0.9)
            ghost:DrawModel()
            render.SetBlend(1)
            render.SetColorModulation(1, 1, 1)
        end
    end)
end)
    net.Receive("RoyalDeath", function()
        local player = net.ReadEntity()
        if not IsValid(player) then return end
        local pos = net.ReadVector()

        local pitch = net.ReadFloat()
        local yaw = net.ReadFloat()
        local roll = net.ReadFloat()
        local angs = Angle(pitch, yaw, roll)

        sound.Play(Sound("zpn/sfx/zpn_partypopper_projectile_explosion.wav"), pos, 75, 80, 0.6)
        sound.Play(Sound("ambient/energy/whiteflash.wav"), pos, 75, 90, 0.7)

        local effectDuration = 5
        local effectEndTime = CurTime() + effectDuration
        local startTime = CurTime()

        local baseYaw = player:GetAngles().y
        local ghost = ClientsideModel(player:GetModel(), RENDERGROUP_TRANSLUCENT)
        if not IsValid(ghost) then return end
        ghost:SetRenderMode(RENDERMODE_TRANSCOLOR)
        ghost:SetPos(pos)
        ghost:SetAngles(Angle(0, baseYaw, 0))
        ghost:SetNoDraw(true)
        ghost:SetMaterial("models/debug/debugwhite")
        local sequence = ghost:LookupSequence("idle_all_01")
        if sequence < 0 then sequence = ghost:LookupSequence("idle") end
        ghost:SetSequence(math.max(sequence, 0))

        local skyPos = pos + Vector(0, 0, 1800)
        local glowPos = pos + Vector(0, 0, 5)
        local tmpColor = Color(255, 255, 255, 255)
        local tmpVec = Vector(0, 0, 0)
        local tmpVec2 = Vector(0, 0, 0)

        local royalDeep = Color(88, 32, 160)
        local royalMid = Color(138, 63, 214)
        local royalLight = Color(196, 140, 255)

        local spikes = 5
        local bandRadius = 15
        local spikeHeight = 20
        local bandHeight = 6

        local petals = {}
        for i = 1, 42 do
            table.insert(petals, {
                angle = math.Rand(0, math.pi * 2),
                radius = math.Rand(18, 70),
                speed = math.Rand(0.6, 1.3),
                rotSpeed = math.Rand(1.5, 3.5) * (math.random() > 0.5 and 1 or -1),
                size = math.Rand(6, 13),
                white = math.random() > 0.55,
                wobble = math.Rand(0, math.pi * 2),
                wobbleSpeed = math.Rand(2, 6)
            })
        end

        AddDeathEffect(ghost, effectEndTime, function(depth, skybox)
            if CurTime() >= effectEndTime then return end

            if depth or skybox then return end

            local elapsed = CurTime() - startTime
            local timeLeft = effectEndTime - CurTime()
            local alpha = SmoothFade(timeLeft, effectDuration)
            local riseIn = math.Clamp(elapsed / 0.8, 0, 1)

            local ghostHeight = elapsed * 150

            render.SetMaterial(matLampBeam)
            render.StartBeam(2)
            tmpColor:SetUnpacked(royalMid.r, royalMid.g, royalMid.b, 0)
            render.AddBeam(skyPos, 90, 0, tmpColor)
            tmpColor:SetUnpacked(royalMid.r, royalMid.g, royalMid.b, alpha * 170)
            render.AddBeam(pos, 45, 1, tmpColor)
            render.EndBeam()

            render.StartBeam(2)
            tmpColor:SetUnpacked(255, 255, 255, 0)
            render.AddBeam(skyPos, 34, 0, tmpColor)
            tmpColor:SetUnpacked(255, 255, 255, alpha * 220)
            render.AddBeam(pos, 14, 1, tmpColor)
            render.EndBeam()

            local crownZ = pos.z + ghostHeight + 84 + math.sin(elapsed * 2.2) * 3
            local crownYaw = elapsed * 1.4
            local crownAlpha = alpha * riseIn

            render.SetMaterial(matCrownBeam)

            for band = 0, 1 do
                local bz = crownZ + band * bandHeight
                render.StartBeam(25)
                for i = 0, 24 do
                    local a = crownYaw + (i / 24) * math.pi * 2
                    tmpVec:SetUnpacked(pos.x + math.cos(a) * bandRadius, pos.y + math.sin(a) * bandRadius, bz)
                    tmpColor:SetUnpacked(255, 255, 255, crownAlpha * 200)
                    render.AddBeam(tmpVec, 2.6, i / 24, tmpColor)
                end
                render.EndBeam()
            end

            for i = 1, spikes do
                local baseA = crownYaw + (i / spikes) * math.pi * 2
                local halfGap = math.pi / spikes * 0.72

                render.StartBeam(3)
                tmpVec:SetUnpacked(pos.x + math.cos(baseA - halfGap) * bandRadius, pos.y + math.sin(baseA - halfGap) * bandRadius, crownZ + bandHeight)
                tmpColor:SetUnpacked(royalMid.r, royalMid.g, royalMid.b, crownAlpha * 220)
                render.AddBeam(tmpVec, 3.4, 0, tmpColor)
                tmpVec:SetUnpacked(pos.x + math.cos(baseA) * (bandRadius * 0.92), pos.y + math.sin(baseA) * (bandRadius * 0.92), crownZ + bandHeight + spikeHeight)
                tmpColor:SetUnpacked(royalLight.r, royalLight.g, royalLight.b, crownAlpha * 240)
                render.AddBeam(tmpVec, 2.2, 0.5, tmpColor)
                tmpVec:SetUnpacked(pos.x + math.cos(baseA + halfGap) * bandRadius, pos.y + math.sin(baseA + halfGap) * bandRadius, crownZ + bandHeight)
                tmpColor:SetUnpacked(royalMid.r, royalMid.g, royalMid.b, crownAlpha * 220)
                render.AddBeam(tmpVec, 3.4, 1, tmpColor)
                render.EndBeam()
            end

            render.SetMaterial(matLightGlow)

            for i = 1, spikes do
                local tipA = crownYaw + (i / spikes) * math.pi * 2
                local pulse = 0.75 + 0.25 * math.sin(elapsed * 6 + i)
                tmpVec:SetUnpacked(pos.x + math.cos(tipA) * (bandRadius * 0.92), pos.y + math.sin(tipA) * (bandRadius * 0.92), crownZ + bandHeight + spikeHeight)
                tmpColor:SetUnpacked(255, 255, 255, crownAlpha * 230 * pulse)
                render.DrawSprite(tmpVec, 12 * pulse, 12 * pulse, tmpColor)

                local gemA = tipA + math.pi / spikes
                tmpVec2:SetUnpacked(pos.x + math.cos(gemA) * (bandRadius + 1), pos.y + math.sin(gemA) * (bandRadius + 1), crownZ + bandHeight * 0.5)
                tmpColor:SetUnpacked(royalDeep.r, royalDeep.g, royalDeep.b, crownAlpha * 250)
                render.DrawSprite(tmpVec2, 9, 9, tmpColor)
            end

            tmpColor:SetUnpacked(royalLight.r, royalLight.g, royalLight.b, crownAlpha * 120)
            tmpVec:SetUnpacked(pos.x, pos.y, crownZ + bandHeight + spikeHeight * 0.5)
            render.DrawSprite(tmpVec, 90, 90, tmpColor)

            local ringProgress = math.Clamp(elapsed / 1.1, 0, 1)
            if ringProgress < 1 then
                local ringRadius = 20 + ringProgress * 190
                local ringAlpha = (1 - ringProgress) * 190
                for i = 0, 27 do
                    local a = (i / 28) * math.pi * 2
                    tmpVec:SetUnpacked(pos.x + math.cos(a) * ringRadius, pos.y + math.sin(a) * ringRadius, pos.z + 6)
                    if i % 2 == 0 then
                        tmpColor:SetUnpacked(255, 255, 255, ringAlpha)
                    else
                        tmpColor:SetUnpacked(royalMid.r, royalMid.g, royalMid.b, ringAlpha)
                    end
                    render.DrawSprite(tmpVec, 14, 14, tmpColor)
                end
            end

            for _, p in ipairs(petals) do
                local heightProgress = ((elapsed * p.speed + p.wobble / 7) % 1)
                local currentHeight = heightProgress * 620
                local swirlRadius = p.radius * (1 - heightProgress * 0.55)
                local currentAngle = p.angle + elapsed * p.rotSpeed

                local wobbleX = math.sin(elapsed * p.wobbleSpeed + p.wobble) * 6
                local wobbleY = math.cos(elapsed * p.wobbleSpeed + p.wobble) * 6

                tmpVec:SetUnpacked(
                    pos.x + math.cos(currentAngle) * swirlRadius + wobbleX,
                    pos.y + math.sin(currentAngle) * swirlRadius + wobbleY,
                    pos.z + currentHeight
                )

                local petalAlpha = math.sin(heightProgress * math.pi) * alpha
                if p.white then
                    tmpColor:SetUnpacked(255, 255, 255, petalAlpha * 210)
                else
                    tmpColor:SetUnpacked(royalLight.r, royalLight.g, royalLight.b, petalAlpha * 210)
                end
                render.DrawSprite(tmpVec, p.size, p.size, tmpColor)
            end

            tmpColor:SetUnpacked(royalMid.r, royalMid.g, royalMid.b, alpha * 110)
            render.DrawSprite(glowPos, 220, 220, tmpColor)
            tmpColor:SetUnpacked(255, 255, 255, alpha * 150)
            render.DrawSprite(glowPos, 120, 120, tmpColor)

            if IsValid(ghost) then
                local ghostAlpha = SmoothFade(timeLeft, effectDuration)
                tmpVec:SetUnpacked(pos.x, pos.y, pos.z + ghostHeight)
                ghost:SetPos(tmpVec)
                ghost:SetAngles(Angle(0, baseYaw + elapsed * 40, 0))

                render.SetBlend(ghostAlpha * 0.65)
                render.SetColorModulation(0.9, 0.8, 1)
                ghost:DrawModel()
                render.SetBlend(1)
                render.SetColorModulation(1, 1, 1)
            end
        end)
    end)

