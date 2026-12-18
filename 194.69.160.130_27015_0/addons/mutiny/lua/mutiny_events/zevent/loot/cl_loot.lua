-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/loot/cl_loot.lua

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs

zpn = zpn or {}
zpn.Loot = zpn.Loot or {}
zpn.Loot.List = zpn.Loot.List or {}

function zpn.Loot.Initialize(Loot)
    zclib.Debug("zpn.Loot.Initialize")
end

function zpn.Loot.OnDraw(Loot)
	Loot:DrawModel()

	if not zpn.Loot.List[Loot] then zpn.Loot.List[Loot] = true end

	if not Loot.Smashed and zclib.util.InDistance(EntGetPos(Loot), EntGetPos(LocalPlayer()), 2000) then
		if not IsValid(Loot.HullModel) then
			local ent = zclib.ClientModel.AddProp()
			if IsValid(ent) then
				ent:SetPos(EntGetPos(Loot))
				ent:SetModel(Loot:GetModel())
				ent:SetAngles(EntGetAngles(Loot))
				ent:Spawn()
				ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
				ent:SetNoDraw(true)
				Loot.HullModel = ent
			end
		end
	else
		if IsValid(Loot.HullModel) then
			zclib.ClientModel.Remove(Loot.HullModel)
		end
	end
end

function zpn.Loot.OnRemove(Loot)
	if IsValid(Loot.HullModel) then
		zclib.ClientModel.Remove(Loot.HullModel)
	end
	zpn.Loot.List[Loot] = nil
end

local CrackMaterial = Material("zerochain/props_christmas/present_cracks")
local RainbowColors = {}
for i = 0, 359 do RainbowColors[i] = HSVToColor(i, 1, 1) end
zclib.Hook.Remove("PostDrawTranslucentRenderables", "zpn.Loot.OnDraw")
zclib.Hook.Add("PostDrawTranslucentRenderables", "zpn.Loot.OnDraw", function(depth, bDrawingSkybox, isDraw3DSkybox)
	if not isDraw3DSkybox then
		for ent, _ in pairs(zpn.Loot.List) do
			if not IsValid(ent) then zpn.Loot.List[ent] = nil continue end
			if not IsValid(ent.HullModel) then continue end

			ent.RndColorTick = (ent.RndColorTick or 0) + 1

			local col = RainbowColors[ent.RndColorTick % 360]

			render.MaterialOverride(CrackMaterial)
			render.SetColorModulation((1/255) * col.r, (1/255) * col.g,(1/255) * col.b)
			ent.HullModel:SetPos(EntGetPos(ent))
			ent.HullModel:SetAngles(EntGetAngles(ent))
			ent.HullModel:DrawModel()
			render.MaterialOverride()
			render.SetColorModulation(1, 1, 1)
		end
	end
end)

