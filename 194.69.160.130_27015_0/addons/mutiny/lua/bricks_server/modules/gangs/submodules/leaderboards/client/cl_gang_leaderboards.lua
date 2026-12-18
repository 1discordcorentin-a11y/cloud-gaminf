-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/submodules/leaderboards/client/cl_gang_leaderboards.lua
BRICKS_SERVER.Func.AddConfigPage( BRICKS_SERVER.Func.L( "gangLeaderboards" ), "bricks_server_config_gang_leaderboards", "gangs" )

net.Receive( "BRS.Net.SendGangLeaderboardTables", function()
    BRS_GANG_LEADERBOARDS = net.ReadTable() or {}

    hook.Run( "BRS.Hooks.RefreshGangLeaderboards" )
end )

net.Receive( "BRS.Net.SendLeaderboardGangTables", function()
    if( not BRICKS_SERVER_GANGS ) then
        BRICKS_SERVER_GANGS = {}
    end

    for k, v in pairs( net.ReadTable() or {} ) do
        if( not BRICKS_SERVER_GANGS[k] ) then
            BRICKS_SERVER_GANGS[k] = {}
        end

        for key, val in pairs( v ) do
            BRICKS_SERVER_GANGS[k][key] = val
        end
    end

    hook.Run( "BRS.Hooks.RefreshGangLeaderboards" )
end )

net.Receive("BRS.Net.SendFullGangLeaderboards", function()
    local leaderboardType = net.ReadString()
    local page = net.ReadUInt(8)
    local totalPages = net.ReadUInt(8)
    local totalCount = net.ReadUInt(16)
    local results = net.ReadTable() or {}
    local myRankData = net.ReadTable() or {}

    hook.Run("BRS.Hooks.RefreshFullGangLeaderboards", leaderboardType, page, totalPages, totalCount, results, myRankData)
end)

function BRICKS_SERVER.Func.RequestLeaderboardGangs()
    if( CurTime() < (BRS_REQUEST_LEADERBOARDGANG_COOLDOWN or 0) ) then return end

    BRS_REQUEST_LEADERBOARDGANG_COOLDOWN = CurTime()+10

    net.Start( "BRS.Net.RequestLeaderboardGangs" )
    net.SendToServer()
end

function BRICKS_SERVER.Func.RequestGangLeaderboards()
    if( CurTime() < (BRS_REQUEST_GANGLEADERBOARDS_COOLDOWN or 0) ) then return end

    BRS_REQUEST_GANGLEADERBOARDS_COOLDOWN = CurTime()+1

    net.Start( "BRS.Net.RequestGangLeaderboards" )
    net.SendToServer()
end

function BRICKS_SERVER.Func.RequestFullGangLeaderboards(leaderboardType, page)
    if CurTime() < (BRS_REQUEST_FULLLEADERBOARDS_COOLDOWN or 0) then return false end

    BRS_REQUEST_FULLLEADERBOARDS_COOLDOWN = CurTime() + 0.5

    net.Start("BRS.Net.RequestFullGangLeaderboards")
        net.WriteString(leaderboardType or "")
        net.WriteUInt(page or 1, 8)
    net.SendToServer()

    return true
end

