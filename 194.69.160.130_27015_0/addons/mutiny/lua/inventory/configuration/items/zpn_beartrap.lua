-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/zpn_beartrap.lua

local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/zerochain/props_saw/modern_beartrap.mdl")
ITEM:SetDescription("A prank item.")

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
	zclib.Player.SetOwner(ent, ply)
	ent.TrapOwner = ply
end)

function ITEM:OnPickup(ply, ent)
	if (not IsValid(ent)) then return end
	if ply ~= ent.TrapOwner then return end

	local info = {
		ent = self:GetEntityClass(ent),
		dropEnt = self:GetDropEntityClass(ent),
		amount = self:GetEntityAmount(ent),
		data = self:GetData(ent)
	}

	self:Pickup(ply, ent, info)

	return true
end

function ITEM:GetName(item)
	return "Brainteaser Beartrap"
end

function ITEM:GetCameraModifiers(tbl)
	return {
		FOV = 30,
		X = 0,
		Y = 0,
		Z = 25,
		Angles = Angle(0, 0, 0),
		Pos = Vector(0, 0, 0)
	}
end

ITEM:Register("zpn_beartrap")

