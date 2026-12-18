-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/sh_controller_neuro.lua
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

function zbf.Controller.GetNeuroLevel(Controller)
	return zbf.Controller.GetStatValue(Controller,"neuro")
end

function zbf.Controller.HasNeuroRequierement(Controller, JobID)
	local JobData = zbf.Jobs.GetData(JobID)
	local level = 0
	if JobData and JobData.neuro_reg then level = JobData.neuro_reg end
	return zbf.Controller.GetNeuroLevel(Controller) >= level
end

function zbf.Controller.GetNeuroStrength(Controller)
	return math.Clamp(0.25 / 250 * zbf.Controller.GetNeuroLevel(Controller), 0, 1)
end

function zbf.Controller.GetNeuroAttackSuccess(ply)
	local result = zbf.config.Neuro.AttackSuccess[zclib.Player.GetRank(ply)]
	if result == nil then result = zbf.config.Neuro.AttackSuccess["default"] end
	if result == nil then result = 100 end
	return result
end

function zbf.Controller.Neuro_GetAttackValue(Attacker,Target)
	local Attack = zbf.Controller.GetNeuroAttackSuccess(Attacker)
	local Defense = zbf.Controller.GetNeuroAttackSuccess(Target)
	return math.Clamp(Attack / Defense, 0, 1)
end

function zbf.Controller.Neuro_CanAttack(Attacker,Target)
	local Attack = zbf.Controller.GetNeuroAttackSuccess(Attacker)
	local Defense = zbf.Controller.GetNeuroAttackSuccess(Target)

	local prevent = hook.Run("zbf_Neuro_PreventAttack",Attacker,Target)
	if prevent then return false end

	local attacker_strength = math.Clamp(Attack / Defense, 0, 1)
	local defense_strength = math.Clamp(Defense / Attack, 0, 1)

	if attacker_strength >= defense_strength then

		if zclib.util.RandomChance(95 * attacker_strength) then
			return true
		else
			return false
		end
	else

		if zclib.util.RandomChance(95 * defense_strength) then
			return false
		else
			return true
		end
	end
end

function zbf.Controller.Neuro_CanTarget(Attacker,Target)
	local cantarget = hook.Run("zbf_Neuro_CanTarget",Attacker,Target)
	if cantarget == false then return false end

	return true
end

