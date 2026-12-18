-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/boss/cl_boss_marks.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local RealTime = RealTime
local Vector = Vector
local Color = Color
local Lerp = Lerp
local math_Clamp = math.Clamp
local math_abs = math.abs
local math_sin = math.sin
local math_random = math.random
local table_remove = table.remove
local render_SetMaterial = render.SetMaterial
local render_DrawQuadEasy = render.DrawQuadEasy
local render_DrawBeam = render.DrawBeam
local sound_Play = sound.Play
local net_ReadEntity = net.ReadEntity
local net_ReadUInt = net.ReadUInt
local net_ReadVector = net.ReadVector

zpn = zpn or {}
zpn.Boss = zpn.Boss or {}

local MAT_RING = Material("effects/select_ring")
local MAT_BEAM = Material("trails/plasma")
local MAT_GRAD_UP = Material("gui/gradient_up")
local MAT_GRAD_DOWN = Material("gui/gradient_down")

local UP = Vector(0,0,1)
local MARK_OFFSET = Vector(0,0,4)
local SKULL_OFFSET = Vector(0,0,250)
local FX_ANGLE = Angle(0,0,0)

local MAX_MARKS = 96
local MAX_WAVES = 4
local BURST_RANGE = 3500
local BURST_BUDGET = 16
local DRAW_RANGE_SQR = 4500 * 4500
local WAVE_FX_RANGE = 4000

local WARN_ZWINDOW = 250

local MARKS = {}
local WAVES = {}
local BEAMS = {}

local warnCol
local warnFrac = 0
local warnUntil = 0

local COL = {
	[1] = Color(255, 120, 20),
	[2] = Color(255, 90, 10),
	[3] = Color(255, 120, 20),
	[4] = Color(255, 120, 20),
	[5] = Color(150, 60, 220),
	[7] = Color(255, 120, 20),
}

local COL_SAFE = Color(90, 220, 120)
local COL_WAVE = Color(255, 160, 40)
local SCRATCH = Color(255, 255, 255, 255)

local function Tint(col, a)
	SCRATCH.r = col.r
	SCRATCH.g = col.g
	SCRATCH.b = col.b
	SCRATCH.a = math_Clamp(a, 0, 255)
	return SCRATCH
end

local function DrawRing(pos, radius, col)
	render_DrawQuadEasy(pos, UP, radius * 2, radius * 2, col, 0)
end

net.Receive("zpn_Boss_Marks_net", function(len)
	local Boss = net_ReadEntity()
	local kind = net_ReadUInt(4)
	local count = net_ReadUInt(6)
	local lifeCS = net_ReadUInt(11)
	local radius = net_ReadUInt(11)
	local radius2 = net_ReadUInt(11)

	local now = RealTime()
	local life = lifeCS / 100
	if life <= 0 then life = 0.1 end

	for i = 1, count do
		local pos = net_ReadVector()

		MARKS[#MARKS + 1] = {
			kind = kind,
			pos = pos,
			draw = pos + MARK_OFFSET,
			r = radius,
			r2 = radius2,
			boss = Boss,
			born = now,
			die = now + life,
		}

		if #MARKS > MAX_MARKS then
			table_remove(MARKS, 1)
		end
	end

	if kind == 2 and IsValid(Boss) then
		Boss:EmitSound("zpn_boss_spell")
	end
end)

local function ImpactSound(Boss, kind, pos)
	if kind == 1 then
		sound_Play(zpn.Sounds.FireExplo, pos, 85, math_random(90,110), 0.6)
	elseif kind == 2 then
		sound_Play(zpn.Sounds.Explosion, pos, 90, math_random(95,105), 0.7)
	elseif kind == 3 then
		sound_Play("zpn_bomb_explode", pos, 90, 100, 0.7)
	elseif kind == 4 or kind == 7 then
		if IsValid(Boss) then
			Boss:EmitSound("coast.thumper_dust")
		else
			sound_Play("coast.thumper_dust", pos, 90, 100, 0.8)
		end
	elseif kind == 5 then
		if IsValid(Boss) then
			Boss:EmitSound("zpn_boss_spell")
		end
	end
end

net.Receive("zpn_Boss_Impact_net", function(len)
	local Boss = net_ReadEntity()
	local kind = net_ReadUInt(4)
	local count = net_ReadUInt(6)
	local radius = net_ReadUInt(11)

	local GroundPos = zpn.Boss.FX.GroundPos
	local DustBurst = zpn.Boss.FX.DustBurst
	local NearLocal = zpn.Boss.FX.NearLocal
	local explo = zpn.Theme.Projectile.explo_effect

	local first
	local budget = BURST_BUDGET

	for i = 1, count do
		local pos = net_ReadVector()
		if first == nil then first = pos end

		for j = #MARKS, 1, -1 do
			if VecDistToSqr(MARKS[j].pos, pos) <= 64 then
				table_remove(MARKS, j)
			end
		end

		if budget > 0 and NearLocal(pos, BURST_RANGE) then
			budget = budget - 1

			local g = GroundPos(pos)
			DustBurst(g, radius, 60)
			zpn.Boss.FX.Burst(explo, g, FX_ANGLE, Boss)
		end
	end

	if first == nil then return end

	ImpactSound(Boss, kind, first)
end)

net.Receive("zpn_Boss_Wave_net", function(len)
	local Boss = net_ReadEntity()
	local center = net_ReadVector()
	local rMin = net_ReadUInt(11)
	local rMax = net_ReadUInt(11)
	local travelCS = net_ReadUInt(11)
	local delayCS = net_ReadUInt(11)

	local delay = delayCS / 100
	local travel = travelCS / 100
	if travel <= 0 then travel = 0.1 end

	local now = RealTime()

	local wave = {
		boss = Boss,
		center = center,
		draw = center + MARK_OFFSET,
		r0 = rMin,
		r1 = rMax,
		start = now + delay,
		finish = now + delay + travel,
	}

	WAVES[#WAVES + 1] = wave
	if #WAVES > MAX_WAVES then
		table_remove(WAVES, 1)
	end

	if not IsValid(Boss) then return end

	Boss:EmitSound("zpn_boss_howl_slow")

	local timerid = "zpn_Boss_WaveDust_" .. Boss:EntIndex()
	zclib.Timer.Remove(timerid)

	if not zpn.Boss.FX.NearLocal(center, WAVE_FX_RANGE) then return end

	timer.Simple(delay, function()
		if not IsValid(Boss) or Boss:GetActionState() == 4 then return end
		zclib.Timer.Create(timerid, travel / 10, 10, function()
			if not IsValid(Boss) or Boss:GetActionState() == 4 or not zpn.Boss.FX.NearLocal(wave.center, WAVE_FX_RANGE) then
				zclib.Timer.Remove(timerid)
				return
			end

			local frac = math_Clamp((RealTime() - wave.start) / (wave.finish - wave.start), 0, 1)
			zpn.Boss.FX.RingBurst(wave.center, Lerp(frac, wave.r0, wave.r1), 12, frac * 360, 160, nil)
		end)
	end)
end)

zclib.Hook.Add("PostDrawTranslucentRenderables", "zpn_Boss_Marks", function(bDepth, bSkybox, b3DSkybox)
	if bSkybox or b3DSkybox then return end

	local markcount = #MARKS
	local wavecount = #WAVES
	if markcount == 0 and wavecount == 0 then return end

	local now = RealTime()

	for i = markcount, 1, -1 do
		if now >= MARKS[i].die then
			table_remove(MARKS, i)
		end
	end

	for i = wavecount, 1, -1 do
		if now >= WAVES[i].finish then
			table_remove(WAVES, i)
		end
	end

	local eyepos = EyePos()
	local ply = LocalPlayer()
	local plypos = IsValid(ply) and EntGetPos(ply) or eyepos
	local beamcount = 0
	local topFrac = 0
	local topCol

	render_SetMaterial(MAT_RING)

	for i = 1, #MARKS do
		local m = MARKS[i]

		if VecDistToSqr(m.pos, eyepos) > DRAW_RANGE_SQR then continue end

		local kind = m.kind
		local base = COL[kind] or COL[1]
		local frac = math_Clamp((now - m.born) / (m.die - m.born), 0, 1)

		if frac > topFrac and kind ~= 5 then
			local dx = m.pos.x - plypos.x
			local dy = m.pos.y - plypos.y
			local d2 = dx * dx + dy * dy

			if d2 < m.r * m.r and math_abs(m.pos.z - plypos.z) <= WARN_ZWINDOW and (kind ~= 7 or d2 >= m.r2 * m.r2) then
				topFrac = frac
				topCol = base
			end
		end

		local alpha = 110 + 130 * frac

		DrawRing(m.draw, m.r, Tint(base, alpha))

		if kind == 7 then
			local gap = m.r - m.r2

			DrawRing(m.draw, m.r2 + gap * 0.5, Tint(base, 45 + 45 * frac))
			DrawRing(m.draw, m.r2, Tint(COL_SAFE, 150 + 90 * frac))

			local inner = m.r * (1 - frac)
			if inner > m.r2 then
				DrawRing(m.draw, inner, Tint(base, alpha))
			end
		elseif kind ~= 5 then
			local inner = m.r * (1 - frac)
			if inner > 8 then
				DrawRing(m.draw, inner, Tint(base, alpha))
			end

			if kind == 4 and m.r2 > 0 then
				DrawRing(m.draw, m.r2, Tint(base, 200))
			end
		end

		if (kind == 2 or kind == 5) and IsValid(m.boss) then
			beamcount = beamcount + 1
			BEAMS[beamcount] = m
		end
	end

	if topCol then
		warnCol = topCol
		warnFrac = topFrac
		warnUntil = now + 0.12
	end

	for i = 1, #WAVES do
		local w = WAVES[i]

		if now < w.start then
			local pulse = 0.5 + 0.5 * math_sin(now * 16)
			DrawRing(w.draw, w.r0, Tint(COL_WAVE, 90 + 130 * pulse))
		else
			local frac = (now - w.start) / (w.finish - w.start)
			local r = Lerp(frac, w.r0, w.r1)

			DrawRing(w.draw, r, Tint(COL_WAVE, 240))

			local trail = r - 90
			if trail > w.r0 * 0.5 then
				DrawRing(w.draw, trail, Tint(COL_WAVE, 110))
			end
		end
	end

	if beamcount == 0 then return end

	render_SetMaterial(MAT_BEAM)

	for i = 1, beamcount do
		local m = BEAMS[i]
		BEAMS[i] = nil

		local frac = math_Clamp((now - m.born) / (m.die - m.born), 0, 1)
		local base = COL[m.kind] or COL[1]

		render_DrawBeam(EntGetPos(m.boss) + SKULL_OFFSET, m.pos, 26, 0, 1, Tint(base, 120 + 120 * frac))
	end
end)

zclib.Hook.Add("HUDPaint", "zpn_Boss_MarkWarning", function()
	if warnCol == nil then return end
	if RealTime() > warnUntil then return end

	local a = 45 + 110 * warnFrac
	if a < 2 then return end

	local w, h = ScrW(), ScrH()
	local band = h * 0.11

	surface.SetDrawColor(warnCol.r, warnCol.g, warnCol.b, a)
	surface.SetMaterial(MAT_GRAD_DOWN)
	surface.DrawTexturedRect(0, 0, w, band)

	surface.SetDrawColor(warnCol.r, warnCol.g, warnCol.b, a)
	surface.SetMaterial(MAT_GRAD_UP)
	surface.DrawTexturedRect(0, h - band, w, band)
end)

