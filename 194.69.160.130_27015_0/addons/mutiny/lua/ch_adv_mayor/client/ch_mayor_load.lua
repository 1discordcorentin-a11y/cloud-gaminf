-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/ch_mayor_load.lua

function CH_Mayor.IsPlayerLoadedIn()
	if IsValid( LocalPlayer() ) then
		net.Start( "CH_Mayor_Net_HUDPaintLoad" )
		net.SendToServer()

		hook.Remove( "HUDPaint", "CH_Mayor.IsPlayerLoadedIn" )
	end
end
hook.Add( "HUDPaint", "CH_Mayor.IsPlayerLoadedIn", CH_Mayor.IsPlayerLoadedIn )
