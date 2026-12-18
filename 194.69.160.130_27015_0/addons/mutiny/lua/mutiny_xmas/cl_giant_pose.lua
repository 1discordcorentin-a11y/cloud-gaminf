-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_giant_pose.lua
local G = MutinyXmas.Giant
G.Pose = G.Pose or {}
local P = G.Pose

local function warp(points, t, from, to)
    if not istable(points) or #points < 2 then return t end
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        if t <= b[from] or i == #points then
            local span = b[from] - a[from]
            if span <= 0 then return b[to] end
            return a[to] + (t - a[from]) * (b[to] - a[to]) / span
        end
    end
    return t
end

function G.Warp(points, age) return warp(points, age, 1, 2) end
function G.Unwarp(points, clip) return warp(points, clip, 2, 1) end

local function slope(prev, current, following, before, after)
    local incoming = (current - prev) / before
    local outgoing = (following - current) / after
    if incoming * outgoing <= 0 then return 0 end
    return 3 * (before + after) / ((before + 2 * after) / incoming + (2 * before + after) / outgoing)
end

local LOOPS = {Stride = true, Rest = true}
local LIMB = {l_alm_jnt = true, l_ellbow_jnt = true, l_hand_jnt = true, l_finger_jnt = true}
local ROLE = {main_jnt = "main", hip_jnt = "hip", shoulder_jnt = "back", head_jnt = "head"}

local function prepare()
    if not P.Tracks then return false end
    if P.Source == P.Tracks then return true end
    P.Source = P.Tracks
    P.Clips = {}
    P.Roles = {}
    for j, bind in ipairs(P.Bones or {}) do P.Roles[j] = LIMB[bind[1]] and "limb" or ROLE[bind[1]] end
    for name, keys in pairs(P.Tracks) do
        local frames = {}
        for i, key in ipairs(keys) do
            local bones = {}
            for b, bind in ipairs(P.Bones) do
                local value = key[bind[1]]
                if value then
                    local n = #value
                    local last = i > 1 and frames[i - 1].bones[b]
                    local sign = 1
                    if last then
                        local dot = 0
                        for j = n - 3, n do dot = dot + last[j] * value[j] end
                        if dot < 0 then sign = -1 end
                    end
                    local row = {}
                    for j = 1, n do row[j] = value[j] * (j > n - 4 and sign or 1) end
                    bones[b] = row
                end
            end
            frames[i] = {t = key[1], bones = bones, slopes = {}}
        end
        for i, frame in ipairs(frames) do
            local prev, following = frames[i-1], frames[i+1]
            if LOOPS[name] then
                prev = prev or frames[#frames-1]
                following = following or frames[2]
            end
            for b, row in pairs(frame.bones) do
                local tangents = {}
                for j, v in ipairs(row) do
                    if prev and following then
                        local before, after = frame.t - prev.t, following.t - frame.t
                        if before <= 0 then before = before + 1 end
                        if after <= 0 then after = after + 1 end
                        tangents[j] = slope(prev.bones[b][j], v, following.bones[b][j], before, after)
                    else
                        tangents[j] = 0
                    end
                end
                frame.slopes[b] = tangents
            end
        end
        P.Clips[name] = frames
    end
    return true
end

local function rig(ent)
    local model = ent:GetModel()
    local r = ent.MutinyGiantRig
    if r and r.model == model and r.bind == P.Bones then return r end
    r = {model = model, bind = P.Bones, ids = {}, matrices = {}, values = {}, axes = {}}
    for b, bind in ipairs(P.Bones) do
        local id = ent:LookupBone(bind[1])
        if not id or id < 0 then return end
        r.ids[b] = id
        r.matrices[b] = Matrix()
    end
    ent.MutinyGiantRig = r
    return r
end

local function transform(m, px, py, pz, x, y, z, w)
    local norm = 2 / math.max(x*x + y*y + z*z + w*w, .00001)
    local xx, xy, xz = x*x*norm, x*y*norm, x*z*norm
    local yy, yz, zz = y*y*norm, y*z*norm, z*z*norm
    local wx, wy, wz = w*x*norm, w*y*norm, w*z*norm
    m:SetField(1,1,1-yy-zz) m:SetField(1,2,xy-wz) m:SetField(1,3,xz+wy) m:SetField(1,4,px)
    m:SetField(2,1,xy+wz) m:SetField(2,2,1-xx-zz) m:SetField(2,3,yz-wx) m:SetField(2,4,py)
    m:SetField(3,1,xz-wy) m:SetField(3,2,yz+wx) m:SetField(3,3,1-xx-yy) m:SetField(3,4,pz)
end

local DRIFTS = {Hush = true, Whitebreath = true}
local TURN = 0.35

local function smooth(t)
    t = math.Clamp(t, 0, 1)
    return t*t*(3-2*t)
end

P.StrideRamp = 0.35

function P.StrideRise(ent, now)
    local edge = ent.GetNW2Float and ent:GetNW2Float("MutinyXmas.StrideEdge", 0) or 0
    if edge > 0 then return math.Clamp((now - edge) / P.StrideRamp, 0, 1) end
    if edge < 0 then return 1 - math.Clamp((now + edge) / P.StrideRamp, 0, 1) end
end

local function stridePhase(ent, now)
    local rise = P.StrideRise(ent, now)
    local weight = rise and smooth(rise) or ent.GetStrideWeight and ent:GetStrideWeight() or 0
    local phase = ent.GetStrideCycle and ent:GetStrideCycle() or 0
    if ent.GetStrideAt then phase = phase + math.Clamp(now - ent:GetStrideAt(), 0, 0.24) * ent:GetStrideRate() end
    return phase % 1, weight
end

function P.Blend(ent, name, now)
    if name == "Stride" or name == "Breach" or not ent.GetNW2String or ent:GetPhase() ~= G.Phase.Fight
        or ent:GetNW2String("MutinyXmas.GiantAct", "") ~= name or not P.StrideRise(ent, now) then return 0, 0, 0 end
    local cycle, weight = stridePhase(ent, now)
    local start = ent:GetNW2Float("MutinyXmas.GiantActAt", now)
    local free = ent:GetNW2Float("MutinyXmas.GiantFreeAt", 0)
    local body = weight
    if DRIFTS[name] and not (free > 0 and free >= start) then
        local age, ac = now - start, G.Cfg()[name]
        local finish = ac and ac.Duration and smooth((age - ac.Duration + TURN) / TURN) or 0
        body = weight * math.max(1 - smooth(age / TURN), finish)
    end
    return body, weight, cycle
end

local function locate(frames, elapsed)
    if #frames < 2 then return frames[1], frames[1], 1, 0, 0, 0 end
    local index = 2
    while index < #frames and elapsed > frames[index].t do index = index + 1 end
    local a, b = frames[index-1], frames[index]
    local segment = b.t - a.t
    local t = math.Clamp((elapsed - a.t) / segment, 0, 1)
    local s = 1 - t
    return a, b, s*s*(1+2*t), t*t*(3-2*t), t*s*s*segment, -t*t*s*segment
end

local function sample(v, bind, j, weight, a, b, aa, ab, da, db)
    local row = a.bones[j]
    local px, py, pz = bind[3], bind[4], bind[5]
    local x, y, z, w = bind[6], bind[7], bind[8], bind[9]
    if not row then return px, py, pz, x, y, z, w end
    local nextRow, va, vb = b.bones[j], a.slopes[j], b.slopes[j]
    for k = 1, #row do v[k] = aa*row[k] + ab*nextRow[k] + da*va[k] + db*vb[k] end
    local offset = #row - 4
    if offset > 0 then px, py, pz = Lerp(weight,px,v[1]), Lerp(weight,py,v[2]), Lerp(weight,pz,v[3]) end
    local qx, qy, qz, qw = v[offset+1], v[offset+2], v[offset+3], v[offset+4]
    if weight >= 1 then return px, py, pz, qx, qy, qz, qw end
    if x*qx+y*qy+z*qz+w*qw < 0 then x,y,z,w = -x,-y,-z,-w end
    return px, py, pz, Lerp(weight,x,qx), Lerp(weight,y,qy), Lerp(weight,z,qz), Lerp(weight,w,qw)
end

function P.StrideHome()
    if P.Home or not prepare() or not P.Clips.Stride then return P.Home or 0 end
    local best, v = -1, {}
    for i = 0, 63 do
        local a, b, aa, ab, da, db = locate(P.Clips.Stride, i / 64)
        local least = 1
        for j, bind in ipairs(P.Bones) do
            local _, _, _, x, y, z, w = sample(v, bind, j, 1, a, b, aa, ab, da, db)
            local size = math.sqrt(x*x+y*y+z*z+w*w)
            least = math.min(least, math.abs(x*bind[6]+y*bind[7]+z*bind[8]+w*bind[9]) / size)
        end
        if least > best then best, P.Home = least, i / 64 end
    end
    return P.Home
end

P.WearShape = {Sink = 40, Hip = 5.5, Back = 10.5, Droop = 19, Roll = 9, Limp = .74, ActLimp = .35, Rate = .8, Breath = 3.1}

function P.Tier(life)
    return life > .75 and 0 or life > .5 and 1 or life > .25 and 2 or 3
end

function P.Wear(ent, now)
    local life = ent.GetArmour and ent:GetArmour() or 1
    local tier = P.Tier(life)
    local w = ent.MutinyWear
    if not w then
        w = {d = tier / 3, at = now, phase = 0}
        ent.MutinyWear = w
    end
    local dt = math.Clamp(now - w.at, 0, .5)
    w.at = now
    local d = math.Approach(w.d, tier / 3, dt * P.WearShape.Rate)
    w.d, w.tier = d, tier
    w.phase = (w.phase + dt / (P.WearShape.Breath - 1.15 * d)) % 1
    return w
end

local function turnBy(x, y, z, w, ax, ay, az, angle)
    if angle == 0 then return x, y, z, w end
    local h = math.rad(angle) * .5
    local s, c = math.sin(h), math.cos(h)
    local bx, by, bz = ax * s, ay * s, az * s
    return w*bx + x*c + y*bz - z*by, w*by - x*bz + y*c + z*bx, w*bz + x*by - y*bx + z*c, w*c - x*bx - y*by - z*bz
end

local function bend(wear, role, j, act, px, py, pz, x, y, z, w)
    local d, shape = wear.d, P.WearShape
    local breath = math.sin(wear.phase * math.pi * 2) * (.25 + .75 * d)
    if role == "main" then
        pz = pz - shape.Sink * d - 2.6 * breath
    elseif role == "hip" then
        x, y, z, w = turnBy(x, y, z, w, 0, 1, 0, shape.Hip * d)
        x, y, z, w = turnBy(x, y, z, w, 1, 0, 0, shape.Roll * .3 * d)
    elseif role == "back" then
        x, y, z, w = turnBy(x, y, z, w, 0, 1, 0, shape.Back * d - 2.4 * breath)
    elseif role == "head" then
        x, y, z, w = turnBy(x, y, z, w, 0, 1, 0, shape.Droop * d + 1.6 * breath)
        x, y, z, w = turnBy(x, y, z, w, 1, 0, 0, shape.Roll * d)
    elseif role == "limb" then
        local limp = math.Clamp((d - .34) / .66, 0, 1) * (act and shape.ActLimp or shape.Limp)
        local frames = limp > 0 and P.Clips.Limp
        local row = frames and frames[1].bones[j]
        if row then
            local n = #row
            local qx, qy, qz, qw = row[n-3], row[n-2], row[n-1], row[n]
            if x*qx + y*qy + z*qz + w*qw < 0 then qx, qy, qz, qw = -qx, -qy, -qz, -qw end
            x, y, z, w = Lerp(limp, x, qx), Lerp(limp, y, qy), Lerp(limp, z, qz), Lerp(limp, w, qw)
        end
    end
    return px, py, pz, x, y, z, w
end

local CALM = {Fall = true, Breach = true}
local GAITS = {Stride = true, Rest = true}

P.FallCracks = {6.24, 6.86, 7.38, 7.85, 8.22, 8.53}
P.FallHush = 8.84

function P.Shiver(t)
    local fall = G.Cfg().Fall or {}
    local cracks, hush = fall.Crack or P.FallCracks, fall.Hush or P.FallHush
    local from = fall.Frost and fall.Frost[1] or 4.16
    if t < from or t >= hush then return 0 end
    local held = smooth((t - from) / 2.3) * .9 * (1 - smooth((t - hush + .3) / .3))
    local jolt = 0
    for _, c in ipairs(cracks) do
        if t >= c and t < c + .4 then jolt = math.max(jolt, 1 - (t - c) / .4) end
    end
    return held + 2.6 * jolt * jolt
end

local SHIVER = {hip = {.6, 13.1}, back = {1, 11.3}, head = {1.4, 9.7}}

local function shiver(role, j, t, amount, x, y, z, w)
    local s = SHIVER[role]
    if not s then return x, y, z, w end
    local a = amount * s[1]
    x, y, z, w = turnBy(x, y, z, w, 0, 1, 0, a * math.sin(t * s[2] * 6.2832 + j * 1.7))
    return turnBy(x, y, z, w, 1, 0, 0, a * .7 * math.sin(t * s[2] * 4.9 + j * 2.9))
end

function P.Matrices(ent, name, elapsed, strength)
    if not prepare() then return false end
    local frames = P.Clips[name]
    if not frames then return false end
    local r = rig(ent)
    if not r then return false end
    local a, b, aa, ab, da, db = locate(frames, elapsed)
    local weight = math.Clamp(strength or 1, 0, 1)
    local now = CurTime()
    local body, arms, cycle = P.Blend(ent, name, now)
    local wear = not CALM[name] and P.Wear(ent, now)
    local act = not GAITS[name]
    local quake = name == "Fall" and P.Shiver(elapsed) or 0
    local sa, sb, saa, sab, sda, sdb
    if arms > 0 and P.Clips.Stride then sa, sb, saa, sab, sda, sdb = locate(P.Clips.Stride, cycle) end
    r.turns = r.turns or {}
    local base = Matrix()
    base:SetTranslation(ent:GetPos())
    base:SetAngles(ent:GetAngles())
    local scale = ent:GetModelScale()
    base:Scale(Vector(scale,scale,scale))
    for j, bind in ipairs(P.Bones) do
        local px, py, pz, x, y, z, w = sample(r.values, bind, j, weight, a, b, aa, ab, da, db)
        local mix = sa and (string.find(bind[1], "^[rl]_") and arms or body) or 0
        if mix <= 0 or mix >= 1 then r.turns[j] = nil end
        if mix > 0 then
            local ox, oy, oz, qx, qy, qz, qw = sample(r.values, bind, j, 1, sa, sb, saa, sab, sda, sdb)
            if mix < 1 then
                r.turns[j] = r.turns[j] or x*qx+y*qy+z*qz+w*qw < 0 and -1 or 1
                local turn = r.turns[j]
                qx,qy,qz,qw = qx*turn,qy*turn,qz*turn,qw*turn
            end
            px, py, pz = Lerp(mix,px,ox), Lerp(mix,py,oy), Lerp(mix,pz,oz)
            x, y, z, w = Lerp(mix,x,qx), Lerp(mix,y,qy), Lerp(mix,z,qz), Lerp(mix,w,qw)
        end
        local role = wear and P.Roles[j]
        if role then px, py, pz, x, y, z, w = bend(wear, role, j, act, px, py, pz, x, y, z, w) end
        if quake > 0 and P.Roles[j] then x, y, z, w = shiver(P.Roles[j], j, elapsed, quake, x, y, z, w) end
        local localMatrix = r.matrices[j]
        transform(localMatrix, px,py,pz,x,y,z,w)
        local parent = bind[2] > 0 and r.axes[bind[2]] or base
        r.axes[j] = parent * localMatrix
    end
    return r.axes, r.ids
end

function P.Apply(ent, name, elapsed, strength)
    local matrices, ids = P.Matrices(ent, name, elapsed, strength)
    if not matrices then return false end
    for i, matrix in ipairs(matrices) do ent:SetBoneMatrix(ids[i], matrix) end
    return true
end

P.FadeTime = 0.26

local function quat(m, s)
    local a, b, c = m:GetField(1,1) / s, m:GetField(1,2) / s, m:GetField(1,3) / s
    local d, e, f = m:GetField(2,1) / s, m:GetField(2,2) / s, m:GetField(2,3) / s
    local g, h, i = m:GetField(3,1) / s, m:GetField(3,2) / s, m:GetField(3,3) / s
    local trace = a + e + i
    if trace > 0 then
        local k = math.sqrt(trace + 1) * 2
        return (h - f) / k, (c - g) / k, (d - b) / k, k / 4
    elseif a > e and a > i then
        local k = math.sqrt(math.max(1 + a - e - i, 0.00001)) * 2
        return k / 4, (b + d) / k, (c + g) / k, (h - f) / k
    elseif e > i then
        local k = math.sqrt(math.max(1 + e - a - i, 0.00001)) * 2
        return (b + d) / k, k / 4, (f + h) / k, (c - g) / k
    end
    local k = math.sqrt(math.max(1 + i - a - e, 0.00001)) * 2
    return (c + g) / k, (f + h) / k, k / 4, (d - b) / k
end

function P.Fading(ent)
    local f = ent.MutinyGiantFade
    return f and f.at and CurTime() - f.at < P.FadeTime or false
end

function P.Fade(ent, key, posed)
    local r = rig(ent)
    if not r then return end
    local f = ent.MutinyGiantFade
    if not f or f.rig ~= r then
        f = {rig = r, last = {}, from = {}, out = {}, raw = {}, target = {}}
        ent.MutinyGiantFade = f
    end
    local now, scale = CurTime(), ent:GetModelScale()
    local base = Matrix()
    base:SetTranslation(ent:GetPos())
    base:SetAngles(ent:GetAngles())
    local inverse = base:GetInverseTR()
    local dt = now - (f.seen or 0)
    local worst = 0
    for j, id in ipairs(r.ids) do
        local world = posed and r.axes[j] or ent:GetBoneMatrix(id)
        f.target[j] = world and inverse * world or false
        if world then
            local v = f.target[j]:GetTranslation()
            if f.raw[j] then worst = math.max(worst, v:DistToSqr(f.raw[j])) end
            f.raw[j] = v
        end
    end
    local leap = math.max(60, 3600 * dt)
    if f.key ~= key or worst > leap * leap then
        local fresh = f.key ~= nil and dt < 0.3
        f.key, f.at = key, fresh and now or nil
        if fresh then
            for j, m in pairs(f.last) do
                local v = m:GetTranslation()
                f.from[j] = {v.x, v.y, v.z, quat(m, scale)}
            end
        end
    end
    f.seen = now
    local t = f.at and smooth((now - f.at) / P.FadeTime) or 1
    for j, id in ipairs(r.ids) do
        local at = f.target[j]
        if at then
            local from = t < 1 and f.from[j]
            if from then
                local v = f.raw[j]
                local x, y, z, w = quat(at, scale)
                local sign = x*from[4] + y*from[5] + z*from[6] + w*from[7] < 0 and -1 or 1
                local out = f.out[j] or Matrix()
                f.out[j] = out
                transform(out, Lerp(t, from[1], v.x), Lerp(t, from[2], v.y), Lerp(t, from[3], v.z),
                    Lerp(t, from[4]*sign, x), Lerp(t, from[5]*sign, y), Lerp(t, from[6]*sign, z), Lerp(t, from[7]*sign, w))
                out:Scale(Vector(scale, scale, scale))
                ent:SetBoneMatrix(id, base * out)
                at = out
            end
            f.last[j] = f.last[j] or Matrix()
            f.last[j]:Set(at)
        end
    end
    if t >= 1 then f.at = nil end
end

P.FallLength = 16.5
P.RestLength = 2.03

function P.FallClock(ent, now)
    local at = G.FallStart and G.FallStart(ent)
    if not at then
        ent.DyingSeen = ent.DyingSeen or now
        at = ent.DyingSeen
    end
    local fall = G.Cfg().Fall
    local span = fall and fall.Shatter or P.FallLength
    local length = fall and fall.Length or P.FallLength
    return math.max(now - at, 0) * length / math.max(span, 1)
end

function P.Performance(ent)
    local now = CurTime()
    local cfg = G.Cfg()
    if ent:GetPhase() == G.Phase.Dying then
        if not P.Tracks or not P.Tracks.Fall then return end
        return "Fall", P.FallClock(ent, now), 1
    end
    local rising = GetGlobal2Float("MutinyXmas.GiantRise", -1)
    if ent:GetPhase() == G.Phase.Approach and rising >= 0 then
        local age = now - rising - cfg.Arrival.Breach
        if age >= 0 and age <= 10/3 then return "Breach", age, 1 end
    end
    local act = ent:GetNW2String("MutinyXmas.GiantAct", "")
    local start = act ~= "" and ent:GetNW2Float("MutinyXmas.GiantActAt", now) or now
    local free = act ~= "" and ent:GetNW2Float("MutinyXmas.GiantFreeAt", 0) or 0
    local released = free > 0 and free >= start and P.StrideRise(ent, now) == 1
    if act ~= "" and not released and ent:GetPhase() == G.Phase.Fight then
        local age = now - start
        if act == "Charge" then
            local stop = ent:GetNW2Float("MutinyXmas.GiantStopAt", 0)
            if stop >= start and stop <= now then age = 2.65 + (now - stop) * 0.95 / math.max(cfg.Charge.Recovery, 0.1) end
        elseif act == "Whitebreath" then
            local stop = ent:GetNW2Float("MutinyXmas.BreathCrackAt", 0)
            if stop > start and now >= stop then
                local t = math.Clamp((now - stop) / 1.35, 0, 1)
                age = Lerp(t * t * (3 - 2 * t), age, cfg.Whitebreath.Duration)
            end
        end
        local warp = cfg[act] and cfg[act].Warp
        if warp and G.Warp then age = G.Warp(warp, age) end
        return act, age, 1
    end
    local phase, weight = stridePhase(ent, now)
    if weight > .01 then return "Stride", phase, weight end
    local stage = ent:GetPhase()
    if (stage == G.Phase.Fight or stage == G.Phase.Leave) and P.Tracks and P.Tracks.Rest then
        return "Rest", (now / P.RestLength) % 1, 1
    end
end

