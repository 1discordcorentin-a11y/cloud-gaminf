-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/sh_zgo2_hooks.lua

hook.Add("zgo2.Shop.CanBuy","zgo2.Shop.CanBuy.test",function(ply,item_data)
      if(ply:getDarkRPVar("WeedGrower") and not (item_data.name == "Tent - Big") and not (item_data.name == "Tent - Small") and not (item_data.name == "Tent - LED") and not (item_data.name == "Tent - Sodium")) then return true end
end)

if SERVER then

	hook.Add("zgo2.Marketplace.OnCargoSold","zgo2.Marketplace.OnCargoSold.test",function(ply,MarketplaceID,cargo_name,cargo_amount,cargo_value,cargo_data)

	end)

	hook.Add("zgo2.NPC.OnQuickSell","zgo2.NPC.OnQuickSell.test",function(ply,weed_id,weed_amount,weed_value)

	end)

	hook.Add("zgo2.Shop.OnPurchase","zgo2.Shop.OnPurchase.test",function(ply,data)

	end)

	hook.Add("zgo2.Shop.OnSell","zgo2.Shop.OnSell.test",function(ply,data,price)

	end)

	hook.Add("zgo2.SplicedPlant.PreventDeletion","zgo2.SplicedPlant.PreventDeletion.test",function(id)

	end)

	hook.Add("zgo2.Backpack.AllowPickup","zgo2.Backpack.AllowPickup.test",function(ply,ent)

	end)
end

if CLIENT then

	hook.Add("zgo2.Marketplace.OnCargoUpdate","zgo2.Marketplace.OnCargoUpdate.Test",function(MarketplaceID)

	end)

	hook.Add("zgo2.Marketplace.OnTransferCreated","zgo2.Marketplace.OnTransferCreated.Test",function(TransferID)

	end)
end

