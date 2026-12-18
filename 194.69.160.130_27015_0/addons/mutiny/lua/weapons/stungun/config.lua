-- oink.industries
-- lua source: addons/mutiny/lua/weapons/stungun/config.lua
STUNGUN.ParalyzedTime = 0

STUNGUN.MuteTime = 12

STUNGUN.FreezeTime = 6

STUNGUN.Immunity = 3

STUNGUN.PhysEffect = 1

STUNGUN.PhysEffectScale = 1

STUNGUN.ShakeWhenFrozen = true

STUNGUN.CanUntaze = true

STUNGUN.Thirdperson = true

STUNGUN.AllowSwitchFromToThirdperson = true

STUNGUN.AllowPhysgun = false

STUNGUN.AllowToolgun = false

STUNGUN.Falldamage = true

STUNGUN.StunDamage = 1

STUNGUN.DropWeaponOnTaze = false

STUNGUN.ShowPlayerInfo = true

STUNGUN.AllowDamage = true

STUNGUN.ParalyzeAllowSuicide = false

STUNGUN.MuteAllowSuicide = false

STUNGUN.SuccessChance = 95

STUNGUN.AllowFriendlyFire = false

STUNGUN.DefaultModel = Model("models/player/group01/male_01.mdl")

SWEP.HoldType = "revolver"

SWEP.StartCharged = true

SWEP.InfiniteAmmo = false

SWEP.RechargeTime = 4

SWEP.Range = 400

local immuneteams = {
	TEAM_MAYOR,
	TEAM_CHIEF
}

STUNGUN.AddAmmoItem = 50

STUNGUN.AllowArrestOnRag = true

STUNGUN.AllowUnArrestOnRag = true

STUNGUN.CanPickup = false

SWEP.Ammo = 3

SWEP.Kind = WEAPON_EQUIP1

SWEP.AutoSpawnable = false

SWEP.CanBuy = { ROLE_DETECTIVE }

SWEP.InLoadoutFor = nil

SWEP.LimitedStock = false

SWEP.AllowDrop = true

STUNGUN.BrokenModels = {
	["models/test/model.mdl"] = true
}

local combinemodels = {["models/player/police.mdl"] = true, ["models/player/police_fem.mdl"] = true}
local females = {
	["models/player/alyx.mdl"] = true,["models/player/p2_chell.mdl"] = true,
	["models/player/mossman.mdl"] = true,["models/player/mossman_arctic.mdl"] = true}
function STUNGUN.PlayHurtSound( ply )
	local mdl = ply:GetModel()

	if combinemodels[mdl] or string.find(mdl, "combine") then
		return "npc/combine_soldier/pain" .. math.random(1,3) .. ".wav"
	end

	if females[mdl] or string.find(mdl, "female") then
		return "vo/npc/female01/pain0" .. math.random(1,9) .. ".wav"
	end

	return "vo/npc/male01/pain0" .. math.random(1,9) .. ".wav"
end

function STUNGUN.SameTeam(ply1, ply2)
	if STUNGUN.IsDarkRP then
		if STUNGUN.IsDarkRP25 then
			if ply1:isCP() and ply2:isCP() then return true end
		else
			if ply1:IsCP() and ply2:IsCP() then return true end
		end
	end

end

function STUNGUN.IsPlayerImmune(ply)
	if type(immuneteams) == "table" and table.HasValue(immuneteams, ply:Team()) then return true end
	return false
end

