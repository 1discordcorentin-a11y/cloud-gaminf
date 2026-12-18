-- oink.industries
-- lua source: addons/mutiny/lua/shelves/net.lua
EliteShelves.Net = {}

local Schemas = {}
if SERVER then
	local F = MutinyNet.Field
	local SHELF = F.Entity("elite_gun_shelf", 300)
	local ANY_SHELF = F.Entity("elite_gun_shelf")
	local SLOT = F.UInt(8)
	local CLASS = F.String(64)
	local ReadTable = F.Custom(function() return true, net.ReadTable() end)
	local ReadColor = F.Custom(function() return true, net.ReadColor() end)
	local function admin(ply) return EliteShelves.IsAdmin(ply) end

	Schemas = {
		AddShelfOwner = { { SHELF, F.Player(true) }, { rate = 2, burst = 4 } },
		RemoveShelfOwner = { { SHELF, F.Player(true) }, { rate = 2, burst = 4 } },
		AddWeapon = { { SHELF, CLASS, SLOT }, { rate = 3, burst = 6 } },
		RemoveWeapon = { { SHELF, SLOT }, { rate = 3, burst = 6 } },
		UpdateWeapon = { { SHELF, SLOT, F.UInt(32) }, { rate = 3, burst = 6 } },
		Withdraw = { { SHELF }, { rate = 2, burst = 4, busy = "elite_shelves" } },
		ToggleShelfOpened = { { SHELF }, { rate = 2, burst = 4 } },
		SetShelfColor = { { SHELF, ReadColor }, { rate = 10, burst = 20 } },
		BuyShelfUpgrade = { { SHELF, SLOT }, { rate = 2, burst = 4, busy = "elite_shelves" } },
		SavePermShelf = { { SHELF }, { rate = 1, burst = 3, auth = admin } },
		RemovePermShelf = { { SHELF }, { rate = 1, burst = 3, auth = admin } },
		CompletePurchase = { { ANY_SHELF, F.String(64), F.Bool() }, { rate = 2, burst = 5, busy = "elite_shelves" } },
		AddVariant = { { SHELF, CLASS, F.String(32), F.UInt(32), SLOT }, { rate = 3, burst = 6 } },
		RemoveVariant = { { SHELF, SLOT }, { rate = 3, burst = 6 } },
		BuyVariant = { { SHELF, SLOT }, { rate = 2, burst = 5, busy = "elite_shelves" } },
		RequestWeaponPurchase = { { SHELF, SLOT }, { rate = 2, burst = 5, busy = "elite_shelves" } },
		RequestShelfData = { { ReadTable }, { rate = 1, burst = 3 } },
	}
end

local function Dispatcher(msg)
	return function(ply, ...)
		local callback = msg.CallbackFn
		if not callback then return end
		local verify = msg.VerifyFn
		if verify and not verify(ply, ...) then
			if msg.VerifyResponse then msg.VerifyResponse(ply, ...) end
			return
		end
		callback(ply, ...)
	end
end

function EliteShelves.RegisterNet(name)
	local msg = Threebow.RegisterNet("EliteShelves"..name)
	if SERVER then
		local schema = Schemas[name]
		if schema then
			MutinyNet.Receive(msg.Name, schema[1], Dispatcher(msg), schema[2])
		else
			net.Receivers[string.lower(msg.Name)] = nil
		end
	end
	return msg
end

EliteShelves.Net.OpenMenu = EliteShelves.RegisterNet("OpenMenu")
	:Readers(net.ReadEntity)
	:Writers(net.WriteEntity)

local dist = math.pow(300, 2)
local function validShelf(ply, shelf)
	return IsValid(shelf) && shelf:GetClass() == "elite_gun_shelf" && shelf:CanUse(ply) && ply:GetPos():DistToSqr(shelf:GetPos()) <= dist
end

local function validAnchor(shelf, anchor)
	return tobool(shelf.Anchors[anchor])
end

local function verify(ply, shelf, owner)
	return validShelf(ply, shelf) && IsValid(owner) && owner:IsPlayer()
end

EliteShelves.Net.NetworkShelfOwners = EliteShelves.RegisterNet("NetworkShelfOwners")
	:Readers(net.ReadEntity, net.ReadTable)
	:Writers(net.WriteEntity, net.WriteTable)

EliteShelves.Net.AddShelfOwner = EliteShelves.RegisterNet("AddShelfOwner")
	:Readers(net.ReadEntity, net.ReadEntity)
	:Writers(net.WriteEntity, net.WriteEntity)
	:Verify(verify)

EliteShelves.Net.RemoveShelfOwner = EliteShelves.RegisterNet("RemoveShelfOwner")
	:Readers(net.ReadEntity, net.ReadEntity)
	:Writers(net.WriteEntity, net.WriteEntity)
	:Verify(verify)

EliteShelves.Net.AddWeapon = EliteShelves.RegisterNet("AddWeapon")
	:Readers(net.ReadEntity, net.ReadString, Threebow.UIntReader(8))
	:Writers(net.WriteEntity, net.WriteString, Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, class, anchor)
		return validShelf(ply, shelf)
			&& Threebow.Exists(shelf:GetSellableWeapons(ply), function(v) return v.entity == class end)
			&& validAnchor(shelf, anchor)
	end)

EliteShelves.Net.RemoveWeapon = EliteShelves.RegisterNet("RemoveWeapon")
	:Readers(net.ReadEntity, Threebow.UIntReader(8))
	:Writers(net.WriteEntity, Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, anchor)
		return validShelf(ply, shelf) && validAnchor(shelf, anchor)
	end)

EliteShelves.Net.UpdateWeapon = EliteShelves.RegisterNet("UpdateWeapon")
	:Readers(net.ReadEntity, Threebow.UIntReader(8), Threebow.UIntReader(32))
	:Writers(net.WriteEntity, Threebow.UIntWriter(8), Threebow.UIntWriter(32))
	:Verify(function(ply, shelf, anchor, price)
		return validShelf(ply, shelf) && validAnchor(shelf, anchor) && tonumber(price) != nil
	end)

EliteShelves.Net.NetworkShelfWeapons = EliteShelves.RegisterNet("NetworkShelfWeapons")
	:Readers(net.ReadEntity, net.ReadTable)
	:Writers(net.WriteEntity, net.WriteTable)

EliteShelves.Net.NetworkShelfTransactions = EliteShelves.RegisterNet("NetworkShelfTransactions")
	:Readers(net.ReadEntity, net.ReadTable)
	:Writers(net.WriteEntity, net.WriteTable)

EliteShelves.Net.Withdraw = EliteShelves.RegisterNet("Withdraw")
	:Readers(net.ReadEntity)
	:Writers(net.WriteEntity)
	:Verify(validShelf)

EliteShelves.Net.ToggleShelfOpened = EliteShelves.RegisterNet("ToggleShelfOpened")
	:Readers(net.ReadEntity)
	:Writers(net.WriteEntity)
	:Verify(validShelf)

EliteShelves.Net.SetShelfColor = EliteShelves.RegisterNet("SetShelfColor")
	:Readers(net.ReadEntity, net.ReadColor)
	:Writers(net.WriteEntity, net.WriteColor)
	:Verify(validShelf)

EliteShelves.Net.BuyShelfUpgrade = EliteShelves.RegisterNet("BuyShelfUpgrade")
	:Readers(net.ReadEntity, Threebow.UIntReader(8))
	:Writers(net.WriteEntity, Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, upgradeIdx)
		return validShelf(ply, shelf) && tobool(shelf.Upgrades[upgradeIdx])
	end)

EliteShelves.Net.SavePermShelf = EliteShelves.RegisterNet("SavePermShelf")
	:Readers(net.ReadEntity)
	:Writers(net.WriteEntity)
	:Verify(function(ply, shelf)
		return validShelf(ply, shelf) && EliteShelves.IsAdmin(ply) && shelf:GetPermShelf()
	end)

EliteShelves.Net.RemovePermShelf = EliteShelves.RegisterNet("RemovePermShelf")
	:Readers(net.ReadEntity)
	:Writers(net.WriteEntity)
	:Verify(function(ply, shelf)
		return validShelf(ply, shelf) && EliteShelves.IsAdmin(ply) && shelf:GetPermShelf()
	end)

EliteShelves.Net.ConfirmPurchase = EliteShelves.RegisterNet("ConfirmPurchase")
	:Readers(net.ReadEntity, net.ReadString, Threebow.UIntReader(32), net.ReadString)
	:Writers(net.WriteEntity, net.WriteString, Threebow.UIntWriter(32), net.WriteString)

EliteShelves.Net.CompletePurchase = EliteShelves.RegisterNet("CompletePurchase")
	:Readers(net.ReadEntity, net.ReadString, net.ReadBool)
	:Writers(net.WriteEntity, net.WriteString, net.WriteBool)
	:Verify(function(ply, shelf, purchaseID, confirm)
		return IsValid(shelf) && shelf:GetClass() == "elite_gun_shelf" && type(purchaseID) == "string" && type(confirm) == "boolean"
			&& shelf.PendingPurchases != nil && shelf.PendingPurchases[purchaseID] != nil && shelf.PendingPurchases[purchaseID].ply == ply
	end)

EliteShelves.Net.AddVariant = EliteShelves.RegisterNet("AddVariant")
	:Readers(net.ReadEntity, net.ReadString, net.ReadString, Threebow.UIntReader(32), Threebow.UIntReader(8))
	:Writers(net.WriteEntity, net.WriteString, net.WriteString, Threebow.UIntWriter(32), Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, class, rarity, price, anchor)
		return validShelf(ply, shelf)
			&& isstring(class) && #class > 0
			&& isstring(rarity) && EliteShelves.Variants.RarityByName[rarity] != nil
			&& isnumber(price) && price > 0
			&& EliteShelves.Variants.CanStore(class)
			&& Threebow.Exists(shelf:GetSellableWeapons(ply), function(v) return v.entity == class end)
			&& validAnchor(shelf, anchor)
	end)

EliteShelves.Net.RemoveVariant = EliteShelves.RegisterNet("RemoveVariant")
	:Readers(net.ReadEntity, Threebow.UIntReader(8))
	:Writers(net.WriteEntity, Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, idx)
		return validShelf(ply, shelf) && isnumber(idx) && idx > 0
	end)

EliteShelves.Net.NetworkShelfVariants = EliteShelves.RegisterNet("NetworkShelfVariants")
	:Readers(net.ReadEntity, net.ReadTable)
	:Writers(net.WriteEntity, net.WriteTable)

EliteShelves.Net.BuyVariant = EliteShelves.RegisterNet("BuyVariant")
	:Readers(net.ReadEntity, Threebow.UIntReader(8))
	:Writers(net.WriteEntity, Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, idx)
		return IsValid(shelf) && shelf:GetClass() == "elite_gun_shelf" && isnumber(idx) && idx > 0 && ply:GetPos():DistToSqr(shelf:GetPos()) <= dist
	end)

EliteShelves.Net.RequestWeaponPurchase = EliteShelves.RegisterNet("RequestWeaponPurchase")
	:Readers(net.ReadEntity, Threebow.UIntReader(8))
	:Writers(net.WriteEntity, Threebow.UIntWriter(8))
	:Verify(function(ply, shelf, anchor)
		return IsValid(shelf) && shelf:GetClass() == "elite_gun_shelf" && isnumber(anchor) && anchor > 0 && ply:GetPos():DistToSqr(shelf:GetPos()) <= dist
	end)

EliteShelves.Net.OpenBuyerMenu = EliteShelves.RegisterNet("OpenBuyerMenu")
	:Readers(net.ReadEntity, net.ReadTable, net.ReadTable)
	:Writers(net.WriteEntity, net.WriteTable, net.WriteTable)

EliteShelves.Net.RequestShelfData = EliteShelves.RegisterNet("RequestShelfData")
	:Readers(net.ReadTable)
	:Writers(net.WriteTable)
