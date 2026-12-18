-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/boss/cl_boss.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local RealTime = RealTime
local Vector = Vector
local FX_ANGLE = Angle(0,0,0)
local math_rad = math.rad
local math_cos = math.cos
local math_sin = math.sin
local util_TraceLine = util.TraceLine
local util_Effect = util.Effect
local surface_SetDrawColor = surface.SetDrawColor
local surface_SetMaterial = surface.SetMaterial
local surface_DrawTexturedRect = surface.DrawTexturedRect

zpn = zpn or {}
zpn.Boss = zpn.Boss or {}
zpn.Boss.FX = zpn.Boss.FX or {}

local Bursts = zpn.Boss.FX.Bursts or {}
zpn.Boss.FX.Bursts = Bursts

local function RemoveBurst(index)
	local burst = table.remove(Bursts, index)
	if IsValid(burst.effect) then
		burst.effect:StopEmission(false, true, true)
	end
end

function zpn.Boss.FX.ClearBursts(boss)
	for i = #Bursts, 1, -1 do
		if boss == nil or Bursts[i].boss == boss then RemoveBurst(i) end
	end
end

zpn.Boss.FX.ClearBursts()

function zpn.Boss.FX.Burst(effect, pos, ang, boss)
	if zclib.Convar.Get("zclib_cl_particleeffects") == 0 then return end
	if not effect then return end
	if IsValid(boss) and boss:GetActionState() == 4 then return end

	while #Bursts >= 32 do RemoveBurst(1) end

	local particle = CreateParticleSystemNoEntity(effect, pos, ang)
	if not IsValid(particle) then return end

	local now = RealTime()
	Bursts[#Bursts + 1] = {effect = particle, stop = now + 0.25, die = now + 3, boss = IsValid(boss) and boss or nil}
	return particle
end

hook.Add("Think", "zpn_Boss_BurstCleanup", function()
	if #Bursts == 0 then return end
	local now = RealTime()
	for i = #Bursts, 1, -1 do
		local burst = Bursts[i]
		local boss = burst.boss
		if not IsValid(burst.effect) or now >= burst.die or (boss ~= nil and (not IsValid(boss) or boss:GetActionState() == 4)) then
			RemoveBurst(i)
		elseif burst.stop and now >= burst.stop then
			burst.effect:StopEmission(false, false, true)
			burst.stop = nil
		end
	end
end)

hook.Add("PreCleanupMap", "zpn_Boss_BurstCleanup", function()
	zpn.Boss.FX.ClearBursts()
end)

local MAT_GRAD_UP = Material("gui/gradient_up")
local MAT_GRAD_DOWN = Material("gui/gradient_down")

local TRACE_UP = Vector(0,0,80)
local TRACE_DOWN = Vector(0,0,600)

local GroundIgnore = {
	["zpn_boss"] = true,
	["zpn_minion"] = true,
	["zpn_firearea"] = true,
	["zpn_fireball"] = true,
	["zpn_bomb"] = true,
	["zpn_candy"] = true,
}

local function GroundFilter(e)
	if not IsValid(e) then return false end
	if e:IsPlayer() then return false end
	if GroundIgnore[e:GetClass()] then return false end

	return true
end

local function GroundPos(pos)
	local tr = util_TraceLine({
		start = pos + TRACE_UP,
		endpos = pos - TRACE_DOWN,
		mask = MASK_SOLID,
		filter = GroundFilter
	})

	if tr.Hit and not tr.StartSolid then return tr.HitPos end

	return pos
end

local function DustBurst(pos, scale, radius)
	local effectdata = EffectData()
	effectdata:SetOrigin(pos)
	effectdata:SetScale(scale)
	effectdata:SetRadius(radius)
	util_Effect("ThumperDust", effectdata, false, true)
end

local function RingBurst(center, radius, points, baseAngle, scale, effect)
	local step = 360 / points

	for i = 1, points do
		local ang = math_rad(baseAngle + step * i)
		local pos = GroundPos(center + Vector(math_cos(ang) * radius, math_sin(ang) * radius, 0))

		DustBurst(pos, scale, 60)

		if effect then
			zpn.Boss.FX.Burst(effect, pos, FX_ANGLE)
		end
	end
end

zpn.Boss.FX.GroundPos = GroundPos
zpn.Boss.FX.DustBurst = DustBurst
zpn.Boss.FX.RingBurst = RingBurst

function zpn.Boss.FX.NearLocal(pos, dist)
	local ply = LocalPlayer()
	if not IsValid(ply) then return false end
	return VecDistToSqr(EntGetPos(ply), pos) < (dist * dist)
end

local PHASE_COLORS = {
	[2] = Color(255, 120, 20),
	[3] = Color(225, 45, 10),
}

local flashCol = PHASE_COLORS[2]
local flashStart = 0
local flashEnd = 0

function zpn.Boss.FX.PhaseFlash(Boss, phase)
	if not IsValid(Boss) then return end
	if Boss:GetActionState() == 4 then return end

	local col = PHASE_COLORS[phase]
	if col == nil then return end

	local bpos = EntGetPos(Boss)
	if not zpn.Boss.FX.NearLocal(bpos, zpn.config.Boss.AttackDistance or 5000) then return end

	flashCol = col
	flashStart = RealTime()
	flashEnd = flashStart + (phase >= 3 and 1.3 or 0.95)

	local ground = GroundPos(bpos)

	RingBurst(ground, 240, 10, 0, 200, nil)

	timer.Simple(0.22, function()
		if not IsValid(Boss) then return end
		if Boss:GetActionState() == 4 then return end
		if not zpn.Boss.FX.NearLocal(EntGetPos(Boss), 4000) then return end
		RingBurst(GroundPos(EntGetPos(Boss)), 620, 14, 25, 200, nil)
	end)

	if phase >= 3 then
		timer.Simple(0.5, function()
			if not IsValid(Boss) then return end
			if Boss:GetActionState() == 4 then return end
			if not zpn.Boss.FX.NearLocal(EntGetPos(Boss), 4000) then return end
			RingBurst(GroundPos(EntGetPos(Boss)), 1100, 18, 50, 200, nil)
		end)
	end
end

zclib.Hook.Add("HUDPaint", "zpn_Boss_PhaseFlash", function()
	local now = RealTime()
	if now >= flashEnd then return end

	local dur = flashEnd - flashStart
	if dur <= 0 then return end

	local frac = 1 - ((now - flashStart) / dur)
	local a = 190 * frac * frac
	if a < 2 then return end

	local w, h = ScrW(), ScrH()

	surface_SetDrawColor(flashCol.r, flashCol.g, flashCol.b, a)
	surface_SetMaterial(MAT_GRAD_DOWN)
	surface_DrawTexturedRect(0, 0, w, h * 0.22)

	surface_SetDrawColor(flashCol.r, flashCol.g, flashCol.b, a)
	surface_SetMaterial(MAT_GRAD_UP)
	surface_DrawTexturedRect(0, h * 0.88, w, h * 0.12)
end)

net.Receive("zpn_Boss_StartHeal_net", function(len, ply)
	zclib.Debug("zpn_Boss_StartHeal_net Len: " .. len)

	local PumpkinBoss = net.ReadEntity()

	if IsValid(PumpkinBoss) and PumpkinBoss:GetActionState() ~= 4 then
		zclib.Animation.PlayTransition(PumpkinBoss,zpn.Theme.Boss.anim["action_heal_start"], 1,zpn.Theme.Boss.anim["action_heal_loop"],1)
	end
end)

net.Receive("zpn_Boss_StopHeal_net", function(len, ply)
	zclib.Debug("zpn_Boss_StopHeal_net Len: " .. len)

	local PumpkinBoss = net.ReadEntity()

	if IsValid(PumpkinBoss) and PumpkinBoss:GetActionState() ~= 4 then

		zclib.Timer.Remove("zclib_anim_transition_" .. PumpkinBoss:EntIndex())

		zclib.Animation.Play(PumpkinBoss,zpn.Theme.Boss.anim["action_heal_end"], 1)
	end
end)

