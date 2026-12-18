-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/client/cl_notifications.lua
function CL_EASYSKINS.ReceiveSkinNotification(skin, class, amount)
	if !SH_EASYSKINS.SETTINGS.ENABLENOTIFICATIONS then return end

	local amountStr = ""
	if amount ~= nil and amount > 1 then
		amountStr = " x" .. amount
	end

	local wepInfo = SH_EASYSKINS.GetWeaponInfo and SH_EASYSKINS.GetWeaponInfo(class)
	local wepName = wepInfo and wepInfo.name or class

	MutinyChat.AddText("Skins", 
		SH_EASYSKINS.COL.GREEN, "[Skins] ",
		color_white, "Received ",
		SH_EASYSKINS.COL.GOLD, skin.dispName .. amountStr,
		color_white, " for ",
		SH_EASYSKINS.COL.BLUE, wepName
	)

	notification.AddLegacy("Received " .. skin.dispName .. amountStr, NOTIFY_GENERIC, 5)
	surface.PlaySound("garrysmod/ui_return.wav")
end

local function ReceiveSkinNotification()
	local skinID = net.ReadInt(16)
	local class = net.ReadString()
	local amount = net.ReadInt(16)
	local skin = SH_EASYSKINS.GetSkin(skinID)

	if !skin then return end

	CL_EASYSKINS.ReceiveSkinNotification(skin, class, amount)
end
net.Receive("cl_easyskins_ReceiveSkinNotification", ReceiveSkinNotification)

