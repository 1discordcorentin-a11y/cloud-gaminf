-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/generic/cl_csent_cleanup.lua

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgo2.ClientModels = zgo2.ClientModels or {}
zclib.Timer.Remove("zgo2_clientmodel_cleanup")

zclib.Timer.Create("zgo2_clientmodel_cleanup", 10, 0, function()
	if zgo2.ClientModels then
		for _, ent in pairs(zgo2.ClientModels) do
			if not IsValid(ent) then continue end

			if not IsValid(ent:GetParent()) then
				ent:Remove()
				continue
			end

			if zclib.util.InDistance(EntGetPos(ent), EntGetPos(LocalPlayer()), 1000) == false then
				ent:Remove()
			end
		end
	end
end)

