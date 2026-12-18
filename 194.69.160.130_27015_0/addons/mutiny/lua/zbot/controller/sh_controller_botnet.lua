-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/sh_controller_botnet.lua
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

function zbf.Controller.GetAttackValue_Stealth(Controller, Defense)
	local diff = zbf.Controller.GetStatValue(Controller, "attack")

	if IsValid(Defense) then
		diff = diff - zbf.Controller.GetStatValue(Defense, "defense")
	end

	return diff <= 0
end

function zbf.Controller.GetAttackValue_Money(Controller, Defense)
	local diff = (zbf.Controller.GetStatValue(Controller, "attack") * 2)

	if IsValid(Defense) then
		diff = math.Clamp(diff - zbf.Controller.GetStatValue(Defense, "defense"), 0, 99999999999)
	end

	return diff * 10
end

function zbf.Controller.GetAttackValue_Bots(Controller, Defense)
	local diff = zbf.Controller.GetStatValue(Controller, "attack")

	if IsValid(Defense) then
		diff = math.Clamp(diff - zbf.Controller.GetStatValue(Defense, "defense"), 0, 99999999999)
	end

	return math.Round(math.Clamp(diff / 50,0,200))
end

function zbf.Controller.GetAttackValue_Health(Controller, Defense)
	local diff = zbf.Controller.GetStatValue(Controller, "attack")

	if IsValid(Defense) then
		diff = math.Clamp(diff - zbf.Controller.GetStatValue(Defense, "defense"), 0, 99999999999)
	end

	return math.Round(diff / 2)
end

function zbf.Controller.GetAttackValue_Highjack(Controller, Defense)
	local diff = zbf.Controller.GetStatValue(Controller, "attack")

	if IsValid(Defense) then
		diff = math.Clamp(diff - zbf.Controller.GetStatValue(Defense, "defense"), 0, 99999999999)
	end

	return math.Round(diff / 2)
end

