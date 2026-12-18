-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/zgw_jar.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/zerochain/props_goldwash/zgw_jar.mdl")
ITEM:SetDescription("Can be used to store gold nuggets!")

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
	local data = tbl.data
	zclib.Player.SetOwner(ent, ply)
	ent:SetGold(data.Gold)
end)

function ITEM:GetData(ent)
	return {
		Gold = ent:GetGold(),
	}
end

function ITEM:CanStack(newItem, invItem)

	return true
end

function ITEM:GetVisualAmount(item)
	return item.data.Gold
end

function ITEM:GetDisplayName(item)
	return self:GetName(item)
end

function ITEM:GetCameraModifiers(tbl)
	local ren = {
		FOV = 20,
		X = 0,
		Y = 0,
		Z = 50,
		Angles = Angle(0, 15, 0),
		Pos = Vector(0, 0, -1)
	}

	return ren
end

function ITEM:GetClientsideModel(tbl, mdlPanel)
	local gold = tbl.data.Gold

	if gold <= 0 then
		mdlPanel.Entity:SetBodygroup(0, 0)
	else
		local bg = (3 / zgw.config.Jar.MaxGold) * gold
		bg = math.Clamp(math.Round(bg), 1, 3)
		mdlPanel.Entity:SetBodygroup(0, bg)
	end
end
ITEM:Register("zgw_jar")

