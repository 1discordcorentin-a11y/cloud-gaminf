-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/logbook/sh_logbook.lua
zgo2 = zgo2 or {}
zgo2.Logbook = zgo2.Logbook or {}

zgo2.Logbook.Share = zgo2.Logbook.Share or {}

function zgo2.Logbook.GetShared(ply)
	local ply_steamid64 = ply:SteamID64()
	if not zgo2.Logbook.Share[ply_steamid64] then zgo2.Logbook.Share[ply_steamid64] = {} end

	local SharedPlayers = {}
	for p_sid64,_ in pairs(zgo2.Logbook.Share[ply_steamid64]) do
		if not zgo2.Logbook.Share[p_sid64] then zgo2.Logbook.Share[p_sid64] = {} end

		if zgo2.Logbook.Share[p_sid64][ply_steamid64] then
			SharedPlayers[p_sid64] = true
		end
	end
	return SharedPlayers
end

if CLIENT then

	function zgo2.Logbook.RequestShare(target)
		net.Start("zgo2.Logbook.RequestShare")
		net.WriteEntity(target)
		net.SendToServer()
	end

	net.Receive("zgo2.Logbook.RequestShare", function(len,ply)

		zgo2.Logbook.Share = {}

		local count = net.ReadUInt(32)
		for i = 1, count do
			zgo2.Logbook.Share[ net.ReadString() ] = true
		end

		zgo2.Logbook.ShareList()
	end)
else

	local F = MutinyNet.Field
	MutinyNet.Receive("zgo2.Logbook.RequestShare", { F.Player(false) }, function(ply, target)
	    if zclib.Player.Timeout(nil,ply) == true then return end

		local ply_steamid64 = ply:SteamID64()
		if not ply_steamid64 then return end

		local target_steamid64 = target:SteamID64()
		if not target_steamid64 then return end

		if not zgo2.Logbook.Share[ply_steamid64] then zgo2.Logbook.Share[ply_steamid64] = {} end

		if zgo2.Logbook.Share[ply_steamid64][target_steamid64] then
			zgo2.Logbook.Share[ply_steamid64][target_steamid64] = nil
		else
			zgo2.Logbook.Share[ply_steamid64][target_steamid64] = true
		end

		net.Start("zgo2.Logbook.RequestShare")
		net.WriteUInt(table.Count(zgo2.Logbook.Share[ply_steamid64]),32)
		for k,_ in pairs(zgo2.Logbook.Share[ply_steamid64]) do
			net.WriteString(k)
		end
		net.Send(ply)
	end, { rate = 3, burst = 6 })

end

