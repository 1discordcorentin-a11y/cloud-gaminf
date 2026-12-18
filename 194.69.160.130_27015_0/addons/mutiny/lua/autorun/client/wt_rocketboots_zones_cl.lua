-- oink.industries
-- lua source: addons/mutiny/lua/autorun/client/wt_rocketboots_zones_cl.lua
local SEGMENTS = 48
local DRAW_DIST = 3500
local DRAW_DIST2 = DRAW_DIST * DRAW_DIST
local LABEL_TEXT = "NO ROCKET BOOTS"
local LABEL_FONT = "JobCreator:64"

local flagCount = 0
local rings = {}
local radius = 1000
local radiusIn2 = radius * radius
local radiusOut2 = 1100 * 1100
local heightUp = 600
local heightUpOut = 660
local heightDown = 250
local heightDownOut = 275

local matBeam = Material("sprites/light_glow02_add")
local matWall = CreateMaterial("WTRB_ZoneWall", "UnlitGeneric", {
    ["$basetexture"] = "color/white",
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
    ["$translucent"] = 1,
    ["$nocull"] = 1
})

local segDir = {}
for s = 0, SEGMENTS do
    local a = (s / SEGMENTS) * math.pi * 2
    segDir[s] = { math.cos(a), math.sin(a) }
end

local function BuildRings()
    for i = 1, flagCount do
        local ring = rings[i]
        local c = ring.center
        local base = {}
        local mid = {}
        local top = {}
        for s = 0, SEGMENTS do
            local d = segDir[s]
            local x = c.x + d[1] * radius
            local y = c.y + d[2] * radius
            base[s] = Vector(x, y, c.z - heightDown)
            mid[s] = Vector(x, y, c.z + 6)
            top[s] = Vector(x, y, c.z + heightUp)
        end
        ring.base = base
        ring.mid = mid
        ring.top = top
        ring.wasInside = false
    end
end

local function RequestSync()
    net.Start("WTRB.Zones")
    net.SendToServer()
end

local function EnsureSync()
    timer.Create("WTRB.SyncRetry", 8, 10, function()
        if flagCount > 0 then
            timer.Remove("WTRB.SyncRetry")
            return
        end
        RequestSync()
    end)
end

net.Receive("WTRB.Zones", function()
    flagCount = net.ReadUInt(6)
    rings = {}
    for i = 1, flagCount do
        local x = net.ReadFloat()
        local y = net.ReadFloat()
        local z = net.ReadFloat()
        local active = net.ReadBool()
        rings[i] = { center = Vector(x, y, z), active = active }
    end
    local rIn = net.ReadUInt(12)
    local rOut = net.ReadUInt(12)
    local upIn = net.ReadUInt(14)
    local upOut = net.ReadUInt(14)
    local downIn = net.ReadUInt(14)
    local downOut = net.ReadUInt(14)

    if rIn > 0 then radius = rIn end
    if upIn > 0 then heightUp = upIn end
    if downIn > 0 then heightDown = downIn end

    radiusIn2 = radius * radius
    if rOut > 0 then radiusOut2 = rOut * rOut else radiusOut2 = radiusIn2 end
    if upOut > 0 then heightUpOut = upOut else heightUpOut = heightUp end
    if downOut > 0 then heightDownOut = downOut else heightDownOut = heightDown end

    BuildRings()
    if flagCount > 0 then
        timer.Remove("WTRB.SyncRetry")
    end
end)

hook.Add("InitPostEntity", "WTRB.Setup", function()
    if XeninUI and XeninUI.CreateFont then
        XeninUI:CreateFont(LABEL_FONT, 64)
    else
        surface.CreateFont(LABEL_FONT, {
            font = "Montserrat Medium",
            size = 66,
            weight = 500,
            extended = true
        })
    end

    timer.Simple(15, EnsureSync)
end)

hook.Remove("Think", "WTRB.Chip")

if IsValid(LocalPlayer()) then
    if MutinyEvent and MutinyEvent.RemoveChip then
        MutinyEvent.RemoveChip("wtrb_blocked")
    end
    if XeninUI and XeninUI.CreateFont then
        XeninUI:CreateFont(LABEL_FONT, 64)
    end
    EnsureSync()
end

local colWall = Color(252, 29, 59, 0)
local colWallUpper = Color(252, 29, 59, 0)
local colEdge = Color(252, 29, 59, 0)
local colEdgeSoft = Color(252, 29, 59, 0)
local colLabel = Color(255, 255, 255, 0)
local colLabelShadow = Color(0, 0, 0, 0)
local labelAng = Angle(0, 0, 0)
local labelPos = Vector(0, 0, 0)

hook.Add("PostDrawTranslucentRenderables", "WTRB.DrawRings", function(depth, skybox)
    if depth or skybox then return end
    if flagCount == 0 then return end

    local lp = LocalPlayer()
    if not IsValid(lp) or not lp:Alive() then return end

    local wep = lp:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "rocketboots" then return end

    local eye = EyePos()
    local feet = lp:GetPos()
    local now = CurTime()
    local pulseSlow = math.sin(now * 2.5) * 0.15 + 0.85
    local pulseFast = math.sin(now * 6) * 0.25 + 0.75
    local eyeYaw = EyeAngles().y

    for i = 1, flagCount do
        local ring = rings[i]
        if not ring.active then continue end

        local c = ring.center
        local d2 = eye:DistToSqr(c)
        if d2 > DRAW_DIST2 then continue end

        local base = ring.base
        if not base then continue end
        local mid = ring.mid
        local top = ring.top

        local fade = math.Clamp((DRAW_DIST2 - d2) / (DRAW_DIST2 * 0.55), 0, 1)
        local dx = feet.x - c.x
        local dy = feet.y - c.y
        local dz = feet.z - c.z
        local flat2 = dx * dx + dy * dy
        local inside
        if ring.wasInside then
            inside = flat2 <= radiusOut2 and dz <= heightUpOut and dz >= -heightDownOut
        else
            inside = flat2 <= radiusIn2 and dz <= heightUp and dz >= -heightDown
        end
        ring.wasInside = inside
        local pulse = inside and pulseFast or pulseSlow

        colWall.a = (inside and 46 or 26) * pulse * fade
        colWallUpper.a = (inside and 18 or 10) * pulse * fade
        colEdge.a = (inside and 235 or 165) * pulse * fade
        colEdgeSoft.a = (inside and 130 or 90) * pulse * fade

        render.SetMaterial(matWall)
        for s = 0, SEGMENTS - 1 do
            render.DrawQuad(base[s], base[s + 1], mid[s + 1], mid[s], colWallUpper)
        end
        for s = 0, SEGMENTS - 1 do
            render.DrawQuad(mid[s], mid[s + 1], top[s + 1], top[s], colWall)
        end

        render.SetMaterial(matBeam)
        render.StartBeam(SEGMENTS + 1)
        for s = 0, SEGMENTS do
            render.AddBeam(mid[s], 10, s / 4, colEdge)
        end
        render.EndBeam()

        render.StartBeam(SEGMENTS + 1)
        for s = 0, SEGMENTS do
            render.AddBeam(top[s], 6, s / 4, colEdgeSoft)
        end
        render.EndBeam()

        render.StartBeam(SEGMENTS + 1)
        for s = 0, SEGMENTS do
            render.AddBeam(base[s], 6, s / 4, colEdgeSoft)
        end
        render.EndBeam()

        if fade > 0.15 then
            labelPos.x = c.x
            labelPos.y = c.y
            labelPos.z = c.z + 170
            labelAng.p = 0
            labelAng.y = eyeYaw - 90
            labelAng.r = 90

            colLabel.a = 230 * pulse * fade
            colLabelShadow.a = 180 * pulse * fade

            cam.Start3D2D(labelPos, labelAng, 0.5)
                draw.SimpleText(LABEL_TEXT, LABEL_FONT, 2, 2, colLabelShadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                draw.SimpleText(LABEL_TEXT, LABEL_FONT, 0, 0, colLabel, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            cam.End3D2D()
        end
    end
end)

