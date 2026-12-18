-- oink.industries
-- lua source: addons/mutiny/lua/zbot/atm/sh_atm.lua
zbf = zbf or {}
zbf.ATM = zbf.ATM or {}

function zbf.ATM.GetPurchaseLimit()
	return zbf.config.Crypto.Limit or 50000000
end

