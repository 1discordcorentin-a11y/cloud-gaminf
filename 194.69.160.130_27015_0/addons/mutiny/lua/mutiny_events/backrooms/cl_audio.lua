-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/backrooms/cl_audio.lua
MutinyBackrooms = MutinyBackrooms or {}
MutinyBackrooms.Audio = MutinyBackrooms.Audio or {}

local Audio = MutinyBackrooms.Audio
local S = MutinyBackrooms.Client
local C = MutinyBackrooms.Config
local A = C.Atmos

local ANCHOR_MODEL = "models/hunter/blocks/cube025x025x025.mdl"
local STOCK_STEPS = { "player/footsteps/tile1.wav", "player/footsteps/tile2.wav", "player/footsteps/tile3.wav", "player/footsteps/tile4.wav" }
local DRYWALL = { "physics/plaster/drywall_footstep1.wav", "physics/plaster/drywall_footstep2.wav", "physics/plaster/drywall_footstep3.wav", "physics/plaster/drywall_footstep4.wav" }
local WHISPERS = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local HUNTER_LOOP = "npc/zombie/moan_loop3.wav"

local beds = Audio.Beds or {}
Audio.Beds = beds
local anchors = Audio.Anchors or {}
Audio.Anchors = anchors
local running = false
local enteredAt = 0
local lastFootstep = nil
local firstBlackout = true
local cueSilenceUntil = 0
local beaconSeen = false
local nextBeaconTrace = 0
local chasePatch = Audio.ChasePatch
local chaseKey = Audio.ChaseKey
local lastLetterIdx = -1
local humPitchOverrideUntil = 0
local humDuckUntil = 0
local echoUntil = 0
local heartSpikeUntil = 0
local silenceUntil = 0
local silenceRecoverUntil = 0
local cueRevision = 0
local InView
Audio.Generation = (Audio.Generation or 0) + 1
local glowMat = Material("sprites/light_glow02_add")

local function After(delay, fn)
	local generation = Audio.Generation
	timer.Simple(delay, function()
		if running and Audio.Generation == generation and IsValid(LocalPlayer()) then fn() end
	end)
end

local function CueAfter(delay, fn)
	local revision = cueRevision
	After(delay, function()
		if revision == cueRevision and RealTime() >= cueSilenceUntil and not MutinyBackrooms.HasChase() then fn() end
	end)
end

local function Anchor(name)
	local a = anchors[name]
	if IsValid(a) then return a end
	a = ClientsideModel(ANCHOR_MODEL, RENDERGROUP_OTHER)
	if not IsValid(a) then return nil end
	a:SetNoDraw(true)
	a:SetPos(C.ExitCenter)
	anchors[name] = a
	return a
end

local function Bed(name, path, ent, level, vol, pitch)
	local b = beds[name]
	if b and b.patch then
		b.patch:Stop()
	end
	local patch = CreateSound(ent, path)
	if not patch then return nil end
	patch:SetSoundLevel(level)
	patch:PlayEx(vol, pitch)
	beds[name] = { patch = patch, vol = vol, pitch = pitch, target = vol, targetPitch = pitch }
	return beds[name]
end

local function SetBed(name, vol, pitch, dt)
	local b = beds[name]
	if not b then return end
	if vol ~= nil and not MutinyBackrooms.HasChase() then
		local gain = math.Clamp((RealTime() - silenceUntil) / math.max(0.1, silenceRecoverUntil - silenceUntil), 0, 1)
		vol = vol * ((name == "heart") and (0.35 + gain * 0.65) or gain)
	end
	if vol ~= nil and vol ~= b.target then
		b.target = vol
		b.patch:ChangeVolume(math.Clamp(vol, 0, 1), dt or 1)
	end
	if pitch ~= nil and pitch ~= b.targetPitch then
		b.targetPitch = pitch
		b.patch:ChangePitch(pitch, dt or 1)
	end
end

local function StopBeds(fade)
	for name, b in pairs(beds) do
		if b.patch then
			if fade then
				b.patch:FadeOut(fade)
			else
				b.patch:Stop()
			end
		end
	end
	beds = {}
	Audio.Beds = beds
	if chasePatch then
		chasePatch:Stop()
		chasePatch = nil
	end
	chaseKey = nil
	Audio.ChasePatch, Audio.ChaseKey = nil, nil
end

local function Start()
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	StopBeds(false)
	timer.Remove("MutinyBackrooms.Breath")
	timer.Remove("MutinyBackrooms.Guide")
	timer.Remove("MutinyBackrooms.Pumpkin")
	Audio.Generation = Audio.Generation + 1
	cueRevision = cueRevision + 1
	running = true
	enteredAt = RealTime()
	firstBlackout = true
	beaconSeen = false
	lastLetterIdx = -1
	heartSpikeUntil = 0
	echoUntil = 0
	cueSilenceUntil = 0
	silenceUntil = 0
	silenceRecoverUntil = 0
	humPitchOverrideUntil = 0
	humDuckUntil = 0
	nextBeaconTrace = 0
	for i = 1, 4 do
		local a = Anchor("hum" .. i)
		if a then
			Bed("hum" .. i, "ambient/machines/transformer_loop.wav", a, 65, 0.5, 100)
			Bed("crackle" .. i, "ambient/energy/electric_loop.wav", a, 60, 0, 90)
		end
	end
	local ex = Anchor("beacon")
	if ex then
		ex:SetPos(C.ExitCenter)
		Bed("beacon", "ambient/atmosphere/sewer_air1.wav", ex, 120, 0, 95)
		Bed("pump", "ambient/machines/city_ventpump_loop1.wav", ex, 110, 0, 90)
	end
	Bed("room", "ambient/atmosphere/tone_quiet.wav", lp, 0, 0.18, 100)
	Bed("drone", "ambient/atmosphere/drone1lp.wav", lp, 0, 0, 100)
	Bed("heart", "player/heartbeat1.wav", lp, 0, 0, 100)
	Bed("whine", "ambient/machines/machine_whine1.wav", lp, 0, 0, 100)
	hook.Add("Think", "MutinyBackrooms.AudioThink", Audio.Think)
	timer.Create("MutinyBackrooms.AudioTick", 0.5, 0, Audio.Tick)
	Audio.Tick()
end

local function Stop(fade)
	running = false
	Audio.Generation = Audio.Generation + 1
	cueRevision = cueRevision + 1
	StopBeds(fade)
	timer.Remove("MutinyBackrooms.AudioTick")
	timer.Remove("MutinyBackrooms.Breath")
	timer.Remove("MutinyBackrooms.Guide")
	timer.Remove("MutinyBackrooms.Pumpkin")
	hook.Remove("Think", "MutinyBackrooms.AudioThink")
	local old = anchors
	anchors = {}
	Audio.Anchors = anchors
	timer.Simple(fade or 0, function()
		for _, a in pairs(old) do
			if IsValid(a) then a:Remove() end
		end
	end)
end

local function InField(pos)
	local f = C.PillarField
	return pos.x >= f.mins.x and pos.x <= f.maxs.x and pos.y >= f.mins.y and pos.y <= f.maxs.y
end

local function NearestPanel(pos)
	local best, bd = nil, math.huge
	for i = 1, #C.Panels do
		local d = C.Panels[i]:DistToSqr(pos)
		if d < bd then best, bd = C.Panels[i], d end
	end
	return best
end

function Audio.Tick()
	local lp = LocalPlayer()
	if not running or not IsValid(lp) then return end
	local pos = lp:GetPos()
	local best = {}
	for i = 1, #C.Panels do
		best[#best + 1] = { C.Panels[i]:DistToSqr(pos), i }
	end
	table.sort(best, function(a, b) return a[1] < b[1] end)
	for i = 1, 4 do
		local a = anchors["hum" .. i]
		if IsValid(a) and best[i] then
			a:SetPos(C.Panels[best[i][2]])
		end
	end

	local dread = S.dread
	local dark = S.lightsOff
	local chase = MutinyBackrooms.HasChase()
	local letter = math.Clamp(MutinyBackrooms.LightLetter(), 0, 1.2)
	local humVol, humPitch = 0.5, 100
	if dread >= A.DreadTerror then humVol, humPitch = 0.4, 92
	elseif dread >= A.DreadDread then humVol, humPitch = 0.45, 97 end
	if pos:Distance(C.ExitCenter) < 600 then humPitch = 104 end
	if chase then humVol, humPitch = 0.3, 100 end
	humVol = humVol * math.Clamp(letter, 0, 1)
	if RealTime() < humDuckUntil then humVol = math.min(humVol, 0.15) end
	if RealTime() < humPitchOverrideUntil then humPitch = nil end
	for i = 1, 4 do
		SetBed("hum" .. i, humVol, humPitch, dark and 0.3 or 1.0)
		SetBed("crackle" .. i, (S.lightsId == 3) and 0.3 or 0, 90, 1)
	end

	SetBed("room", 0.18, 100, 1)

	local drone = 0
	if dread >= A.DreadTerror then drone = 0.40 elseif dread >= A.DreadDread then drone = 0.28 elseif dread >= A.DreadUneasy then drone = 0.12 end
	if dark then drone = 0.24 end
	if chase then drone = 0.20 end
	SetBed("drone", drone, math.Round(100 - dread * 10), 2)

	local heart, heartPitch = 0, 100
	if chase then heart, heartPitch = 0.65, 140
	elseif dread >= A.DreadTerror then heart, heartPitch = 0.22, 124
	elseif dread >= A.DreadDread then heart, heartPitch = 0.10, 108 end
	if dark then heart = heart + 0.05 end
	if RealTime() < heartSpikeUntil then heart, heartPitch = 1, 150 end
	SetBed("heart", heart, heartPitch, 0.5)

	SetBed("whine", InField(pos) and 0.08 or 0, 100, 3)

	local elapsed = RealTime() - enteredAt
	local beacon = 0
	if elapsed > 45 and not chase then
		beacon = 0.35
		if elapsed > 360 then
			beacon = math.min(0.8, 0.35 + (elapsed - 360) / 60 * 0.45)
		end
		if dark then beacon = beacon * 1.15 end
	end
	SetBed("beacon", beacon, 95, 4)
	SetBed("pump", (elapsed > 540 and not chase) and 0.4 or 0, 90, 6)
end

local function Play(path, pos, level, pitch, vol)
	sound.Play(path, pos, level, pitch or 100, vol or 1)
end

local function Play2D(path, vol, pitch)
	local lp = LocalPlayer()
	if not IsValid(lp) then return end
	sound.Play(path, lp:EyePos(), 0, pitch or 100, vol or 1)
end

local function LetterWatch()
	local value, idx = MutinyBackrooms.LightLetter()
	if idx == lastLetterIdx then return end
	local prevIdx = lastLetterIdx
	lastLetterIdx = idx
	if S.lightsId ~= 7 or prevIdx < 0 then return end
	local p = C.Patterns[7]
	local prev = string.byte(p.str, (prevIdx % #p.str) + 1) - 97
	local cur = string.byte(p.str, idx + 1) - 97
	if prev == 0 and cur > 0 then
		local lp = LocalPlayer()
		local panel = NearestPanel(lp:GetPos())
		if panel then
			Play("ambient/energy/spark" .. math.random(1, 6) .. ".wav", panel, 62, math.random(100, 130), 0.5)
		end
	end
end

function Audio.Think()
	local lp = LocalPlayer()
	if not running or not IsValid(lp) then return end
	local pos = lp:GetPos()
	local dExit = pos:Distance(C.ExitCenter)
	if dExit < 3000 then
		local dl = DynamicLight(9101)
		if dl then
			dl.pos = C.ExitCenter
			dl.r, dl.g, dl.b = 255, 214, 150
			dl.brightness = S.lightsOff and 6 or 3
			dl.size = 500
			dl.decay = 1000
			dl.dietime = CurTime() + 0.1
		end
		if RealTime() > nextBeaconTrace then
			nextBeaconTrace = RealTime() + 0.5
			local tr = util.TraceLine({ start = lp:EyePos(), endpos = C.ExitCenter, mask = MASK_SOLID_BRUSHONLY })
			beaconSeen = not tr.Hit
		end
	else
		beaconSeen = false
	end

	LetterWatch()

	if MutinyBackrooms.HasChase() and silenceUntil > 0 then
		silenceUntil, silenceRecoverUntil = 0, 0
		cueRevision = cueRevision + 1
	end
	local bot = S.chase
	if IsValid(bot) then
		local cfg = bot.GetPersonaConfig and bot:GetPersonaConfig() or nil
		local persona = bot.Persona
		local path = (cfg and cfg.chase) or HUNTER_LOOP
		if chaseKey ~= path then
			if chasePatch then chasePatch:Stop() end
			chasePatch = CreateSound(lp, path)
			chaseKey = path
			Audio.ChasePatch, Audio.ChaseKey = chasePatch, chaseKey
			if chasePatch then
				chasePatch:PlayEx(0.01, 100)
			end
		end
		local d = bot:GetPos():Distance(pos)
		local vol = math.Clamp((1000 - d) / 800, 0, 1) ^ 1.5
		if not lp:Alive() then vol = vol * 0.25 end
		if chasePatch then
			chasePatch:ChangeVolume(vol, 0.1)
			chasePatch:ChangePitch(d < 150 and 105 or (persona and 100 or 95), 0.2)
		end
		local dl = DynamicLight(9102)
		if dl then
			dl.pos = bot:GetPos() + Vector(0, 0, 48)
			if persona == "treatment" then
				dl.r, dl.g, dl.b, dl.size, dl.brightness = 120, 255, 90, 220, 2
			else
				dl.r, dl.g, dl.b, dl.size, dl.brightness = 255, 40, 40, 280, 2.5
			end
			dl.decay = 1000
			dl.dietime = CurTime() + 0.1
		end
	elseif chasePatch then
		chasePatch:FadeOut(2)
		chasePatch = nil
		chaseKey = nil
		Audio.ChasePatch, Audio.ChaseKey = nil, nil
	end

	local breath = anchors["breath"]
	local breathBed = beds["breath"]
	if IsValid(breath) and breathBed then
		local d = breath:GetPos():DistToSqr(lp:EyePos())
		if InView(breath:GetPos()) or d < 120 * 120 or d > 1000 * 1000 or MutinyBackrooms.HasChase() then
			breathBed.patch:FadeOut(0.3)
			beds["breath"] = nil
			timer.Remove("MutinyBackrooms.Breath")
		end
	end
end

hook.Add("PostDrawTranslucentRenderables", "MutinyBackrooms.ExitGlow", function()
	if not running or not beaconSeen then return end
	render.SetMaterial(glowMat)
	render.DrawSprite(C.ExitCenter, 96, 96, Color(255, 214, 150, S.lightsOff and 255 or 160))
end)

local function StepSound()
	return lastFootstep or STOCK_STEPS[math.random(4)]
end

local function Behind(dist, spread)
	local lp = LocalPlayer()
	local ang = Angle(0, lp:EyeAngles().y, 0)
	return lp:EyePos() - ang:Forward() * dist + ang:Right() * math.Rand(-(spread or 60), spread or 60)
end

local stepExists = {}

hook.Add("PlayerFootstep", "MutinyBackrooms.Footstep", function(ply, pos, foot, snd, volume)
	if ply ~= LocalPlayer() then return end
	local exists = false
	if snd then
		exists = stepExists[snd]
		if exists == nil then
			exists = file.Exists("sound/" .. snd, "GAME")
			stepExists[snd] = exists
		end
	end
	if exists then lastFootstep = snd end
	if not running then return end
	if RealTime() < echoUntil then
		local echo = exists and snd or STOCK_STEPS[math.random(4)]
		local p = Behind(300, 40)
		p.z = pos.z
		CueAfter(0.33, function()
			if not InView(p) then Play(echo, p, 66, 92, 0.38) end
		end)
	end
	if exists then return end
	Play(STOCK_STEPS[math.random(4)], pos, 75, math.random(95, 105), math.Clamp(volume or 0.5, 0.3, 1))
	return true
end)

InView = function(pos)
	local lp = LocalPlayer()
	local eye = lp:EyePos()
	local dir = pos - eye
	dir:Normalize()
	if lp:EyeAngles():Forward():Dot(dir) < 0.64 then return false end
	local tr = util.TraceLine({ start = eye, endpos = pos, mask = MASK_SOLID, filter = lp })
	return not tr.Hit
end

local function OutOfView(dist)
	local lp = LocalPlayer()
	local eye = lp:EyePos()
	for i = 1, 6 do
		local yaw = lp:EyeAngles().y + math.Rand(70, 290)
		local dir = Angle(0, yaw, 0):Forward()
		local tr = util.TraceLine({ start = eye, endpos = eye + dir * dist, mask = MASK_SOLID_BRUSHONLY })
		local p = tr.Hit and (tr.HitPos + tr.HitNormal * 16) or tr.HitPos
		if not tr.StartSolid and eye:DistToSqr(p) >= 160 * 160 and MutinyBackrooms.InBounds(p) and not InView(p) then return p end
	end
	return nil
end

local function Corner(dist, inside)
	local lp = LocalPlayer()
	local eye = lp:EyePos()
	for i = 1, 3 do
		local yaw = lp:EyeAngles().y + math.Rand(60, 300)
		local dir = Angle(0, yaw, 0):Forward()
		local tr = util.TraceLine({ start = eye, endpos = eye + dir * (dist or 600), mask = MASK_SOLID, filter = lp })
		if tr.Hit and not tr.StartSolid and eye:DistToSqr(tr.HitPos) > 140 * 140 then
			if inside then
				return tr.HitPos + tr.HitNormal * 4
			end
			local side = Angle(0, yaw + 90, 0):Forward()
			local origin = tr.HitPos + tr.HitNormal * 20
			local around = util.TraceLine({ start = origin, endpos = origin + side * 200, mask = MASK_SOLID_BRUSHONLY })
			local p = around.Hit and (around.HitPos + around.HitNormal * 12) or around.HitPos
			if not around.StartSolid and MutinyBackrooms.InBounds(p) and not InView(p) then return p end
		end
	end
	return nil
end

local function Seq(list, gap, fn)
	for i = 1, #list do
		CueAfter((i - 1) * gap, function()
			fn(list[i], i)
		end)
	end
end

local function GroundPoint(pos)
	local tr = util.TraceLine({ start = pos, endpos = pos - Vector(0, 0, 128), mask = MASK_SOLID_BRUSHONLY })
	if tr.StartSolid or not tr.Hit or tr.HitNormal.z < 0.6 then return nil end
	return tr.HitPos + tr.HitNormal * 3
end

local function TrailingSteps(pos, sounds, count, gap, volume, pitch)
	local lp = LocalPlayer()
	local origin = pos and (pos + Vector(0, 0, 48)) or OutOfView(650)
	if not origin then return end
	local towards = lp:EyePos() - origin
	towards.z = 0
	local distance = towards:Length()
	if distance < 250 then return end
	towards:Normalize()
	local stride = math.Clamp((distance - 220) / math.max(1, count - 1), 20, 110)
	local cancelled = false
	local delay = 0
	for i = 1, count do
		local step = i
		CueAfter(delay, function()
			if cancelled then return end
			local p = GroundPoint(origin + towards * ((step - 1) * stride))
			if not p then cancelled = true return end
			local d = lp:GetPos():DistToSqr(p)
			if d < 180 * 180 or d > 1100 * 1100 or InView(p + Vector(0, 0, 32)) then cancelled = true return end
			Play(sounds[math.random(#sounds)], p, 68, pitch or math.random(90, 100), volume or 0.55)
		end)
		delay = delay + gap * math.Rand(0.92, 1.08)
	end
end

local function HumPitch(pitch, dt, hold)
	humPitchOverrideUntil = RealTime() + (hold or 1)
	for i = 1, 4 do SetBed("hum" .. i, nil, pitch, dt) end
end

local Handlers = {}

Handlers.steps = function(pos, variant)
	local sounds = (variant == 1) and DRYWALL or { StepSound() }
	TrailingSteps(pos, sounds, math.random(3, 5), 0.44, 0.6)
end

Handlers.stepone = function(pos)
	local source = pos and (pos + Vector(0, 0, 48)) or OutOfView(320)
	local p = source and GroundPoint(source)
	if p and not InView(p + Vector(0, 0, 32)) then Play(StepSound(), p, 65, 92, 0.55) end
end

Handlers.knock = function(pos)
	local p = pos or Corner(600, true)
	if not p then return end
	Seq({ 1, 2, (math.random() < 0.5) and 3 or nil }, 0.6, function()
		Play("npc/zombie/zombie_pound_door.wav", p, 68, math.random(76, 88), 0.65)
	end)
end

Handlers.whisper = function(pos)
	local p = pos and (pos + Vector(0, 0, 48)) or OutOfView(320)
	if not p then return end
	Play("ambient/levels/citadel/strange_talk" .. WHISPERS[math.random(#WHISPERS)] .. ".wav", p, 55, math.random(60, 75), 0.5)
end

Handlers.rats = function()
	local lp = LocalPlayer()
	local p = lp:GetPos() + Vector(math.Rand(-200, 200), math.Rand(-200, 200), 100)
	Play("ambient/creatures/rats" .. math.random(1, 4) .. ".wav", p, 60, 100, 0.7)
end

Handlers.tile = function()
	local p = Behind(math.Rand(150, 400), 100)
	p.z = p.z + 60
	local path = (math.random() < 0.2) and ("physics/plaster/ceilingtile_break" .. math.random(1, 2) .. ".wav") or ("physics/plaster/ceiling_tile_impact_soft" .. math.random(1, 3) .. ".wav")
	Play(path, p, 68, math.random(95, 105), 0.8)
end

Handlers.door = function(pos)
	local p = pos and (pos + Vector(0, 0, 36)) or Corner(700, false)
	if not p then return end
	Play("doors/door_squeek1.wav", p, 70, math.random(90, 100), 0.7)
	CueAfter(1.2, function()
		if not running then return end
		Play((math.random() < 0.5) and "doors/wood_stop1.wav" or "doors/door_wood_close1.wav", p, 70, 100, 0.7)
	end)
end

Handlers.tick = function()
	local panel = NearestPanel(LocalPlayer():GetPos())
	if panel then
		Play("ambient/energy/spark" .. math.random(1, 6) .. ".wav", panel, 62, math.random(100, 130), 0.5)
	end
end

Handlers.rumble = function(pos, variant)
	if variant == 1 then
		local p = OutOfView(1200) or Behind(900, 200)
		Play("ambient/atmosphere/cave_hit" .. math.random(1, 6) .. ".wav", p, 85, math.random(70, 85), 0.45)
		return
	end
	Play2D("ambient/atmosphere/cave_hit" .. math.random(1, 6) .. ".wav", 0.5, math.random(80, 100))
end

Handlers.flashlight = function()
	Play2D("items/flashlight1.wav", 1, 80)
end

Handlers.breath = function(pos)
	local p = pos and (pos + Vector(0, 0, 48)) or OutOfView(240)
	if not p then return end
	local a = Anchor("breath")
	if not a then return end
	a:SetPos(p)
	Bed("breath", "npc/zombie_poison/pz_breathe_loop2.wav", a, 58, 0.01, 92)
	SetBed("breath", 0.18, 92, 1.2)
	timer.Create("MutinyBackrooms.Breath", math.Rand(4, 7), 1, function()
		local b = beds["breath"]
		if b and b.patch then b.patch:FadeOut(2) end
		beds["breath"] = nil
	end)
end

Handlers.silence = function(pos, variant)
	local duration = variant and variant > 0 and math.Clamp(variant, 4, 12) or math.Rand(6, 10)
	silenceUntil = RealTime() + duration
	silenceRecoverUntil = silenceUntil + 3
	cueRevision = cueRevision + 1
	echoUntil = 0
	for name, b in pairs(beds) do
		if b.patch then
			SetBed(name, name == "heart" and (b.target or 0) or 0, nil, 1.6)
		end
	end
end

Handlers.contact = function()
	cueSilenceUntil = RealTime() + 8
	cueRevision = cueRevision + 1
	echoUntil = 0
	local b = beds["breath"]
	if b then b.patch:FadeOut(0.3) beds["breath"] = nil end
	timer.Remove("MutinyBackrooms.Breath")
end

Handlers.lastlook = function(pos, variant)
	cueRevision = cueRevision + 1
	if variant == 1 then
		TrailingSteps(pos, { "npc/zombie/foot1.wav", "npc/zombie/foot2.wav", "npc/zombie/foot3.wav" }, 3, 0.9, 0.6, 85)
		CueAfter(3, function()
			Handlers.silence(nil, 6)
		end)
		HumPitch(90, 0.5, 5)
		return
	end
	if variant == 2 then
		Handlers.whisper()
		CueAfter(1.2, function()
			Handlers.silence(nil, 7)
		end)
		return
	end
	TrailingSteps(pos, { StepSound() }, 7, 0.24, 0.6, 95)
	CueAfter(1.9, function()
		Handlers.silence(nil, 6)
	end)
	HumPitch(90, 0.5, 4)
end

Handlers.guide = function(pos)
	if not pos then return end
	local t0 = RealTime()
	Play("buttons/lightswitch2.wav", pos, 60, 78, 0.6)
	timer.Create("MutinyBackrooms.Guide", 0, 0, function()
		if not running or RealTime() - t0 > 9 then timer.Remove("MutinyBackrooms.Guide") return end
		local dl = DynamicLight(9103)
		if dl then
			local age = RealTime() - t0
			local fade = age > 7 and (1 - (age - 7) / 2) or 1
			dl.pos = pos
			dl.r, dl.g, dl.b = 236, 255, 182
			dl.brightness = (2.5 + 1.5 * math.sin(age * 9.4)) * fade
			dl.size = 420
			dl.decay = 1000
			dl.dietime = CurTime() + 0.1
		end
	end)
end

Handlers.snap = function()
	MutinyBackrooms.Snap()
	Play2D("physics/body/body_medium_impact_hard" .. math.random(1, 6) .. ".wav", 0.5, 70)
end

Handlers.flicker = function()
	MutinyBackrooms.Brownout(0.8)
	HumPitch(90, 0.2, 1)
	Play2D("buttons/lightswitch2.wav", 0.4, 70)
	After(0.9, function()
		if running then Audio.Tick() end
	end)
end

Handlers.left = function(pos)
	if not pos then return end
	local lp = LocalPlayer()
	local away = pos - lp:GetPos()
	away.z = 0
	away:Normalize()
	local snd = StepSound()
	local cancelled = false
	for i = 1, 6 do
		CueAfter((i - 1) * 0.3, function()
			if cancelled then return end
			local p = GroundPoint(pos + away * (i - 1) * 60 + Vector(0, 0, 48))
			if not p or InView(p + Vector(0, 0, 32)) then cancelled = true return end
			Play(snd, p, 66, 100, 0.6 - (i - 1) * 0.06)
		end)
	end
end

Handlers.pumpkin = function(pos)
	if not pos then return end
	HumPitch(86, 1, 6)
	local t0 = RealTime()
	timer.Create("MutinyBackrooms.Pumpkin", 0, 0, function()
		if not running or RealTime() - t0 > 6 then
			timer.Remove("MutinyBackrooms.Pumpkin")
			if running then Audio.Tick() end
			return
		end
		local dl = DynamicLight(9104)
		if dl then
			local age = RealTime() - t0
			dl.pos = pos + Vector(0, 0, 20)
			dl.r, dl.g, dl.b = 255, 140, 40
			dl.brightness = 2 + math.sin(age * 4) * 1
			dl.size = 260
			dl.decay = 1000
			dl.dietime = CurTime() + 0.1
		end
	end)
end

Handlers.fall = function()
	Play2D("ambient/atmosphere/cave_hit3.wav", 0.8, 100)
	After(0.4, function()
		if running then Play2D("ambient/levels/labs/teleport_weird_voices1.wav", 0.35, 100) end
	end)
	HumPitch(70, 0, 0.5)
	After(0.5, function()
		if running then HumPitch(100, 3, 0.1) end
	end)
end

Handlers.dip = function()
	MutinyBackrooms.Dip(0.10, 0.7)
	HumPitch(94, 0.2, 0.8)
end

Handlers.echo = function(pos, variant)
	echoUntil = RealTime() + ((variant and variant > 0) and variant or 10)
end

Handlers.lockdim = function()
	MutinyBackrooms.Dip(0.18, 1.6)
	humDuckUntil = RealTime() + 1.6
	for i = 1, 4 do SetBed("hum" .. i, 0.15, nil, 0.3) end
	After(1.7, function()
		if running then Audio.Tick() end
	end)
end

local ALWAYS = { contact = true, arrive = true, guide = true, lastlook = true, snap = true, fall = true }
local INCIDENTAL = { steps = true, stepone = true, knock = true, whisper = true, rats = true, tile = true, door = true, rumble = true, breath = true, left = true, echo = true, silence = true }

net.Receive("MutinyBackrooms.Cue", function()
	local id = net.ReadUInt(6)
	local hasPos = net.ReadBool()
	local pos = hasPos and net.ReadVector() or nil
	local variant = net.ReadUInt(4)
	local name = C.Cues[id]
	if not name or not running then return end
	if RealTime() < cueSilenceUntil and not ALWAYS[name] then return end
	if MutinyBackrooms.HasChase() and INCIDENTAL[name] then return end
	local h = Handlers[name]
	if h then h(pos, variant) end
end)

net.Receive("MutinyBackrooms.Hit", function()
	local hits = net.ReadUInt(3)
	if not running then return end
	cueRevision = cueRevision + 1
	silenceUntil, silenceRecoverUntil = 0, 0
	heartSpikeUntil = RealTime() + 3
	SetBed("heart", 1, 150, 0.1)
	Play2D("physics/flesh/flesh_impact_hard" .. math.random(1, 6) .. ".wav", 1, 85)
	Play2D("physics/body/body_medium_impact_hard" .. math.random(1, 6) .. ".wav", 0.8, 70)
	if MutinyBackrooms.Hit then MutinyBackrooms.Hit(hits) end
end)

hook.Add("MutinyBackrooms.ClientLights", "MutinyBackrooms.AudioLights", function(id, start, duration, off)
	local lp = LocalPlayer()
	if not running or not IsValid(lp) then return end
	lastLetterIdx = -1
	if id == 4 or id == 5 then
		local panel = NearestPanel(lp:GetPos())
		if firstBlackout then
			firstBlackout = false
			Play("buttons/lightswitch2.wav", Behind(90, 20), 60, 100, 0.8)
		end
		if id == 5 then
			Play2D("ambient/energy/whiteflash.wav", 0.7, 100)
		end
		After(0.15, function()
			if not running then return end
			if panel then
				local n = ({ 1, 2, 4, 5 })[math.random(4)]
				Play("ambient/levels/labs/electric_explosion" .. n .. ".wav", panel, 80, 90, 1)
			end
			Play2D("ambient/atmosphere/cave_hit" .. math.random(1, 6) .. ".wav", 0.35, 90)
		end)
		Audio.Tick()
	elseif id == 7 then
		After(3.3, function()
			if running then Audio.Tick() end
		end)
	elseif id == 10 then
		Audio.Tick()
	end
end)

hook.Add("MutinyBackrooms.ClientEnter", "MutinyBackrooms.AudioEnter", function(kind)
	Start()
	local lp = LocalPlayer()
	if IsValid(lp) then lp:SetDSP(18, false) end
	if kind ~= 0 then
		Handlers.fall()
	end
	After(1.6, function()
		if running then Handlers.tick() end
	end)
end)

hook.Add("MutinyBackrooms.ClientLeave", "MutinyBackrooms.AudioLeave", function(result)
	if result == "died" then
		Stop(0.2)
		local generation = Audio.Generation
		timer.Simple(2, function()
			if Audio.Generation == generation and not S.inside then Play2D("ambient/atmosphere/hole_hit3.wav", 0.6, 100) end
		end)
	elseif result == "escaped" then
		Stop(0.6)
		Play2D("ambient/levels/labs/teleport_postblast_winddown1.wav", 0.5, 100)
	else
		Stop(0.6)
	end
end)

if S.inside and not running then
	Start()
end

