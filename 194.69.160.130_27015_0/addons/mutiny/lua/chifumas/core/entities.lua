-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/entities.lua
if CHIFUMAS_LOADED then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local entitycache = {}
local all3d2d = {}
local nextEntityScan = 0

timer.Create("Chifumas_EntitiesRefresh", 1, 0, function()

	local client = LocalPlayer()

	if not IsValid(client) then return end

	local now = CurTime()

	if now >= nextEntityScan then
		nextEntityScan = now + 2

		local count = 0

		for k, v in ipairs(ents.GetAll()) do
			if not IsValid(v) or not v.Chifumas3D2D then continue end

			count = count + 1
			all3d2d[count] = v
		end

		for i = count + 1, #all3d2d do
			all3d2d[i] = nil
		end
	end

	local clientpos = EntGetPos(client)
	local entitycount = 0

	for k, v in ipairs(all3d2d) do
		if not IsValid(v) then continue end
		if VecDistToSqr(clientpos, EntGetPos(v)) > 122500 then continue end

		entitycount = entitycount + 1
		entitycache[entitycount] = v
	end

	for i = entitycount + 1, #entitycache do
		entitycache[i] = nil
	end

end)

local EntGetAngles = EntMeta.GetAngles
local c000 = Color(0, 0, 0)
local c242242242 = Color(242, 242, 242)

function chifumas.NPCOverhead(title, subtitle)
	return function(self)
		local pos = self:LocalToWorld(Vector(0, 0, 85))

		local ang = EntGetAngles(LocalPlayer())
		ang:RotateAroundAxis(ang:Forward(), 90)
		ang:RotateAroundAxis(ang:Right(), 90)

		cam.Start3D2D(pos, ang, 0.15)
			draw.SimpleText(title, "chifumas_40sb", 0, 0, c000, 1, 1)
			draw.SimpleText(title, "chifumas_40sb", 0, 0, c000, 1, 1)
			draw.SimpleText(title, "chifumas_40b", 0, 0, c242242242, 1, 1)

			draw.SimpleText(subtitle, "chifumas_24s", 0, 30, c000, 1, 1)
			draw.SimpleText(subtitle, "chifumas_24s", 0, 30, c000, 1, 1)
			draw.SimpleText(subtitle, "chifumas_24r", 0, 30, c242242242, 1, 1)
		cam.End3D2D()
	end
end

hook.Add("PostDrawTranslucentRenderables", "Chifumas_Entities", function()

	for k, v in ipairs(entitycache) do
		if not v:IsValid() then continue end

		v:Chifumas3D2D()
	end

end)
