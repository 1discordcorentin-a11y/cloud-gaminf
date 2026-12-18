-- oink.industries
-- lua source: addons/mutiny/lua/entities/sprinter_base/shared.lua
ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Printer"
ENT.Author = "Stromic"
ENT.Category = "sPrinter"
ENT.Spawnable = false
ENT.sPrinter_ent = true

function ENT:SetupDataTables()
	self:NetworkVar("Int",0,"Money")
	self:NetworkVar("Int",1,"PrintSpeed")
	self:NetworkVar("Int",2,"Temperature")
	self:NetworkVar("Int",3,"ClockSpeed")
	self:NetworkVar("Bool",0,"Power")
	self:NetworkVar("Float",0,"Battery")
	self:NetworkVar("Entity",0,"Rack")
	self:NetworkVar("Entity",1,"owning_ent")
end

local upgStringToInt = {}

function ENT:GetWithdrawAmount()
	local amount = self:GetMoney()

	local result = hook.Run("sP:PreWithdraw", self, amount)

	return result or amount
end

local loaded = false
function ENT:GetUpgrade(upgrade)
	if !loaded then
		loaded = true
		for k,v in pairs(self.data.upgrades) do
			upgStringToInt[v.upgrade] = k
		end
	end

	local upg = upgStringToInt[upgrade] and self.data.upgrades[upgStringToInt[upgrade]] or self.data.upgrades[upgrade]

	return istable(upg) and upg.stage or 0
end
