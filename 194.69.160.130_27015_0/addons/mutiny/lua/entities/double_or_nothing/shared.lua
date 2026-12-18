-- oink.industries
-- lua source: addons/mutiny/lua/entities/double_or_nothing/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Double Or Nothing"
ENT.Author = "<CODE BLUE>"
ENT.Contact = "Via Steam"
ENT.Spawnable = true
ENT.Category = "Blues Slots"
ENT.AdminSpawnable = true

ENT.WheelSides = 8

function ENT:SetupDataTables()

	self:NetworkVar( "String", 0, "UserName")
	self:NetworkVar( "Float", 0, "UserLastInteract")
	self:NetworkVar( "Int", 0, "Multiplier")
	self:NetworkVar( "Bool", 0, "GameStarted")
	self:NetworkVar( "Float", 1, "CashOutAmount")
	self:NetworkVar( "Float", 2, "Jackpot")
	self:NetworkVar( "Bool", 1, "PCManaged")
	self:NetworkVar( "Bool", 2, "PCEnabled")
	self:NetworkVar( "Float", 3, "PCCost")
end
