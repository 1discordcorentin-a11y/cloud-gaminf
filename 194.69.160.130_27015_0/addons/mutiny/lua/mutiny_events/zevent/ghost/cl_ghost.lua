-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/ghost/cl_ghost.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local RealTime = RealTime
local CurTime = CurTime
local math = math
local table = table
local pairs = pairs
local hook = hook
local timer = timer
local net = net
local surface = surface
local render = render
local Angle = Angle
local Vector = Vector
local Color = Color
local Matrix = Matrix
local ScrW = ScrW
local ScrH = ScrH
local DrawColorModify = DrawColorModify

local mat_tether = Material("cable/physbeam")

local empty_tbl = {}

local color_ghost_default = Color(196, 214, 255, 255)
local color_tether = Color(255, 255, 255, 220)

local bounds_tether_min = Vector(-1200, -1200, -1200)
local bounds_tether_max = Vector(1200, 1200, 1200)

local blend_snap = {
	[2] = true,
	[3] = true,
	[5] = true,
	[11] = true,
	[12] = true
}

local blend_rate = {
	[6] = 4,
	[7] = 3,
	[8] = 12,
	[9] = 10,
	[10] = 6,
	[13] = 10,
	[14] = 9,
	[15] = 14
}

local blend_rate_default = 6
local blend_resume_gap = 0.25

local lean_rigid = {
	[0] = true,
	[1] = true,
	[3] = true
}

local lean_angle = Angle(0, 0, 0)
local lean_maxroll = 9
local lean_maxpitch = 5
local lean_refturn = 180
local lean_refspeed = 450
local lean_smooth = 6
local lean_deadzone = 0.3
local lean_teleport = 150

local scare_limit = 3

zpn = zpn or {}
zpn.Ghost = zpn.Ghost or {}

local function TypeColor(ttype)
	local cfg = zpn.config and zpn.config.Ghost
	local types = (cfg and cfg.Types) or empty_tbl
	local data = types[ttype] or empty_tbl

	return data.color
end

local function TypeDouseDarkness(ttype)
	local cfg = zpn.config and zpn.config.Ghost
	local types = (cfg and cfg.Types) or empty_tbl
	local data = types[ttype] or empty_tbl
	local douse = data.Douse or empty_tbl

	if douse.Darkness == nil then return 0.85 end

	return math.Clamp(douse.Darkness, 0, 1)
end

local function GhostColor(Ghost)
	if Ghost.GetGhostType == nil then return nil end

	return TypeColor(Ghost:GetGhostType())
end

local function GhostVictim(Ghost)
	if Ghost.GetGhostVictim == nil then return nil end

	return Ghost:GetGhostVictim()
end

local look_cache = {}
local look_cfg = nil
local look_mat = nil
local look_mat_ok = nil
local look_base_tex = nil
local look_em_tex = nil
local look_flat_tex = nil
local look_flat_active = false
local look_soft = {}
local look_dirty = false

local function LookCfg(key, def)
	local cfg = zpn.config and zpn.config.Ghost
	local look = cfg and cfg.Look
	if look == nil or look[key] == nil then return def end

	return look[key]
end

local function TypeLook(ttype)
	local look = look_cache[ttype]
	if look ~= nil then return look end

	local col = TypeColor(ttype) or color_ghost_default
	local peak = math.max(col.r, col.g, col.b, 1)
	local r, g, b = col.r / peak, col.g / peak, col.b / peak
	local glow = LookCfg("GlowPeak", 0.4)
	local body = LookCfg("BodyGlow", 0.25)

	if look_flat_active then glow = glow * LookCfg("FlatScale", 0.5) end

	look = {
		emissive = Vector(r * glow, g * glow, b * glow),
		selfillum = Vector(r * body, g * body, b * body),
		strength = LookCfg("GlowStrength", 0.85)
	}

	look_cache[ttype] = look

	return look
end

local function FlatTexture()
	if look_flat_tex == nil then
		local flat = Material("vgui/white")
		look_flat_tex = (flat ~= nil and not flat:IsError() and flat:GetTexture("$basetexture")) or false
	end

	if look_flat_tex then return look_flat_tex end

	return nil
end

local function SoftTexture(name)
	if name == nil or name == "" then return nil end

	local st = look_soft[name]

	if st == nil then
		look_soft[name] = "pending"

		local path = "zpn/" .. name .. ".png"

		local function load()
			local mat = Material("data/" .. path, "mips smooth")
			if mat == nil or mat:IsError() then return nil end

			return mat:GetTexture("$basetexture")
		end

		local function fail()
			look_soft[name] = false

			timer.Simple(30, function()
				look_soft[name] = nil
				look_dirty = true
			end)
		end

		local function accept(tex)
			if tex == nil then
				fail()
				return
			end

			look_soft[name] = tex
			look_dirty = true
		end

		if file.Exists(path, "DATA") then
			local f = file.Open(path, "rb", "DATA")
			local magic = f and f:Read(4)
			if f then f:Close() end

			if magic == "\137PNG" then
				accept(load())
				return look_soft[name] ~= "pending" and look_soft[name] ~= false and look_soft[name] or nil
			end

			file.Delete(path)
		end

		http.Fetch(LookCfg("TextureURL", "https://cdn.mty.gg/halloween/") .. name .. ".png", function(body, len, headers, code)
			if code ~= 200 or body == nil or string.sub(body, 1, 4) ~= "\137PNG" then
				fail()
				return
			end

			file.CreateDir("zpn")
			file.Write(path, body)

			accept(load())
		end, fail)

		return nil
	end

	if st == "pending" or st == false then return nil end

	return st
end

local function ApplyGlowMap()
	local mode = LookCfg("GlowMap", "soft")
	local em = look_em_tex
	local base = look_base_tex

	look_flat_active = false

	if mode == "soft" then
		local softem = SoftTexture(LookCfg("SoftEmissive", "zpn_ghost_em_soft_v1"))
		local softbase = SoftTexture(LookCfg("SoftDiffuse", "zpn_ghost_diff_soft_v1"))

		if softbase ~= nil then base = softbase end

		if softem ~= nil then
			em = softem
		else
			local flat = FlatTexture()

			if flat ~= nil then
				em = flat
				look_flat_active = true
			end
		end
	elseif mode == "flat" then
		local flat = FlatTexture()

		if flat ~= nil then
			em = flat
			look_flat_active = true
		end
	elseif mode == "diffuse" then
		em = look_base_tex or em
	end

	if em ~= nil then look_mat:SetTexture("$emissiveblendbasetexture", em) end
	if base ~= nil then look_mat:SetTexture("$basetexture", base) end
end

function zpn.Ghost.ApplyLook(Ghost)
	if Ghost.GetGhostType == nil then return end

	if look_mat_ok == nil then
		local names = Ghost:GetMaterials()
		local basename = names and names[1]
		if basename == nil then return end

		local mat = Material(basename)

		if mat == nil or mat:IsError() or mat:GetTexture("$emissiveblendtexture") == nil then
			look_mat_ok = false
			return
		end

		look_mat = mat
		look_mat_ok = true
		look_base_tex = mat:GetTexture("$basetexture")
		look_em_tex = mat:GetTexture("$emissiveblendbasetexture")
		look_cfg = nil
	end

	if not look_mat_ok then return end

	local cfg = zpn.config and zpn.config.Ghost

	if look_cfg ~= cfg or look_dirty then
		look_cfg = cfg
		look_dirty = false
		look_cache = {}
		ApplyGlowMap()
	end

	local look = TypeLook(Ghost:GetGhostType())

	look_mat:SetVector("$emissiveblendtint", look.emissive)
	look_mat:SetVector("$selfillumtint", look.selfillum)
	look_mat:SetFloat("$emissiveblendstrength", look.strength)
end

function zpn.Ghost.Initialize(Ghost)
	zclib.EntityTracker.Add(Ghost)
	Ghost.LastHealth = 9999999
	Ghost.LastState = -1
	Ghost:SetRenderMode(RENDERMODE_TRANSALPHA)
end

function zpn.Ghost.OnRemove(Ghost)
	Ghost:StopParticles()
	Ghost:StopSound("zpn_tornado_sfx")

	if Ghost.Sounds then
		for k, v in pairs(Ghost.Sounds) do
			v:Stop()
		end
		Ghost.Sounds = nil
	end
end

function zpn.Ghost.GetRenderAlpha(Ghost)
	local state = Ghost:GetActionState()

	if state == 6 then
		return 0.68 + math.sin(RealTime() * 1.3 + Ghost:EntIndex()) * 0.07
	elseif state == 8 then
		return 0.55
	elseif state == 7 then
		local pulse = math.max(0, math.sin(RealTime() * 0.9 + Ghost:EntIndex())) ^ 16
		return 0.25 + pulse * 0.2
	elseif state == 9 then
		return 0.75
	elseif state == 10 then
		return 0.5
	elseif state == 11 then
		if math.sin(RealTime() * 24 + Ghost:EntIndex()) > 0 then
			return 0.9
		end

		return 0.15
	elseif state == 12 then
		return 0.6 + math.abs(math.sin(RealTime() * 5 + Ghost:EntIndex())) * 0.35
	elseif state == 13 then
		return 0.46 + math.sin(RealTime() * 0.8 + Ghost:EntIndex()) * 0.12
	elseif state == 14 then
		return 0.35
	elseif state == 15 then
		return 0.18 + math.max(0, math.sin(RealTime() * 0.7 + Ghost:EntIndex())) ^ 8 * 0.12
	end

	return 1
end

function zpn.Ghost.RenderBlend(Ghost)
	local state = Ghost:GetActionState()
	local target = zpn.Ghost.GetRenderAlpha(Ghost)
	local now = RealTime()
	local last = Ghost.zpn_BlendTime

	Ghost.zpn_BlendTime = now

	if blend_snap[state] or last == nil or Ghost.zpn_Blend == nil or now - last > blend_resume_gap then
		Ghost.zpn_Blend = target
		return target
	end

	local cur = Ghost.zpn_Blend
	local step = math.Clamp((now - last) * (blend_rate[state] or blend_rate_default), 0, 1)

	cur = cur + (target - cur) * step

	if math.abs(target - cur) < 0.002 then cur = target end

	Ghost.zpn_Blend = cur

	return cur
end

function zpn.Ghost.ClearLean(Ghost)
	if not Ghost.zpn_LeanOn then return end

	Ghost.zpn_LeanOn = false
	Ghost:DisableMatrix("RenderMultiply")
end

local function ResetLean(Ghost, x, y, yaw)
	Ghost.zpn_LeanX = x
	Ghost.zpn_LeanY = y
	Ghost.zpn_LeanYaw = yaw
	Ghost.zpn_LeanSpeed = 0
	Ghost.zpn_LeanTurn = 0

	zpn.Ghost.ClearLean(Ghost)
end

function zpn.Ghost.UpdateLean(Ghost, state)
	local now = RealTime()
	local last = Ghost.zpn_LeanTime
	local pos = EntGetPos(Ghost)
	local yaw = EntGetAngles(Ghost).y

	Ghost.zpn_LeanTime = now

	if last == nil or Ghost.zpn_LeanX == nil or now - last <= 0 or now - last > blend_resume_gap or lean_rigid[state] then
		ResetLean(Ghost, pos.x, pos.y, yaw)
		return
	end

	local dt = now - last
	local dx = pos.x - Ghost.zpn_LeanX
	local dy = pos.y - Ghost.zpn_LeanY
	local travel = dx * dx + dy * dy

	if travel > lean_teleport * lean_teleport then
		ResetLean(Ghost, pos.x, pos.y, yaw)
		return
	end

	local speed = math.sqrt(travel) / dt
	local turn = math.AngleDifference(yaw, Ghost.zpn_LeanYaw) / dt
	local step = math.Clamp(dt * lean_smooth, 0, 1)

	Ghost.zpn_LeanX = pos.x
	Ghost.zpn_LeanY = pos.y
	Ghost.zpn_LeanYaw = yaw
	Ghost.zpn_LeanSpeed = Ghost.zpn_LeanSpeed + (speed - Ghost.zpn_LeanSpeed) * step
	Ghost.zpn_LeanTurn = Ghost.zpn_LeanTurn + (turn - Ghost.zpn_LeanTurn) * step

	local drive = math.Clamp(Ghost.zpn_LeanSpeed / lean_refspeed, 0, 1)
	local roll = -math.Clamp(Ghost.zpn_LeanTurn / lean_refturn, -1, 1) * lean_maxroll * drive
	local pitch = drive * drive * lean_maxpitch

	if math.abs(roll) + pitch < lean_deadzone then
		zpn.Ghost.ClearLean(Ghost)
		return
	end

	local m = Ghost.zpn_LeanMatrix

	if m == nil then
		m = Matrix()
		Ghost.zpn_LeanMatrix = m
	end

	lean_angle.p = pitch
	lean_angle.y = 0
	lean_angle.r = roll

	m:Identity()
	m:Rotate(lean_angle)

	Ghost:EnableMatrix("RenderMultiply", m)
	Ghost.zpn_LeanOn = true
end

local function DrawTether(Ghost)
	local victim = GhostVictim(Ghost)
	if not IsValid(victim) then return end

	local startpos = Ghost:LocalToWorld(Vector(0, 0, 45))
	local endpos = victim:EyePos() - Vector(0, 0, 24)

	local col = GhostColor(Ghost) or color_ghost_default
	local pulse = 0.5 + math.abs(math.sin(RealTime() * 4.5 + Ghost:EntIndex())) * 0.5
	local scroll = RealTime() * -1.4

	color_tether.r = col.r
	color_tether.g = col.g
	color_tether.b = col.b
	color_tether.a = 160 + pulse * 80

	render.SetMaterial(mat_tether)
	render.DrawBeam(startpos, endpos, 8 + pulse * 6, scroll, scroll + startpos:Distance(endpos) / 128, color_tether)
end

function zpn.Ghost.Draw(Ghost)
	local selfpos = EntGetPos(Ghost)
	local viewpos = EntGetPos(LocalPlayer())

	if Ghost:GetActionState() == 9 and zclib.util.InDistance(viewpos, selfpos, 4000) then
		DrawTether(Ghost)
	end

end

function zpn.Ghost.UpdateRenderBounds(Ghost)
	local tethered = Ghost:GetActionState() == 9 and IsValid(GhostVictim(Ghost))

	if Ghost.zpn_BoundsTether == tethered then return end

	zclib.Debug("zpn.Ghost.UpdateRenderBounds")

	Ghost.zpn_BoundsTether = tethered

	if tethered then

		if Ghost.zpn_BoundsMin == nil then
			local mins, maxs = Ghost:GetRenderBounds()
			Ghost.zpn_BoundsMin = mins
			Ghost.zpn_BoundsMax = maxs
		end

		Ghost:SetRenderBounds(bounds_tether_min, bounds_tether_max)
	elseif Ghost.zpn_BoundsMin ~= nil then
		Ghost:SetRenderBounds(Ghost.zpn_BoundsMin, Ghost.zpn_BoundsMax)
	end
end

function zpn.Ghost.OnThink(Ghost)
	local curState = Ghost:GetActionState()

	if Ghost.LastState ~= curState then Ghost.LastState = curState end

	zpn.Ghost.UpdateLean(Ghost, curState)

	local hunting = Ghost.LastState == 5 or Ghost.LastState == 9 or Ghost.LastState == 10 or Ghost.LastState == 11

	zclib.util.LoopedSound(Ghost, "zpn_tornado_sfx", hunting)

	if Ghost.LastState == 3 then

		local curHealth = Ghost:GetMonsterHealth()
		if curHealth ~= Ghost.LastHealth then

			if curHealth < Ghost.LastHealth then

				zpn.Ghost.PlayMultiSequence(Ghost, zpn.Theme.Ghost.anim[ "hit" ], zpn.Theme.Ghost.anim[ "paralize_loop" ])
				Ghost:EmitSound("zpn_ghost_woow")
			end

			Ghost.LastHealth = curHealth
		end
	end
end

function zpn.Ghost.PlayMultiSequence(Ghost,seq01, seq02)

	zclib.Animation.Play(Ghost, seq01, 1)

	local timerid = "Ghost_" .. Ghost:EntIndex() .. "_animtimer"

	zclib.Timer.Remove(timerid)

	zclib.Timer.Create(timerid, Ghost:SequenceDuration(Ghost:GetSequence()), 1, function()
		zclib.Timer.Remove(timerid)
		if not IsValid(Ghost) then return end
		if Ghost.LastState ~= 3 then return end
		zclib.Animation.Play(Ghost, seq02, 1)
	end)
end

zpn.Ghost.ScareCount = zpn.Ghost.ScareCount or 0
zpn.Ghost.DouseCount = zpn.Ghost.DouseCount or 0
zpn.Ghost.ScareActive = zpn.Ghost.ScareActive or {}

local function StopGhostFX(hookid)
	hook.Remove("CalcView", hookid)
	hook.Remove("RenderScreenspaceEffects", hookid)
	hook.Remove("HUDPaint", hookid)
end

function zpn.Ghost.ScareEffect(col, duration, soft)
	zclib.Debug("zpn.Ghost.ScareEffect")

	col = col or color_ghost_default

	duration = duration or 1.5
	if duration <= 0 then duration = 1.5 end

	local active = zpn.Ghost.ScareActive

	while #active >= scare_limit do
		StopGhostFX(table.remove(active, 1))
	end

	zpn.Ghost.ScareCount = zpn.Ghost.ScareCount + 1
	local hookid = "zpn_ghost_scare_fx_" .. zpn.Ghost.ScareCount
	local start = RealTime()

	table.insert(active, hookid)

	local shake = 2.5
	if soft then shake = 1.2 end

	local bandR = col.r * 0.14
	local bandG = col.g * 0.14
	local bandB = col.b * 0.14

	local function GetEnvelope()
		local p = (RealTime() - start) / duration
		if p >= 1 then return nil end

		if p < 0.12 then
			return p / 0.12
		end

		return 1 - ((p - 0.12) / 0.88)
	end

	hook.Add("CalcView", hookid, function(ply, pos, angles, fov)
		local env = GetEnvelope()
		if env == nil then return end

		local mag = env * shake

		local view = {}
		view.origin = pos
		view.angles = angles + Angle(math.Rand(-mag, mag), math.Rand(-mag, mag), math.Rand(-mag, mag) * 0.4)
		view.fov = fov

		return view
	end)

	local colormod = {
		["$pp_colour_addr"] = 0,
		["$pp_colour_addg"] = 0,
		["$pp_colour_addb"] = 0,
		["$pp_colour_brightness"] = 0,
		["$pp_colour_contrast"] = 1,
		["$pp_colour_colour"] = 1,
		["$pp_colour_mulr"] = 0,
		["$pp_colour_mulg"] = 0,
		["$pp_colour_mulb"] = 0
	}

	hook.Add("RenderScreenspaceEffects", hookid, function()
		local env = GetEnvelope()
		if env == nil then return end

		colormod["$pp_colour_colour"] = 1 - env * 0.65
		colormod["$pp_colour_brightness"] = env * -0.04
		colormod["$pp_colour_contrast"] = 1 + env * 0.05

		DrawColorModify(colormod)
	end)

	hook.Add("HUDPaint", hookid, function()
		local env = GetEnvelope()
		if env == nil then return end

		local w = ScrW()
		local h = ScrH()
		local layers = 7
		local bandW = w * 0.045
		local bandH = h * 0.045

		for i = 0, layers - 1 do
			local a = math.Clamp(env * 190 * ((layers - i) / layers), 0, 255)
			local x = i * bandW
			local y = i * bandH

			surface.SetDrawColor(bandR, bandG, bandB, a)
			surface.DrawRect(x, y, w - x * 2, bandH)
			surface.DrawRect(x, h - y - bandH, w - x * 2, bandH)
			surface.DrawRect(x, y + bandH, bandW, h - y * 2 - bandH * 2)
			surface.DrawRect(w - x - bandW, y + bandH, bandW, h - y * 2 - bandH * 2)
		end
	end)

	timer.Simple(duration + 0.1, function()
		StopGhostFX(hookid)
		table.RemoveByValue(zpn.Ghost.ScareActive, hookid)
	end)
end

function zpn.Ghost.DouseEffect(col, duration, darkness)
	zclib.Debug("zpn.Ghost.DouseEffect")

	col = col or color_ghost_default

	duration = duration or 6
	if duration <= 0 then duration = 6 end

	darkness = math.Clamp(darkness or 0.85, 0, 1)

	local running = zpn.Ghost.DouseActive
	local extending = false

	if running ~= nil then
		local left = running.endtime - RealTime()
		if left > duration then duration = left end
		if left > 0 then extending = true end

		StopGhostFX(running.id)
		zpn.Ghost.DouseActive = nil
	end

	zpn.Ghost.DouseCount = zpn.Ghost.DouseCount + 1
	local hookid = "zpn_ghost_douse_fx_" .. zpn.Ghost.DouseCount
	local start = RealTime()

	zpn.Ghost.DouseActive = { id = hookid, endtime = start + duration }

	local fadein = math.min(0.7, duration * 0.25)
	local fadeout = math.min(1.4, duration * 0.35)

	if extending then fadein = 0.05 end

	local darkR = math.max(col.r * 0.1, 6)
	local darkG = math.max(col.g * 0.1, 6)
	local darkB = math.max(col.b * 0.1, 8)

	local function GetEnvelope()
		local passed = RealTime() - start
		if passed >= duration then return nil end

		if passed < fadein then
			return passed / fadein
		end

		local left = duration - passed
		if left < fadeout then
			return left / fadeout
		end

		return 1
	end

	hook.Add("HUDPaint", hookid, function()
		local env = GetEnvelope()
		if env == nil then return end

		surface.SetDrawColor(darkR, darkG, darkB, math.Clamp(env * 255 * darkness, 0, 250))
		surface.DrawRect(0, 0, ScrW(), ScrH())
	end)

	local colormod = {
		["$pp_colour_addr"] = 0,
		["$pp_colour_addg"] = 0,
		["$pp_colour_addb"] = 0,
		["$pp_colour_brightness"] = 0,
		["$pp_colour_contrast"] = 1,
		["$pp_colour_colour"] = 1,
		["$pp_colour_mulr"] = 0,
		["$pp_colour_mulg"] = 0,
		["$pp_colour_mulb"] = 0
	}

	hook.Add("RenderScreenspaceEffects", hookid, function()
		local env = GetEnvelope()
		if env == nil then return end

		colormod["$pp_colour_colour"] = 1 - env * darkness
		colormod["$pp_colour_brightness"] = env * -0.41 * darkness
		colormod["$pp_colour_contrast"] = 1 - env * 0.41 * darkness

		DrawColorModify(colormod)
	end)

	timer.Simple(duration + 0.1, function()
		StopGhostFX(hookid)

		local cur = zpn.Ghost.DouseActive
		if cur ~= nil and cur.id == hookid then zpn.Ghost.DouseActive = nil end
	end)
end

net.Receive("zpn_Ghost_Scare_net", function(len)

	local ttype = net.ReadUInt(4)
	local kind = net.ReadUInt(3)
	local duration = net.ReadUInt(8) / 10

	local col = TypeColor(ttype) or color_ghost_default

	if kind == 2 then
		zpn.Ghost.DouseEffect(col, duration, TypeDouseDarkness(ttype))
		return
	end

	zpn.Ghost.ScareEffect(col, duration, kind == 1)
end)

