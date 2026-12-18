-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/cocaine_box.lua
local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/craphead_scripts/the_cocaine_factory/utility/cocaine_box.mdl")
ITEM:SetDescription( function( self, item, ent )
	local tbl = {}
	
	local health = item.data.Health
	local isclosed = item.data.IsClosed
	local cocaine_amount = item.data.CocaineAmount
	
	tbl[#tbl + 1] = "Box of cocaine packs"
	
	if health then
		tbl[#tbl + 1] = "Health: ".. health .."%"
	end
	
	if isclosed then
		tbl[#tbl + 1] = "Box Closed: Yes"
	else
		tbl[#tbl + 1] = "Box Closed: No"
	end
	
	if cocaine_amount then
		tbl[#tbl + 1] = "Cocaine Packs: ".. cocaine_amount
	end
	
	return tbl
end )
	

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
	self:RestoreBox(ply, ent, tbl)
end)

function ITEM:RestoreBox(ply, ent, tbl)
	local data = tbl.data or {}
	local health = tonumber(data.Health) or MCocaine.Config.CocaineBoxHealth
	local amount = tonumber(data.CocaineAmount) or 0
	if amount ~= amount then amount = 0 end
	if health ~= health then health = MCocaine.Config.CocaineBoxHealth end
	ent:CPPISetOwner(ply)
	if ent.Setowning_ent then ent:Setowning_ent(ply) end
	ent:SetHealth(math.Clamp(health, 1, MCocaine.Config.CocaineBoxHealth))
	ent.IsClosed = data.IsClosed == true
	ent.BoxCocaineAmount = math.Clamp(math.floor(amount), 0, 4)
	ent:SetBodygroup(1, ent.IsClosed and 1 or 0)
	ent:SetBodygroup(2, ent.BoxCocaineAmount)
end

function ITEM:DropOnDeath(ply, tbl, pos)
	local ent = ents.Create("cocaine_box")
	if not IsValid(ent) then return end
	ent:SetPos(pos)
	if ent.Setowning_ent then ent:Setowning_ent(ply) end
	ent:Spawn()
	if not IsValid(ent) then return end
	self:RestoreBox(ply, ent, tbl)
	return ent
end

function ITEM:GetData(ent)
    return {
		Health = ent:Health(),
		IsClosed = ent.IsClosed,
		CocaineAmount = ent.BoxCocaineAmount,
    }
end

function ITEM:GetName(item)
	return "Cocaine Box"
end

ITEM:Register("cocaine_box")

