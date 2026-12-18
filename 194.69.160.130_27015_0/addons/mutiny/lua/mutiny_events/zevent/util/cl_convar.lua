-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/util/cl_convar.lua

if not CLIENT then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zclib.Convar.Create("zpn_cl_draw_antighost", "0", {FCVAR_ARCHIVE})
zclib.Convar.Create("zpn_cl_mask_enabled", "0", {FCVAR_ARCHIVE})


