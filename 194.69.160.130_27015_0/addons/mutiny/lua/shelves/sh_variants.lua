-- oink.industries
-- lua source: addons/mutiny/lua/shelves/sh_variants.lua
EliteShelves.Variants = EliteShelves.Variants or {}

EliteShelves.Variants.Rarities = {
    {name = "Common", num = 1, color = Color(125, 125, 125)},
    {name = "Uncommon", num = 2, color = Color(46, 204, 113)},
    {name = "Rare", num = 3, color = Color(41, 128, 185)},
    {name = "Epic", num = 4, color = Color(142, 68, 173)},
    {name = "Legendary", num = 5, color = Color(251, 197, 49)},
}

EliteShelves.Variants.RarityByName = {}
for _, r in ipairs(EliteShelves.Variants.Rarities) do
    EliteShelves.Variants.RarityByName[r.name] = r
end

function EliteShelves.Variants.GenerateBoosts(rarityName)
    if not BoosterCards or not BoosterCards.RarityBoostLimits then return end
    local limits = BoosterCards.RarityBoostLimits[rarityName]
    if not limits then return end

    local boosts = {}
    for _, stat in ipairs({"rpm", "recoil", "accuracy", "damage", "mag"}) do
        local min, max = limits[stat].min, limits[stat].max
        boosts[stat] = math.Round(math.Rand(min, max), 2)
    end

    return boosts
end

EliteShelves.Variants.PristineBase = EliteShelves.Variants.PristineBase or {}
local pristine = EliteShelves.Variants.PristineBase

local function ensureVariantPristine(class, weapon)
    if pristine[class] then return pristine[class] end
    local source = weapons.Get(class)
    if not source or not source.Primary then
        if not IsValid(weapon) or not weapon.Primary then return nil end
        source = weapon
    end
    pristine[class] = {
        Damage         = source.Primary.Damage,
        Delay          = source.Primary.Delay,
        RPM            = source.Primary.RPM,
        Spread         = source.Primary.Spread,
        KickUp         = source.Primary.KickUp,
        KickDown       = source.Primary.KickDown,
        KickHorizontal = source.Primary.KickHorizontal,
        ClipSize       = source.Primary.ClipSize,
        DefaultClip    = source.Primary.DefaultClip,
    }
    return pristine[class]
end

function EliteShelves.Variants.ApplyBoosts(weapon, boosts)
    if not IsValid(weapon) or not weapon.Primary or not boosts then return end

    local base = ensureVariantPristine(weapon:GetClass(), weapon)
    if not base then return end

    if not weapon.BRS_PrimaryIsolated then
        weapon.Primary = table.Copy(weapon.Primary)
        weapon.BRS_PrimaryIsolated = true
    end

    if base.Damage then
        weapon.Primary.Damage = math.Round(base.Damage * (boosts.damage or 1))
    end
    if base.Delay and base.Delay > 0 then
        weapon.Primary.Delay = base.Delay / (boosts.rpm or 1)
    end
    if base.RPM then
        weapon.Primary.RPM = math.Round(base.RPM * (boosts.rpm or 1))
    end
    if base.Spread then
        weapon.Primary.Spread = base.Spread / (boosts.accuracy or 1)
    end
    if base.KickUp then
        weapon.Primary.KickUp = base.KickUp / (boosts.recoil or 1)
    end
    if base.KickDown then
        weapon.Primary.KickDown = base.KickDown / (boosts.recoil or 1)
    end
    if base.KickHorizontal then
        weapon.Primary.KickHorizontal = base.KickHorizontal / (boosts.recoil or 1)
    end
    if base.ClipSize then
        weapon.Primary.ClipSize = math.Round(base.ClipSize * (boosts.mag or 1))
    end
    if base.DefaultClip then
        weapon.Primary.DefaultClip = math.Round(base.DefaultClip * (boosts.mag or 1))
    end
    weapon:SetClip1(weapon.Primary.ClipSize or 0)
end

function EliteShelves.Variants.CanStore(class)
    if EliteShelves.Config.RestrictedVariants and EliteShelves.Config.RestrictedVariants[class] then return false end
    if XeninInventory and XeninInventory.Config and XeninInventory.Config.Blacklist[class] then return false end
    return true
end

EliteShelves.Variants.PriceMultiplierPerTier = 0.25

function EliteShelves.Variants.GetPriceMultiplier(rarityName)
    local info = EliteShelves.Variants.RarityByName[rarityName]
    if not info then return 1 end
    return 1 + (info.num * EliteShelves.Variants.PriceMultiplierPerTier)
end

EliteShelves.Variants.StatInfo = {
    damage = {label = "DAMAGE", color = Color(255, 0, 0)},
    rpm = {label = "RPM", color = Color(6, 204, 46)},
    accuracy = {label = "ACCURACY", color = Color(255, 0, 208)},
    mag = {label = "MAG SIZE", color = Color(0, 255, 251)},
    recoil = {label = "RECOIL", color = Color(255, 165, 0)},
}

EliteShelves.Variants.StatOrder = {"damage", "rpm", "accuracy", "mag", "recoil"}

