-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/shop/sh_shop_items.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpn.PurchaseType = {}
local function AddPrizeType(id,data) zpn.PurchaseType[id] = data end

AddPrizeType("type_entity",function(ply, itemData)
	if SERVER then
		local ent = ents.Create(itemData.class)
		ent:SetModel(itemData.model)
		ent:SetPos(ply:GetPos() + (ply:GetUp() * 40))
		ent:Spawn()
		zclib.Player.SetOwner(ent, ply)

		if itemData.class == "zpn_beartrap" then
			ent.TrapOwner = ply
		end

		if zclib.Inventory.Pickup(ply,ent,itemData.class) then
			zclib.Notify(ply, string.Replace(zpn.language.General["inv_itemadd"],"$ItemName",itemData.name), 0)
		end
	end
	return true
end)

AddPrizeType("type_weapon",function(ply, itemData)
    if not ply:HasWeapon(itemData.class) then
        if SERVER then
            ply:Give(itemData.class)
            ply:SelectWeapon(itemData.class)
        end
        return true
    else
        if CLIENT then
            notification.AddLegacy(string.Replace(zpn.language.General["PurchaseFail01"],"$itemname",itemData.name), NOTIFY_ERROR, 3)
            surface.PlaySound( "common/warning.wav" )
        end
        return false
    end
end)

AddPrizeType("type_health",function(ply, itemData)
    if SERVER then ply:SetHealth( math.Clamp( ply:Health() + (itemData.amount or 100), 0, ply:GetMaxHealth())) end
    return true
end)

AddPrizeType("type_armor",function(ply, itemData)
    if SERVER then ply:SetArmor(math.Clamp(ply:Armor() + (itemData.amount or 100),0,100)) end
    return true
end)

AddPrizeType("type_sh_acc",function(ply, itemData)
    if ply:SH_HasAccessory(itemData.class) == false then
        if SERVER then ply:SH_AddAccessory(itemData.class) end
        return true
    else
        if CLIENT then
            notification.AddLegacy(string.Replace(zpn.language.General["PurchaseFail01"],"$itemname",itemData.name), NOTIFY_ERROR, 3)
            surface.PlaySound( "common/warning.wav" )
        end
        return false
    end
end)

local HatIDsList = {}
timer.Simple(2,function() for k,v in pairs(zpn.config.Shop) do if v and v.type == "type_sh_acc" then HatIDsList[v.class] = true end end end)
hook.Add("SH_ACC.CanSell","SH_ACC.CanSell.ZerosPumpkinNight",function(ply,acc)
	if HatIDsList[acc.id] then

		local OwnsHat = false
		for k,v in pairs(ply.zpn_OwnedItems) do
			local ItemData = zpn.config.Shop[k]
			if not ItemData then continue end
			if not ItemData.class then continue end
			if HatIDsList[ItemData.class] then
				OwnsHat = true
				break
			end
		end
		if OwnsHat then
			return false
		end
	end
end)

AddPrizeType("type_pointshop01",function(ply, itemData)
    if SERVER then ply:PS_GivePoints(itemData.amount) end
    return true
end)

AddPrizeType("type_pointshop02_standard",function(ply, itemData)
    if SERVER then ply:PS2_AddStandardPoints(itemData.amount) end
    return true
end)

AddPrizeType("type_pointshop02_premium",function(ply, itemData)
    if SERVER then ply:PS2_AddPremiumPoints(itemData.amount) end
    return true
end)

AddPrizeType("type_bu3",function(ply, itemData)
    if SERVER then ply:UB3AddItem(itemData.class, itemData.amount) end
    return true
end)

AddPrizeType("type_underdone",function(ply, itemData)
    if SERVER then ply:AddItem(itemData.class, itemData.amount) end
    return true
end)

AddPrizeType("type_easyskins",function(ply, itemData)
    local _, skin_id = SH_EASYSKINS.GetSkinByName(itemData.skin_name)
    local skin = SH_EASYSKINS.GetSkin(skin_id)

    if not IsValid(ply:GetActiveWeapon()) or table.HasValue(skin.weaponTbl, ply:GetActiveWeapon():GetClass()) == false then
        if CLIENT then
            notification.AddLegacy(table.concat(skin.weaponTbl, ",", 1, #skin.weaponTbl), NOTIFY_HINT, 3)
            notification.AddLegacy(zpn.language.General["easyskin_invalidgun"], NOTIFY_ERROR, 3)
            CL_EASYSKINS.PlaySound("deny")
        end

        return false
    end

    local _weaponclass = ply:GetActiveWeapon():GetClass()
    local _canbuy, _reason = SH_EASYSKINS.CanBuySkin(ply, skin_id, _weaponclass)

    if _canbuy == false then
        if CLIENT then
            notification.AddLegacy(_reason, NOTIFY_ERROR, 3)
            CL_EASYSKINS.PlaySound("deny")
        end

        return false
    end

    if SERVER then
        SV_EASYSKINS.GiveSkinToPlayer(ply:SteamID64(), skin_id, {_weaponclass})
    end

    return true
end)

AddPrizeType("type_mtokens",function(ply, itemData)
    if SERVER then mTokens.AddPlayerTokens(ply, itemData.amount) end
    return true
end)

AddPrizeType("type_ass",function(ply, itemData)
    if SERVER then
        if ply:AASIsBought(itemData.class) == false then
            AAS.GiveItem(ply:SteamID64(),itemData.class, 0)
            return true
        else
            zclib.Notify(ply, string.Replace(zpn.language.General["PurchaseFail01"],"$itemname",itemData.name), 1)
            return false
        end
    else
        return true
    end
end)

AddPrizeType("type_santosrp_giveitem",function(ply, itemData)
    if SERVER then
        if not GAMEMODE.Inv:ValidItem(itemData.class) then return end
        GAMEMODE.Inv:GivePlayerItem(ply, itemData.class,itemData.amount)
    end
    return true
end)

AddPrizeType("type_wos_item",function(ply, itemData)
    if SERVER and wOS and wOS.HandleItemPickup then
        wOS:HandleItemPickup( ply, itemData.class)
    end
    return true
end)

AddPrizeType("type_wos_points",function(ply, itemData)
    if SERVER then
        if not isfunction(ply.SetSkillPoints) then return end
        local oldPoints = ply:GetSkillPoints()
        ply:SetSkillPoints(oldPoints + itemData.amount)
    end

    return true
end)

AddPrizeType("type_wos_xp",function(ply, itemData)
    if SERVER then
        if not isfunction(ply.SetSkillXP) then return end
        local oldXP = ply:GetSkillXP()
        ply:SetSkillXP(oldXP + itemData.amount)
    end
    return true
end)

AddPrizeType("type_wos_level",function(ply, itemData)
    if SERVER then
        if not isfunction(ply.SetSkillLevel) then return end
        local oldLevel = ply:GetSkillLevel()
        ply:SetSkillLevel(oldLevel + itemData.amount)
    end

    return true
end)

AddPrizeType("type_vrondakis_xp",function(ply, itemData)
    if SERVER then
        ply:addXP(itemData.amount)
    end

    return true
end)

AddPrizeType("type_vrondakis_level",function(ply, itemData)
    if SERVER then
        ply:addLevels(itemData.amount)
    end

    return true
end)

AddPrizeType("type_glorified_xp",function(ply, itemData)
    if SERVER then
        GlorifiedLeveling.AddPlayerXP(ply, itemData.amount)
    end

    return true
end)

AddPrizeType("type_glorified_level",function(ply, itemData)
    if SERVER then
        GlorifiedLeveling.AddPlayerLevels(ply, itemData.amount)
    end

    return true
end)

AddPrizeType("type_essentials_xp",function(ply, itemData)
    if SERVER then
        ply:AddExperience(itemData.amount,"")
    end

    return true
end)

AddPrizeType("type_essentials_level",function(ply, itemData)
    if SERVER then
        ply:AddLevel(itemData.amount,"")
    end

    return true
end)

AddPrizeType("type_elite_xp",function(ply, itemData)
    if SERVER then
        EliteXP.CheckXP(ply, itemData.amount)
    end

    return true
end)

AddPrizeType("type_sreward_token",function(ply, itemData)
    if SERVER then
        sReward.GiveTokens(ply,itemData.amount)
    end

    return true
end)

AddPrizeType("type_zpc2_coin",function(ply, itemData)
    if SERVER then
		zpc2.data.Give_PyroCoins(ply,itemData.amount)
    end

    return true
end)

AddPrizeType("type_lua",function(ply, itemData)
	if SERVER and itemData and itemData.lua then
		itemData.lua(ply)
	end

    return true
end)

AddPrizeType("type_voidcase_item",function(ply, itemData)
	if SERVER and itemData and itemData.item_id then

		local sid = ply:SteamID64()
		local id = itemData.item_id
		local amount = itemData.amount or 1
		local item = VoidCases.Config.Items[id]

	    if not item then
			zclib.Notify(ply, "Cant find Voidcase Item with ID > " .. id, 1)
			print("Cant find Voidcase Item with ID > " .. id)
			return
		end

	    VoidCases.AddItem(sid, id, amount)

	    VoidCases.NetworkItem(ply, id, amount)
	end

    return true
end)

