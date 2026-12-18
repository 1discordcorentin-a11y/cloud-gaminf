-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/giveaway/sh_config.lua
MutinyGiveaway = MutinyGiveaway or {}

MutinyGiveaway.Config = {
    Round = "hw26",
    Title = "Halloween Giveaway",
    StartTime = 1792602000,
    EndTime = 1793563200,
    PlaytimePool = 25,
    TopRows = 15,
    SheetURL = "https://cdn.mty.gg/giveaway/hw26f_%s.png",
    SheetFrames = 32,
    SheetCols = 8,
    SheetRows = 4,
    Egg = { key = "CASE_69879", name = "Spooky Pet Egg" },
    Ladder = {
        { rarity = "Mythical", money = 250000000, eggs = 5 },
        { rarity = "Glitched", money = 150000000, eggs = 3 },
        { rarity = "Legendary", money = 75000000, eggs = 2 },
    },
    Categories = {
        {
            id = "candy",
            name = "Candy",
            desc = "Most candy earned",
            how = "Every piece of candy you earn around the city counts. Trader refunds and gifted candy do not.",
            unit = "CANDY EARNED",
            icon = "mty_evt_star",
            places = { "1ST PLACE", "2ND PLACE", "3RD PLACE" },
            empty = "Earn candy around the city to get on the board.",
            pet = { species = "candygolem", name = "Candy Bucket Golem", items = { 620042, 620041, 620040 } },
        },
        {
            id = "ghosts",
            name = "Ghost Hunting",
            desc = "Most ghosts banished",
            how = "Every ghost you finish off counts as one. The three highest totals take the prizes.",
            unit = "GHOSTS BANISHED",
            icon = "mty_evt_lightning",
            places = { "1ST PLACE", "2ND PLACE", "3RD PLACE" },
            empty = "Banish a ghost to get on the board.",
            pet = { species = "bansheekitten", name = "Banshee Kitten", items = { 620084, 620083, 620082 } },
        },
        {
            id = "challenges",
            name = "Challenges",
            desc = "Most completions",
            how = "Every daily, weekly and monthly challenge you complete counts as one, Halloween challenges included.",
            unit = "COMPLETED",
            icon = "mty_evt_medal",
            places = { "1ST PLACE", "2ND PLACE", "3RD PLACE" },
            empty = "Complete a challenge to get on the board.",
            pet = { species = "nightmarepony", name = "Nightmare Pony", items = { 620049, 620048, 620047 } },
        },
        {
            id = "fish",
            name = "Fishing",
            desc = "Most fish caught",
            how = "Every fish you reel in counts as one, the Catch of the Day included.",
            unit = "FISH CAUGHT",
            icon = "mty_evt_fish",
            places = { "1ST PLACE", "2ND PLACE", "3RD PLACE" },
            empty = "Grab a rod and start fishing to get on the board.",
            pet = { species = "bonebowl", name = "Bone Bowl", items = { 620077, 620076, 620075 } },
        },
        {
            id = "wagered",
            name = "High Roller",
            desc = "Most money wagered",
            how = "Every dollar bet on the casino games counts. Coinflip, Russian Roulette, Jackpot and Credits bets do not.",
            unit = "WAGERED",
            icon = "mty_evt_dollar",
            places = { "1ST PLACE", "2ND PLACE", "3RD PLACE" },
            empty = "Place a bet in !gambling to get on the board.",
            pet = { species = "gargoyle", name = "Stone Gargoyle", items = { 620056, 620055, 620054 } },
        },
        {
            id = "playtime",
            name = "Playtime",
            desc = "Random pull, top 25",
            how = "The top 25 by time played enter the draw. Three winners are pulled at random, so rank 1 is not needed.",
            unit = "TIME PLAYED",
            icon = "mty_evt_clock",
            draw = "pool",
            places = { "FIRST PULL", "SECOND PULL", "THIRD PULL" },
            empty = "Play on the server to enter the draw.",
            pet = { species = "werewolfpup", name = "Werewolf Pup", items = { 620007, 620006, 620005 } },
        },
    },
    Prizes = {
        { reward = "Mythical Haunted Pet", bonus = "+ $250M", detail = "And 5 Spooky Pet Eggs", short = "Mythical pet + $250M" },
        { reward = "Glitched Haunted Pet", bonus = "+ $150M", detail = "And 3 Spooky Pet Eggs", short = "Glitched pet + $150M" },
        { reward = "Legendary Haunted Pet", bonus = "+ $75M", detail = "And 2 Spooky Pet Eggs", short = "Legendary pet + $75M" },
    },
}

function MutinyGiveaway.GetCategory(id)
    for _, cat in ipairs(MutinyGiveaway.Config.Categories) do
        if cat.id == id then return cat end
    end
end

function MutinyGiveaway.GetPrize(catId, pos)
    local cat = MutinyGiveaway.GetCategory(catId)
    local tier = MutinyGiveaway.Config.Ladder[pos]
    if not (cat and cat.pet and tier and cat.pet.items[pos]) then return end
    return {
        item = "ITEM_" .. cat.pet.items[pos],
        rarity = tier.rarity,
        name = cat.pet.name,
        money = tier.money or 0,
        eggs = tier.eggs or 0,
    }
end

