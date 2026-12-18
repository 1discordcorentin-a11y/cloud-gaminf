-- oink.industries
-- lua source: addons/mutiny/lua/ch_adv_mayor/client/ch_mayor_laws.lua
CH_Mayor.Laws = CH_Mayor.Laws or {}

function CH_Mayor.LawAdded( num, law )
	law = DarkRP.textWrap( law, "CH_Mayor_Font_3D2D_50", 1340 )

	table.insert( CH_Mayor.Laws, law )
end
hook.Add( "addLaw", "CH_Mayor.LawAdded", CH_Mayor.LawAdded )

function CH_Mayor.LawRemoved( num, law )
	table.remove( CH_Mayor.Laws, num )
end
hook.Add( "removeLaw", "CH_Mayor.LawRemoved", CH_Mayor.LawRemoved )

function CH_Mayor.LawsReset()
	CH_Mayor.Laws = {}

	for k, v in ipairs( GAMEMODE.Config.DefaultLaws ) do
		CH_Mayor.LawAdded( 0, v )
	end
end
hook.Add( "resetLaws", "CH_Mayor.LawsReset", CH_Mayor.LawsReset )

net.Receive( "CH_Mayor_Net_ResetLaws", function( length, ply )
	CH_Mayor.LawsReset()
end )

net.Receive( "CH_Mayor_Net_AddLaw", function( length, ply )
	local law = net.ReadString()

	hook.Run( "addLaw", 0, law )
end )
