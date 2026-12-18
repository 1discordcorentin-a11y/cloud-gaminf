-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/marketplace/sh_marketplace.lua
zgo2 = zgo2 or {}
zgo2.Marketplace = zgo2.Marketplace or {}

zgo2.Marketplace.List = {}
local function AddMarketplace(data)

	data.Cargo = {

	}
	return table.insert(zgo2.Marketplace.List,data)
end

AddMarketplace({

	name = zgo2.language[ "California" ],

	pos = Vector(250,200,0),

	img = Material("materials/zerochain/zgo2/marketplaces/California.png", "noclamp smooth"),

	sound = "zgo2_map_marketplace_ambient",
})

AddMarketplace({
	name = zgo2.language[ "Jamaica" ],
	pos = Vector(428,268,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Jamaica.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Amsterdam" ],
	pos = Vector(772,137,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Amsterdam.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Tokyo" ],
	pos = Vector(1333,197,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Tokyo.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Sydney" ],
	pos = Vector(1380,455,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Sydney.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Taiwan" ],
	pos = Vector(1254,243,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Taiwan.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Tansania" ],
	pos = Vector(908,352,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Tansania.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Chile" ],
	pos = Vector(459,421,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Chile.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Paris" ],
	pos = Vector(760,160,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Paris.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Kiev" ],
	pos = Vector(864,144,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Kiev.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Moscow" ],
	pos = Vector(898,127,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Moscow.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "New York" ],
	pos = Vector(434,188,0),
	img = Material("materials/zerochain/zgo2/marketplaces/NewYork.png", "noclamp smooth")
})

AddMarketplace({
	name = zgo2.language[ "Beijing" ],
	pos = Vector(1248,217,0),
	img = Material("materials/zerochain/zgo2/marketplaces/Beijing.png", "noclamp smooth")
})

function zgo2.Marketplace.Get(id)
	return zgo2.Marketplace.List[id]
end

function zgo2.Marketplace.GetRate(id)
	return zgo2.Marketplace.List[id].buy_rate or 100
end

function zgo2.Marketplace.GetName(id)
	return zgo2.Marketplace.List[id].name or "Unkown"
end

function zgo2.Marketplace.GetNiceRate(id)
	local rate = zgo2.Marketplace.GetRate(id)
	rate = rate - 100
	local NiceRate = rate
	local NiceColor = zclib.colors[ "red01" ]

	if NiceRate > 0 then
		NiceRate = "+" .. NiceRate
		NiceColor = zclib.colors[ "green01" ]
	elseif NiceRate == 0 then
		NiceRate = 0
		NiceColor = zclib.colors[ "text01" ]
	end

	NiceRate = NiceRate .. "%"

	return NiceRate, NiceColor
end

local MapW = 1500

function zgo2.Marketplace.GetDirectDistance(MarketplaceA,MarketplaceB)
	local StartCity = zgo2.Marketplace.List[MarketplaceA].pos
	local DestinationCity = zgo2.Marketplace.List[MarketplaceB].pos

	return StartCity:Distance(DestinationCity)
end

function zgo2.Marketplace.GetAroundData(MarketplaceA,MarketplaceB)
	local StartCity = zgo2.Marketplace.List[MarketplaceA].pos
	local DestinationCity = zgo2.Marketplace.List[MarketplaceB].pos

	local AroundDist = 0
	local AroundA
	local AroundB

	local CenterHeight = Lerp(0.5,StartCity.y,DestinationCity.y)

	if StartCity.x < (MapW / 2) then

		local TotalLeft = Vector(0,CenterHeight,0)
		AroundA = TotalLeft
		AroundDist = AroundDist + StartCity:Distance(TotalLeft)

		local TotalRight = Vector(MapW,CenterHeight,0)
		AroundB = TotalRight
		AroundDist = AroundDist + TotalRight:Distance(DestinationCity)
	else

		local TotalRight = Vector(MapW,CenterHeight,0)
		AroundA = TotalRight
		AroundDist = AroundDist + StartCity:Distance(TotalRight)

		local TotalLeft = Vector(0,CenterHeight,0)
		AroundB = TotalLeft
		AroundDist = AroundDist + TotalLeft:Distance(DestinationCity)
	end
	return AroundDist , AroundA , AroundB
end

local function GetSegments(dist) return 40  end
function zgo2.Marketplace.BuildLine(seg,PosA,PosB)
	local PathPoints = {}
	local height = math.abs(Lerp(0.5,PosA.y,PosB.y)) / 10
	for i = 0, seg do
		local bend
		local fract = (1 / seg) * i

		if fract < 0.5 then
			bend = Lerp(math.ease.InOutQuad((1 / 0.5) * fract), 0, height)
		else
			bend = Lerp(math.ease.InOutQuad((1 / 0.5) * (fract - 0.5)), height, 0)
		end

		table.insert(PathPoints, Lerp(fract, PosA, PosB) + Vector(0, bend, 0))
	end
	return PathPoints
end
function zgo2.Marketplace.BuildPaths(MarketplaceA,MarketplaceB)

	local StartCity = zgo2.Marketplace.List[MarketplaceA].pos
	local DestinationCity = zgo2.Marketplace.List[MarketplaceB].pos

	local DirectDist = zgo2.Marketplace.GetDirectDistance(MarketplaceA,MarketplaceB)

	local AroundDist , AroundA , AroundB = zgo2.Marketplace.GetAroundData(MarketplaceA,MarketplaceB)

	local PathA
	local SegmentA

	local PathB
	local SegmentB

	if DirectDist < AroundDist then
		PathA = zgo2.Marketplace.BuildLine(GetSegments(DirectDist),StartCity,DestinationCity)
	else
		local DistA = StartCity:Distance(AroundA)
		SegmentA = math.Round((GetSegments(AroundDist) / AroundDist) * DistA)
		PathA = zgo2.Marketplace.BuildLine(SegmentA,StartCity,AroundA)

		local DistB = AroundB:Distance(DestinationCity)
		SegmentB = math.Round((GetSegments(AroundDist) / AroundDist) * DistB)
		PathB = zgo2.Marketplace.BuildLine(SegmentB,AroundB,DestinationCity)
	end
	return PathA , PathB , AroundA , AroundB , SegmentA , SegmentB
end

local function DrawIndicator(pos,color)
	local width = 25 * zclib.hM
	local height = 25 * zclib.hM
	surface.SetDrawColor(color)
	surface.SetMaterial(zclib.Materials.Get("close"))
	surface.DrawTexturedRectRotated(pos.x * zclib.wM, pos.y * zclib.wM, width, height, 0)
end

local function DrawLine(color,points)
	local LastPoint
	for k,v in pairs(points) do
		if LastPoint then
			surface.SetDrawColor(color)
			surface.DrawLine(LastPoint.x * zclib.wM, LastPoint.y * zclib.hM, v.x * zclib.wM, v.y * zclib.hM)
		end
		LastPoint = v
	end
end

function zgo2.Marketplace.DrawPath(color,MarketplaceA,MarketplaceB)

	local PathA , PathB , AroundA , AroundB = zgo2.Marketplace.BuildPaths(MarketplaceA,MarketplaceB)

	if PathA then DrawLine(color,PathA) end

	if PathB then
		DrawLine(color,PathB)

		DrawIndicator(AroundA,color)
		DrawIndicator(AroundB,color)
	end
end

function zgo2.Marketplace.GetPositionOnPath(TransferID,MarketplaceA,MarketplaceB,Progress)
	local DirectDist = zgo2.Marketplace.GetDirectDistance(MarketplaceA,MarketplaceB)
	local AroundDist = zgo2.Marketplace.GetAroundData(MarketplaceA,MarketplaceB)

	local PathA , PathB , AroundA , AroundB , SegmentA , SegmentB = zgo2.Marketplace.BuildPaths(MarketplaceA,MarketplaceB)

	local Point
	local Pos

	if DirectDist < AroundDist then
		Point = math.Round(GetSegments(DirectDist) * Progress)
		Pos = PathA[ Point ]

	else
		local TransferData = zgo2.Marketplace.Transfers[TransferID]

		if Progress > 0.5 then
			Progress = (1 / 0.5) * (Progress - 0.5)
			Point = math.Round(SegmentB * Progress)
			Pos = PathB[Point]

			if not TransferData.HitBorder and Pos then
				TransferData.HitBorder = true
				TransferData.PlanePos = Pos
			end
		else
			Progress = (1 / 0.5) * Progress
			Point = math.Round(SegmentA * Progress)
			Pos = PathA[Point]

			if TransferData.HitBorder and Pos then
				TransferData.HitBorder = nil
				TransferData.PlanePos = Pos
			end
		end
	end

	return Pos
end

function zgo2.Marketplace.DrawPlane(TransferID,data,pnl)

	local MarketplaceA = data.StartID
	local MarketplaceB = data.DestinationID
	local TravelTime = data.TravelDuration
	local DepatureTime = data.TravelStart
	local MuleID = data.MuleID
	local PlayerAvatar = data.PlayerAvatar
	local PlayerName = data.PlayerName

	local Remain = math.Clamp(CurTime() - DepatureTime,0,TravelTime)

	local Progress = math.Clamp((1 / TravelTime) * Remain, 0, 1)

	local Pos = zgo2.Marketplace.GetPositionOnPath(TransferID,MarketplaceA,MarketplaceB,Progress)

	local TransferData = zgo2.Marketplace.Transfers[TransferID]

	if TransferData.PlanePos == nil then TransferData.PlanePos = Pos end
	if TransferData.PlanePos and Pos then
		local MuleData = zgo2.config.Mules[MuleID]
		TransferData.PlanePos = Lerp(FrameTime() * MuleData.speed,TransferData.PlanePos,Pos)
	end

	local rot = 0
	if Pos and TransferData.PlanePos then
		rot = Pos.x > TransferData.PlanePos.x and -90 or 90
	end

	if TransferData.PlanePos then
		surface.SetDrawColor(color_white)
		surface.SetMaterial(zclib.Materials.Get("zgo2_icon_plane"))
		surface.DrawTexturedRectRotated(TransferData.PlanePos.x * zclib.wM, TransferData.PlanePos.y * zclib.hM, 40 * zclib.wM, 40 * zclib.hM, rot)

		if PlayerAvatar and PlayerName then

			local x,y = pnl:CursorPos()
			local range = 50

			local PlaneX,PlaneY = TransferData.PlanePos.x * zclib.wM, TransferData.PlanePos.y * zclib.hM

			if x > (PlaneX - range) and x < (PlaneX + range) and y > (PlaneY - range) and y < (PlaneY + range) then

				surface.SetDrawColor(color_black)
				surface.SetMaterial(zclib.Materials.Get("radial_shadow"))
				surface.DrawTexturedRectRotated(PlaneX,PlaneY, 200 * zclib.wM,200 * zclib.hM, 0)

				draw.SimpleTextOutlined(PlayerName, zclib.GetFont("zclib_font_small"), PlaneX, PlaneY - 30 * zclib.hM, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 1, color_black)

				zclib.BMASKS.BeginMask("zclib_Circle")
				surface.SetDrawColor(color_white)
				surface.SetMaterial(PlayerAvatar)
				surface.DrawTexturedRectRotated(PlaneX, PlaneY, 60 * zclib.wM, 60 * zclib.hM, 0)
				zclib.BMASKS.EndMask("zclib_Circle", PlaneX, PlaneY, 60 * zclib.wM, 60 * zclib.hM, 255, 0)
			end
		end
	end
end

function zgo2.Marketplace.GetTravelDistance(MarketplaceA,MarketplaceB)
	local DirectDist = zgo2.Marketplace.GetDirectDistance(MarketplaceA,MarketplaceB)
	local AroundDist = zgo2.Marketplace.GetAroundData(MarketplaceA,MarketplaceB)
	if DirectDist < AroundDist then
		return DirectDist
	else
		return AroundDist
	end
end

function zgo2.Marketplace.GetRealTravelDistance(MarketplaceA,MarketplaceB)

	return zgo2.Marketplace.GetTravelDistance(MarketplaceA, MarketplaceB) * 23
end

function zgo2.Marketplace.GetTravelDuration(MuleID, MarketplaceA, MarketplaceB)

	local MuleData = zgo2.config.Mules[ MuleID ]

	return (zgo2.Marketplace.GetTravelDistance(MarketplaceA, MarketplaceB) / MuleData.speed) * zgo2.config.Marketplace.TravelDuration
end

function zgo2.Marketplace.GetTransferLimit(ply)

	local limit = zgo2.config.Marketplace.TransferLimit[zclib.Player.GetRank(ply)]
	if not limit then limit = zgo2.config.Marketplace.TransferLimit["Default"] end
	if not limit then limit = 3 end

	return limit
end

function zgo2.Marketplace.GetFlightCount(ply)
	local id64 = ply:SteamID64()
	local count = 0
	for k,v in pairs(zgo2.Marketplace.Transfers) do
		if v and v.Player64 == id64 then
			count = count + 1
		end
	end
	return count
end

function zgo2.Marketplace.GetFreightWeight(CargoList,OnlySpillage)

	if not CargoList then return 0 end

	local SpillageList = {}

	local FreightWeight = 0
	for cargo_id,move_amount in pairs(CargoList) do

		local cargo_data = CargoList[cargo_id]
		if not cargo_data then continue end

		local CargoConfig = zgo2.Cargo.Get(cargo_data[1])
		if not CargoConfig then continue end

		if OnlySpillage and not CargoConfig.HasSpillage then continue end

		SpillageList[cargo_id] = true

		FreightWeight = FreightWeight + CargoConfig.GetAmount(cargo_data)
	end
	return FreightWeight , SpillageList
end

function zgo2.Marketplace.GetShippingCost(StoredCargo,CargoList)
	if not StoredCargo then return 0 end

	local ShippingCost = 0
	for k,v in pairs(CargoList) do

		local cargo_data = StoredCargo[k]
		if not cargo_data then continue end

		local CargoConfig = zgo2.Cargo.Get(cargo_data[1])
		if not CargoConfig then continue end

		ShippingCost = ShippingCost + (CargoConfig.GetAmount(cargo_data) * CargoConfig.GetShippingCost(cargo_data))
	end
	return math.Round(ShippingCost)
end

