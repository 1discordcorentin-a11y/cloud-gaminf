-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_sign/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()

	self:DrawModel()

	if zclib.Convar.Get("zpn_cl_draw_antighost") == 1 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(self), 3000) then
		render.SetColorMaterial()
		render.DrawSphere( EntGetPos(self), zpn.config.AntiGhostSign.Distance, 30, 30, zpn.default_colors["violett01"] )
		render.DrawWireframeSphere( EntGetPos(self), zpn.config.AntiGhostSign.Distance, 30, 30, zpn.default_colors["violett03"],true)
	end

end

