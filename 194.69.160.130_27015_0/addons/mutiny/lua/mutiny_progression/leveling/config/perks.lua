-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/config/perks.lua

local PC = {}

local colors = {
    Survival = Color(231, 76, 60),
    Combat = Color(52, 152, 219),
    Money = Color(46, 204, 113),
    Progress = Color(155, 89, 182),
    Signature = Color(241, 196, 15),
    Legacy = Color(230, 126, 34)
}

local function fmt(pattern, value)
    return function(rank)
        return string.format(pattern, string.format("%g", rank * value))
    end
end

local function Ranked(category, id, name, icon, max, value, unlock, step, pattern, effect)
    return {
        ID = id,
        Name = name,
        Icon = icon,
        MaxLevel = max,
        ValuePerLevel = value,
        Category = category,
        Color = colors[category],
        Unlock = unlock,
        Step = step,
        Effect = effect or fmt(pattern, value)
    }
end

local function Pick(kind, tier, level, cost, id, name, icon, value, description)
    return {
        ID = id,
        Name = name,
        Description = description,
        Icon = icon,
        MaxLevel = 1,
        ValuePerLevel = value,
        Category = kind == "signature" and "Signature" or "Legacy",
        Color = kind == "signature" and colors.Signature or colors.Legacy,
        Kind = kind,
        Tier = tier,
        Unlock = level,
        Step = 1,
        Cost = cost
    }
end

PC.Categories = { "Survival", "Combat", "Money", "Progress" }

PC.SignatureTiers = {
    { tier = 1, level = 10, name = "Instinct", cost = 10000000 },
    { tier = 2, level = 20, name = "Hustle", cost = 25000000 },
    { tier = 3, level = 30, name = "Killer", cost = 50000000 },
    { tier = 4, level = 40, name = "Survivor", cost = 100000000 },
    { tier = 5, level = 50, name = "Legend", cost = 200000000 },
}

PC.LegacyTiers = {
    { tier = 1, name = "Prestige I" },
    { tier = 2, name = "Prestige II" },
    { tier = 3, name = "Prestige III" },
    { tier = 4, name = "Prestige IV" },
}

local function Sig(tier, id, name, icon, value, description)
    local t = PC.SignatureTiers[tier]
    return Pick("signature", tier, t.level, t.cost, id, name, icon, value, description)
end

local function Leg(tier, id, name, icon, value, description)
    return Pick("legacy", tier, 1, 0, id, name, icon, value, description)
end

PC.Perks = {
    Ranked("Survival", "health_regen", "Health Regeneration", "2MWcGyj", 10, 0.2, 1, 3, "%s%% health per second out of combat"),
    Ranked("Survival", "armor_regen", "Armor Regeneration", "3ESh9xT", 10, 0.2, 1, 3, "%s%% armor per second out of combat"),
    Ranked("Survival", "vitality", "Vitality", "mty_perk_vitality", 10, 1, 5, 5, "+%s max health"),
    Ranked("Survival", "armor_plating", "Armor Plating", "mty_perk_plating", 10, 1, 5, 5, "+%s armor on spawn"),
    Ranked("Survival", "bullet_resist", "Bullet Resistance", "h8j5KCE", 10, 0.5, 5, 5, "-%s%% bullet damage"),
    Ranked("Survival", "explosive_resist", "Blast Resistance", "EyUKP6K", 10, 3, 5, 4, "-%s%% explosive and fire damage"),
    Ranked("Survival", "quick_recovery", "Quick Recovery", "mty_perk_recovery", 5, 0.4, 8, 6, "Regen starts %ss sooner"),
    Ranked("Survival", "fall_damage", "Fall Damage Resistance", "izfQvYD", 5, 13, 1, 2, "-%s%% fall damage"),

    Ranked("Combat", "damage_boost", "Damage Boost", "2DYI7d4", 10, 0.5, 5, 5, "+%s%% weapon damage"),
    Ranked("Combat", "lifesteal", "Lifesteal", "44On3Pv", 10, 1.5, 10, 4, nil, function(rank)
        return "Heal " .. string.format("%g", rank * 1.5) .. "% of damage dealt, up to " .. rank * 2 .. " health a second"
    end),
    Ranked("Combat", "adrenaline", "Adrenaline", "mty_perk_adrenaline", 5, 5, 12, 7, "+%s health per kill"),
    Ranked("Combat", "headhunter", "Headhunter", "mty_perk_headhunter", 5, 3, 15, 7, "+%s%% headshot damage"),
    Ranked("Combat", "ammo_save", "Ammo Conservation", "waCORrF", 10, 2, 3, 4, "%s%% chance to save a bullet"),

    Ranked("Money", "street_smart", "Street Smart", "mty_perk_streetsmart", 10, 1.5, 10, 4, "+%s%% cash from drug, organ, legal and fishing sales"),
    Ranked("Money", "salary_boost", "Salary Boost", "TW7h0Np", 5, 5, 5, 5, nil, function(rank)
        return "+" .. rank * 5 .. "% and +$" .. string.Comma(rank * 1000) .. " per paycheck"
    end),
    Ranked("Money", "lockpick_master", "Lockpick Master", "jWIHqA4", 10, 6, 5, 4, "Lockpicks take %s%% less time"),

    Ranked("Progress", "xp_boost", "XP Boost", "MRecmnl", 15, 3, 1, 3, "+%s%% XP"),

    Sig(1, "scavenger", "Scavenger", "mty_pick_scavenger", 50, "Kills refill half your magazine"),
    Sig(1, "hot_streak", "Hot Streak", "mty_pick_hot_streak", 15, "+15% damage for 20s after a kill"),
    Sig(1, "thick_skull", "Thick Skull", "mty_pick_thick_skull", 10, "Headshots deal 10% less to you"),

    Sig(2, "fence", "Fence", "mty_pick_fence", 10, "+10% cash from drug and organ sales"),
    Sig(2, "foreman", "Foreman", "mty_pick_foreman", 10, "+10% cash from legal sales and fishing"),
    Sig(2, "launderer", "Launderer", "mty_pick_launderer", 10, "+10% cash from money washing"),

    Sig(3, "executioner", "Executioner", "mty_pick_executioner", 20, "+20% damage to targets under 50% health"),
    Sig(3, "berserker", "Berserker", "mty_pick_berserker", 20, "+20% damage while you are under 50% health"),
    Sig(3, "ambusher", "Ambusher", "mty_pick_ambusher", 6, "+6% damage for 2s on an unhurt target"),

    Sig(4, "last_stand", "Last Stand", "mty_pick_last_stand", 1800, "Survive a killing shot from a player at 25 health, every 30 minutes"),
    Sig(4, "juggernaut", "Juggernaut", "mty_pick_juggernaut", 12, "+12 armor on spawn"),
    Sig(4, "field_medic", "Field Medic", "mty_pick_field_medic", 4, "Regen keeps going when you get hit, four times as fast (needs Health or Armor Regen)"),

    Sig(5, "warlord", "Warlord", "mty_pick_warlord", 4, "+4% damage and -4% bullet damage"),
    Sig(5, "tycoon", "Tycoon", "mty_pick_tycoon", 15, "+15% cash from drug, organ, legal, fishing and washing sales"),
    Sig(5, "immortal", "Immortal", "mty_pick_immortal", 20, "+20 max health and 25% faster Health and Armor Regen"),

    Leg(1, "old_guard", "Old Guard", "mty_pick_old_guard", 10, "+10 max health"),
    Leg(1, "war_chest", "War Chest", "mty_pick_war_chest", 10, "+10% cash from drug, organ, legal, fishing and washing sales"),
    Leg(1, "quick_study", "Quick Study", "mty_pick_quick_study", 25, "+25% XP"),

    Leg(2, "sharpened", "Sharpened", "mty_pick_sharpened", 5, "+5% damage"),
    Leg(2, "hardened", "Hardened", "mty_pick_hardened", 5, "-5% bullet damage"),
    Leg(2, "kingpin", "Kingpin", "mty_pick_kingpin", 2000000, "Perk sale bonus cap raised by $2M an hour"),

    Leg(3, "phoenix", "Phoenix", "mty_pick_phoenix", 2700, "Cheat death against a player every 45 min. Every 20 min with Last Stand"),
    Leg(3, "deep_reserves", "Deep Reserves", "mty_pick_deep_reserves", 15, "+15 armor on spawn"),
    Leg(3, "relentless", "Relentless", "mty_pick_relentless", 100, "Regen is twice as fast (needs Health or Armor Regen)"),

    Leg(4, "apex", "Apex", "mty_pick_apex", 5, "+5% damage"),
    Leg(4, "bastion", "Bastion", "mty_pick_bastion", 5, "-5% damage from all sources"),
    Leg(4, "magnate", "Magnate", "mty_pick_magnate", 15, "+15% cash from drug, organ, legal, fishing and washing sales"),
}

Leveling.PerkConfig = PC

