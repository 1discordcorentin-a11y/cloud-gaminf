-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/case_battles/shared/sh_unboxing_battles_points.lua

local FallbackPoints = 1

CaseBattles.RarityPoints = {

   Common = 1,
   Uncommon = 2,
   Rare = 5,
   Epic = 8,
   Legendary = 12,
   Glitched = 15,
   Mythical = 18,

   Spooky = 20,
   Festive = 20,
   Summer = 20,
   Candy = 20,
   Ethereal = 30,
   Royal = 40,
}

function CaseBattles:GetPointsFromItem( itemGlobalKey )
    local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey( itemGlobalKey )

    if (not configItemTable) then
        return FallbackPoints
    end

    local rarity = configItemTable.Rarity

    if (not rarity) then
        return FallbackPoints
    end

    return self.RarityPoints[rarity] or FallbackPoints
end
