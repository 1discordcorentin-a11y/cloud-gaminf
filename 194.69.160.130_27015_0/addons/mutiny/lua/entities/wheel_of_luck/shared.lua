-- oink.industries
-- lua source: addons/mutiny/lua/entities/wheel_of_luck/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Wheel Of Luck"
ENT.Author = "<CODE BLUE>"
ENT.Contact = "Via Steam"
ENT.Spawnable = true
ENT.Category = "Blues Slots"
ENT.AdminSpawnable = true

ENT.AutomaticFrameAdvance = true

ENT.WheelSides = 8

local idToString = {}
idToString[1] = "bonus"
idToString[2] = "raspberry"
idToString[3] = "coins"
idToString[4] = "diamond"
idToString[5] = "bar2"
idToString[6] = "bar"
idToString[7] = "seven"
idToString[8] = "nothing"

WOL_ITEM_CHANCE = {}

WOL_BONUS_ITEMS = {}

WOL_BONUS_ITEMS[1] = {cash = "jackpot"}

local index = 2

function WOL_AddBonusItem(cashReward)
	WOL_BONUS_ITEMS[index] = {cash = cashReward}
	index = index + 1
end

function WOL_IDToString(id)
	return idToString[id]
end

function ENT:SetupDataTables()
	self:NetworkVar( "Int", 0, "BonusSpins" )
	self:NetworkVar( "Float", 1, "LastWin" )
	self:NetworkVar( "Entity", 1 , "ReelOne")
	self:NetworkVar( "Entity", 2 , "ReelTwo")
	self:NetworkVar( "Entity", 3 , "ReelThree")
	self:NetworkVar( "Float", 4 , "Jackpot")
	self:NetworkVar( "Bool", 0, "PCManaged")
	self:NetworkVar( "Bool", 1, "PCEnabled")
	self:NetworkVar( "Float", 5, "PCCost")
end
