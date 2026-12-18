-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_money.lua

hook.Add("PostGamemodeLoaded", "Threebow", function()
	Threebow.GamemodeName = gmod.GetGamemode().FolderName
end)

local function printMoneyError()
	print("THREEBOW LIB - NO SUPPORTED MONEY METHODS FOR GAMEMODE "..Threebow.GamemodeName)
end

function Threebow.GetMoney(ply)
	if(ply.getDarkRPVar) then
		return ply:getDarkRPVar("money")
	elseif(ply.GetMoney) then
		return ply:GetMoney()
	else
		printMoneyError()
		return 0
	end
end

function Threebow.CanAfford(ply, amt)
	if(ply.canAfford) then
		return ply:canAfford(amt)
	else
		return Threebow.GetMoney(ply) >= amt
	end
end

function Threebow.AddMoney(ply, amt)
	if(ply.addMoney) then
		ply:addMoney(amt, "Threebow System")
	elseif(ply.GiveMoney) then
		ply:GiveMoney(amt)
	else printMoneyError() end
end

function Threebow.FormatMoney(amt)
	if(DarkRP) then
		return DarkRP.formatMoney(amt)
	else
		return "$" .. string.Comma(amt)
	end
end
