-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/pets/sh_growth.lua
PetGrowth = PetGrowth or {}

PetGrowth.ItemIDBase = 600001
PetGrowth.Species = { "anteater", "capybara", "meerkat", "monkey", "sloth", "swan", "tapir" }
PetGrowth.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical" }

PetGrowth.SpookyIDBase = 610001
PetGrowth.SpookySpecies = { "bat", "slime", "cauldron", "skeleton_raccoon", "ghost", "pumpkin", "blackwidow", "reaper", "blackcat", "eyebat", "dragon", "hauntedlantern", "mimicchest", "candycornimp", "coffincrawler", "voodoodoll", "soulwisp" }
PetGrowth.SpookyLadder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Glitched", "Mythical" }
PetGrowth.SpookyModelPath = "models/kaesar/pets/%s/%s.mdl"
PetGrowth.SpookyModels = {}
for _, species in ipairs({ "bat", "slime", "cauldron", "skeleton_raccoon", "ghost", "pumpkin", "blackwidow", "reaper", "blackcat", "eyebat", "dragon" }) do
    PetGrowth.SpookyModels[species] = string.format("models/kaesar/pets/halloween2026/%s/%s.mdl", species, species)
end
for _, species in ipairs({ "hauntedlantern", "mimicchest", "candycornimp", "coffincrawler", "voodoodoll", "soulwisp" }) do
    PetGrowth.SpookyModels[species] = string.format("models/kaesar/pets/halloween2026_r2/%s/%s.mdl", species, species)
end

function PetGrowth.GetSpookyModel(species)
    return PetGrowth.SpookyModels[species] or string.format(PetGrowth.SpookyModelPath, species, species)
end

PetGrowth.StartScale = 0.35
PetGrowth.GrownScale = 1.0
PetGrowth.SpeciesScale = { dragon = 0.75, blackcat = 0.75, eyebat = 0.75, blackwidow = 0.75, reaper = 0.75 }

PetGrowth.WaterLevel = 2

PetGrowth.BaselineFactor = 0.05

PetGrowth.RarityFactor = {
    Common    = 0.25,
    Uncommon  = 0.40,
    Rare      = 0.55,
    Epic      = 0.70,
    Legendary = 0.85,
    Glitched  = 0.925,
    Mythical  = 1.00,
}

PetGrowth.BuffTypes = {
    run   = { label = "Run Speed",       suffix = "%",  baseFull = 30 },
    jump  = { label = "Jump Power",      suffix = "%",  baseFull = 30 },
    regen = { label = "Health Regen",    suffix = "/s", baseFull = 5 },
    fall  = { label = "Fall Protection", suffix = "%",  baseFull = 80 },
    swim  = { label = "Swim Speed",      suffix = "%",  baseFull = 40 },
    sneak = { label = "Sneak Speed",     suffix = "%",  baseFull = 60 },
}

PetGrowth.Metrics = {
    jumps     = { label = "Jumps",           target = 6000 },
    distance  = { label = "Distance",        target = 24192000 },
    water     = { label = "Time in Water",   target = 86400 },
    still     = { label = "Time Still",      target = 172800 },
    grass     = { label = "Time on Grass",   target = 172800 },
    tank      = { label = "Damage Tanked",   target = 400000 },
    airtime   = { label = "Time Airborne",   target = 14400 },
    crawl     = { label = "Time Crawling",   target = 21600 },
    brew      = { label = "Brews",           target = 150 },
    scavenge  = { label = "Scrap Runs",      target = 120 },
    haunt     = { label = "Time Haunting",   target = 64800 },
    sun       = { label = "Time in the Sun", target = 86400 },
    lurk      = { label = "Time Lurking",    target = 18000 },
    souls     = { label = "Souls Reaped",    target = 150 },
    crossings = { label = "Paths Crossed",   target = 3000 },
    stare     = { label = "Time Staring",    target = 36000 },
    hoard     = { label = "Ore Hoarded",     target = 120000 },
}

PetGrowth.SpeciesData = {
    anteater         = { buffs = { "run", "sneak" },   metric = "grass" },
    capybara         = { buffs = { "swim", "sneak" },  metric = "still" },
    meerkat          = { buffs = { "run", "regen" },   metric = "distance" },
    monkey           = { buffs = { "jump", "fall" },   metric = "jumps" },
    sloth            = { buffs = { "regen", "fall" },  metric = "still" },
    swan             = { buffs = { "swim", "run" },    metric = "water" },
    tapir            = { buffs = { "swim", "regen" },  metric = "tank" },
    bat              = { buffs = { "jump", "fall" },   metric = "airtime" },
    slime            = { buffs = { "swim", "jump" },   metric = "crawl" },
    cauldron         = { buffs = { "regen", "sneak" }, metric = "brew" },
    skeleton_raccoon = { buffs = { "swim", "sneak" },  metric = "scavenge" },
    ghost            = { buffs = { "sneak", "fall" },  metric = "haunt" },
    pumpkin          = { buffs = { "swim", "regen" },  metric = "sun" },
    blackwidow       = { buffs = { "jump", "sneak" },  metric = "lurk" },
    reaper           = { buffs = { "run", "fall" },    metric = "souls" },
    blackcat         = { buffs = { "run", "sneak" },   metric = "crossings" },
    eyebat           = { buffs = { "run", "jump" },    metric = "stare" },
    dragon           = { buffs = { "jump", "regen" },  metric = "hoard" },
    hauntedlantern   = { buffs = { "regen", "sneak" }, metric = "haunt" },
    mimicchest       = { buffs = { "run", "regen" },   metric = "scavenge" },
    candycornimp     = { buffs = { "jump", "run" },    metric = "jumps" },
    coffincrawler    = { buffs = { "run", "fall" },    metric = "distance" },
    voodoodoll       = { buffs = { "regen", "fall" },  metric = "tank" },
    soulwisp         = { buffs = { "jump", "fall" },   metric = "airtime" },
}

PetGrowth.SpeciesDisplay = {
    skeleton_raccoon = "Skeleton Raccoon",
    blackwidow       = "Black Widow",
    blackcat         = "Black Cat",
    eyebat           = "Eye Bat",
    hauntedlantern   = "Haunted Lantern",
    mimicchest       = "Mimic Chest",
    candycornimp     = "Candy Corn Imp",
    coffincrawler    = "Coffin Crawler",
    voodoodoll       = "Voodoo Doll",
    soulwisp         = "Soul Wisp",
}

PetGrowth.ByBase = {}
local function AddBlock(base, species, ladder)
    for s = 1, #species do
        for r = 1, #ladder do
            PetGrowth.ByBase[base + (s - 1) * #ladder + (r - 1)] = { species = species[s], rarity = ladder[r] }
        end
    end
end
AddBlock(PetGrowth.ItemIDBase, PetGrowth.Species, PetGrowth.RarityOrder)
AddBlock(PetGrowth.SpookyIDBase, PetGrowth.SpookySpecies, PetGrowth.SpookyLadder)

PetGrowth.GlitchedIDBase = 600043
for s = 1, #PetGrowth.Species do
    PetGrowth.ByBase[PetGrowth.GlitchedIDBase + (s - 1)] = { species = PetGrowth.Species[s], rarity = "Glitched" }
end

PetGrowth.RarityColorFallback = {
    Common    = Color(176, 195, 217),
    Uncommon  = Color(94, 152, 217),
    Rare      = Color(75, 105, 255),
    Epic      = Color(136, 71, 255),
    Legendary = Color(211, 44, 230),
    Glitched  = Color(0, 230, 200),
    Mythical  = Color(238, 0, 255),
}

local rarityColorCache = {}
local rarityConfig
function PetGrowth.GetRarityColor(rarity)
    local config = BS_ConfigCopyTable or (BRICKS_SERVER and BRICKS_SERVER.CONFIG)
    local rarities = config and config.GENERAL and config.GENERAL.Rarities
    if rarityConfig ~= rarities then
        rarityColorCache = {}
        rarityConfig = rarities
    end

    local cached = rarityColorCache[rarity]
    if cached then return cached end
    if rarities and BRICKS_SERVER and BRICKS_SERVER.Func and BRICKS_SERVER.Func.GetRarityInfo and BRICKS_SERVER.Func.GetRarityColor then
        local info = BRICKS_SERVER.Func.GetRarityInfo(rarity)
        if info and info[1] == rarity then
            local col = BRICKS_SERVER.Func.GetRarityColor(info)
            if col then
                if info[2] ~= "Rainbow" then rarityColorCache[rarity] = col end
                return col
            end
        end
    end
    return PetGrowth.RarityColorFallback[rarity] or color_white
end

function PetGrowth.GetInfoFromKey(key)
    if not isstring(key) or string.sub(key, 1, 4) ~= "PET_" then return nil end
    local baseId = tonumber(string.match(key, "%d+"))
    if not baseId then return nil end
    return PetGrowth.ByBase[baseId], baseId
end

function PetGrowth.GetDisplayName(species)
    local name = PetGrowth.SpeciesDisplay[species]
    if name then return name end
    species = species or "Pet"
    return string.upper(string.sub(species, 1, 1)) .. string.sub(species, 2)
end

function PetGrowth.GetGrownScale(species)
    return PetGrowth.SpeciesScale[species] or PetGrowth.GrownScale
end

function PetGrowth.GetStartScale(species)
    return PetGrowth.StartScale * PetGrowth.GetGrownScale(species)
end

function PetGrowth.ScaleToProgress(species, scale)
    local s0 = PetGrowth.GetStartScale(species)
    local span = PetGrowth.GetGrownScale(species) - s0
    if span <= 0 then return 0 end
    return math.Clamp(((scale or s0) - s0) / span, 0, 1)
end

function PetGrowth.ComputeBuff(buffType, rarity, p)
    local def = PetGrowth.BuffTypes[buffType]
    if not def then return 0 end
    local full = def.baseFull * (PetGrowth.RarityFactor[rarity] or 0.25)
    local base = def.baseFull * PetGrowth.BaselineFactor
    return base + (full - base) * math.Clamp(p or 0, 0, 1)
end

function PetGrowth.GetMetricForSpecies(species)
    local data = PetGrowth.SpeciesData[species]
    return data and data.metric or "distance"
end

function PetGrowth.GetTargetForSpecies(species)
    local m = PetGrowth.Metrics[PetGrowth.GetMetricForSpecies(species)]
    return m and m.target or 145152000
end

function PetGrowth.AmountToProgress(species, amount)
    local target = PetGrowth.GetTargetForSpecies(species)
    if target <= 0 then return 0 end
    return math.Clamp((amount or 0) / target, 0, 1)
end

function PetGrowth.GetStage(p)
    p = p or 0
    if p >= 1 then return "" end
    if p >= 2 / 3 then return "Adult" end
    if p >= 1 / 3 then return "Junior" end
    return "Baby"
end

function PetGrowth.FormatBuff(buffType, value)
    local def = PetGrowth.BuffTypes[buffType]
    if not def then return "" end
    return "+" .. math.Round(value) .. def.suffix
end

hook.Add("Move", "PetGrowth_Swim", function(ply, mv)
    if ply:WaterLevel() < (PetGrowth.WaterLevel or 2) then return end
    local m = ply:GetNWFloat("PG_Swim", 1)
    if m <= 1 then return end
    mv:SetMaxSpeed(mv:GetMaxSpeed() * m)
    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * m)
end)

