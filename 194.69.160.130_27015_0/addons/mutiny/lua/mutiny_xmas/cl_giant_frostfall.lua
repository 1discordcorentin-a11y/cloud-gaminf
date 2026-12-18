-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_frostfall.lua
local G = MutinyXmas.Giant
local up = Vector(0, 0, 1)
local powder = Material("particle/particle_smokegrenade")
local marks = CreateMaterial("mutiny_winter_frostfall_marks", "UnlitGeneric", {
    ["$basetexture"] = "nature/snowfloor001a", ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1"
})
local iceAlbedo = "zerochain/props_christmas/snowboss/zpn_snowboss_ice_diff"
local ice = CreateMaterial("mutiny_winter_frostfall_ice", "UnlitGeneric", {
    ["$basetexture"] = file.Exists("materials/" .. iceAlbedo .. ".vtf", "GAME") and iceAlbedo or "color/white",
    ["$vertexcolor"] = "1", ["$vertexalpha"] = "1", ["$translucent"] = "1", ["$nocull"] = "1"
})
local ivory = Color(225, 249, 249)
local snowdust = Color(202, 220, 223)
local falls = {}
G.Frostfalls = falls

local faultBeds = {
    {{-.93,-.17},{-.56,-.02},{-.38,-.13},{-.06,.05},{.24,-.09},{.57,-.04},{.89,.22},
        {-.45,.28},{-.63,.58},{.33,-.37},{.25,-.71},{.40,.25},{.59,.46}},
    {{-.76,-.50},{-.50,-.35},{-.44,-.17},{-.15,.09},{.14,.05},{.44,.28},{.79,.31},
        {-.39,.37},{-.29,.76},{.39,-.17},{.69,-.27},{.02,.40},{-.04,.64}}
}
local splits = {{3,8,2.6},{8,9,1.5},{5,10,3.1},{10,11,1.7},{6,12,1.6},{12,13,.8}}

local traceBudget = 0

local function surveyTrace(ray)
    if traceBudget == 0 then coroutine.yield() end
    traceBudget = traceBudget - 1
    return util.TraceLine(ray)
end

local function ground(pos, height)
    local ray = {start = pos + up*60, endpos = pos - up*88, mask = MASK_SOLID_BRUSHONLY}
    for pass = 1, 2 do
        local hit = surveyTrace(ray)
        if hit.Hit and not hit.StartSolid and not hit.HitSky and hit.HitNormal.z > .5 then
            if math.abs(hit.HitPos.z-pos.z) <= height + 3 then return hit.HitPos + up*3 end
            return
        end
        if pass == 1 then ray.start,ray.endpos = pos + up*(height+8),pos - up*(height+8) end
    end
end

local function sideways(a, b)
    return (b - a):Cross(up):GetNormalized()
end

local function makeSite(pos, index, cfg)
    local radius = cfg.Radius
    local center = pos + up * 3
    local ceiling = surveyTrace({start = center, endpos = center + up * 430, mask = MASK_SOLID_BRUSHONLY})
    local site = {center = center, rim = {}, banks = {}, shores = {}, seams = {}, cuts = {}, plates = {}, height = math.Clamp(ceiling.Fraction * 430 - 12, 45, 400)}
    local seed = math.floor(pos.x / 31) * 11 + math.floor(pos.y / 29) * 17 + index * 7
    local yaw = math.rad(seed % 360)
    local dir = Vector(math.cos(yaw), math.sin(yaw), 0)
    local side = Vector(-dir.y, dir.x, 0)
    for i = 1, 16 do
        local theta = (i - 1 + .12 * math.sin(i * 2.8 + seed)) * math.pi / 8 + yaw
        local offset = Vector(math.cos(theta), math.sin(theta), 0) * radius
        local edge = ground(pos + offset, cfg.Height)
        local bank = (.5 + .5 * math.cos(theta*2 - yaw + .9*math.sin(theta*3)))^1.4
        local scoured = .5 + .5*math.sin(theta*3 + yaw + .6*math.cos(theta*7))
        if edge then
            local lip = ground(pos + offset*(.97-.11*bank), cfg.Height)
            local wash = ground(pos + offset*(.89-.42*bank), cfg.Height)
            site.rim[i] = edge
            if lip and wash then site.banks[i] = {edge=edge, lip=lip, wash=wash, density=.17+.43*bank+.4*scoured} end
        end
    end
    for i = 1,16 do
        local a,b = site.banks[i],site.banks[i % 16 + 1]
        if a and b then site.shores[#site.shores+1] = {a,b} end
    end
    local points = {}
    for i, p in ipairs(faultBeds[1 + seed % #faultBeds]) do
        points[i] = ground(pos + (dir*p[1] + side*p[2])*radius, cfg.Height)
    end
    local function cut(a, b, width, start)
        if not points[a] or not points[b] then return end
        site.cuts[#site.cuts + 1] = {a=points[a], b=points[b], side=sideways(points[a],points[b]), width=width, start=start}
    end
    for i = 1, 6 do cut(i, i+1, 3.4 + 2 * math.sin(i*math.pi/7), (i-1)*.045) end
    site.trunk = #site.cuts
    for i, split in ipairs(splits) do cut(split[1], split[2], split[3], .18 + i*.065) end
    for _, face in ipairs({{2,3,8,9}, {5,4,11,10}, {6,7,13,12}}) do
        local a,b,c,d = points[face[1]],points[face[2]],points[face[3]],points[face[4]]
        if a and b and c and d then site.plates[#site.plates+1] = {a,b,c,d} end
    end
    for i, vertex in ipairs({4,2,6,8,10}) do
        local fork = points[vertex] or (i == 1 and center)
        if fork then
            local eject = (fork-center+dir*(12+i*2)):GetNormalized()
            site.seams[#site.seams+1] = {fork=fork, foot=fork, dir=eject, side=Vector(-eject.y,eject.x,0)}
        end
    end
    return site
end

local function nearestFirst(a, b)
    return a.distance < b.distance
end

function G.ReadFrostfall()
    local ent, start, count = net.ReadEntity(), net.ReadFloat(), net.ReadUInt(4)
    local points = {}
    for i = 1, count do points[i] = net.ReadVector() end
    local cfg = G.Cfg().Frostfall
    if not cfg or not IsValid(ent) or count > cfg.MaxSites then return end
    if count == 0 then falls[ent] = nil return end
    if falls[ent] and falls[ent].start >= start then return end
    local age = CurTime() - start
    if age >= cfg.Windup + cfg.Linger then return end
    local sites = {}
    local eye = EyePos()
    for i, pos in ipairs(points) do sites[i] = {pos = pos, index = i, distance = pos:DistToSqr(eye)} end
    table.sort(sites, nearestFirst)
    falls[ent] = {start = start, sites = sites, sortedFrom = eye, warned = age > 0.75, broken = age > cfg.Windup + 0.24}
end

local profile = {{-.89,.14,.03},{-.25,-.75,.11},{.75,-.38,0},{.91,.43,.06},
    {-.68,.12,-.35},{-.31,-.6,-.43},{.62,-.31,-.25},{.75,.36,-.28},{.14,-.08,-1}}
local facets = {{1,2,3,1},{1,3,4,1},{1,5,2,2},{5,6,2,2},{2,6,3,1},{6,7,3,1},
    {3,7,4,3},{7,8,4,3},{4,8,1,2},{8,5,1,2},{5,9,6,2},{6,9,7,1},{7,9,8,3},{8,9,5,2}}
local values = {{225,235,231},{147,179,187},{83,115,135}}
local corners = {}
for i = 1, #profile do corners[i] = Vector() end

local function needle(p, dir, side, width, height, index, alpha)
    for i, v in ipairs(profile) do
        local a, b = width * v[1], width * (v[2] - .43 * v[3])
        corners[i]:SetUnpacked(p.x + side.x * a + dir.x * b, p.y + side.y * a + dir.y * b, p.z + height * v[3])
    end
    for _, f in ipairs(facets) do
        local rgb = values[f[4]]
        for j = 1, 3 do
            local k = f[j]
            local v = profile[k]
            mesh.Position(corners[k])
            mesh.TexCoord(0, .25 + index * .047 + .11 * v[1], .26 - .25 * v[3])
            mesh.Color(rgb[1], rgb[2], rgb[3], alpha)
            mesh.AdvanceVertex()
        end
    end
end

local function corner(pos, r, g, b, a)
    mesh.Position(pos)
    mesh.TexCoord(0,pos.x/106,pos.y/106)
    mesh.Color(r,g,b,a)
    mesh.AdvanceVertex()
end

local function groundMark(site, growing, detail, opacity)
    local cuts = detail > .005 and #site.cuts or site.trunk
    local quads = #site.shores*2 + cuts*2 + #site.plates
    if quads == 0 then return end
    render.SetMaterial(marks)
    mesh.Begin(MATERIAL_QUADS, quads)
    for i, plate in ipairs(site.plates) do
        local weight = opacity * math.Clamp((growing - .12*i)*2.3,0,1)
        corner(plate[1],163,182,190,110*weight)
        corner(plate[2],207,218,220,142*weight)
        corner(plate[3],176,194,201,13*weight)
        corner(plate[4],140,171,181,6*weight)
    end
    for _, shore in ipairs(site.shores) do
        local bank,nextBank = shore[1],shore[2]
        local a = opacity * bank.density
        local b = opacity * nextBank.density
        corner(bank.edge,49,62,67,74*a)
        corner(nextBank.edge,49,62,67,74*b)
        corner(nextBank.lip,218,230,227,198*b)
        corner(bank.lip,218,230,227,198*a)
        corner(bank.lip,218,230,227,198*a)
        corner(nextBank.lip,218,230,227,198*b)
        corner(nextBank.wash,174,203,207,0)
        corner(bank.wash,174,203,207,0)
    end
    for i = 1,cuts do
        local cut = site.cuts[i]
        local extend = math.Clamp((growing-cut.start)*2.7,0,1)
        local a,b = cut.a,LerpVector(extend,cut.a,cut.b)
        local width = cut.side*cut.width*(.55+.45*growing)
        local strength = opacity*extend*(i > site.trunk and detail or 1)
        corner(a-width,39,55,62,200*strength)
        corner(b-width*.49,45,61,68,205*strength)
        corner(b,39,55,62,228*strength)
        corner(a,39,55,62,228*strength)
        corner(a,211,230,233,193*strength)
        corner(b,211,230,233,170*strength)
        corner(b+width*.58,179,206,208,0)
        corner(a+width,179,206,208,0)
    end
    mesh.End()
end

local function drawSite(site, age, cfg, detailLevel, visibility)
    local detail = detailLevel > .005
    local growing = math.Clamp(age / cfg.Windup, 0, 1)
    local after = math.max(0, age - cfg.Windup)
    local opacity = (1 - math.Clamp(after / cfg.Linger, 0, 1)) * visibility
    ivory.a = math.floor(240 * opacity)
    local floor = site.center
    groundMark(site, growing, detailLevel, opacity)
    local drop = math.Clamp((growing - .72) / .28, 0, 1)
    local fadeIn = math.Clamp(growing * 3, 0, 1)
    local chipped = detail and after > 0
    if chipped then
        local drift = after / cfg.Linger
        local rise = math.sin(drift * math.pi)
        render.SetMaterial(powder)
        snowdust.a = math.floor(160 * opacity * detailLevel * math.min(1, after * 29))
        for i, seam in ipairs(site.seams) do
            local eject = seam.fork + seam.dir * (drift * 112) + up * (7 + rise * (29 + i * 4))
            render.DrawSprite(eject, 28 + 85 * drift, 19 + 59 * drift, snowdust)
            seam.chip = eject + seam.side * (9 + drift * 23) + up * rise * 28
        end
    end
    render.SetMaterial(ice)
    mesh.Begin(MATERIAL_TRIANGLES, #facets * (detail and #site.seams or 1) * (chipped and 2 or 1))
    for i, seam in ipairs(site.seams) do
        if detail or i == 1 then
            local size = (i == 1 and 28 or 13 + i) * fadeIn
            local length = (i == 1 and 104 or 44 + 7 * i) * fadeIn
            local at = i == 1 and floor or seam.foot
            local top = at + up * ((site.height - 13 * i) * (1 - drop * drop) + length * .68 * drop - after * 47)
            local alpha = i==1 and ivory.a or ivory.a*detailLevel
            needle(top, seam.dir, seam.side, size, length, i, alpha)
            if chipped then needle(seam.chip, seam.side, seam.dir, 4.5 * opacity, 15 * opacity, i, ivory.a*detailLevel) end
        end
    end
    mesh.End()
    if after > 0 and detail and not site.glinted then
        site.glinted = true
        local em = ParticleEmitter(floor)
        if em then
            for _ = 1, math.ceil(12 * detailLevel) do
                local p = em:Add("effects/fleck_glass" .. math.random(1, 3), floor + up * math.Rand(8, 40) + VectorRand() * 10)
                if p then
                    p:SetVelocity(VectorRand() * 140 + up * math.Rand(60, 200))
                    p:SetDieTime(math.Rand(0.8, 1.4))
                    p:SetStartAlpha(255)
                    p:SetEndAlpha(0)
                    p:SetStartSize(math.Rand(2.5, 6))
                    p:SetEndSize(1)
                    p:SetRoll(math.Rand(0, 360))
                    p:SetRollDelta(math.Rand(-9, 9))
                    p:SetColor(ivory.r, ivory.g, ivory.b)
                    p:SetGravity(Vector(0, 0, -680))
                    p:SetCollide(true)
                    p:SetBounce(0.25)
                end
            end
            em:Finish()
        end
    end
end

hook.Add("Think", "MutinyXmas.Frostfall", function()
    local eye, now = EyePos(), CurTime()
    local cfg = G.Cfg().Frostfall
    if not cfg then return end
    traceBudget = 64
    for ent, fall in pairs(falls) do
        local age = now - fall.start
        if not IsValid(ent) or ent:GetPhase() ~= G.Phase.Fight or age >= cfg.Windup + cfg.Linger then
            falls[ent] = nil
        else
            local nearest, best
            for _, site in ipairs(fall.sites) do
                local d = site.pos:DistToSqr(eye)
                if traceBudget > 0 and d <= 3850^2 and not site.shape then
                    site.survey = site.survey or coroutine.wrap(makeSite)
                    site.shape = site.survey(site.pos, site.index, cfg)
                    if site.shape then site.survey,site.ready = nil,now end
                end
                if not best or d < best then nearest, best = site, d end
            end
            if nearest and best < 2200^2 then
                if not fall.warned then
                    fall.warned = true
                    sound.Play("ambient/levels/citadel/weapon_disintegrate2.wav", nearest.pos + up * 115, 85, 139, .64)
                end
                if age >= cfg.Windup and not fall.broken then
                    fall.broken = true
                    sound.Play("physics/glass/glass_largesheet_break1.wav", nearest.pos, 91, 79, .94)
                    sound.Play("physics/concrete/boulder_impact_hard2.wav", nearest.pos, 87, 72, .76)
                    util.ScreenShake(nearest.pos, 3.1, 8, .33, 640)
                end
            end
        end
    end
end)

hook.Add("PostDrawTranslucentRenderables", "MutinyXmas.Frostfall", function(depth, sky, sky3d)
    if depth or sky or sky3d then return end
    local cfg = G.Cfg().Frostfall
    if not cfg then return end
    local eye, now = render.GetViewSetup(true).origin, CurTime()
    for _, fall in pairs(falls) do
        local age = now - fall.start
        if age >= 0 and age < cfg.Windup + cfg.Linger then
            if eye:DistToSqr(fall.sortedFrom) > 64^2 then
                for _, site in ipairs(fall.sites) do site.distance = site.pos:DistToSqr(eye) end
                table.sort(fall.sites, nearestFirst)
                fall.sortedFrom = eye
            end
            for rank, site in ipairs(fall.sites) do
                local d = site.pos:Distance(eye)
                local dt = math.max(0, now - (site.lastDraw or site.ready or now))
                site.lastDraw = now
                local goal = rank <= 4 and math.Clamp((1360-d)/410,0,1) or 0
                site.detail = math.Approach(site.detail or 0, goal, math.min(dt,.08)*4)
                if site.shape and d < 3650 then
                    local visibility = math.Clamp((3650-d)/520,0,1) * math.Clamp((now-site.ready)*7,0,1)
                    drawSite(site.shape, age, cfg, site.detail, visibility)
                end
            end
        end
    end
end)

hook.Add("MutinyXmas.EventChanged", "MutinyXmas.Frostfall", function(id, event)
    if id == "giant" and not event then table.Empty(falls) end
end)

