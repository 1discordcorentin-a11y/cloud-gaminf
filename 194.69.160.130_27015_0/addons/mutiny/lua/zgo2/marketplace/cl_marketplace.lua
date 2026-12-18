-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/marketplace/cl_marketplace.lua
zgo2 = zgo2 or {}
zgo2.Marketplace = zgo2.Marketplace or {}

zgo2.Marketplace.LastUpdateRate = CurTime()
net.Receive("zgo2.Marketplace.UpdateRate", function(len,ply)
    zclib.Debug_Net("zgo2.Marketplace.UpdateRate", len)
	local MarketID = net.ReadUInt(10)
	local BuyRate = net.ReadUInt(10)

	zgo2.Marketplace.List[MarketID].buy_rate = BuyRate

	zgo2.Marketplace.LastUpdateRate = net.ReadUInt(32)
end)

net.Receive("zgo2.Marketplace.UpdateCargo", function(len,ply)
    zclib.Debug_Net("zgo2.Marketplace.UpdateCargo", len)

	local id = net.ReadUInt(10)

	local dataLength = net.ReadUInt(16)
    local dataDecompressed = util.Decompress(net.ReadData(dataLength))
    local list = util.JSONToTable(dataDecompressed)

	zgo2.Marketplace.List[id].Cargo = list or {}

	hook.Run("zgo2.Marketplace.OnCargoUpdate",id)
end)

zgo2.Marketplace.Transfers = {

}
net.Receive("zgo2.Marketplace.SendCargo", function(len,ply)
    zclib.Debug_Net("zgo2.Marketplace.SendCargo", len)

	local Ply64 = net.ReadString()
	local TransferID = net.ReadString()
	local StartID = net.ReadUInt(10)
	local DestinationID = net.ReadUInt(10)

	local TravelDuration = net.ReadUInt(32)
	local MuleID = net.ReadUInt(32)

	zgo2.Marketplace.Transfers[TransferID] = {
		PlayerName = PlyName,
		Player64 = Ply64,
		MuleID = MuleID,
		StartID = StartID,
		DestinationID = DestinationID,
		TravelDuration = TravelDuration,
		TravelStart = CurTime(),

		ArivalTime = CurTime() + TravelDuration
	}

	zclib.Avatar.GetMaterial(Ply64, function(mat)
		zgo2.Marketplace.Transfers[ TransferID ].PlayerAvatar = mat
	end)

	steamworks.RequestPlayerInfo(Ply64, function(steamName)
		zgo2.Marketplace.Transfers[ TransferID ].PlayerName = steamName
	end)

	hook.Run("zgo2.Marketplace.OnTransferCreated",TransferID)
end)

