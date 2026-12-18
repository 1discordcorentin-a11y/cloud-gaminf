-- oink.industries
-- lua source: addons/mutiny/lua/entities/pcasino_blackjack_table/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local ipairs = ipairs

local preset = {
	{p = 0.7, a = -30, o = 0.9},
	{p = 0.1, a = -16, o = 1.8},
	{p = 0, a = 16, o = 3},
	{p = 0.3, a = 35, o = 4.1},
}
function ENT:Initialize()

	self.panels = {}
	for k, v in ipairs(self:GetChildren()) do
		if EntGetClass(v) == "pcasino_blackjack_panel" then
			table.insert(self.panels, v)
		end
	end

	self.panels = table.Reverse(self.panels)
	for k, v in pairs(self.panels) do
		v.order = k
	end

	self.currentBid = 0
	self.active = false
	self.currentBets = {}
	self.currentCards = {}
	self.curHands = {}

	self.hasInitialized = true
end

function ENT:PostData()
	if not self.hasInitialized then
		self:Initialize()
	end

    if(not self.data.bet) then
		self.data.bet = 1
	end

	self.currentBid = (PlayerCasinoSettings[self:EntIndex()] and PlayerCasinoSettings[self:EntIndex()].DefaultBet) or 100000
end
function ENT:OnRemove()
	self:ClearBets()
end

local surface_setdrawcolor = surface.SetDrawColor
local surface_drawrect = surface.DrawRect
local draw_simpletext = draw.SimpleText
local black = Color(0, 0, 0, 200)
local white = Color(255, 255, 255, 100)
function ENT:DrawTranslucent()
	if VecDistToSqr(EntGetPos(self), EntGetPos(LocalPlayer())) > 25000 then return end

	if (not self.data) and (not PerfectCasino.Cooldown.Check(self:EntIndex(), 5)) then
		PerfectCasino.Core.RequestConfigData(self)
		return
	end

	if not self.data then return end

	if (PlayerCasinoSettings[self:EntIndex()] and PlayerCasinoSettings[self:EntIndex()].DefaultBet) then
		if PlayerCasinoSettings[self:EntIndex()].DefaultBet > self.currentBid then
			self.currentBid = PlayerCasinoSettings[self:EntIndex()].DefaultBet
		end
	end

	if not (self:GetStartRoundIn() == -1) then
		local pos = EntGetPos(self)
		local ang = EntGetAngles(self)
		ang:RotateAroundAxis(ang:Forward(), 90)
		ang:RotateAroundAxis(ang:Right(), -90)
		cam.Start3D2D(pos + (ang:Up()*-22) + (ang:Right()*-19.7) + (ang:Forward()*-4.5), ang, 0.05)

			surface_setdrawcolor(black)
			surface_drawrect(5, 5, 190, 65)

			surface_setdrawcolor(white)
			surface_drawrect(0, 0, 200, 5)
			surface_drawrect(0, 5, 5, 65)
			surface_drawrect(195, 5, 5, 65)
			surface_drawrect(0, 70, 200, 5)

			local betPeriod = (PlayerCasinoSettings[self:EntIndex()] and PlayerCasinoSettings[self:EntIndex()].BetPeriod) or 30

			local text = string.format(PerfectCasino.Translation.UI.Start, betPeriod - (os.time() - self:GetStartRoundIn()))
			draw_simpletext(text, "pCasino.Entity.Bid", 100, 37, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		cam.End3D2D()
	end

	if not self.currentCards or not self.currentCards[0] then return end

	for k, v in pairs(self.currentCards) do
		for i, h in pairs(v) do
			local masterCard = h[1]

			local ang = masterCard:GetAngles()
			ang:RotateAroundAxis(ang:Right(), -90)
			ang:RotateAroundAxis(ang:Up(), 90)

			local pos = EntGetPos(masterCard) + (ang:Forward()*-2.4) + (ang:Right()*1.2)

			cam.Start3D2D(pos, ang, 0.04)

				surface_setdrawcolor(black)
				surface_drawrect(-20, -20, 40, 40)

				surface_setdrawcolor(white)
				surface_drawrect(-20, -20, 2, 38)
				surface_drawrect(-18, -20, 38, 2)
				surface_drawrect(18, -18, 2, 38)
				surface_drawrect(-20, 18, 38, 2)

				draw_simpletext(PerfectCasino.Cards:GetHandValue(self.curHands[k][i]), "pCasino.Header.Static", -1, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			cam.End3D2D()
		end
	end
end

function ENT:AddBet(pad, amount)
	self.currentBets[pad] = self.currentBets[pad] or {}

	local chips = PerfectCasino.Chips:GetFromNumber(amount)

	local ang = EntGetAngles(self)
	for k=#PerfectCasino.Chips.Types, 0, -1 do
		if not chips[k] then continue end
		for i=1, chips[k] do
			local plaque = k >= 11

			local chip = ClientsideModel(plaque and "models/freeman/owain_casino_plaque.mdl" or "models/freeman/owain_casino_chip.mdl")
			table.insert(self.currentBets[pad], chip)
			chip:SetParent(self)
			chip:SetSkin(plaque and k-11 or k)
			chip:SetPos(EntGetPos(self) + ((self:GetUp()*15.8) + (self:GetUp() * (#self.currentBets[pad]*0.3))) + ((self:GetForward()*8) + ((self:GetForward()*-10) * preset[pad].p)) + ((self:GetRight() * -13) * (pad - 2.5)))
			chip:SetAngles(ang)
		end
	end
end
function ENT:ClearBets()
	for _, pad in pairs(self.currentBets) do
		for k, v in pairs(pad) do
			if not IsValid(v) then continue end
			v:Remove()
		end
	end

	self.currentBets = {}
end

function ENT:AddCard(pad, hand, face)
	self.currentCards[pad] = self.currentCards[pad] or {}
	self.currentCards[pad][hand] = self.currentCards[pad][hand] or {}

	local ang = EntGetAngles(self)
	ang:RotateAroundAxis(ang:Right(), 90)

	ang:RotateAroundAxis(ang:Forward(), preset[pad] and preset[pad].a or 0)

	local card = ClientsideModel("models/freeman/owain_playingcards.mdl")
	table.insert(self.currentCards[pad][hand], card)
	card:SetParent(self)

	if face then
		local skin, bodygroup = PerfectCasino.Cards:GetFaceData(face)
		card:SetBodygroup(1, bodygroup)
		card:SetSkin(skin)
		card:SetAngles(ang)
	else
		ang:RotateAroundAxis(ang:Right(), 180)
		ang:RotateAroundAxis(ang:Forward(), 180)
		card:SetAngles(ang)
	end

	if pad == 0 then
		card:SetPos(EntGetPos(self) + (self:GetUp()*15.8) + (self:GetForward()*-7) + (self:GetRight()*10) + ((self:GetRight()*-3) * #self.currentCards[pad][hand]))
	else

		if #self.currentCards[pad][hand] == 1 then

			card:SetPos(EntGetPos(self)
				+ (self:GetUp()*15.8)
				+ (self:GetForward()*2)
				+ ((self:GetForward()*-9) * (preset[pad].p + ((#self.currentCards[pad][hand]-1)*0.1)))
				+ ((self:GetRight()*-10) * ((preset[pad].o - 2.7)))
			)

			card:SetPos(EntGetPos(card)
				+ ((-card:GetRight()*4) * (hand-1))
			)
		else
			local baseCard = self.currentCards[pad][hand][#self.currentCards[pad][hand] - 1]

			card:SetPos(EntGetPos(baseCard)
				+ (self:GetUp()*(#self.currentCards[pad][hand]*0.02))
				+ (-baseCard:GetRight() * 0.6)
				+ (baseCard:GetUp() * 0.5)
			)
		end
	end
end

function ENT:ClearCards()
	for _, pad in pairs(self.currentCards) do
		for k, h in ipairs(pad) do
			for _, c in ipairs(h) do
				if not IsValid(c) then continue end
				c:Remove()
			end
		end
	end

	self.currentCards = {}
end

function ENT:OnRemove()
	self:ClearBets()
	self:ClearCards()
end

net.Receive("pCasino:Blackjack:Bet:Change", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end
	if not entity.data then return end

	local newBet = net.ReadDouble()
	entity.currentBid = newBet
end)

net.Receive("pCasino:Blackjack:Bet:Place", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end
	if not entity.data then return end
	if VecDistToSqr(EntGetPos(entity), EntGetPos(LocalPlayer())) > 100000 then return end

	local pad = net.ReadUInt(3)
	local betAmount = net.ReadDouble()

	entity:AddBet(pad, betAmount)
end)
net.Receive("pCasino:Blackjack:Clear", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end

	entity:ClearBets()
	entity:ClearCards()

	entity.curHands = {}
end)

net.Receive("pCasino:Blackjack:StartingCards", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end
	if not entity.data then return end
	if VecDistToSqr(EntGetPos(entity), EntGetPos(LocalPlayer())) > 100000 then return end

	local hands = net.ReadTable()
	local dealersHand = net.ReadTable()

	entity:ClearCards()
	entity.curHands = {}

	for i, p in pairs(hands) do
		entity.curHands[i] = {}

		for ih, h in ipairs(p) do
			entity.curHands[i][ih] = {}

			for _, c in ipairs(h.cards) do
				table.insert(entity.curHands[i][ih], c)

				entity:AddCard(i, ih, c)
			end
		end
	end

	entity.curHands[0] = {}
	entity.curHands[0][1] = {}
	for k, c in pairs(dealersHand) do
		entity:AddCard(0, 1, c)
		table.insert(entity.curHands[0][1], c)
	end
	entity:AddCard(0, 1)
end)
net.Receive("pCasino:Blackjack:NewCard", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end
	if not entity.data then return end
	if VecDistToSqr(EntGetPos(entity), EntGetPos(LocalPlayer())) > 100000 then return end

	local pad = net.ReadUInt(3)
	local hand = net.ReadUInt(3)
	local card = net.ReadString()

	if (not entity.curHands) or (not entity.curHands[pad]) or (not entity.curHands[pad][hand]) then return end

	table.insert(entity.curHands[pad][hand], card)
	entity:AddCard(pad, hand, card)
end)
net.Receive("pCasino:Blackjack:Split", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end
	if not entity.data then return end
	if VecDistToSqr(EntGetPos(entity), EntGetPos(LocalPlayer())) > 100000 then return end

	local pad = net.ReadUInt(3)
	local hands = net.ReadTable()

	entity.curHands = entity.curHands or {}
	entity.currentCards = entity.currentCards or {}

	for k, v in pairs(entity.currentCards[pad] or {}) do
		for n, m in pairs(v) do
			if IsValid(m) then m:Remove() end
		end
	end

	entity.curHands[pad] = {}

	entity.currentCards[pad] = {}

	for i, h in ipairs(hands) do
		entity.curHands[pad][i] = {}
		for _, c in ipairs(h.cards) do
			table.insert(entity.curHands[pad][i], c)

			entity:AddCard(pad, i, c)
		end
	end
end)
net.Receive("pCasino:Blackjack:DealerCards", function()
	local entity = net.ReadEntity()
	if not IsValid(entity) then return end
	if not entity.data then return end
	if VecDistToSqr(EntGetPos(entity), EntGetPos(LocalPlayer())) > 100000 then return end

	local dealersCards = net.ReadTable()

	if (not entity.currentCards) or (not entity.currentCards[0]) or (not entity.currentCards[0][1]) or (not entity.currentCards[0][1][2]) then return end
	local dealer = entity.curHands and entity.curHands[0]
	if (not dealer) or (not dealer[1]) then return end

	entity.currentCards[0][1][2]:Remove()
	entity.currentCards[0][1][2] = nil
	for i, c in ipairs(dealersCards) do
		if i == 1 then continue end
		timer.Simple(i-2, function()
			if (not IsValid(entity)) or (not entity.curHands) or (entity.curHands[0] ~= dealer) then return end
			entity:AddCard(0, 1, c)
			table.insert(dealer[1], c)
		end)
	end
end)
