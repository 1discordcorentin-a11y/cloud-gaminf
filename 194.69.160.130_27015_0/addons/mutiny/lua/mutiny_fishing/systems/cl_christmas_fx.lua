-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_fishing/systems/cl_christmas_fx.lua
local CULL_DISTANCE = 1500
local STORM_DISTANCE = 3000
local MAX_HELD = 12
local HELD_SCAN_INTERVAL = 0.5
local LIGHT_BASE = 734000
local FLASH_SECONDS = 0.12
local FLASH_ALPHA = 90
local CHIME_VOLUME = 0.5

local FROST = Color(150, 206, 255)
local SNOW = Color(236, 242, 248)
local UP = Vector(0, 0, 1)

local MATERIALS = {
	flake = Material("particle/snow"),
	puff = Material("particle/smokesprites_0001"),
	spark = Material("effects/spark")
}

local AMBIENT = {
	frost = {fleck = 3, spark = 0.6},
	snow = {flake = 3, fleck = 0.5, puff = 0.4},
	storm = {fleck = 3, flake = 3, spark = 1, puff = 1}
}

local BURST = {
	common = {flake = 8, fleck = 4},
	uncommon = {flake = 12, fleck = 6},
	rare = {flake = 14, fleck = 8, puff = 2, sound = "ambient/levels/canals/windchime4.wav"},
	epic = {flake = 18, fleck = 12, puff = 4, spark = 6, sound = "ambient/levels/canals/windchime2.wav"},
	legendary = {flake = 24, fleck = 16, puff = 6, spark = 10, light = 1, sound = "ambient/levels/canals/windchime5.wav"},
	mythic = {flake = 30, fleck = 20, puff = 8, spark = 14, light = 1.4, sound = "ambient/levels/canals/windchime5.wav", gust = "ambient/wind/wind_hit2.wav"},
	cotd = {flake = 24, fleck = 16, puff = 6, spark = 10, light = 1, sound = "ambient/levels/canals/windchime2.wav"}
}

FISHING.ChristmasFX = FISHING.ChristmasFX or {}
local FX = FISHING.ChristmasFX

if FX.Emitter and FX.Emitter:IsValid() then
	FX.Emitter:Finish()
end
FX.Emitter = nil

local CULL_SQ = CULL_DISTANCE * CULL_DISTANCE
local STORM_SQ = STORM_DISTANCE * STORM_DISTANCE
local held = {}
local nextScan = 0
local flashUntil = 0

local function species(name)
	local list = FISHING.ChristmasByName
	return list and name and list[name] or nil
end

local function emitter(pos)
	if not FX.Emitter or not FX.Emitter:IsValid() then
		FX.Emitter = ParticleEmitter(pos, false)
		if not FX.Emitter then return nil end
	end
	FX.Emitter:SetPos(pos)
	return FX.Emitter
end

local function finish(p, col)
	p:SetColor(col.r, col.g, col.b)
	p:SetLighting(false)
	p:SetCollide(false)
end

local function twinkle(p)
	p:SetStartAlpha(math.random() < 0.5 and 255 or 70)
	p:SetNextThink(CurTime() + math.Rand(0.04, 0.1))
end

local function fleck(em, pos, vel, size, life, col)
	local p = em:Add(MATERIALS.flake, pos)
	if not p then return end
	p:SetVelocity(vel)
	p:SetDieTime(life)
	p:SetStartAlpha(255)
	p:SetEndAlpha(0)
	p:SetStartSize(size)
	p:SetEndSize(0)
	p:SetRoll(math.Rand(-math.pi, math.pi))
	p:SetRollDelta(math.Rand(-4, 4))
	p:SetAirResistance(40)
	p:SetThinkFunction(twinkle)
	p:SetNextThink(CurTime())
	finish(p, col)
end

local function flake(em, pos, vel, size, life)
	local p = em:Add(MATERIALS.flake, pos)
	if not p then return end
	p:SetVelocity(vel)
	p:SetDieTime(life)
	p:SetStartAlpha(230)
	p:SetEndAlpha(0)
	p:SetStartSize(size)
	p:SetEndSize(size * 0.7)
	p:SetRoll(math.Rand(-math.pi, math.pi))
	p:SetRollDelta(math.Rand(-1.5, 1.5))
	p:SetGravity(Vector(0, 0, -45))
	p:SetAirResistance(25)
	finish(p, SNOW)
end

local function spark(em, pos, dir, speed, length, life, col)
	local p = em:Add(MATERIALS.spark, pos)
	if not p then return end
	p:SetVelocity(dir * speed)
	p:SetDieTime(life)
	p:SetStartAlpha(255)
	p:SetEndAlpha(0)
	p:SetStartSize(math.Rand(0.6, 1.2))
	p:SetEndSize(0)
	p:SetStartLength(length)
	p:SetEndLength(length * 0.2)
	p:SetVelocityScale(true)
	p:SetGravity(Vector(0, 0, -120))
	p:SetAirResistance(90)
	finish(p, col)
end

local function puff(em, pos, vel, size, grow, life, alpha, drag)
	local p = em:Add(MATERIALS.puff, pos)
	if not p then return end
	p:SetVelocity(vel)
	p:SetDieTime(life)
	p:SetStartAlpha(alpha)
	p:SetEndAlpha(0)
	p:SetStartSize(size)
	p:SetEndSize(size + grow)
	p:SetRoll(math.Rand(0, 360))
	p:SetRollDelta(math.Rand(-0.6, 0.6))
	p:SetGravity(Vector(0, 0, -6))
	p:SetAirResistance(drag or 60)
	finish(p, SNOW)
end

local function pointOn(ent)
	local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
	local scale = ent:GetModelScale() or 1
	local ang = ent:GetAngles()
	local center = ent:LocalToWorld(ent:OBBCenter())
	local x = math.Rand(mins.x, maxs.x) * 0.6 * scale
	local y = math.Rand(mins.y, maxs.y) * 0.6 * scale
	local z = math.Rand(mins.z, maxs.z) * 0.6 * scale
	return center + ang:Forward() * x - ang:Right() * y + ang:Up() * z, (maxs.z - mins.z) * 0.5 * scale
end

local EMIT = {
	fleck = function(em, ent, col)
		local pos = pointOn(ent)
		fleck(em, pos, VectorRand() * 4 + UP * 4, math.Rand(0.6, 1.1), math.Rand(0.6, 1.0), col)
	end,
	flake = function(em, ent)
		local pos, half = pointOn(ent)
		flake(em, pos + UP * (half + math.Rand(6, 14)), Vector(math.Rand(-4, 4), math.Rand(-4, 4), -math.Rand(10, 18)), math.Rand(0.7, 1.3), math.Rand(1.2, 1.8))
	end,
	spark = function(em, ent, col)
		local dir = (VectorRand() + UP * 1.2):GetNormalized()
		spark(em, pointOn(ent), dir, math.Rand(30, 60), math.Rand(3, 6), 0.3, col)
	end,
	puff = function(em, ent)
		puff(em, pointOn(ent), UP * 4 + VectorRand() * 2, math.Rand(2, 4), math.Rand(6, 10), 1.4, 40)
	end
}

local function ambient(entry, ent, eye, dt)
	local kinds = AMBIENT[entry.spec.effect]
	if not kinds then return end
	local em = emitter(eye)
	if not em then return end
	local col = entry.spec.glow or FROST
	local credit = entry.credit
	for key, rate in pairs(kinds) do
		credit[key] = math.min((credit[key] or math.Rand(0, 1)) + rate * dt, 3)
		while credit[key] >= 1 do
			credit[key] = credit[key] - 1
			EMIT[key](em, ent, col)
		end
	end
end

local function scanHeld()
	local found = {}
	local count = 0
	for _, wep in ipairs(ents.FindByClass("weapon_held_fish")) do
		if count >= MAX_HELD then break end
		local spec = wep.GetHeldFishName and species(wep:GetHeldFishName())
		if spec and AMBIENT[spec.effect] then
			count = count + 1
			local entry = held[wep] or {credit = {}}
			entry.spec = spec
			found[wep] = entry
		end
	end
	held = found
end

local function drawnBy(wep, lp)
	local owner = wep:GetOwner()
	if not IsValid(owner) or owner:IsDormant() or owner:GetActiveWeapon() ~= wep then return false end
	return owner ~= lp or lp:ShouldDrawLocalPlayer()
end

hook.Add("Think", "Fishing.Christmas.FX", function()
	local now = CurTime()
	if now >= nextScan then
		nextScan = now + HELD_SCAN_INTERVAL
		scanHeld()
	end
	if next(held) == nil then return end
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local eye = lp:EyePos()
	local dt = FrameTime()
	for wep, entry in pairs(held) do
		local ent = IsValid(wep) and wep.FishWM
		if IsValid(ent) and drawnBy(wep, lp) and eye:DistToSqr(ent:GetPos()) <= CULL_SQ then
			ambient(entry, ent, eye, dt)
		end
	end
end)

local function light(index, pos, scale)
	local dl = DynamicLight(index)
	if not dl then return end
	local size = 160 * scale
	local seconds = 0.9
	dl.pos = pos
	dl.r = FROST.r
	dl.g = FROST.g
	dl.b = FROST.b
	dl.brightness = 2 * scale
	dl.size = size
	dl.decay = size / seconds
	dl.dietime = CurTime() + seconds
end

local function revealBurst(spec, rarity)
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	local cfg = BURST[rarity] or BURST[spec.rarity] or BURST.common
	local aim = lp:GetAimVector()
	local pos = lp:EyePos() + aim * 60 - UP * 8
	local em = emitter(pos)
	if not em then return end
	local col = spec.glow or FROST

	for _ = 1, cfg.flake or 0 do
		local dir = VectorRand():GetNormalized()
		flake(em, pos + dir * math.Rand(2, 14), dir * math.Rand(30, 90) + UP * 20, math.Rand(1.2, 2.4), math.Rand(1.2, 2.0))
	end
	for _ = 1, cfg.fleck or 0 do
		local dir = VectorRand():GetNormalized()
		fleck(em, pos + dir * math.Rand(2, 10), dir * math.Rand(20, 60), math.Rand(0.9, 1.6), math.Rand(0.6, 1.1), col)
	end
	for _ = 1, cfg.puff or 0 do
		local dir = VectorRand():GetNormalized()
		puff(em, pos + dir * 4, dir * math.Rand(20, 40), math.Rand(4, 6), math.Rand(10, 16), math.Rand(1.2, 1.9), 55)
	end
	for _ = 1, cfg.spark or 0 do
		local dir = (VectorRand() + UP):GetNormalized()
		spark(em, pos, dir, math.Rand(140, 240), math.Rand(10, 20), math.Rand(0.35, 0.55), col)
	end

	if cfg.light then light(LIGHT_BASE + lp:EntIndex(), pos, cfg.light) end
	if cfg.sound then lp:EmitSound(cfg.sound, 70, 100, CHIME_VOLUME) end
	if cfg.gust then lp:EmitSound(cfg.gust, 70, 100, 0.4) end
end

local function flashScreen()
	flashUntil = RealTime() + FLASH_SECONDS
	hook.Add("HUDPaint", "Fishing.Christmas.Flash", function()
		local left = flashUntil - RealTime()
		if left <= 0 then
			hook.Remove("HUDPaint", "Fishing.Christmas.Flash")
			return
		end
		surface.SetDrawColor(FROST.r, FROST.g, FROST.b, FLASH_ALPHA * left / FLASH_SECONDS)
		surface.DrawRect(0, 0, ScrW(), ScrH())
	end)
end

local function stormBurst(ply, spec)
	local origin = ply:GetPos()
	local center = origin + UP * 44
	local em = emitter(center)
	if not em then return end
	local col = spec and spec.glow or FROST

	for _ = 1, 3 do
		fleck(em, center, vector_origin, math.Rand(4, 6), 0.18, color_white)
	end

	for i = 1, 10 do
		local a = (i / 10) * math.pi * 2 + math.Rand(-0.2, 0.2)
		local dir = Vector(math.cos(a), math.sin(a), math.Rand(0.1, 0.9)):GetNormalized()
		spark(em, center, dir, math.Rand(320, 460), math.Rand(40, 70), math.Rand(0.45, 0.7), i % 2 == 0 and color_white or col)
	end

	for i = 1, 18 do
		local a = (i / 18) * math.pi * 2
		local dir = Vector(math.cos(a), math.sin(a), 0)
		puff(em, origin + UP * 6 + dir * 12, dir * math.Rand(120, 180), math.Rand(10, 14), math.Rand(30, 40), math.Rand(1.6, 2.4), 110, 140)
	end

	for _ = 1, 14 do
		local drift = Vector(math.Rand(-15, 15), math.Rand(-15, 15), 0)
		puff(em, origin + UP * math.Rand(4, 30), UP * math.Rand(40, 110) + drift, math.Rand(8, 12), math.Rand(26, 40), math.Rand(1.8, 2.8), 90)
	end

	for _ = 1, 40 do
		local a = math.Rand(0, math.pi * 2)
		local r = math.Rand(20, 120)
		local radial = Vector(math.cos(a), math.sin(a), 0)
		local tangent = Vector(-radial.y, radial.x, 0)
		flake(em, origin + radial * r + UP * math.Rand(40, 160), tangent * math.Rand(60, 120) - UP * math.Rand(30, 60), math.Rand(1.4, 2.6), math.Rand(1.6, 2.6))
	end

	light(LIGHT_BASE + ply:EntIndex(), origin + UP * 50, 2)
	sound.Play("ambient/wind/windgust.wav", origin, 80, 100, 0.9)
	sound.Play("physics/glass/glass_impact_bullet4.wav", center, 75, 110, 0.7)
	timer.Simple(0.15, function()
		sound.Play("ambient/levels/canals/windchime2.wav", center, 75, 100, 0.8)
	end)
end

hook.Add("Fishing.CatchRevealed", "Fishing.Christmas.Reveal", function(fishName, rarity)
	local spec = species(fishName)
	if not spec or spec.storm then return end
	revealBurst(spec, rarity)
end)

net.Receive("MutinyXmas.FishStorm", function()
	local ply = net.ReadEntity()
	local name = net.ReadString()
	local lp = LocalPlayer()
	if not IsValid(ply) or not IsValid(lp) then return end
	if lp:EyePos():DistToSqr(ply:GetPos()) > STORM_SQ then return end
	stormBurst(ply, species(name))
	if ply == lp then flashScreen() end
end)

hook.Add("Fishing.SeasonChanged", "Fishing.Christmas.FX", function()
	held = {}
end)

