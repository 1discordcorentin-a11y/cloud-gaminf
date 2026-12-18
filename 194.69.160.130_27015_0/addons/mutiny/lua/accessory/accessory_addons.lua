-- oink.industries
-- lua source: addons/mutiny/lua/accessory/accessory_addons.lua

SH_ACC.Addons = {

	["826536617"] = true,
}

local atleast = false

for id, enable in pairs (SH_ACC.Addons) do
	if (!enable) then
		continue end

	atleast = true
end

if (!atleast) then
	MsgC(Color(52, 152, 219), "SH Accessories", Color(219, 52, 52), ": No accessory add-ons were enabled at all! Check the accessory_addons.lua file to enable an add-on to use!\n")
	MsgC(Color(219, 52, 52), "While no add-on is enabled, the Accessory Vendor will show up empty.\n")

	if (CLIENT) then
		MutinyChat.AddText("Accessories", Color(52, 152, 219), "SH Accessories", Color(219, 52, 52), ": No accessory add-ons were enabled at all! Check the accessory_addons.lua file to enable an add-on to use!")
		MutinyChat.AddText("Accessories", Color(219, 52, 52), "While no add-on is enabled, the Accessory Vendor will show up empty.")
	end
end
