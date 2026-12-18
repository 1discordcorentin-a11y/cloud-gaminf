-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/client/cl_gang_contributions.lua
BRS_GANG_CONTRIB_LEADERBOARD = BRS_GANG_CONTRIB_LEADERBOARD or {}

net.Receive( "BRS.Net.SendGangContributionLeaderboard", function()
	local gangID = net.ReadUInt( 16 )
	local data = net.ReadTable() or {}

	BRS_GANG_CONTRIB_LEADERBOARD[gangID] = data

	hook.Run( "BRS.Hooks.RefreshGangContributionLeaderboard", gangID )
end )

function BRICKS_SERVER.Func.RequestGangContributionLeaderboard()
	if( CurTime() < ( BRS_REQUEST_GANGCONTRIB_COOLDOWN or 0 ) ) then
		if( not timer.Exists( "BRS.GangContribRetry" ) ) then
			timer.Create( "BRS.GangContribRetry", ( BRS_REQUEST_GANGCONTRIB_COOLDOWN - CurTime() ) + 0.1, 1, function()
				BRICKS_SERVER.Func.RequestGangContributionLeaderboard()
			end )
		end

		return
	end

	timer.Remove( "BRS.GangContribRetry" )
	BRS_REQUEST_GANGCONTRIB_COOLDOWN = CurTime() + 1

	net.Start( "BRS.Net.RequestGangContributionLeaderboard" )
	net.SendToServer()
end

