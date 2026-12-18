-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/cl/zpiz_pizza_cl.lua
if SERVER then return end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

net.Receive("zpiz_update_cl_ingredients",function(len,ply)
	local ent = net.ReadEntity()
	ent.cl_NeededIngredients = net.ReadTable()
end)

net.Receive("zpiz_add_cl_ingredient", function(len, ply)
	local ent = net.ReadEntity()
	local ing = net.ReadString()

	if (IsValid(ent) and ing ~= nil and ent.cl_AddedIngredients ~= nil) then
		table.insert(ent.cl_AddedIngredients, ing)
	end
end)

