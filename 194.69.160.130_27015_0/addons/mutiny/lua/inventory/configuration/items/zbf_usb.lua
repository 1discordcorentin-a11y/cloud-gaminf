-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/zbf_usb.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/zerochain/props_clickfarm/zcf_usb.mdl")

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    zclib.Player.SetOwner(ent, ply)
	for k,v in pairs(zbf.Wallet.ConvertToID(tbl.data)) do zbf.Wallet.SetCurrency(ent,k,v) end
end)

function ITEM:GetData(ent)
	return zbf.Wallet.ConvertToShort(ent.zbf_Wallet or {})
end

function ITEM:GetName(item)
	return "Hardware Wallet"
end

ITEM:SetDescription(function(self, tbl)
    local desc = {}

	for k,v in pairs(zbf.Wallet.ConvertToID(tbl.data)) do

		table.insert(desc,math.Round(v,zbf.Currency.GetPrecision(k)) .. " " .. zbf.Currency.GetShort(k))
	end

    return desc
end)

function ITEM:GetDisplayName(item)
    return self:GetName(item)
end

function ITEM:GetCameraModifiers(tbl)
    return {
        FOV = 30,
        X = 0,
        Y = 0,
        Z = 50,
        Angles = Angle(0, 45, 0),
        Pos = Vector(0, 0, 0)
    }
end

ITEM:Register("zbf_usb")

