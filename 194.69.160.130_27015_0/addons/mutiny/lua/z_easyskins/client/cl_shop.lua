-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/client/cl_shop.lua
function CL_EASYSKINS.SetPurchasedSkinEnabled(purchasedSkin, enabled)
	if !SH_EASYSKINS.HasPurchasedSkin(LocalPlayer(), purchasedSkin.skinID, purchasedSkin.weaponClass) then
		return
	end

	net.Start("sv_easyskins_SetPurchasedSkinEnabled")
		net.WriteInt(purchasedSkin.skinID, 16)
		net.WriteString(purchasedSkin.weaponClass)
		net.WriteBool(enabled)
	net.SendToServer()

	purchasedSkin.enabled = enabled
end

local function UpdateClientPurchasedSkins()
	local ply = LocalPlayer()
	local purchasedSkins = SH_EASYSKINS.GetPurchasedSkins(ply)
	local purchasedSkinCount = net.ReadInt(16)

	table.Empty(purchasedSkins)

	for i = 1, purchasedSkinCount do
		table.insert(purchasedSkins, {
			skinID = net.ReadInt(16),
			weaponClass = net.ReadString(),
			enabled = net.ReadBool()
		})
	end

	for _, wep in pairs(ply:GetWeapons()) do
		wep.__skinSet = false
	end
end
net.Receive("cl_easyskins_UpdateClientPurchasedSkins", UpdateClientPurchasedSkins)

local skinIDCache = {}

local function AddPurchasedSkin(target, class, material)
	if target == LocalPlayer() then return end

	local purchasedSkins = SH_EASYSKINS.GetPurchasedSkins(target)
	local skinID = skinIDCache[material]

	if skinID == nil or (skinID ~= nil and SH_EASYSKINS.GetSkin(skinID) == nil) then
		local skin = SH_EASYSKINS.GetSkinByMaterial(material)
		if skin ~= nil then
			skinID = skin.id
			skinIDCache[material] = skin.id
		end
	end

	if skinID == nil then return end

	for i = 1, #purchasedSkins do
		if purchasedSkins[i].weaponClass == class then
			purchasedSkins[i].skinID = skinID
			return
		end
	end

	table.insert(purchasedSkins, {
		skinID = skinID,
		weaponClass = class,
		enabled = true
	})
end
hook.Add("cl_easyskins_ApplyWorldModelSkin", "cl_easyskins_AddPurchasedSkin", AddPurchasedSkin)

local function UpdateSettings()
	SH_EASYSKINS.SETTINGS = net.ReadTable()
end
net.Receive("cl_easyskins_UpdateSettings", UpdateSettings)

