-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/sh_money.lua
zclib = zclib or {}
zclib.Money = zclib.Money or {}

if SERVER then
	function zclib.Money.Give(ply, money)
		money = tonumber(money)
		if not money or money ~= money or money <= 0 then return end
		money = math.floor(money)

		if DarkRP then
			ply:addMoney(money, "ZCLib Money Give")
		elseif nut then
			ply:getChar():giveMoney(money)
		elseif BaseWars then
			ply:GiveMoney(money)
		elseif engine.ActiveGamemode() == "underdone" then
			ply:AddItem("money", money)
		elseif engine.ActiveGamemode() == "sandbox" then
			if ply.PS2_Wallet then
				ply:PS2_AddStandardPoints(money)
			end
		elseif ix then
			local char = ply:GetCharacter()

			if char then
				char:SetMoney((char:GetMoney() or 0) + money)
			end
		end
	end

	function zclib.Money.Take(ply, money)
		money = tonumber(money)
		if not money or money ~= money or money <= 0 then return end
		money = math.floor(money)

		if DarkRP then
			ply:addMoney(-money, "ZCLib Money Take")
		elseif nut then
			ply:getChar():takeMoney(money)
		elseif BaseWars then
			ply:GiveMoney(-money)
		elseif engine.ActiveGamemode() == "underdone" then
			ply:RemoveItem("money", money)
		elseif engine.ActiveGamemode() == "sandbox" then
			if ply.PS2_Wallet then
				ply:PS2_AddStandardPoints(-money)
			end
		elseif ix then
			local char = ply:GetCharacter()

			if char then
				char:SetMoney((char:GetMoney() or 0) - money)
			end
		end
	end
end

function zclib.Money.Get(ply)
	if (DarkRP) then
		return ply:getDarkRPVar("money") or 0
	elseif (nut) then
		return ply:getChar():getMoney() or 0
	elseif (BaseWars) then
		return ply:GetMoney() or 0
	elseif (engine.ActiveGamemode() == "sandbox") then
		if ply.PS2_Wallet then
			return ply.PS2_Wallet.points or 0
		else
			return 0
		end
	elseif engine.ActiveGamemode() == "underdone" then

		return 0
	elseif ix then
		local char = ply:GetCharacter()
		if char then
			return char:GetMoney() or 0
		else
			return 0
		end
	end
end

function zclib.Money.Has(ply, money)
	if money <= 0 then return false end

	if DarkRP then
		if (ply:getDarkRPVar("money") or 0) >= money then
			return true
		else
			return false
		end
	elseif nut then
		if ply:getChar():hasMoney(money) then
			return true
		else
			return false
		end
	elseif BaseWars then
		if (ply:GetMoney() or 0) >= money then
			return true
		else
			return false
		end
	elseif engine.ActiveGamemode() == "sandbox" then
		if ply.PS2_Wallet then
			return ply.PS2_Wallet.points >= money
		else
			return true
		end
	elseif engine.ActiveGamemode() == "underdone" then
		return ply:HasItem("money", money)
	elseif ix then
		local char = ply:GetCharacter()

		if char then
			return (char:GetMoney() or 0) >= money
		else
			return false
		end
	end
end

function zclib.Money.Format(money,round)
	if not money then return "0" end
	if round then
		money = math.Round(money)
	end
	money = tostring(money)
	local sep = ","
	local dp = string.find(money, "%.") or #money + 1

	for i = dp - 4, 1, -3 do
		money = money:sub(1, i) .. sep .. money:sub(i + 1)
	end

	return money
end

function zclib.Money.Display(money,round)
	if not zclib.config.CurrencyInvert then
		return zclib.config.Currency .. zclib.Money.Format(money,round)
	else
		return zclib.Money.Format(money,round) .. zclib.config.Currency
	end
end

