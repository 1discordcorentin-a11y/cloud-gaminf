-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_money_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}

function zyb.f.GiveMoney(ply, money)

	if (DarkRP) then
		ply:addMoney(money, "ZYB Money Grant")
	elseif (nut) then
		ply:getChar():giveMoney(money)
	elseif (BaseWars) then
		ply:GiveMoney(money)
	end
end

function zyb.f.TakeMoney(ply, money)

	if (DarkRP) then
		ply:addMoney(-money, "ZYB Money Deduction")
	elseif (nut) then
		ply:getChar():takeMoney(money)
	elseif (BaseWars) then
		ply:GiveMoney(-money)
	end
end

function zyb.f.HasMoney(ply, money)

	if (DarkRP) then
		if ((ply:getDarkRPVar("money") or 0) >= money) then
			return true
		else
			return false
		end
	elseif (nut) then
		if (ply:getChar():hasMoney(money)) then
			return true
		else
			return false
		end
	elseif (BaseWars) then
		if ((ply:GetMoney() or 0) >= money) then
			return true
		else
			return false
		end
	elseif ( engine.ActiveGamemode() == "sandbox") then
		return true
	end
end

