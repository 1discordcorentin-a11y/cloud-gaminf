-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_shop.lua
function SH_EASYSKINS.GetPurchasedSkins(ply)
	if !ply then return {} end
	if ply.__Skins == nil then
		ply.__Skins = {}
	end
	return ply.__Skins or {}
end

function SH_EASYSKINS.GetPurchasedSkin(ply, skinID, weaponClass)
	local purchasedSkins = SH_EASYSKINS.GetPurchasedSkins(ply)
	for i = 1, #purchasedSkins do
		local purchasedSkin = purchasedSkins[i]
		if purchasedSkin.skinID == skinID and purchasedSkin.weaponClass == weaponClass then
			return purchasedSkin, i
		end
	end
	return nil
end

function SH_EASYSKINS.GetPurchasedSkinsByClass(ply, weaponClass)
	local purchasedSkins = SH_EASYSKINS.GetPurchasedSkins(ply)
	local purchasedSkinsByClass = {}
	for i = 1, #purchasedSkins do
		if purchasedSkins[i].weaponClass == weaponClass then
			table.insert(purchasedSkinsByClass, purchasedSkins[i])
		end
	end
	return purchasedSkinsByClass
end

function SH_EASYSKINS.GetEnabledPurchasedSkinByClass(ply, class)
	local purchasedSkins = SH_EASYSKINS.GetPurchasedSkins(ply)
	for i = 1, #purchasedSkins do
		local purchasedSkin = purchasedSkins[i]
		if purchasedSkin.weaponClass == class and purchasedSkin.enabled then
			return purchasedSkin
		end
	end
end

function SH_EASYSKINS.HasPurchasedSkin(ply, skinID, weaponClass)
	if !IsValid(ply, skinID, weaponClass) then return false end
	return SH_EASYSKINS.GetPurchasedSkin(ply, skinID, weaponClass) ~= nil
end

