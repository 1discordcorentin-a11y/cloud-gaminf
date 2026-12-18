-- oink.industries
-- lua source: addons/mutiny/lua/zbot/wallet/sh_wallet.lua
zbf = zbf or {}
zbf.Wallet = zbf.Wallet or {}

function zbf.Wallet.IsFinite(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function zbf.Wallet.Setup(ent)
	ent.zbf_Wallet = {

	}
end

function zbf.Wallet.Get(ent)
	return ent.zbf_Wallet or {}
end

function zbf.Wallet.GetCurrency(ent,c_type)
	if ent.zbf_Wallet == nil then ent.zbf_Wallet = {} end
	return ent.zbf_Wallet[c_type] or 0
end

function zbf.Wallet.ConvertToShort(Wallet)
	local clean = {}
	for c_id,c_amount in pairs(Wallet) do
		if c_id == nil then continue end
		if c_amount == nil then continue end
		if not zbf.Wallet.IsFinite(c_amount) then continue end
		local dat = zbf.Currency.Get(c_id)
		if dat == nil then continue end
		if dat.short == nil then continue end
		if c_amount <= 0 then continue end
		clean[dat.short] = c_amount
	end
	return clean
end

function zbf.Wallet.ConvertToID(Wallet)
	local clean = {}
	for c_short,c_amount in pairs(Wallet) do

		if c_short == nil then continue end
		if c_amount == nil then continue end
		if not zbf.Wallet.IsFinite(c_amount) then continue end
		local c_id = zbf.Currency.GetID(c_short)
		if c_id == nil then continue end
		local dat = zbf.Currency.Get(c_id)
		if dat == nil then continue end
		if c_amount <= 0 then continue end
		clean[c_id] = c_amount
	end
	return clean
end

function zbf.Wallet.GetMoneyValue(ent)
	local CurrentMoneyValue = 0
	for c_type,c_amount in pairs(ent.zbf_Wallet) do
		if c_amount == nil or c_amount == 0 then continue end
		if not zbf.Wallet.IsFinite(c_amount) then continue end

		local currencyValue = zbf.Currency.GetValue(c_type)
		if not zbf.Wallet.IsFinite(currencyValue) or currencyValue < 0 then continue end

		local moneyValue = currencyValue * c_amount
		if not zbf.Wallet.IsFinite(moneyValue) then continue end

		CurrentMoneyValue = CurrentMoneyValue + moneyValue
	end
	if not zbf.Wallet.IsFinite(CurrentMoneyValue) then return 0 end
	return math.Round(CurrentMoneyValue)
end

