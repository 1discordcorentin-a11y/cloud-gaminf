-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_money.lua
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

if SERVER then

	function zpiz.f.GiveMoney(ply, money)

		if (DarkRP) then
			ply:addMoney(money, "Zpiz Give Money")
		elseif (nut) then
			ply:getChar():giveMoney(money)
		elseif (BaseWars) then
			ply:GiveMoney(money)
		end
	end

	function zpiz.f.TakeMoney(ply, money)

		if (DarkRP) then
			ply:addMoney(-money, "Zpiz Take Money")
		elseif (nut) then
			ply:getChar():takeMoney(money)
		elseif (BaseWars) then
			ply:GiveMoney(-money)
		end
	end
end

function zpiz.f.HasMoney(ply, money)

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

