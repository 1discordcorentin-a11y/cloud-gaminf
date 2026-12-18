-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/tracers/cl_effect.lua
local beam = Material("trails/plasma")
local core = Material("trails/laser")
local glow = Material("sprites/light_glow02_add")
local splash = Material("effects/splashwake1")
if splash:IsError() then splash = glow end
local mist = Material("particle/particle_smokegrenade")
if mist:IsError() then mist = glow end
local function WaterMaterial(name, texture, transform)
    local parameters = {
        ["$basetexture"] = texture,
        ["$translucent"] = "1",
        ["$vertexcolor"] = "1",
        ["$vertexalpha"] = "1",
        ["$nocull"] = "1",
        ["$additive"] = "0"
    }
    if transform then parameters["$basetexturetransform"] = transform end
    local material = CreateMaterial(name, "UnlitGeneric", parameters)
    if material:IsError() then return end
    local base = material:GetTexture("$basetexture")
    local baseName = base and base:GetName()
    if not baseName or baseName == "" or baseName == "error" then return end
    return material
end
local waterFallback = WaterMaterial("MUTINYTracerWaterFallback_2026101004", "effects/splash4") or glow
local waterSpray = WaterMaterial("MUTINYTracerWaterSpray_2026101004", "effects/splash2") or waterFallback
local waterDrop = WaterMaterial("MUTINYTracerWaterDropFlow_2026101004", "particle/water/waterdrop_001a") or waterSpray
local atan2 = math.atan2 or math.atan
local remoteTracers, remoteSplashes = 0, 0
local ownTracers, ownCursor = {}, 0

local quad = { Vector(), Vector(), Vector(), Vector() }

local function DropletPosition(target, origin, drop, elapsed)
    local travel = (1 - math.exp(-drop.drag * elapsed)) / drop.drag
    local bend = elapsed * elapsed
    local ox, oy, oz = origin:Unpack()
    target:SetUnpacked(
        ox + drop.vx * travel + drop.cx * bend,
        oy + drop.vy * travel + drop.cy * bend,
        oz + drop.vz * travel + drop.cz * bend - drop.gravity * bend
    )
end

local function Release(effect)
    if effect.CountedTracer then
        if effect.OwnTracerSlot then
            if ownTracers[effect.OwnTracerSlot] == effect then ownTracers[effect.OwnTracerSlot] = nil end
        else
            remoteTracers = math.max(0, remoteTracers - 1)
        end
        effect.CountedTracer = nil
    end
    if effect.CountedSplash then
        remoteSplashes = math.max(0, remoteSplashes - 1)
        effect.CountedSplash = nil
    end
end

function MUTINY_ConfigureTracerEffect(effect, tint, royal)
    effect.CustomisationVersion = 2026101004
    function effect:Init(data)
        self.BirthTime = CurTime()
        local own = bit.band(data:GetFlags(), 2) ~= 0
        if own then
            ownCursor = ownCursor % 256 + 1
            local previous = ownTracers[ownCursor]
            if previous then previous.DieTime = self.BirthTime Release(previous) end
            ownTracers[ownCursor] = self
            self.OwnTracerSlot = ownCursor
        else
            if remoteTracers >= 192 then self.DieTime = self.BirthTime return end
            remoteTracers = remoteTracers + 1
        end
        self.CountedTracer = true
        self.StartPos = data:GetStart()
        if IsValid(data:GetEntity()) then
            self.StartPos = self:GetTracerShootPos(self.StartPos, data:GetEntity(), data:GetAttachment())
        end
        self.EndPos = data:GetOrigin()
        self:SetRenderBoundsWS(self.StartPos, self.EndPos, Vector(128, 128, 128))
        self.Dist = self.StartPos:Distance(self.EndPos)
        self.LifeTime = 0.75
        self.DieTime = CurTime() + self.LifeTime
        self.TextureEnd = self.Dist / 10 * math.Rand(-2, 2)
        self.BeamColor = Color(tint.r, tint.g, tint.b)
        self.CoreColor = Color(255, 255, 255)
        self.GlowColor = Color(220, 190, 255)
        if bit.band(data:GetFlags(), 1) ~= 0 and data:GetNormal():LengthSqr() > 0.5 and (own or remoteSplashes < 48) then
            if not own then
                remoteSplashes = remoteSplashes + 1
                self.CountedSplash = true
            end
            self.ImpactNormal = data:GetNormal():GetNormalized()
            self.ImpactPos = self.EndPos + self.ImpactNormal * 1.1
            self.ImpactColor = Color(tint.r, tint.g, tint.b)
            self.MistColor = Color(tint.r, tint.g, tint.b)
            self.WetHighlight = Color(255, 255, 255)
            self.ImpactRotation = math.Rand(0, 360)
            self.Droplets = {}
            self.MainDroplets = {}
            self.Wisps = {}
            local angles = self.ImpactNormal:Angle()
            local right, up = angles:Right(), angles:Up()
            local nx, ny, nz = self.ImpactNormal:Unpack()
            local rx, ry, rz = right:Unpack()
            local ux, uy, uz = up:Unpack()
            local firstLobe, secondLobe = math.Rand(0, math.pi * 2), math.Rand(0, math.pi * 2)
            for i = 1, 24 do
                local cluster = math.Rand(0, 1)
                local angle
                if cluster < 0.42 then
                    angle = firstLobe + math.Rand(-1.05, 1.05)
                elseif cluster < 0.84 then
                    angle = secondLobe + math.Rand(-1.05, 1.05)
                else
                    angle = math.Rand(0, math.pi * 2)
                end
                local c, s = math.cos(angle), math.sin(angle)
                local ax, ay, az = rx * c + ux * s, ry * c + uy * s, rz * c + uz * s
                local tx, ty, tz = ux * c - rx * s, uy * c - ry * s, uz * c - rz * s
                local main = i <= 12
                local roll = math.rad(math.Rand(-12, 12))
                local push = main and math.Rand(210, 290) or math.Rand(180, 290)
                local spread = main and math.Rand(85, 190) or math.Rand(110, 250)
                local lift = math.Rand(70, 110)
                local swirl = math.Rand(-50, 50)
                local drift = math.Rand(-25, 25)
                local drop = {
                    main = main,
                    vx = nx * push + ax * spread,
                    vy = ny * push + ay * spread,
                    vz = nz * push + az * spread + lift,
                    cx = tx * swirl + ax * drift,
                    cy = ty * swirl + ay * drift,
                    cz = tz * swirl + az * drift,
                    size = main and math.Rand(12, 18) or math.Rand(3.5, 7),
                    aspect = math.Rand(0.68, 1.12),
                    life = main and math.Rand(0.40, 0.52) or math.Rand(0.13, 0.30),
                    delay = main and math.Rand(0, 0.025) or math.Rand(0, 0.05),
                    drag = main and math.Rand(2.6, 3.5) or math.Rand(3.5, 5.5),
                    gravity = math.Rand(250, 350),
                    tailTime = main and math.Rand(0.025, 0.05) or 0,
                    tailLife = main and math.Rand(0.11, 0.18) or 0,
                    tailScale = main and math.Rand(0.32, 0.52) or 0,
                    rollCos = math.cos(roll),
                    rollSin = math.sin(roll),
                    rotation = 0,
                    position = Vector(),
                    tail = main and Vector() or nil,
                    fade = 0,
                    tailFade = 0,
                    tailSize = 0
                }
                self.Droplets[i] = drop
                if main then
                    self.MainDroplets[#self.MainDroplets + 1] = drop
                end
            end
            for i = 1, 1 do
                local angle = math.Rand(0, math.pi * 2)
                local radial = right * math.cos(angle) + up * math.sin(angle)
                self.Wisps[i] = {
                    velocity = self.ImpactNormal * math.Rand(35, 55) + radial * math.Rand(15, 30),
                    position = Vector(),
                    life = math.Rand(0.10, 0.16),
                    delay = 0,
                    size = math.Rand(12, 16),
                    aspect = math.Rand(1.2, 1.65)
                }
            end
        end
        if royal then
            self.Sparkles = {}
            for i = 1, math.Clamp(math.floor(self.Dist / 220), 3, 12) do
                self.Sparkles[i] = {
                    pos = LerpVector(math.Rand(0.05, 0.95), self.StartPos, self.EndPos) + VectorRand() * math.Rand(2, 9),
                    size = math.Rand(4, 10),
                    phase = math.Rand(0, math.pi * 2)
                }
            end
        end
    end

    function effect:Think()
        if self.DieTime ~= nil and CurTime() < self.DieTime then return true end
        Release(self)
        return false
    end

    function effect:OnRemove() Release(self) end

    function effect:RenderSplash()
        if not self.ImpactPos then return end
        local age = CurTime() - self.BirthTime
        local remaining = math.Clamp(1 - age / 0.55, 0, 1)
        if remaining <= 0 then return end
        local size = 16 + math.min(age / 0.12, 1) * 26
        self.ImpactColor.a = 215 * remaining * remaining
        render.SetMaterial(splash)
        render.DrawQuadEasy(self.ImpactPos, self.ImpactNormal, size, size, self.ImpactColor, self.ImpactRotation)
        local view = EyeAngles()
        local pitch, yaw, roll = math.rad(view.p), math.rad(view.y), math.rad(view.r)
        local sp, cp, sy, cy, sr, cr = math.sin(pitch), math.cos(pitch), math.sin(yaw), math.cos(yaw), math.sin(roll), math.cos(roll)
        local rx, ry, rz = -sr * sp * cy + cr * sy, -sr * sp * sy - cr * cy, -sr * cp
        local ux, uy, uz = cr * sp * cy + sr * sy, cr * sp * sy - sr * cy, cr * cp
        render.SetMaterial(waterDrop)
        local currentMaterial = waterDrop
        for _, drop in ipairs(self.Droplets) do
            local elapsed = age - drop.delay
            drop.fade = 0
            drop.tailFade = 0
            if elapsed >= 0 and elapsed < drop.life then
                local progress = elapsed / drop.life
                local fade = math.Clamp((1 - progress) / 0.3, 0, 1)
                fade = fade * fade * (3 - 2 * fade) * (1 - progress * 0.28)
                DropletPosition(drop.position, self.ImpactPos, drop, elapsed)
                local dx = drop.position.x - self.ImpactPos.x
                local dy = drop.position.y - self.ImpactPos.y
                local dz = drop.position.z - self.ImpactPos.z
                local planeDistance = dx * self.ImpactNormal.x + dy * self.ImpactNormal.y + dz * self.ImpactNormal.z
                fade = fade * math.Clamp(planeDistance / 3, 0, 1)
                    * math.Clamp((112 - math.max(math.abs(dx), math.abs(dy), math.abs(dz))) / 12, 0, 1)
                if drop.main then
                    local tailTime = math.min(elapsed, drop.tailTime * (1 - progress * 0.8))
                    DropletPosition(drop.tail, self.ImpactPos, drop, elapsed - tailTime)
                end
                drop.fade = fade
                if fade > 0 then
                    local headSize = drop.size * (1 - progress * 0.25)
                    local material = drop.main and waterDrop or waterSpray
                    if material ~= currentMaterial then
                        render.SetMaterial(material)
                        currentMaterial = material
                    end
                    self.ImpactColor.a = 245 * fade
                    local height = drop.main and headSize * (0.42 + 0.58 * math.exp(-drop.drag * elapsed)) or headSize
                    if drop.main then
                        local speed = math.exp(-drop.drag * elapsed)
                        local vx = drop.vx * speed + 2 * drop.cx * elapsed
                        local vy = drop.vy * speed + 2 * drop.cy * elapsed
                        local vz = drop.vz * speed + 2 * (drop.cz - drop.gravity) * elapsed
                        local screenX, screenY = vx * rx + vy * ry + vz * rz, vx * ux + vy * uy + vz * uz
                        local screenSpeed = math.sqrt(screenX * screenX + screenY * screenY)
                        if screenSpeed > 0.001 then screenX, screenY = screenX / screenSpeed, screenY / screenSpeed
                        else screenX, screenY = 0, 1 end
                        local flowX = screenX * drop.rollCos - screenY * drop.rollSin
                        local flowY = screenX * drop.rollSin + screenY * drop.rollCos
                        drop.rotation = math.deg(atan2(flowY, flowX))
                        local halfWidth, halfHeight = headSize * drop.aspect * 0.5, height * 0.5
                        local wx, wy, wz = (rx * flowY - ux * flowX) * halfWidth,
                            (ry * flowY - uy * flowX) * halfWidth, (rz * flowY - uz * flowX) * halfWidth
                        local hx, hy, hz = (rx * flowX + ux * flowY) * halfHeight,
                            (ry * flowX + uy * flowY) * halfHeight, (rz * flowX + uz * flowY) * halfHeight
                        local px, py, pz = drop.position:Unpack()
                        for index, corner in ipairs(quad) do
                            local horizontal = (index == 1 or index == 4) and -1 or 1
                            local vertical = index <= 2 and 1 or -1
                            corner:SetUnpacked(px + wx * horizontal + hx * vertical,
                                py + wy * horizontal + hy * vertical,
                                pz + wz * horizontal + hz * vertical)
                        end
                        render.DrawQuad(quad[1], quad[2], quad[3], quad[4], self.ImpactColor)
                    else
                        render.DrawSprite(drop.position, headSize * drop.aspect, height, self.ImpactColor)
                    end
                    if drop.main and elapsed < drop.tailLife then
                        local tailProgress = elapsed / drop.tailLife
                        drop.tailSize = headSize * drop.tailScale * (1 - tailProgress * 0.45)
                        drop.tailFade = fade * (1 - tailProgress)
                    end
                end
            end
        end
        render.SetMaterial(waterSpray)
        for _, drop in ipairs(self.MainDroplets) do
            if drop.tailFade > 0 then
                self.ImpactColor.a = 210 * drop.tailFade
                render.DrawSprite(drop.tail, drop.tailSize * drop.aspect, drop.tailSize, self.ImpactColor)
            end
        end

        render.SetMaterial(mist)
        for _, wisp in ipairs(self.Wisps) do
            local elapsed = age - wisp.delay
            if elapsed >= 0 and elapsed < wisp.life then
                local progress = elapsed / wisp.life
                local fade = math.min(elapsed / 0.025, 1) * (1 - progress)
                local travel = (1 - math.exp(-5 * elapsed)) / 5
                wisp.position:SetUnpacked(
                    self.ImpactPos.x + wisp.velocity.x * travel,
                    self.ImpactPos.y + wisp.velocity.y * travel,
                    self.ImpactPos.z + wisp.velocity.z * travel
                )
                local wispSize = wisp.size + progress * 12
                self.MistColor.a = 45 * fade
                render.DrawSprite(wisp.position, wispSize * wisp.aspect, wispSize, self.MistColor)
            end
        end
        render.SetMaterial(glow)
        if age >= 0 and age < 0.075 then
            local flash = 1 - age / 0.075
            self.WetHighlight.a = 235 * flash * flash
            local coreSize = 6 + flash * 12
            render.DrawSprite(self.ImpactPos, coreSize, coreSize, self.WetHighlight)
        end
    end

    function effect:Render()
        if not self.DieTime or not self.BeamColor then return end
        local remaining = math.Clamp((self.DieTime - CurTime()) / self.LifeTime, 0, 1)
        if remaining <= 0 then return end
        local fade = remaining * remaining * (3 - 2 * remaining)
        self.BeamColor.a = 230 * fade
        render.SetMaterial(beam)
        render.DrawBeam(self.StartPos, self.EndPos, remaining * (royal and 7.67 or 6.25), 0, self.TextureEnd, self.BeamColor)
        self:RenderSplash()
        if not royal then return end
        self.CoreColor.a = 255 * fade
        render.SetMaterial(core)
        render.DrawBeam(self.StartPos, self.EndPos, remaining * 3, 0, self.Dist / 24, self.CoreColor)
        render.SetMaterial(glow)
        local now = CurTime()
        for _, sparkle in ipairs(self.Sparkles) do
            local pulse = 0.6 + 0.4 * math.sin(now * 9 + sparkle.phase)
            self.GlowColor.a = 200 * fade * pulse
            render.DrawSprite(sparkle.pos, sparkle.size * pulse, sparkle.size * pulse, self.GlowColor)
        end
    end
end

