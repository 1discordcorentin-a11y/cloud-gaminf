-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/client/cl_functions.lua
local plyMeta = FindMetaTable("Player")

net.Receive("RDV.LIBRARY.RemoveHUD", function()
	local time = net.ReadInt(32)

	hook.Add("HUDShouldDraw", "RDV.LIBRARY.RemoveHUD", function(name)
		if ( name == "CHudWeaponSelection" ) then return true end
		if ( name == "CHudChat" ) then return true end

		return false
	end)

	timer.Simple(time, function()
		hook.Remove("HUDShouldDraw", "RDV.LIBRARY.RemoveHUD")
	end)
end)

function plyMeta:RD_SendNotification(...)
    RDV.LIBRARY.AddText(self, ...)
end

function EPS_ShortenString(text, length)
    if string.len(text) > length then
        return string.sub(text, 0, length).."..."
    end

    return text
end

hook.Add( "InitPostEntity", "RDV.LIBRARY.PlayerReadyForNetworking", function()
	if !IsValid(LocalPlayer()) then return end

	LocalPlayer().RDV = LocalPlayer().RDV or {}

	net.Start( "RDV.LIBRARY.PlayerReadyForNetworking" )
	net.SendToServer()
end )

