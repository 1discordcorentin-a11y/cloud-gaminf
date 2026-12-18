-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/util/sh_effects.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zclib.NetEvent.AddDefinition("zgw_Goldwasher_dirt", {
	[1] = {
		type = "entity"
	}
}, function(received)
	local ent = received[1]
	if not IsValid(ent) then return end
	zclib.Effect.ParticleEffectAttach("zgw_dirt_rush", PATTACH_POINT_FOLLOW, ent, 2)
end)

zclib.NetEvent.AddDefinition("zgw_Bucket_fill", {
	[1] = {
		type = "entity"
	}
}, function(received)
	local ent = received[1]
	if not IsValid(ent) then return end
	zclib.Effect.ParticleEffectAttach("zgw_dirt_fill", PATTACH_POINT_FOLLOW, ent, 0)
end)

zclib.NetEvent.AddDefinition("zgw_Goldwasher_fill", {
	[1] = {
		type = "entity"
	}
}, function(received)
	local ent = received[1]
	if not IsValid(ent) then return end
	zclib.Effect.ParticleEffect("zgw_dirt_fill", ent:LocalToWorld(Vector(0, 0, 50)), Angle(0, 0, 0), ent)
	ent:EmitSound("zgw_dirt_loosen")
end)

zclib.NetEvent.AddDefinition("zgw_shovel_dirt", {
	[1] = {
		type = "vector"
	}
}, function(received)
	local pos = received[1]
	if pos == nil then return end
	zclib.Effect.ParticleEffect("zgw_dirt_explo", pos, Angle(0, 0, 0), Entity(1))
	zgw.Shovel.CreateStones(pos + Vector(0, 0, 10))
end)

