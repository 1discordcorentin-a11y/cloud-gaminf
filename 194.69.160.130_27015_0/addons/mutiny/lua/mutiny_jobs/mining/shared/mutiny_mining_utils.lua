-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/shared/mutiny_mining_utils.lua
function MUTINY_Mining.LangString( text )
	return text
end
local function MUTINY_Mining_GetCurrency()
	return MUTINY_Mining.Config.Currency or "darkrp"
end
function MUTINY_Mining.AddMoney( ply, amount )
	MUTINY_Mining.Currencies[ MUTINY_Mining_GetCurrency() ].AddMoney( ply, amount )
end
function MUTINY_Mining.TakeMoney( ply, amount )
	MUTINY_Mining.Currencies[ MUTINY_Mining_GetCurrency() ].TakeMoney( ply, amount )
end
function MUTINY_Mining.GetMoney( ply )
	return MUTINY_Mining.Currencies[ MUTINY_Mining_GetCurrency() ].GetMoney( ply )
end
function MUTINY_Mining.CanAfford( ply, amount )
	return MUTINY_Mining.Currencies[ MUTINY_Mining_GetCurrency() ].CanAfford( ply, amount )
end
function MUTINY_Mining.FormatMoney( amount )
	return MUTINY_Mining.Currencies[ MUTINY_Mining_GetCurrency() ].FormatMoney( amount )
end
function MUTINY_Mining.IsMinableSurface( trace )
	if not trace.HitWorld then return false end
	return trace.HitTexture == "**displacement**"
end

function MUTINY_Mining.IsInMiningZone( pos )
	if not MUTINY_Mining.Config.MiningZoneEnabled then return true end

	local mins = MUTINY_Mining.Config.MiningZoneMin
	local maxs = MUTINY_Mining.Config.MiningZoneMax

	return pos.x >= mins.x and pos.x <= maxs.x
		and pos.y >= mins.y and pos.y <= maxs.y
		and pos.z >= mins.z and pos.z <= maxs.z
end

MUTINY_Mining.Currencies[ "darkrp" ] = {
	Name = "DarkRP Money",
	AddMoney = function( ply, amount )
		ply:addMoney( amount, "Mining Reward" )
	end,
	TakeMoney = function( ply, amount )
		ply:addMoney( amount * -1, "Mining Purchase" )
	end,
	GetMoney = function( ply )
		return ply:getDarkRPVar( "money" )
	end,
	CanAfford = function( ply, amount )
		return ply:canAfford( amount )
	end,
	FormatMoney = function( amount )
		return DarkRP.formatMoney( amount )
	end,
}

local PMETA = FindMetaTable( "Player" )
function PMETA:MUTINY_Mining_InventoryHasSpace( amount )
	local total_amount = 0
	for k, v in pairs( self.MUTINY_Mining_Inventory ) do
		total_amount = total_amount + v
	end
	local capacity_level = self:MUTINY_Mining_GetSkillPoints( "Capacity" )
	local max_amount = MUTINY_Mining.Skills["Capacity"].Levels[ capacity_level ]
	return ( total_amount + amount ) <= max_amount
end
function PMETA:MUTINY_Mining_HasMineral( mineral, amount )
	return self.MUTINY_Mining_Inventory[ mineral ] >= amount
end
function PMETA:MUTINY_Mining_IsSkillMaxed( skill )
	return self.MUTINY_Mining_Skills[ skill ] >= #MUTINY_Mining.Skills[ skill].Levels
end
function PMETA:MUTINY_Mining_CanAffordSkill()
	return self.MUTINY_Mining_Skills[ "Points" ] >= 1
end
function PMETA:MUTINY_Mining_GetSkillPoints( skill )
	return self.MUTINY_Mining_Skills[ skill ]
end
function PMETA:MUTINY_Mining_GetSkillPointsTotal()
	return self.MUTINY_Mining_Skills[ "Points" ]
end
function PMETA:MUTINY_Mining_GetXP()
	return self.MUTINY_Mining_Experience and self.MUTINY_Mining_Experience["xp"] or 0
end
function PMETA:MUTINY_Mining_GetLevel()
	return self.MUTINY_Mining_Experience and self.MUTINY_Mining_Experience["level"] or 1
end
function PMETA:MUTINY_Mining_GetXPMultiplier()
	return MUTINY_Mining.Config.RankXPMultiplier[ self:GetUserGroup() ] or 1
end
function PMETA:MUTINY_Mining_XPRequiredForLevel()
	local base = MUTINY_Mining.Config.XPRequiredForLevelDefault
	local growth = MUTINY_Mining.Config.XPGrowthRate
	local level = self:MUTINY_Mining_GetLevel()
	return math.Round( base * growth ^ ( level - 1 ) )
end

