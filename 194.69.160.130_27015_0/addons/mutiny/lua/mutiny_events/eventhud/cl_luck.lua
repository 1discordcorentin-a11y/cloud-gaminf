-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/eventhud/cl_luck.lua
MTLuck = MTLuck or {}
local L = MTLuck
L.notes = L.notes or {}
L.active = false
L.startTime = 0
L.holdTime = 10
L.burst = false
L.color = Color(255, 215, 80)
if IsValid(L.csm) then L.csm:Remove() end
L.csm = nil

local TITLES = { ["2x Case Luck"] = true, ["4x Case Luck"] = true }
L.Titles = TITLES
local REVEAL = 3.3
local CASE_MODEL = "models/sterling/brickwall_lootbox_plastic.mdl"
local mat_glow = Material("sprites/light_glow02_add")

local caseRT, caseMat, caseBuilt
local cloverRT, cloverMat, cloverBuilt

local function ss() return ScrH() / 1080 end

local function buildClover()
    cloverRT = GetRenderTarget("mtluck_clover_v1", 128, 128)
    cloverMat = cloverMat or CreateMaterial("mtluck_clover_v1_mat", "UnlitGeneric", {
        ["$basetexture"] = cloverRT:GetName(),
        ["$translucent"] = "1",
        ["$vertexalpha"] = "1",
        ["$vertexcolor"] = "1",
    })
    local leaves = { { 42, 44 }, { 86, 44 }, { 42, 88 }, { 86, 88 } }
    render.PushRenderTarget(cloverRT)
    render.OverrideAlphaWriteEnable(true, true)
    render.Clear(0, 0, 0, 0, true, true)
    cam.Start2D()
        draw.RoundedBox(4, 61, 66, 7, 52, Color(64, 138, 66))
        for _, p in ipairs(leaves) do
            draw.RoundedBox(27, p[1] - 27, p[2] - 27, 54, 54, Color(33, 112, 49))
        end
        for _, p in ipairs(leaves) do
            draw.RoundedBox(24, p[1] - 24, p[2] - 24, 48, 48, Color(58, 170, 74))
        end
        for _, p in ipairs(leaves) do
            draw.RoundedBox(8, p[1] - 16, p[2] - 16, 18, 18, Color(126, 214, 138, 190))
        end
        draw.RoundedBox(11, 64 - 12, 64 - 12, 24, 24, Color(46, 148, 62))
    cam.End2D()
    render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()
    cloverBuilt = true
end

local function buildCase()
    if not IsValid(L.csm) then
        L.csm = ClientsideModel(CASE_MODEL)
        if IsValid(L.csm) then L.csm:SetNoDraw(true) end
    end
    if not IsValid(L.csm) then return false end
    local mn, mx = L.csm:GetRenderBounds()
    local diag = mn:Distance(mx)
    if diag < 1 then return false end

    caseRT = GetRenderTarget("mtluck_case_v12", 256, 256)
    caseMat = caseMat or CreateMaterial("mtluck_case_v12_mat", "UnlitGeneric", {
        ["$basetexture"] = caseRT:GetName(),
        ["$translucent"] = "1",
        ["$vertexalpha"] = "1",
        ["$vertexcolor"] = "1",
    })

    local center = (mn + mx) * 0.5
    local camAng = Angle(22, 32, 0)
    local camPos = center - camAng:Forward() * diag * 1.5

    render.PushRenderTarget(caseRT)
    render.Clear(0, 0, 0, 0, true, true)
    render.ClearDepth()
    cam.Start3D(camPos, camAng, 32, 0, 0, 256, 256, 1, diag * 8)
        render.SuppressEngineLighting(true)
        render.SetColorModulation(0.32, 0.86, 1.0)
        render.SetBlend(1)
        render.SetModelLighting(4, 1.7, 1.7, 1.7)
        render.SetModelLighting(2, 1.3, 1.3, 1.3)
        render.SetModelLighting(0, 0.85, 0.85, 0.85)
        render.SetModelLighting(3, 0.34, 0.34, 0.4)
        render.SetModelLighting(1, 0.28, 0.28, 0.34)
        render.SetModelLighting(5, 0.18, 0.18, 0.22)
        render.OverrideAlphaWriteEnable(true, true)
        L.csm:SetupBones()
        L.csm:DrawModel()
        render.OverrideAlphaWriteEnable(false)
        render.SetColorModulation(1, 1, 1)
        render.SuppressEngineLighting(false)
    cam.End3D()
    render.PopRenderTarget()
    caseBuilt = true
    return true
end

local function addNote(mat, t)
    t.mat = mat
    t.rot = math.Rand(0, 360)
    t.rotSpd = math.Rand(-80, 80)
    t.born = CurTime()
    t.sway = math.Rand(0, math.pi * 2)
    t.swaySpd = math.Rand(1.1, 2.4)
    L.notes[#L.notes + 1] = t
end

local function spawnFaller()
    local s = ss()
    local useCase = caseBuilt and (not cloverBuilt or math.random() < 0.6)
    local mat = useCase and caseMat or cloverMat
    if not mat then return end
    local sz = (useCase and math.Rand(48, 72) or math.Rand(30, 46)) * s
    addNote(mat, { 
        x = math.Rand(0, ScrW()),
        y = -math.Rand(30, 160) * s,
        vx = math.Rand(-22, 22),
        vy = math.Rand(38, 95),
        grav = math.Rand(55, 110),
        w = sz,
        aspect = 1.0,
        life = math.Rand(3.8, 6.8),
        swayAmp = math.Rand(12, 32) * s, u = 0, v = 0 })
end

hook.Add("MutinyEvent.Started", "MTLuck.Start", function(opts)
    if not opts or not TITLES[tostring(opts.title or "")] then return end
    L.active = true
    L.startTime = CurTime()
    L.holdTime = math.max(tonumber(opts.holdTime) or 10, 1)
    L.fallUntil = L.holdTime + 4
    L.burst = false
    L.color = IsColor(opts.color) and opts.color or Color(255, 215, 80)
end)

hook.Add("MutinyEvent.Ended", "MTLuck.End", function()
    L.active = false
end)

hook.Add("HUDPaint", "MTLuck.Render", function()
    local ct = CurTime()
    local dt = FrameTime()
    local s = ss()

    if L.active then
        if not cloverBuilt then buildClover() end
        if not caseBuilt then buildCase() end
        local elapsed = ct - L.startTime
        local cx, cy = ScrW() / 2, ScrH() / 2
        local col = L.color

        if elapsed < REVEAL then
            local p = elapsed / REVEAL
            if math.random() < (0.2 + p * 0.8) then spawnFaller() end
            local gs = (0.25 + p * 0.85) * 270 * s
            surface.SetMaterial(mat_glow)
            surface.SetDrawColor(col.r, col.g, col.b, 14 + p * 40)
            surface.DrawTexturedRect(cx - gs, cy - gs, gs * 2, gs * 2)
        else
            if not L.burst then
                L.burst = true
                for i = 1, 28 do spawnFaller() end
            end
            if elapsed < (L.fallUntil or L.holdTime) and math.random() < 0.5 then spawnFaller() end
        end

        if caseBuilt and elapsed >= REVEAL then
            local ga = elapsed > L.holdTime and math.Clamp(1 - ((elapsed - L.holdTime) / 1.5), 0, 1) or 1
            local tp = math.Clamp((elapsed - REVEAL) / 0.7, 0, 1)
            local ep = 1 - (1 - tp) ^ 5
            local a = ep * 255 * ga
            local titleY = cy - 30 * s + (1 - ep) * 50 * s
            local iw = 150 * s * (0.55 + ep * 0.45)
            local ih = iw
            local iy = titleY - 100 * s
            surface.SetMaterial(mat_glow)
            surface.SetDrawColor(col.r, col.g, col.b, a * 0.45)
            surface.DrawTexturedRect(cx - iw, iy - iw, iw * 2, iw * 2)
            surface.SetMaterial(caseMat)
            surface.SetDrawColor(255, 255, 255, a)
            surface.DrawTexturedRectRotated(cx, iy, iw, ih, -4)
            if cloverBuilt then
                local clw = iw * 0.52
                surface.SetMaterial(cloverMat)
                surface.SetDrawColor(255, 255, 255, a)
                surface.DrawTexturedRectRotated(cx + iw * 0.32, iy - ih * 0.4, clw, clw, 14)
            end
        end
    end

    if #L.notes == 0 then return end
    for i = #L.notes, 1, -1 do
        local n = L.notes[i]
        local age = ct - n.born
        if age > n.life then
            table.remove(L.notes, i)
        else
            n.vy = n.vy + n.grav * dt
            n.x = n.x + n.vx * dt + math.sin(ct * n.swaySpd + n.sway) * n.swayAmp * dt
            n.y = n.y + n.vy * dt
            n.rot = n.rot + n.rotSpd * dt
            local a = 255
            if age < 0.4 then a = 255 * (age / 0.4) end
            if age > n.life - 1.5 then a = 255 * ((n.life - age) / 1.5) end
            local flutter = math.abs(math.cos(math.rad(n.rot)))
            surface.SetMaterial(n.mat)
            surface.SetDrawColor(255, 255, 255, a)
            surface.DrawTexturedRectRotated(n.x, n.y, n.w, n.w * (n.aspect or 1) * flutter, n.rot * 0.25)
        end
    end
end)

