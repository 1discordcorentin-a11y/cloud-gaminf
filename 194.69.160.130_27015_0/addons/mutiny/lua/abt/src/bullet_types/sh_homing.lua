-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_homing.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local TYPE = ABT.RegisterBulletType("homing", true)

if(CLIENT) then
	surface.CreateFont("ABTHoming", {font = "Bahnschrift", size = 24})
end

function TYPE:Bullet(tbl)
	local ply = tbl.Attacker
	if(!IsValid(ply) || !ply:IsPlayer()) then return end
	local target = self:DoTrace(ply).Entity
	if(!IsValid(target) || !target:IsPlayer()) then return end

	local cfg = self:Config()
	local start = ply:GetShootPos()
	local direct = util.TraceLine({start = start, endpos = start + ply:GetAimVector() * cfg.traceLength, filter = ply, mask = MASK_SHOT})
	if(direct.Entity == target) then return end
	if(self:Random() > cfg.bendChance) then return end

	tbl.ABTHomingTarget = target
	tbl.ABTHomingAim = start + ply:GetAimVector() * math.min(180, start:Distance(target:WorldSpaceCenter()) * 0.5)
	local diff = target:LocalToWorld(target:OBBCenter()) - start
	diff:Normalize()
	tbl.Dir = diff
end

function TYPE:DoTrace(ply)
	local cfg = self:Config()
	local start = ply:GetShootPos()
	local dir = ply:GetAimVector()
	local reach = cfg.traceSize / 2 + 16

	local best, bestAlong = NULL, cfg.traceLength

	for _, target in ipairs(player.GetAll()) do
		if(target == ply || !target:Alive() || target:IsDormant()) then continue end

		local center = target:LocalToWorld(target:OBBCenter())
		local along = (center - start):Dot(dir)
		if(along <= 0 || along > bestAlong) then continue end

		local off = start + dir * along - center
		local halfHeight = (target:OBBMaxs().z - target:OBBMins().z) / 2
		local dz = math.max(math.abs(off.z) - halfHeight, 0)
		if(off.x * off.x + off.y * off.y + dz * dz > reach * reach) then continue end

		local los = util.TraceLine({
			start = start,
			endpos = center,
			filter = ply,
			mask = MASK_SHOT
		})

		if(los.Entity == target) then
			best, bestAlong = target, along
		end
	end

	return {Entity = best}
end

local smooth = 0
local lastX, lastY = 0, 0
local lastName = ""
local lastDist = 0

TYPE:Hook("HUDPaint", function(self)
	local w, h = ScrW(), ScrH()
	local ply = LocalPlayer()

	local tr = self:DoTrace(ply)

	local wave = (math.cos(CurTime()*8)+1)/2
	local rot = CurTime() * 500 % 360

	local cx = w/2 + math.cos(math.rad(rot)) * 50
	local cy = h/2 + math.sin(math.rad(rot)) * 50

	local valid = IsValid(tr.Entity) && tr.Entity:IsPlayer()
	smooth = Lerp(FrameTime() * 5, smooth, valid && 1 || 0)

	local col = TDLibUtil.LerpColor(smooth, Color(255, 255, 255, 70 + wave * 70), self:Config().lockColor)

	if(valid) then
		local pos = tr.Entity:LocalToWorld(tr.Entity:OBBCenter()):ToScreen()
		lastX, lastY = pos.x + math.random(), pos.y + math.random()
		lastName = tr.Entity:Nick()
		lastDist = math.Round(tr.Entity:GetPos():Distance(ply:GetPos()) * 1.905 / 100)
	end

	local x = Lerp(smooth, cx, lastX)
	local y = Lerp(smooth, cy, lastY)

	local rad = Lerp(smooth, 10, 10 + 15 * wave)
	TDLibUtil.DrawCircle(x, y, rad, col)
	surface.DrawLine(w/2, h/2, x, y)
	draw.SimpleText(lastName .. " - " .. lastDist .. "m", "ABTHoming", x + rad + 5, y, Color(255, 255, 255, smooth * 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end)

