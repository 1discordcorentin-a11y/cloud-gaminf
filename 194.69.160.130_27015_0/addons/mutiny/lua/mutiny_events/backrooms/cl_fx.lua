-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/backrooms/cl_fx.lua
MutinyBackrooms = MutinyBackrooms or {}
MutinyBackrooms.Client = MutinyBackrooms.Client or {
	inside = false,
	active = false,
	dread = 0,
	phase = 0,
	released = false,
	stuck = false,
	lightsOff = false,
	lightsId = 0,
	lightsStart = 0,
	lightsDuration = 0,
	chase = nil,
	chaseIndex = 0,
	chaseSerial = 0,
	enteredAt = 0,
	leftAt = 0,
	result = nil,
}

local S = MutinyBackrooms.Client
local C = MutinyBackrooms.Config
local A = C.Atmos

local fog = { r = 34, g = 30, b = 14, s = 700, e = 3000, d = 0.8 }
local col = { sat = 1, con = 1, bri = 0 }
local vig = { a = 0, band = 0.1 }
local flinch = 0
local dspCurrent = 0
local snapUntil = 0
local brownUntil = 0
local blackUntil = 0
local blackFade = 0.6
local whiteUntil = 0
local dipUntil = 0
local dipStart = 0
local dipAmount = 0
local redUntil = 0
local redSpan = 0.7
local redPeak = 150
local prox = 0
local proxTarget = 0
local nextProx = 0
local seenNow = false
local sightAt = -10
local darkAt = -10
local blurUntil = 0
local nextChaseResolve = 0

local colourTab = { ["$pp_colour_addr"] = 0, ["$pp_colour_addg"] = 0, ["$pp_colour_addb"] = 0, ["$pp_colour_brightness"] = 0, ["$pp_colour_contrast"] = 1, ["$pp_colour_colour"] = 1, ["$pp_colour_mulr"] = 0, ["$pp_colour_mulg"] = 0, ["$pp_colour_mulb"] = 0 }
local STALKERS = { "mty_br_lurker", "mty_br_hunter", "mty_br_frank", "mty_br_treatment" }

function MutinyBackrooms.HasChase()
	return S.inside and ((S.chaseSerial or 0) > 0 or IsValid(S.chase))
end

local function ResolveChase()
	if not S.inside or (S.chaseSerial or 0) <= 0 then return end
	local now = RealTime()
	if now < nextChaseResolve then return end
	nextChaseResolve = now + 0.1
	local ent = Entity(S.chaseIndex)
	if IsValid(ent) and not ent:IsDormant() then
		local serial = ent:GetNWInt("MutinyBackrooms.ChaseLow", 0) + ent:GetNWInt("MutinyBackrooms.ChaseHigh", 0) * 65536
		if serial == S.chaseSerial then S.chase = ent return end
	end
	S.chase = nil
end

local function ChaseActive()
	local ent = S.chase
	if not IsValid(ent) then
		S.chase = nil
		return false
	end
	local lp = LocalPlayer()
	if not IsValid(lp) then return false end
	return ent:GetPos():DistToSqr(lp:GetPos()) < 1000 * 1000
end

local function StateTable()
	if S.lightsOff then return A.blackout end
	if ChaseActive() then return A.chase end
	local d = S.dread
	if d >= A.DreadTerror then return A.terror end
	if d >= A.DreadDread then return A.dread end
	if d >= A.DreadUneasy then return A.uneasy end
	return A.calm
end

local function ExitBoost()
	local lp = LocalPlayer()
	if not IsValid(lp) then return 0 end
	local d = lp:GetPos():Distance(C.ExitCenter)
	if d > 600 then return 0 end
	return A.ExitLift * (1 - d / 600)
end

function MutinyBackrooms.LightLetter()
	local p = C.Patterns[S.lightsId]
	if not p then return 1 end
	local len = #p.str
	local idx = (math.floor(CurTime() * 10) - math.floor(S.lightsStart * 10)) % len
	return (string.byte(p.str, idx + 1) - 97) / 12, idx
end

function MutinyBackrooms.FogFlinch()
	flinch = 1
end

function MutinyBackrooms.Static(duration, alpha)
end

function MutinyBackrooms.Brownout(duration)
	brownUntil = RealTime() + (duration or 0.8)
end

function MutinyBackrooms.Dip(amount, duration)
	dipAmount = amount or 0.1
	dipStart = RealTime()
	dipUntil = dipStart + (duration or 0.7)
end

function MutinyBackrooms.Snap()
	snapUntil = RealTime() + 0.5
	flinch = 1
	blackFade = 0.08
	blackUntil = RealTime() + 0.08
	blurUntil = RealTime() + 0.4
end

function MutinyBackrooms.Hit(hits)
	hits = hits or 1
	redSpan = hits >= 2 and 1.3 or 0.7
	redPeak = hits >= 2 and 190 or 150
	redUntil = RealTime() + redSpan
	flinch = 1
end

function MutinyBackrooms.SetChaseIdentity(index, serial)
	if not S.inside or index <= 0 or serial <= 0 then
		S.chase = nil
		S.chaseIndex, S.chaseSerial = 0, 0
		return
	end
	local changed = index ~= S.chaseIndex or serial ~= S.chaseSerial
	S.chaseIndex, S.chaseSerial = index, serial
	nextChaseResolve = 0
	ResolveChase()
	if changed then snapUntil = RealTime() + 0.6 end
end

local function SetDSP(n)
	if dspCurrent == n then return end
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	lp:SetDSP(n, false)
	dspCurrent = n
end

local function UpdateProximity(lp)
	local now = RealTime()
	if now < nextProx then return end
	nextProx = now + 0.1
	local eye = lp:EyePos()
	local fwd = lp:EyeAngles():Forward()
	local best = 1300
	for _, class in ipairs(STALKERS) do
		for _, e in ipairs(ents.FindByClass(class)) do
			if IsValid(e) and not e:GetNoDraw() and not (e.GetHidden and e:GetHidden()) then
				local p = e:GetPos() + Vector(0, 0, 56)
				local d = eye:Distance(p)
				if d < best then
					local dir = p - eye
					dir:Normalize()
					if fwd:Dot(dir) > 0.55 then
						local tr = util.TraceLine({ start = eye, endpos = p, mask = MASK_VISIBLE, filter = { lp, e } })
						if not tr.Hit then best = d end
					end
				end
			end
		end
	end
	local seen = best < 1300
	if seen and not seenNow and now - sightAt > 4 then
		sightAt = now
	end
	seenNow = seen
	proxTarget = math.Clamp((800 - best) / 620, 0, 1)
end

local function Sight()
	return math.Clamp(1 - (RealTime() - sightAt) / 2.5, 0, 1)
end

local function DarkDip()
	if not S.lightsOff then return 0 end
	return 0.25 * math.Clamp(1 - (RealTime() - darkAt) / 2, 0, 1)
end

local function Tick()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	ResolveChase()
	local target = S.inside and StateTable() or nil
	local fast = RealTime() < snapUntil or S.lightsOff
	local dt = math.max(0, FrameTime())
	local k = 1 - math.exp(-dt * (fast and 6 or 1.2))
	if target then
		local f = target.fog
		fog.r = Lerp(k, fog.r, f[1])
		fog.g = Lerp(k, fog.g, f[2])
		fog.b = Lerp(k, fog.b, f[3])
		fog.s = Lerp(k, fog.s, f[4])
		fog.e = Lerp(k, fog.e, f[5] + ExitBoost())
		fog.d = Lerp(k, fog.d, f[6])
		col.sat = Lerp(k, col.sat, target.sat)
		col.con = Lerp(k, col.con, target.con)
		col.bri = Lerp(k, col.bri, target.bri)
		vig.a = Lerp(k, vig.a, target.vig)
		vig.band = Lerp(k, vig.band, target.band)
		SetDSP(target.dsp)
		UpdateProximity(lp)
	else
		local k2 = 1 - math.exp(-dt * 1.5)
		fog.e = Lerp(k2, fog.e, 6000)
		fog.s = Lerp(k2, fog.s, 3000)
		fog.d = Lerp(k2, fog.d, 0)
		col.sat = Lerp(k2, col.sat, 1)
		col.con = Lerp(k2, col.con, 1)
		col.bri = Lerp(k2, col.bri, 0)
		vig.a = Lerp(k2, vig.a, 0)
		proxTarget = 0
		if S.active and RealTime() - S.leftAt > 2 then
			S.active = false
			SetDSP(0)
			hook.Remove("Think", "MutinyBackrooms.Client")
		end
	end
	prox = Lerp(1 - math.exp(-dt * (proxTarget > prox and 8 or 3)), prox, proxTarget)
	flinch = Lerp(1 - math.exp(-dt * 0.5), flinch, 0)
end

local function Activate()
	S.active = true
	hook.Add("Think", "MutinyBackrooms.Client", Tick)
end

local petStash = nil

local function HidePets()
	if not DPets or petStash then return end
	petStash = DPets.List or {}
	DPets.List = {}
	for _, e in ipairs(ents.FindByClass("defcon_pet")) do
		if IsValid(e) then e:Remove() end
	end
end

local function RestorePets()
	if not DPets or not petStash then return end
	if next(DPets.List or {}) == nil then
		DPets.List = petStash
	end
	petStash = nil
end

hook.Add("SetupWorldFog", "MutinyBackrooms.Fog", function()
	if not S.active then return end
	local t = RealTime()
	local breathe = (S.dread >= A.DreadTerror) and 9 or 23
	local brown = (t < brownUntil) and 0.7 or 1
	local e = fog.e * (1 + 0.12 * math.sin(t / breathe * 6.2832)) * (1 - flinch * 0.35) * brown * (1 - prox * 0.3)
	local s = fog.s * (1 + 0.10 * math.sin(t / (breathe * 0.74) * 6.2832))
	render.FogMode(MATERIAL_FOG_LINEAR)
	render.FogStart(s)
	render.FogEnd(math.max(e, s + 120))
	render.FogMaxDensity(fog.d)
	render.FogColor(fog.r, fog.g, fog.b)
	return true
end)

local function DipNow()
	local now = RealTime()
	if now >= dipUntil then return 0 end
	local span = math.max(0.05, dipUntil - dipStart)
	return dipAmount * math.Clamp((dipUntil - now) / span, 0, 1)
end

local RING_SEGS = 40
local RING_STEPS = 24
local RING_IN = 0.35
local RING_OUT = 1.42
local rings = nil
local ringsW, ringsH = 0, 0

local function BuildRings(w, h)
	local cx, cy = w * 0.5, h * 0.5
	local out = {}
	for k = 1, RING_STEPS do
		local s0 = RING_IN + (RING_OUT - RING_IN) * (k - 1) / RING_STEPS
		local s1 = RING_IN + (RING_OUT - RING_IN) * k / RING_STEPS
		local quads = {}
		for s = 1, RING_SEGS do
			local t0 = (s - 1) / RING_SEGS * math.pi * 2
			local t1 = s / RING_SEGS * math.pi * 2
			local c0, n0, c1, n1 = math.cos(t0), math.sin(t0), math.cos(t1), math.sin(t1)
			quads[s] = {
				{ x = cx + c0 * cx * s0, y = cy + n0 * cy * s0 },
				{ x = cx + c0 * cx * s1, y = cy + n0 * cy * s1 },
				{ x = cx + c1 * cx * s1, y = cy + n1 * cy * s1 },
				{ x = cx + c1 * cx * s0, y = cy + n1 * cy * s0 },
			}
		end
		out[k] = { quads = quads, f = k / RING_STEPS }
	end
	return out
end

local function DrawVignette(w, h)
	if vig.a <= 0.01 then return end
	if not rings or ringsW ~= w or ringsH ~= h then
		rings = BuildRings(w, h)
		ringsW, ringsH = w, h
	end
	draw.NoTexture()
	local band = vig.band + Sight() * 0.08
	if ChaseActive() then
		band = band + 0.03 * (0.5 + 0.5 * math.sin(RealTime() * 14.66))
	end
	local strength = math.min(1, vig.a * 2.2 * (1.0 + band * 1.5))
	local inner = math.Clamp(0.30 - band, 0.05, 0.5)
	for k = 1, RING_STEPS do
		local ring = rings[k]
		local f = math.Clamp((ring.f - inner) / (1 - inner), 0, 1)
		f = f * f * (3 - 2 * f)
		local a = math.floor(255 * strength * f)
		if a > 0 then
			surface.SetDrawColor(0, 0, 0, a)
			local quads = ring.quads
			for s = 1, RING_SEGS do
				surface.DrawPoly(quads[s])
			end
		end
	end
end

local function DrawFrames(w, h)
	local now = RealTime()
	if now < redUntil then
		local frac = math.Clamp((redUntil - now) / redSpan, 0, 1)
		surface.SetDrawColor(140, 0, 0, redPeak * frac)
		surface.DrawRect(0, 0, w, h)
	end
	if now < blackUntil then
		local fade = math.Clamp((blackUntil - now) / blackFade, 0, 1)
		surface.SetDrawColor(0, 0, 0, 255 * fade)
		surface.DrawRect(0, 0, w, h)
	elseif now < whiteUntil then
		local fade = math.Clamp((whiteUntil - now) / 0.5, 0, 1)
		surface.SetDrawColor(255, 255, 255, 255 * fade)
		surface.DrawRect(0, 0, w, h)
	end
end

hook.Add("RenderScreenspaceEffects", "MutinyBackrooms.Colour", function()
	local now = RealTime()
	if not S.active and now >= blackUntil and now >= whiteUntil and now >= redUntil then return end
	local w, h = ScrW(), ScrH()
	if S.active then
		local sight = Sight()
		colourTab["$pp_colour_colour"] = col.sat * (1 - prox * 0.5)
		colourTab["$pp_colour_contrast"] = col.con + prox * 0.35 + sight * 0.12
		colourTab["$pp_colour_brightness"] = col.bri - ((now < brownUntil) and 0.12 or 0) - DipNow() - prox * 0.14 - DarkDip()
		local chase = S.inside and ChaseActive()
		local persona = chase and IsValid(S.chase) and S.chase.Persona or nil
		colourTab["$pp_colour_addr"] = (persona == "frank") and 0.02 or 0
		colourTab["$pp_colour_addg"] = (persona == "treatment") and 0.015 or 0
		DrawColorModify(colourTab)
	end
	if now < blurUntil then
		DrawMotionBlur(0.4, math.Clamp((blurUntil - now) / 0.4, 0, 1) * 0.8, 0.02)
	end
	cam.Start2D()
	if S.active then
		DrawVignette(w, h)
	end
	DrawFrames(w, h)
	cam.End2D()
end)

net.Receive("MutinyBackrooms.Enter", function()
	local kind = net.ReadUInt(4)
	S.inside = true
	S.kind = kind
	S.dread = 0
	S.phase = 1
	S.released = true
	S.stuck = false
	S.lightsOff = false
	S.lightsId = 0
	S.lightsStart = CurTime()
	S.lightsDuration = 0
	S.chase = nil
	S.chaseIndex, S.chaseSerial = 0, 0
	S.enteredAt = RealTime()
	S.result = nil
	fog.e = 60
	fog.s = 0
	fog.d = 1
	fog.r, fog.g, fog.b = 4, 4, 3
	col.sat, col.con, col.bri = A.calm.sat, A.calm.con, A.calm.bri
	vig.a, vig.band = A.calm.vig, A.calm.band
	flinch = 0
	snapUntil = 0
	brownUntil = 0
	whiteUntil = 0
	dipUntil = 0
	blurUntil = 0
	sightAt = -10
	darkAt = -10
	seenNow = false
	nextProx = 0
	blackFade = 0.6
	blackUntil = RealTime() + 1.1
	prox = 0
	proxTarget = 0
	redUntil = 0
	Activate()
	HidePets()
	hook.Run("MutinyBackrooms.ClientEnter", kind)
end)

net.Receive("MutinyBackrooms.Leave", function()
	local result = net.ReadString()
	local cases = net.ReadUInt(4)
	local reason = net.ReadString()
	S.inside = false
	S.leftAt = RealTime()
	S.result = result
	S.chase = nil
	S.chaseIndex, S.chaseSerial = 0, 0
	S.lightsOff = false
	brownUntil = 0
	dipUntil = 0
	proxTarget = 0
	seenNow = false
	sightAt = -10
	RestorePets()
	if result == "died" then
		fog.r, fog.g, fog.b, fog.e, fog.s, fog.d = 4, 4, 3, 200, 0, 1
		snapUntil = RealTime() + 0.3
		blackFade = 0.6
		blackUntil = RealTime() + 1.0
	elseif result == "escaped" then
		whiteUntil = RealTime() + 0.5
	end
	hook.Run("MutinyBackrooms.ClientLeave", result, cases, reason)
end)

net.Receive("MutinyBackrooms.Lights", function()
	local id = net.ReadUInt(4)
	local start = net.ReadFloat()
	local duration = net.ReadFloat()
	local p = C.Patterns[id]
	S.lightsId = id
	S.lightsStart = start
	S.lightsDuration = duration
	local off = p and p.dark == true
	if off ~= S.lightsOff then
		snapUntil = RealTime() + 0.6
		if off then darkAt = RealTime() end
	end
	S.lightsOff = off
	hook.Run("MutinyBackrooms.ClientLights", id, start, duration, off)
end)

net.Receive("MutinyBackrooms.State", function()
	S.dread = net.ReadUInt(6) / 63
	S.phase = net.ReadUInt(3)
	local flags = net.ReadUInt(8)
	S.flags = flags
	S.stuck = bit.band(flags, 2) ~= 0
	hook.Run("MutinyBackrooms.ClientState", S.dread, S.phase, flags)
end)

net.Receive("MutinyBackrooms.Chase", function()
	local index = net.ReadUInt(16)
	local serial = net.ReadUInt(32)
	MutinyBackrooms.SetChaseIdentity(index, serial)
end)

local SUSPEND = {
	{ "CreateMove", "ClimbFall" },
	{ "CalcView", "ClimbRollEffect" },
	{ "RenderScreenspaceEffects", "ClimbFallBlur" },
	{ "CalcView", "viewThirdperson" },
	{ "ShouldDrawLocalPlayer", "DrawThirdperson" },
}
local suspended = {}

local function SuspendViewHooks()
	for _, h in ipairs(SUSPEND) do
		local tbl = hook.GetTable()[h[1]]
		local fn = tbl and tbl[h[2]]
		if fn and not suspended[h[2]] then
			suspended[h[2]] = { h[1], fn }
			hook.Remove(h[1], h[2])
		end
	end
	hook.Remove("RenderScreenspaceEffects", "ClimbFallBlur")
end

local function RestoreViewHooks()
	for name, rec in pairs(suspended) do
		if name ~= "ClimbFallBlur" then
			hook.Add(rec[1], name, rec[2])
		end
	end
	suspended = {}
end

hook.Add("MutinyBackrooms.ClientEnter", "MutinyBackrooms.SuspendView", function()
	SuspendViewHooks()
	local lp = LocalPlayer()
	if IsValid(lp) then
		lp:SetViewPunchAngles(Angle(0, 0, 0))
	end
end)

hook.Add("MutinyBackrooms.ClientLeave", "MutinyBackrooms.RestoreView", function()
	timer.Simple(1, function()
		if S.inside then return end
		RestoreViewHooks()
	end)
end)

if S.inside then
	Activate()
end

