-- oink.industries
-- lua source: addons/mutiny/lua/entities/redsushi_slot/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "RedSushi Slot"
ENT.Author = "<CODE BLUE>"
ENT.Contact = "Via Steam"
ENT.Spawnable = true
ENT.Category = "Blue's Slots"
ENT.AdminSpawnable = true

function ENT:SetupDataTables()
	self:NetworkVar("Bool",0, "IsRedScreen")
	self:NetworkVar("Bool",1, "IsJackpotScreen")
	self:NetworkVar("Float",0, "WinAmount")
	self:NetworkVar("Float",1, "BetAmount")
	self:NetworkVar("Float",2, "CreditAmount")
	self:NetworkVar("Bool",2, "PCManaged")
	self:NetworkVar("Bool",3, "PCEnabled")
	self:NetworkVar("Float",3, "PCCost")
end
