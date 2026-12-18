-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/cl_rope.lua
if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local VecLength = VecMeta.Length
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zclib = zclib or {}
zclib.Rope = zclib.Rope or {}

function zclib.Rope.Setup(Length, v_start, v_end)
	local RopePoints = {}

	if v_end then
		for point = 1, Length do
			RopePoints[point] = {
				position = LerpVector((1 / Length) * point, v_start, v_end),
				velocity = vector_origin
			}
		end
	else
		for point = 1, Length do
			RopePoints[point] = {
				position = v_start,
				velocity = vector_origin
			}
		end
	end

	return RopePoints
end

local RopeOffset = Vector(0,0,10)
local VecUnpack = VecMeta.Unpack
local VecSetUnpacked = VecMeta.SetUnpacked
local math_sqrt = math.sqrt
local math_max = math.max

local function Own(p, key, ownKey)
	local own = p[ownKey]
	local cur = p[key]
	if not own then
		own = Vector(VecUnpack(cur or vector_origin))
		p[ownKey] = own
	elseif not rawequal(cur, own) then
		VecSetUnpacked(own, VecUnpack(cur or vector_origin))
	end
	p[key] = own
end

local function OwnedPoint(p)
	Own(p, "position", "ownPosition")
	Own(p, "velocity", "ownVelocity")
	return p
end

function zclib.Rope.Update(RopePoints, v_start, v_end, length, gravity, damping)

	if not v_end then return end
	if not v_start then return end

	if v_end == v_start then
		v_end = v_start + RopeOffset
	end

	if isentity(v_end) then v_end = EntGetPos(v_end) end
	if isentity(v_start) then v_start = EntGetPos(v_start) end

	local dist = VecDistToSqr(v_end, v_start)
	dist = (dist / length) * 0.1

	local gx, gy, gz = VecUnpack(gravity)
	gx, gy, gz = gx * 0.001, gy * 0.001, gz * 0.001
	local step = dist * 0.01

	for point = 1, length do
		local cur = OwnedPoint(RopePoints[point])
		local prev = OwnedPoint(RopePoints[point > 1 and point - 1 or 1])
		local nxt = OwnedPoint(RopePoints[point < length and point + 1 or length])

		local cx, cy, cz = VecUnpack(cur.position)
		local px, py, pz = VecUnpack(prev.position)
		local nx, ny, nz = VecUnpack(nxt.position)

		local ax, ay, az = px - cx, py - cy, pz - cz
		local length1 = math_max(math_sqrt(ax * ax + ay * ay + az * az), dist)

		local bx, by, bz = nx - cx, ny - cy, nz - cz
		local length2 = math_max(math_sqrt(bx * bx + by * by + bz * bz), dist)

		local vx, vy, vz = VecUnpack(cur.velocity)
		vx = vx * damping + (ax / length1 + bx / length2 + gx) * step
		vy = vy * damping + (ay / length1 + by / length2 + gy) * step
		vz = vz * damping + (az / length1 + bz / length2 + gz) * step
		VecSetUnpacked(cur.velocity, vx, vy, vz)
		VecSetUnpacked(cur.position, cx + vx, cy + vy, cz + vz)
	end

	VecSetUnpacked(OwnedPoint(RopePoints[1]).position, VecUnpack(v_start))
	VecSetUnpacked(OwnedPoint(RopePoints[length]).position, VecUnpack(v_end))
end

function zclib.Rope.Draw(RopePoints, v_start, v_end, length, LineMaterial, MatSprite, color , width)
	if not v_end then return end
	if not v_start then return end

	if isentity(v_end) then v_end = EntGetPos(v_end) end
	if isentity(v_start) then v_start = EntGetPos(v_start) end

	local dist = VecDistToSqr(v_end, v_start)
	dist = (dist / length) * 0.1

	cam.Start3D()
		render.SetMaterial(LineMaterial)
		render.StartBeam(length)
			local tex_repeat = math.floor(dist / 50)
			tex_repeat = math.Clamp(tex_repeat, 10, 50)

			for point = 1, length do
				if RopePoints[point] then
					local tex = (tex_repeat / length) * point
					render.AddBeam(RopePoints[point].position, width or 10, tex, color)
				end
			end
		render.EndBeam()

		if MatSprite then
			render.SetMaterial(MatSprite)
			render.DrawSprite(RopePoints[length].position, 15, 15, color)
		end

	cam.End3D()
end

