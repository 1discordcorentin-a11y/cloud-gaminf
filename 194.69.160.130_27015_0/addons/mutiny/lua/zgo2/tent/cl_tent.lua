-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/tent/cl_tent.lua
zgo2 = zgo2 or {}
zgo2.Tent = zgo2.Tent or {}
zgo2.Tent.List = zgo2.Tent.List or {}

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function zgo2.Tent.Initialize(Tent)
	Tent:DrawShadow(false)
	Tent:DestroyShadow()

	timer.Simple(0.2, function()
		if IsValid(Tent) then
			Tent.m_Initialized = true
		end
	end)
end

function zgo2.Tent.OnDraw(Tent)
	if not zclib.Convar.GetBool("zclib_cl_drawui") then return end
	if zclib.util.InDistance(EntGetPos(Tent), EntGetPos(LocalPlayer()), 600) == false then return end
end

function zgo2.Tent.OnThink(Tent)
	zgo2.Tent.List[Tent] = true
end

