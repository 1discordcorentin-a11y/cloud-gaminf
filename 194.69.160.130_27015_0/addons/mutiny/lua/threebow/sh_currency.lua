-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_currency.lua

local meta = {}
meta.__index = meta

function meta:AssertFunction(tbl, fn, name)
	if(!isfunction(tbl[fn])) then
		error(("[Threebow CurrencyManager]: '%s' function must be defined on '%s' currency"):format(fn, name))
	end
end

function meta:RegisterCurrency(name, tbl)
	self:AssertFunction(tbl, "Get", name)
	self:AssertFunction(tbl, "Add", name)
	self:AssertFunction(tbl, "CanAfford", name)
	self:AssertFunction(tbl, "Format", name)

	self.Currencies[name] = tbl
end

function meta:SetCurrency(name)
	self.SelectedCurrency = name
end

function meta:GetSelectedCurrency()
	local tbl = self.Currencies[self.SelectedCurrency]
	if(!tbl) then error(("[Threebow CurrencyManager]: No currency named '%s'!"):format(self.SelectedCurrency)) end
	return tbl
end

function meta:Get(ply)
	return self:GetSelectedCurrency().Get(ply)
end

function meta:Add(ply, amt)
	return self:GetSelectedCurrency().Add(ply, amt)
end

function meta:CanAfford(ply, amt)
	return self:GetSelectedCurrency().CanAfford(ply, amt)
end

function meta:Format(amt)
	return self:GetSelectedCurrency().Format(amt)
end

function Threebow.CurrencyManager()
	return setmetatable({
		Currencies = {}
	}, meta)
end

Threebow.CURRENCIES = {}

Threebow.CURRENCIES.MONEY = {
	Get = function(ply)
		return Threebow.GetMoney(ply)
	end,
	Add = function(ply, amt)
		Threebow.AddMoney(ply, amt)
	end,
	CanAfford = function(ply, amt)
		return Threebow.CanAfford(ply, amt)
	end,
	Format = function(amt)
		return Threebow.FormatMoney(amt)
	end
}

Threebow.CURRENCIES.POINTSHOP1 = {
	Get = function(ply)
		return ply:PS_GetPoints()
	end,
	Add = function(ply, amt)
		ply:PS_GivePoints(amt)
	end,
	CanAfford = function(ply, amt)
		return ply:PS_HasPoints(amt)
	end,
	Format = function(amt)
		return amt .. " points"
	end
}

Threebow.CURRENCIES.POINTSHOP2 = {
	Get = function(ply)
		return ply.PS2_Wallet && ply.PS2_Wallet.points || 0
	end,
	Add = function(ply, amt)
		ply:PS2_AddStandardPoints(amt)
	end,
	CanAfford = function(ply, amt)
		return ABT.Currency:Get(ply) >= amt
	end,
	Format = function(amt)
		return amt .. " points"
	end
}

Threebow.CURRENCIES.POINTSHOP2_PREMIUM = {
	Get = function(ply)
		return ply.PS2_Wallet && ply.PS2_Wallet.premiumPoints || 0
	end,
	Add = function(ply, amt)
		ply:PS2_AddPremiumPoints(amt)
	end,
	CanAfford = function(ply, amt)
		return ABT.Currency:Get(ply) >= amt
	end,
	Format = function(amt)
		return amt .. " points"
	end
}
