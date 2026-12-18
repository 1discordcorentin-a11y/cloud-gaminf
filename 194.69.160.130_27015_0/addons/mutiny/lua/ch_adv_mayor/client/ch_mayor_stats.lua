-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/ch_mayor_stats.lua
net.Receive( "CH_Mayor_Net_MayorStats", function( length, ply )

	local ply = LocalPlayer()

	ply.CH_Mayor_Stats = {
		["WarrantsPlaced"] = net.ReadUInt( 32 ),
		["PlayersWanted"] = net.ReadUInt( 32 ),
		["TimesElected"] = net.ReadUInt( 32 ),
		["VaultRobbed"] = net.ReadUInt( 32 ),
		["TotalPlaytime"] = net.ReadUInt( 32 ),
		["PlayersDemoted"] = net.ReadUInt( 32 ),
		["PlayersPromoted"] = net.ReadUInt( 32 ),
		["CapitalAdded"] = net.ReadUInt( 32 ),
		["LockdownsInitiated"] = net.ReadUInt( 32 ),
		["LotteriesStarted"] = net.ReadUInt( 32 ),
	}
end )
