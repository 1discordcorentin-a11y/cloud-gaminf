-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/player/cl_player.lua
if SERVER then return end

zclib.Hook.Add("HUDPaint", "PlayerInit", function()

	net.Start("zclib_Player_Initialize")
	net.SendToServer()

	LocalPlayer().zclib_HasInitialized = true

	hook.Run("zclib_PlayerInitialized")

	zclib.Player.Add(LocalPlayer())

	timer.Simple(1,function() zclib.Imgur.Init() end)

	zclib.Hook.Remove("HUDPaint", "PlayerInit")
end)

