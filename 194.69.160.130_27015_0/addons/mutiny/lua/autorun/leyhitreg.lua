-- oink.industries
-- lua source: addons/mutiny/lua/autorun/leyhitreg.lua
if SERVER then
    AddCSLuaFile()
end

LeyHitreg = LeyHitreg or {}
LeyHitreg.Disabled = true

MTYHitreg = MTYHitreg or {}
local H = MTYHitreg
H.Version = 3
H.Flag = 134217728
H.FireHooks = H.FireHooks or {}
H.Stats = H.Stats or {shots = 0, claims = 0, agreed = 0, regrouped = 0, recovered = 0, blocked = 0, rejected = 0}

local IsValid = IsValid
local band, bxor, rshift, lshift, tobit = bit.band, bit.bxor, bit.rshift, bit.lshift, bit.tobit
local FLAG = H.Flag
local HOOK = "MTYHitreg"
local NET = "MTYHitreg.Hello"
local GOLDEN = 1640531527
local SECONDARY = {m9k_effect_mad_ricochet_trace = true, m9k_effect_mad_penetration_trace = true}

local function mul32(a, b)
    return tobit(band(a, 0xFFFF) * b + lshift(tobit(rshift(a, 16) * b), 16))
end

local function mix(x)
    x = bxor(x, rshift(x, 16))
    x = mul32(x, 2146121005)
    x = bxor(x, rshift(x, 15))
    x = mul32(x, -2073254261)
    return bxor(x, rshift(x, 16))
end

function H.SpreadOffset(seed)
    local h = mix(tobit(seed))
    for _ = 1, 16 do
        h = mix(h + GOLDEN)
        local a = rshift(h, 8) / 16777216
        h = mix(h + GOLDEN)
        local b = rshift(h, 8) / 16777216
        h = mix(h + GOLDEN)
        local c = rshift(h, 8) / 16777216
        h = mix(h + GOLDEN)
        local d = rshift(h, 8) / 16777216
        local x, y = a + b - 1, c + d - 1
        if x * x + y * y <= 1 then return x, y end
    end
    return 0, 0
end

function H.ApplySpread(dir, cone, seed)
    if not cone or cone <= 0 then return dir end
    local x, y = H.SpreadOffset(seed)
    local ang = dir:Angle()
    return dir + ang:Right() * (x * cone) + ang:Up() * (y * cone)
end

function H.On()
    return GetGlobalBool("MTYHitreg", false)
end

local eligible = {}
function H.Eligible(wep)
    if not IsValid(wep) or not wep:IsWeapon() then return false end
    local class = wep:GetClass()
    local ok = eligible[class]
    if ok == nil then
        local p = wep.Primary
        ok = weapons.IsBasedOn(class, "bobs_gun_base") and istable(p) and (tonumber(p.NumShots) or 1) <= 1
            and isnumber(p.Spread) and isfunction(wep.GetIronsights) or false
        eligible[class] = ok
    end
    return ok
end

function H.Cone(wep, ads)
    local p = wep.Primary
    if ads and wep:GetIronsights() then
        return wep:GetNW2Float("MTYHR.Iron", tonumber(p.IronAccuracy) or p.Spread)
    end
    return wep:GetNW2Float("MTYHR.Hip", p.Spread)
end

local function Seed(n, idx)
    return n * 8 + idx
end

H.Groups = {
    [HITGROUP_GENERIC] = true, [HITGROUP_HEAD] = true, [HITGROUP_CHEST] = true, [HITGROUP_STOMACH] = true,
    [HITGROUP_LEFTARM] = true, [HITGROUP_RIGHTARM] = true, [HITGROUP_LEFTLEG] = true, [HITGROUP_RIGHTLEG] = true,
    [HITGROUP_GEAR] = true
}

function H.Process(actor, data)
    if not H.On() or not IsValid(actor) then return false end
    if (data.Num or 1) > 1 or SECONDARY[data.TracerName] then return false end
    local ply = actor:IsWeapon() and actor:GetOwner() or actor
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if CLIENT and (ply ~= LocalPlayer() or not H.Loaded) then return false end
    if SERVER and not ply.MTYHR_Ready then return false end
    if ply.ABT and ply.ABT.DontProcessShot then return false end
    local wep = ply:GetActiveWeapon()
    if actor:IsWeapon() and actor ~= wep then return false end
    if not H.Eligible(wep) then return false end
    local n = ply.MTYHR_N
    if not n or ply.MTYHR_T ~= engine.TickCount() then return false end
    local src = data.Src
    if not src or src:DistToSqr(ply:GetShootPos()) > 4096 then return false end
    local idx = (ply.MTYHR_I or -1) + 1
    ply.MTYHR_I = idx
    if SERVER then H.SyncCone(wep) end
    local cone = H.Cone(wep, ply:KeyDown(IN_ATTACK2))
    local claim = SERVER and ply.MTYHR_C
    if SERVER then ply.MTYHR_C = nil end
    if claim and idx == 0 and claim.n == n then
        local dir = H.ApplySpread(ply:GetAimVector(), cone, Seed(n, 0))
        data.Dir = dir
        data.Spread = vector_origin
        H.Arm(ply, data, claim.group, src, dir:GetNormalized())
        return true
    end
    data.Dir = H.ApplySpread(data.Dir, cone, Seed(n, idx))
    data.Spread = vector_origin
    if SERVER then H.Stats.shots = H.Stats.shots + 1 end
    return true
end

local order
local function Order()
    if order then return order end
    order = {}
    for name in pairs(H.FireHooks) do order[#order + 1] = name end
    table.sort(order, function(a, b)
        if a == "ABT" then return b ~= "ABT" end
        if b == "ABT" then return false end
        return tostring(a) < tostring(b)
    end)
    return order
end

function H.Remove(name)
    H.FireHooks[name] = nil
    order = nil
end

function H.Absorb()
    local t = hook.GetTable().EntityFireBullets
    if not t then return end
    for name, fn in pairs(t) do
        if name ~= HOOK then
            H.FireHooks[name] = fn
            hook.Remove("EntityFireBullets", name)
            order = nil
        end
    end
end

hook.Add("EntityFireBullets", HOOK, function(actor, data)
    local changed = false
    for _, name in ipairs(Order()) do
        local fn = H.FireHooks[name]
        local r
        if not fn then
            order = nil
        elseif isstring(name) then
            r = fn(actor, data)
        elseif IsValid(name) then
            r = fn(name, actor, data)
        else
            H.FireHooks[name] = nil
            order = nil
        end
        if r == false then return false end
        if r == true then changed = true end
    end
    if H.Process(actor, data) then changed = true end
    if changed then return true end
end)

H.Absorb()
timer.Create("MTYHitreg.Absorb", 5, 0, H.Absorb)

hook.Add("StartCommand", HOOK, function(ply, cmd)
    ply.MTYHR_N = cmd:CommandNumber()
    ply.MTYHR_T = engine.TickCount()
    ply.MTYHR_I = -1
    if CLIENT then return end
    ply.MTYHR_C = nil
    if not cmd:KeyDown(FLAG) then return end
    local group = math.floor(cmd:GetMouseWheel())
    if (ply.MTYHR_V or 0) < 3 then cmd:SetUpMove(0) end
    cmd:SetMouseWheel(0)
    cmd:RemoveKey(FLAG)
    if (ply.MTYHR_V or 0) >= 3 and H.On() and H.Groups[group] then
        ply.MTYHR_C = {n = cmd:CommandNumber(), group = group}
    end
end)

if SERVER then
    util.AddNetworkString(NET)

    local cvar = CreateConVar("mty_hitreg", "1", FCVAR_NONE, "MTY Hitreg: 1 = shots count where the shooter saw them hit, 0 = stock engine hit registration", 0, 1)
    local function Apply()
        SetGlobalBool("MTYHitreg", cvar:GetBool())
    end
    cvars.AddChangeCallback("mty_hitreg", Apply, HOOK)
    Apply()

    MutinyNet.Receive(NET, { MutinyNet.Field.UInt(8, 1, H.Version) }, function(ply, version)
        ply.MTYHR_V = version
        ply.MTYHR_Ready = true
    end, { rate = 1, burst = 4 })

    local function CrystalMultiplier(wep)
        local owner = wep:GetOwner()
        if IsValid(owner) and (owner.MutinyCompActive or owner.isInArena
            or (MutinyComp and MutinyComp.IsInTeam and MutinyComp.IsInTeam(owner))) then
            return 1
        end
        local key = ABT and ABT.GetWeaponType and ABT.GetWeaponType(wep)
        local cfg = key and ABT.Config and ABT.Config.Types and ABT.Config.Types[key]
        return cfg and tonumber(cfg.spreadMultiplier) or 1
    end

    function H.SyncCone(wep)
        local p = wep.Primary
        local m = CrystalMultiplier(wep)
        local hip = p.Spread * m
        local iron = (tonumber(p.IronAccuracy) or p.Spread) * m
        if math.abs(wep:GetNW2Float("MTYHR.Hip", -1) - hip) > 1e-5 then wep:SetNW2Float("MTYHR.Hip", hip) end
        if math.abs(wep:GetNW2Float("MTYHR.Iron", -1) - iron) > 1e-5 then wep:SetNW2Float("MTYHR.Iron", iron) end
    end

    hook.Add("WeaponEquip", HOOK, function(wep)
        timer.Simple(0.25, function()
            if IsValid(wep) and H.Eligible(wep) then H.SyncCone(wep) end
        end)
    end)

    local function Fake(target, hb, group, src, unit, pos)
        return {
            Entity = target, Hit = true, HitPos = pos, StartPos = src, Normal = unit, HitNormal = -unit,
            HitGroup = group, HitBox = hb, PhysicsBone = 0, Fraction = (pos - src):Length() / 56756,
            HitWorld = false, HitNonWorld = true, HitSky = false, HitNoDraw = false, MatType = MAT_FLESH,
            HitTexture = "**studio**", SurfaceProps = 0, DispFlags = 0, Contents = CONTENTS_HITBOX,
            StartSolid = false, AllSolid = false, FractionLeftSolid = 0
        }
    end

    local hitboxes = {}
    local function HitboxFor(target, group)
        local mdl = target:GetModel() or ""
        local map = hitboxes[mdl]
        if not map then
            map = {}
            local set = target:GetHitboxSet() or 0
            for i = 0, (target:GetHitBoxCount(set) or 0) - 1 do
                local g = target:GetHitBoxHitGroup(i, set)
                if g and map[g] == nil then map[g] = i end
            end
            hitboxes[mdl] = map
        end
        return map[group] or 0
    end

    local function Plausible(target, group, pos)
        local top = target:OBBMaxs().z
        local z = target:WorldToLocal(pos).z
        if group == HITGROUP_HEAD then return z >= top - 14 and z <= top + 6 end
        if group == HITGROUP_CHEST then return z >= top * 0.45 and z <= top - 4 end
        if group == HITGROUP_STOMACH then return z >= top * 0.3 and z <= top * 0.8 end
        if group == HITGROUP_LEFTARM or group == HITGROUP_RIGHTARM then return z >= top * 0.3 and z <= top + 2 end
        if group == HITGROUP_LEFTLEG or group == HITGROUP_RIGHTLEG then return z <= top * 0.55 end
        return true
    end

    local function Band(target, pos)
        local top = target:OBBMaxs().z
        local z = target:WorldToLocal(pos).z
        if z >= top * 0.75 then return HITGROUP_CHEST end
        if z >= top * 0.45 then return HITGROUP_STOMACH end
        return HITGROUP_LEFTLEG
    end

    local function Nearest(target, src, unit)
        local set = target:GetHitboxSet() or 0
        local group, best = HITGROUP_GENERIC, math.huge
        for i = 0, (target:GetHitBoxCount(set) or 0) - 1 do
            local pos, ang = target:GetBonePosition(target:GetHitBoxBone(i, set))
            if pos then
                local mins, maxs = target:GetHitBoxBounds(i, set)
                local p = WorldToLocal(src, angle_zero, pos, ang)
                local d = WorldToLocal(unit, angle_zero, vector_origin, ang)
                local q = p + d * ((mins + maxs) * 0.5 - p):Dot(d)
                local dist = q:DistToSqr(Vector(math.Clamp(q.x, mins.x, maxs.x), math.Clamp(q.y, mins.y, maxs.y), math.Clamp(q.z, mins.z, maxs.z)))
                if dist < best then group, best = target:GetHitBoxHitGroup(i, set), dist end
            end
        end
        return group
    end

    function H.Resolve(shooter, group, src, unit, tr)
        local stats = H.Stats
        local hit = tr.Entity
        if IsValid(hit) and hit:IsPlayer() and hit ~= shooter then
            if not hit:Alive() or tr.HitGroup == group or group == HITGROUP_GENERIC or not Plausible(hit, group, tr.HitPos) then
                stats.agreed = stats.agreed + 1
                return
            end
            stats.regrouped = stats.regrouped + 1
            return Fake(hit, HitboxFor(hit, group), group, src, unit, tr.HitPos), hit
        end
        local best, bestAlong, bestClosest, bestHalfW
        for _, p in ipairs(player.GetAll()) do
            if p ~= shooter and p:Alive() then
                local center = p:WorldSpaceCenter()
                local along = (center - src):Dot(unit)
                if along > 0 and (not best or along < bestAlong) then
                    local mins, maxs = p:OBBMins(), p:OBBMaxs()
                    local halfW = math.max(maxs.x - mins.x, maxs.y - mins.y) * 0.5
                    local halfH = (maxs.z - mins.z) * 0.5
                    local closest = src + unit * along
                    local o = closest - center
                    local allow = 20 + math.min(p:GetVelocity():Length(), 450) * 0.08
                    if math.sqrt(o.x * o.x + o.y * o.y) - halfW <= allow and math.abs(o.z) - halfH <= 6 then
                        best, bestAlong, bestClosest, bestHalfW = p, along, closest, halfW
                    end
                end
            end
        end
        if not best then
            stats.rejected = stats.rejected + 1
            return
        end
        if tr.Hit and (tr.HitPos - src):Length() < bestAlong - bestHalfW + 1 then
            stats.blocked = stats.blocked + 1
            return
        end
        if group == HITGROUP_GENERIC then group = Nearest(best, src, unit) end
        local o = bestClosest - best:WorldSpaceCenter()
        if not Plausible(best, group, bestClosest) or (group == HITGROUP_HEAD and math.sqrt(o.x * o.x + o.y * o.y) > 12) then
            group = Band(best, bestClosest)
        end
        stats.recovered = stats.recovered + 1
        return Fake(best, HitboxFor(best, group), group, src, unit, bestClosest), best
    end

    function H.Arm(ply, data, group, src, unit)
        H.Stats.claims = H.Stats.claims + 1
        local prev = data.Callback
        data.Callback = function(attacker, tr, dmginfo)
            local fake, target = H.Resolve(ply, group, src, unit, tr)
            if not fake then
                if prev then return prev(attacker, tr, dmginfo) end
                return
            end
            local d = DamageInfo()
            d:SetDamage(dmginfo:GetDamage())
            d:SetDamageType(dmginfo:GetDamageType())
            d:SetAttacker(dmginfo:GetAttacker())
            d:SetInflictor(dmginfo:GetInflictor())
            d:SetDamageForce(unit * dmginfo:GetDamageForce():Length())
            d:SetDamagePosition(fake.HitPos)
            d:SetAmmoType(dmginfo:GetAmmoType())
            d:SetReportedPosition(src)
            if prev then prev(attacker, fake, d) end
            if IsValid(target) and d:GetDamage() > 0 then
                target:DispatchTraceAttack(d, fake, unit)
            end
            return {damage = false, effects = false}
        end
    end

    concommand.Add("mty_hitreg_stats", function(ply)
        if IsValid(ply) and not ply:IsSuperAdmin() then return end
        local s = H.Stats
        local ready, total = 0, 0
        for _, p in ipairs(player.GetHumans()) do
            total = total + 1
            if p.MTYHR_Ready then ready = ready + 1 end
        end
        local line = string.format("[MTY Hitreg] on=%s clients=%d/%d shots=%d claims=%d agreed=%d regrouped=%d recovered=%d blocked=%d rejected=%d",
            tostring(H.On()), ready, total, s.shots, s.claims, s.agreed, s.regrouped, s.recovered, s.blocked, s.rejected)
        if IsValid(ply) then ply:PrintMessage(HUD_PRINTCONSOLE, line) else print(line) end
    end)
else
    local tr, out = {mask = MASK_SHOT}, {}
    tr.output = out

    hook.Add("CreateMove", HOOK, function(cmd)
        if not H.Loaded or not H.On() then return end
        if cmd:CommandNumber() == 0 or not cmd:KeyDown(IN_ATTACK) then return end
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() then return end
        if ply:WaterLevel() >= 2 or ply:GetMoveType() ~= MOVETYPE_WALK then return end
        local wep = ply:GetActiveWeapon()
        if not H.Eligible(wep) or wep:Clip1() <= 0 then return end
        local start = ply:GetShootPos() + ply:GetVelocity() * engine.TickInterval()
        local dir = H.ApplySpread(cmd:GetViewAngles():Forward(), H.Cone(wep, cmd:KeyDown(IN_ATTACK2)), Seed(cmd:CommandNumber(), 0))
        tr.start = start
        tr.endpos = start + dir * 32768
        tr.filter = ply
        util.TraceLine(tr)
        local ent = out.Entity
        if not IsValid(ent) or not ent:IsPlayer() then return end
        local group = out.HitGroup
        if not H.Groups[group] then return end
        cmd:SetButtons(bit.bor(cmd:GetButtons(), FLAG))
        cmd:SetMouseWheel(group)
    end)

    local function Interp()
        local ratio, interp = GetConVar("cl_interp_ratio"), GetConVar("cl_interp")
        if ratio and (ratio:GetFloat() < 1 or ratio:GetFloat() > 2) then RunConsoleCommand("cl_interp_ratio", "2") end
        if interp and interp:GetFloat() > 0 then RunConsoleCommand("cl_interp", "0") end
    end

    local function Hello()
        if not IsValid(LocalPlayer()) or util.NetworkStringToID(NET) == 0 then return false end
        net.Start(NET)
        net.WriteUInt(H.Version, 8)
        net.SendToServer()
        Interp()
        return true
    end

    H.Loaded = true
    if not Hello() then
        timer.Create("MTYHitreg.Hello", 1, 60, function()
            if Hello() then timer.Remove("MTYHitreg.Hello") end
        end)
    end
end

