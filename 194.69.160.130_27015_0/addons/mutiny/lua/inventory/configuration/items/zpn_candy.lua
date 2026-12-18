-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/zpn_candy.lua

local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/zerochain/props_pumpkinnight/zpn_candydrop.mdl")
ITEM:SetDescription("Sweet Sweet Candy!")

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
	local data = tbl.data

	ent:SetCandy(data.Candy)
	ent:SetModel("models/zerochain/props_pumpkinnight/zpn_candydrop.mdl")
	ent:SetDisplayCandy(true)
	ent:SetColor(zpn.Theme.Design.color03)
	zclib.Player.SetOwner(ent, ply)
end)

function ITEM:GetData(ent)
	return {
		Candy = ent:GetCandy(),
	}
end

function ITEM:GetCameraModifiers(tbl)
	return {
		FOV = 40,
		X = 0,
		Y = -22,
		Z = 25,
		Angles = Angle(0, 0, 0),
		Pos = Vector(0, 0, -1)
	}
end

function ITEM:GetVisualAmount(item)
	return item.data.Candy
end

function ITEM:GetDisplayName(item)
	return self:GetName(item)
end

function ITEM:GetName(item)
	local name = "Candy"

	return name
end

function ITEM:GetClientsideModel(tbl, mdlPanel)
	if zpn and zpn.Theme and zpn.Theme.Design and zpn.Theme.Design.color03 then
		mdlPanel:SetColor(zpn.Theme.Design.color03)
	end
end

ITEM:Register("zpn_candy")

