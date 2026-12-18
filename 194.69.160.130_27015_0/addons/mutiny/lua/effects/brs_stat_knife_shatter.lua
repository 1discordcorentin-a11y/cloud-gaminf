-- oink.industries
-- lua source: addons/mutiny/lua/effects/brs_stat_knife_shatter.lua
local BUBBLE_RADIUS = 38
local BUBBLE_SUBDIV = 6
local DEFAULT_SCALE = Vector(0.55, 0.55, 0.95)
local SHARD_LIFETIME = 0.70
local GRAVITY = Vector(0, 0, -280)

local shardMaterial = CreateMaterial("brs_statknife_shatter_v3", "UnlitGeneric", {
    ["$basetexture"] = "models/debug/debugwhite",
    ["$additive"]    = "1",
    ["$nocull"]      = "1",
    ["$vertexcolor"] = "1",
    ["$vertexalpha"] = "1",
})

local sphereTris = nil
local function buildSphereTris()
    if sphereTris then return sphereTris end
    local tris = {}
    local subdiv = BUBBLE_SUBDIV
    local step = math.pi / subdiv
    for i = 0, subdiv * 2 - 1 do
        for j = 0, subdiv - 1 do
            local theta1 = i * step
            local theta2 = (i + 1) * step
            local phi1   = -math.pi / 2 + j * step
            local phi2   = -math.pi / 2 + (j + 1) * step
            local function vec(t, p)
                return Vector(math.cos(p) * math.cos(t), math.cos(p) * math.sin(t), math.sin(p)) * BUBBLE_RADIUS
            end
            local v1 = vec(theta1, phi1)
            local v2 = vec(theta2, phi1)
            local v3 = vec(theta2, phi2)
            local v4 = vec(theta1, phi2)
            tris[#tris + 1] = { v1, v2, v3 }
            tris[#tris + 1] = { v1, v3, v4 }
        end
    end
    sphereTris = tris
    return tris
end

local function rotateAroundAxis(v, axis, angle)
    local cosA = math.cos(angle)
    local sinA = math.sin(angle)
    local dot = axis:Dot(v)
    local cross = axis:Cross(v)
    return v * cosA + cross * sinA + axis * dot * (1 - cosA)
end

function EFFECT:Init(data)
    self.Owner = data:GetEntity()
    self.Origin = data:GetOrigin()
    self.StartTime = CurTime()
    self.DieTime = self.StartTime + SHARD_LIFETIME + 0.2

    local SCALE
    if IsValid(self.Owner) then
        local mins, maxs = self.Owner:OBBMins(), self.Owner:OBBMaxs()
        local extent = (maxs - mins) * 0.5
        SCALE = Vector(
            (extent.x + 6) / BUBBLE_RADIUS,
            (extent.y + 6) / BUBBLE_RADIUS,
            (extent.z + 4) / BUBBLE_RADIUS
        )
        local localCenter = (mins + maxs) * 0.5
        self.Origin = self.Owner:LocalToWorld(localCenter)
    else
        SCALE = DEFAULT_SCALE
    end

    self.Shards = {}
    local tris = buildSphereTris()
    for i = 1, #tris do
        local t = tris[i]
        local localCenter = (t[1] + t[2] + t[3]) / 3
        local worldCenter = Vector(
            localCenter.x * SCALE.x,
            localCenter.y * SCALE.y,
            localCenter.z * SCALE.z
        )
        local outward = worldCenter:GetNormalized()
        local jitter = VectorRand() * 0.15
        local vel = (outward + jitter):GetNormalized() * math.Rand(50, 95) + Vector(0, 0, math.Rand(15, 35))

        local axis = VectorRand()
        axis:Normalize()

        self.Shards[#self.Shards + 1] = {
            center      = worldCenter,
            v1Off       = Vector(t[1].x * SCALE.x, t[1].y * SCALE.y, t[1].z * SCALE.z) - worldCenter,
            v2Off       = Vector(t[2].x * SCALE.x, t[2].y * SCALE.y, t[2].z * SCALE.z) - worldCenter,
            v3Off       = Vector(t[3].x * SCALE.x, t[3].y * SCALE.y, t[3].z * SCALE.z) - worldCenter,
            vel         = vel,
            axis        = axis,
            angVelocity = math.Rand(3, 7),
        }
    end

end

function EFFECT:Think()
    return CurTime() < self.DieTime
end

function EFFECT:Render()
    local elapsed = CurTime() - self.StartTime
    if elapsed > SHARD_LIFETIME then return end
    local fade = math.Clamp(1 - elapsed / SHARD_LIFETIME, 0, 1)
    local alpha = math.floor(fade * 195)
    if alpha <= 0 then return end

    local r = math.floor(210 * fade)
    local g = math.floor(35 * fade)
    local b = math.floor(35 * fade)
    local col = Color(r, g, b, alpha)

    local verts = {}
    for i = 1, #self.Shards do
        local s = self.Shards[i]
        local centerNow = self.Origin + s.center + s.vel * elapsed + 0.5 * GRAVITY * elapsed * elapsed
        local angle = s.angVelocity * elapsed
        local v1 = centerNow + rotateAroundAxis(s.v1Off, s.axis, angle)
        local v2 = centerNow + rotateAroundAxis(s.v2Off, s.axis, angle)
        local v3 = centerNow + rotateAroundAxis(s.v3Off, s.axis, angle)
        verts[#verts + 1] = { pos = v1, u = 0, v = 0, color = col }
        verts[#verts + 1] = { pos = v2, u = 1, v = 0, color = col }
        verts[#verts + 1] = { pos = v3, u = 0, v = 1, color = col }
    end

    if #verts == 0 then return end

    local m = Mesh()
    m:BuildFromTriangles(verts)
    render.SetMaterial(shardMaterial)
    m:Draw()
    m:Destroy()
end

