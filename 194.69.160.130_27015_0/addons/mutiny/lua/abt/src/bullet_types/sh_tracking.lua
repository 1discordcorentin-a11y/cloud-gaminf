-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_tracking.lua
local IsValid = IsValid
local CurTime = CurTime
local TYPE = ABT.RegisterBulletType("tracking", true)
local networkName = "ABT.TrackingPulse"
ABT.TrackingVersion = "20261009.1"

local function IsTarget(ply, attacker)
	return IsValid(ply) and ply:IsPlayer() and ply ~= attacker and ply:Alive()
end

if SERVER then
	util.AddNetworkString(networkName)

	function TYPE:ShotConnected(attacker, tr)
		if not IsValid(attacker) or not attacker:IsPlayer() or not attacker:Alive() then return end
		if not tr or not tr.HitPos or tr.Hit == false or tr.HitSky then return end

		local cfg = self:Config()
		local radius = cfg.scanRadius
		local pos, directHit = tr.HitPos, tr.Entity
		local origin = tr.HitPos + (tr.HitNormal or vector_origin) * 2
		timer.Simple(math.max(cfg.scanLength, 0), function()
			if not IsValid(attacker) or not attacker:Alive() then return end
			local targets, found = {}, {}
			local function AddTarget(ply)
				if IsTarget(ply, attacker) and not found[ply] and ABT.CanAffect(attacker, ply) then
					found[ply] = true
					targets[#targets + 1] = ply
					ply.ABTTrackedBy, ply.ABTTrackedUntil = attacker, CurTime() + cfg.tagDuration
					ABT.Feedback.SetStatus(ply, "tracking", CurTime() + cfg.tagDuration, cfg.tagDuration)
				end
			end

			AddTarget(directHit)
			for _, ply in ipairs(player.GetAll()) do
				if IsTarget(ply, attacker) and ply:NearestPoint(pos):DistToSqr(pos) <= radius * radius
					and util.TraceLine({start = origin, endpos = ply:WorldSpaceCenter(), mask = MASK_SOLID_BRUSHONLY}).Fraction >= 1 then
					AddTarget(ply)
				end
			end

			net.Start(networkName)
			net.WriteVector(pos)
			net.WriteFloat(radius)
			net.WriteFloat(cfg.scanLength)
			net.WriteFloat(cfg.tagDuration)
			net.WriteUInt(#targets, 16)
			for _, ply in ipairs(targets) do net.WriteEntity(ply) end
			net.Send(attacker)
		end)
	end

	function TYPE:PlayerHit(attacker, target, tr, dmginfo)
		if not dmginfo or target.ABTTrackedBy ~= attacker or (target.ABTTrackedUntil or 0) < CurTime() then return end
		dmginfo:ScaleDamage(1 + self:Config().markedBonus)
	end

	return
end

hook.Remove("PostDrawTranslucentRenderables", "ABTCustomHook_tracking")
hook.Remove("HUDPaint", "ABTCustomHook_tracking")

local pulses, tags = {}, {}

net.Receive(networkName, function()
	local pos = net.ReadVector()
	local radius = net.ReadFloat()
	local scanLength = math.max(net.ReadFloat(), 0)
	local tagDuration = math.max(net.ReadFloat(), 0)
	local count = net.ReadUInt(16)
	local now = CurTime()
	local starts = now

	for _ = 1, count do
		local target = net.ReadEntity()
		if IsTarget(target, LocalPlayer()) then
			local existing = tags[target]
			tags[target] = {
				starts = existing and math.min(existing.starts, starts) or starts,
				expires = math.max(existing and existing.expires or 0, starts + tagDuration)
			}
		end
	end

	if #pulses >= 64 then table.remove(pulses, 1) end
	pulses[#pulses + 1] = {
		pos = pos, radius = radius, time = now,
		duration = math.max(scanLength * 2, 0.35), hit = count > 0
	}
end)

hook.Add("Think", "ABT.TrackingCleanup", function()
	local now = CurTime()
	local viewer = LocalPlayer()
	if not IsValid(viewer) or not viewer:Alive() then
		pulses, tags = {}, {}
		return
	end

	for i = #pulses, 1, -1 do
		if now >= pulses[i].time + pulses[i].duration then table.remove(pulses, i) end
	end
	for target, tag in pairs(tags) do
		if now >= tag.expires or not IsTarget(target, viewer) then tags[target] = nil end
	end
end)

hook.Add("PostDrawTranslucentRenderables", "ABT.TrackingPulse", function(depth, skybox)
	if depth or skybox then return end
	if ABT.Feedback then return end
	local cfg = TYPE:Config()
	local now = CurTime()
	render.SetColorMaterial()
	for _, pulse in ipairs(pulses) do
		local progress = math.Clamp((now - pulse.time) / pulse.duration, 0, 1)
		local col = pulse.hit and cfg.hitColor or cfg.bubbleColor
		local radius = pulse.radius * progress
		local alpha = math.sin(progress * math.pi)
		render.DrawSphere(pulse.pos, radius, 16, 12, ColorAlpha(col, alpha * 45))
		render.DrawWireframeSphere(pulse.pos, radius, 16, 8, ColorAlpha(col, alpha * 180), true)
	end
end)

local function VisibleTag(target, tag, now)
	return IsTarget(target, LocalPlayer()) and not target:IsDormant() and now >= tag.starts and now < tag.expires
end

hook.Add("PreDrawHalos", "ABT.TrackingTargets", function()
	local now = CurTime()
	local col = TYPE:Config().hitColor
	for target, tag in pairs(tags) do
		if VisibleTag(target, tag, now) then
			local alpha = 220 * math.Clamp((tag.expires - now) / 0.45, 0, 1)
			halo.Add({target}, ColorAlpha(col, alpha), 2, 2, 1, true, true)
		end
	end
end)

hook.Add("HUDPaint", "ABT.TrackingTargets", function()
	local now = CurTime()
	local col = TYPE:Config().hitColor
	for target, tag in pairs(tags) do
		if VisibleTag(target, tag, now) then
			local screen = target:WorldSpaceCenter():ToScreen()
			if screen.visible then
				local alpha = 230 * math.Clamp((tag.expires - now) / 0.45, 0, 1)
				local color = ColorAlpha(col, alpha)
				local x, y = screen.x, screen.y
				surface.SetDrawColor(color)
				surface.DrawLine(x, y - 6, x + 6, y)
				surface.DrawLine(x + 6, y, x, y + 6)
				surface.DrawLine(x, y + 6, x - 6, y)
				surface.DrawLine(x - 6, y, x, y - 6)
				draw.SimpleText("TRACKED", "DermaDefaultBold", x, y + 10, color, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			end
		end
	end
end)

