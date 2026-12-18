-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_config.lua
MutinyXmas = MutinyXmas or {}

local X = MutinyXmas

X.Config = {}
local C = X.Config

C.Season = {
    Year = 2026,
    LastDay = 31,
    CountdownFrom = 1795478400,
    ThemeFrom = 1795478400,
}

C.Currency = {
    Single = "Snowflake",
    Plural = "Snowflakes",
}

C.Colors = {
    Red = Color(201, 55, 76),
    RedText = Color(232, 92, 110),
    Green = Color(62, 158, 106),
    Frost = Color(191, 227, 255),
    Gold = Color(230, 194, 122),
    GiantArmour = Color(127, 168, 216),
    GiantThaw = Color(255, 138, 61),
    Snow = Color(238, 243, 247),
    Muted = Color(166, 171, 176),
}

local function Flakes(n) return { kind = "currency", amount = n } end
local function Bag(n) return { kind = "case", id = 805000, amount = n, name = "Christmas Accessory Bag" } end
local function Festive(n) return { kind = "case", id = 7503, amount = n, name = "Festive Case" } end
local function Egg() return { kind = "case", id = 69881, amount = 1, name = "Christmas Pet Egg", tier = "mythical" } end
local function Wrapped(n) return { kind = "wrapped", amount = n, name = n .. " Wrapped Gifts to send" } end

C.Rewards = { Flakes = Flakes, Bag = Bag, Festive = Festive, Egg = Egg }

C.Ledger = {
    CapWindow = 3600,
    Multiplier = 1,
    PlaytimeInterval = 1800,
    ActiveWindow = 120,
    Passive = { playtime = true, printer = true, printer_bank = true, crypto = true, levelup = true },

    Sources = {
        playtime = { label = "Time on the Server", unit = 1, rate = 12, maxAward = 12, hourly = 24, storm = true },

        present = { label = "Present", unit = 200, rate = 1, minUnits = 600, maxAward = 10, hourly = 60, storm = true },
        present_gold = { label = "Gold Present", unit = 50, rate = 1, minUnits = 600, maxAward = 40, hourly = 60, storm = true },
        giant = { label = "Frost Giant", unit = 1, rate = 1, maxAward = 700, hourly = 1400 },
        giant_top = { label = "Frost Giant top damage", unit = 1, rate = 1, maxAward = 100, hourly = 100 },
        minion = { label = "Snow Minion", unit = 1, rate = 3, maxAward = 3, hourly = 30, storm = true },
        fishxmas = { label = "Winter Catch", unit = 1, rate = 1, maxAward = 10, hourly = 20 },
        snowball = { label = "Snowball Hit", unit = 1, rate = 1, maxAward = 1, hourly = 20 },
        brawl = { label = "Snowball Brawl", unit = 1, rate = 2, maxAward = 2, hourly = 60 },

        bank_vault = { label = "Bank Vault", unit = 1, rate = 60, maxAward = 60, hourly = 180 },
        bank_vault_crew = { label = "Bank Raid", unit = 1, rate = 25, maxAward = 25, hourly = 75 },
        mayor_vault = { label = "Mayor Vault", unit = 1, rate = 45, maxAward = 45, hourly = 135 },
        hitman = { label = "Hit Contract", unit = 1, rate = 10, maxAward = 10, hourly = 60 },
        money_clean = { label = "Money Wash", unit = 100000, rate = 1, minUnits = 50000, maxAward = 20, hourly = 60 },
        care_package = { label = "Care Package", unit = 1, rate = 8, maxAward = 8, cooldown = 60, hourly = 40 },
        backrooms = { label = "Backrooms Escape", unit = 1, rate = 75, maxAward = 75, hourly = 150 },
        arrest = { label = "Wanted Arrest", unit = 1, rate = 4, maxAward = 4, hourly = 30 },
        arena = { label = "Arena Win", unit = 1, rate = 8, maxAward = 8, cooldown = 300, hourly = 32 },
        comp_win = { label = "Battles Win", unit = 1, rate = 40, maxAward = 40, hourly = 80 },
        comp_loss = { label = "Battles Match", unit = 1, rate = 15, maxAward = 15, hourly = 30 },
        nuke_defuse = { label = "Device Defusal", unit = 1, rate = 25, minUnits = 0.01, maxAward = 25, hourly = 50 },
        coup_attack = { label = "Mayor Coup", unit = 1, rate = 30, maxAward = 30, hourly = 60 },
        coup_defend = { label = "Coup Defence", unit = 1, rate = 15, maxAward = 15, hourly = 45 },
        levelup = { label = "Level Up", unit = 1, rate = 12, maxAward = 60, hourly = 60 },

        weed = { label = "Weed Sale", unit = 5000, rate = 2, minUnits = 500, maxAward = 40, hourly = 80 },
        meth = { label = "Meth Sale", unit = 25000, rate = 1, minUnits = 5000, maxAward = 40, hourly = 80 },
        cocaine = { label = "Cocaine Sale", unit = 1, rate = 2, maxAward = 12, hourly = 80 },
        moonshine = { label = "Moonshine Sale", unit = 1, rate = 2, maxAward = 40, hourly = 80 },
        lean = { label = "Lean Sale", unit = 3, rate = 1, maxAward = 25, hourly = 60 },
        pills = { label = "Pill Sale", unit = 1, rate = 4, maxAward = 30, hourly = 80 },
        cigarettes = { label = "Cigarette Run", unit = 8, rate = 1, maxAward = 30, hourly = 80 },
        fireworks = { label = "Firework Sale", unit = 1, rate = 1, maxAward = 40, hourly = 80 },
        wine = { label = "Wine Sale", unit = 8000, rate = 1, minUnits = 1750, maxAward = 30, hourly = 60 },
        printer = { label = "Printer Rack", unit = 100000, rate = 1, minUnits = 20000, maxAward = 60, hourly = 60 },
        printer_bank = { label = "Bank Printers", unit = 200000, rate = 1, minUnits = 20000, maxAward = 30, hourly = 30 },
        crypto = { label = "Crypto Wallet", unit = 100000, rate = 1, minUnits = 20000, maxAward = 30, hourly = 60 },
        mining = { label = "Mineral Sale", unit = 25, rate = 1, maxAward = 40, hourly = 80 },
        oil = { label = "Fuel Sale", unit = 8, rate = 1, maxAward = 30, hourly = 80 },
        trash = { label = "Scrap Sale", unit = 25000, rate = 1, minUnits = 2500, maxAward = 25, hourly = 60 },
        gold = { label = "Gold Sale", unit = 15000, rate = 1, minUnits = 1000, maxAward = 30, hourly = 60 },
        pizza = { label = "Pizza Sale", unit = 1, rate = 1, maxAward = 4, hourly = 30 },
        smoothie = { label = "Smoothie Sale", unit = 1, rate = 1, maxAward = 4, hourly = 30 },
        fishing = { label = "Catch", unit = 2, rate = 1, maxAward = 3, hourly = 60, storm = true },
        cityworker = { label = "Town Job", unit = 1, rate = 3, maxAward = 6, hourly = 75 },
        craft = { label = "Crafting", unit = 1, rate = 2, maxAward = 6, hourly = 60 },

        unbox_Rare = { label = "Rare Unbox", unit = 1, rate = 1, maxAward = 100, hourly = 40 },
        unbox_Epic = { label = "Epic Unbox", unit = 1, rate = 3, maxAward = 100, hourly = 60 },
        unbox_Legendary = { label = "Legendary Unbox", unit = 1, rate = 8, maxAward = 100, hourly = 80 },
        unbox_Glitched = { label = "Glitched Unbox", unit = 1, rate = 15, maxAward = 100, hourly = 100 },
        unbox_Mythical = { label = "Mythical Unbox", unit = 1, rate = 25, maxAward = 120, hourly = 120 },
        unbox_Ethereal = { label = "Ethereal Unbox", unit = 1, rate = 20, maxAward = 120, hourly = 120 },
        unbox_Festive = { label = "Festive Unbox", unit = 1, rate = 6, maxAward = 120, hourly = 60 },
    },
}

C.Tasks = {
    earn = { text = "Earn %s Snowflakes today" },
    play = { text = "Play for %s minutes today" },
    fish = { text = "Catch %s fish" },
    fishxmas = { text = "Catch %s winter fish" },
    unbox = { text = "Open %s cases" },
    present = { text = "Deliver %s presents" },
    present_gold = { text = "Deliver %s gold present" },
    giant = { text = "Deal %s damage to the Frost Giant" },
    minion = { text = "Melt %s snow minions" },
    snowball = { text = "Hit %s players with snowballs" },
    brawl = { text = "Land %s hits in a Snowball Brawl" },
    storm = { text = "Spend %s minutes outside in a Whiteout" },
    santa = { text = "Send %s Secret Santa gift" },
}

local function Job(kind, goal, weekend)
    return { type = kind, goal = goal, rewards = weekend and { Flakes(60), Bag(1) } or { Flakes(40) } }
end

C.Advent = {
    MinPlaySeconds = 7200,
    MinTotalHours = 5,
    LastDay = 31,
    LatePerDay = 2,
    LateSkip = { [7503] = true },
    SnowDays = 2,
    DrawSlots = {1,2,3,4,5,6,2,3,4,7,8,5,9,2,10,13,7,3,11,12,4,13,16,17},
    Draws = {
        { gift = { Festive(1), Bag(1), Flakes(100) } },
        { gift = { Bag(1), Flakes(75) } },
        { gift = { {kind="scrap", amount=2, name="2 Scrap"}, Flakes(80) } },
        { gift = { Bag(2), Flakes(100) } },
        { gift = { Wrapped(1), Flakes(125) } },
        { gift = { Festive(1), Bag(1), Flakes(450) }, alternative=14, oneIn=6 },
        { gift = { {kind="boost", mul=1.5, seconds=1200, name="20 minutes of +50% Snowflakes"}, Flakes(75) } },
        { gift = { {kind="toy", id="snowballs", name="Snowball Satchel"}, Flakes(75) } },
        { gift = { {kind="snowday", name="Postmaster's Stamp (+1 snow day)", tier="epic"}, Flakes(75) } },
        { gift = { {kind="item", key="ITEM_805016", name="Santa Hat"}, Flakes(75) }, alternative=15, oneIn=2 },
        { gift = { {kind="scrap", amount=4, name="4 Scrap"}, Flakes(75) } },
        { gift = { {kind="boost", mul=2, seconds=600, name="10 minutes of double Snowflakes"}, Flakes(75) } },
        { gift = { Flakes(100) } },
        { gift = { Festive(4), Bag(1), Flakes(450) } },
        { gift = { {kind="item", key="ITEM_805017", name="Snowboard Goggles"}, Flakes(75) } },
        { gift = { Bag(1), Flakes(115) } },
        { gift = { Festive(1), Bag(1), Flakes(170) } },
    },
    RareFinds = {
        { weight = 15, reward = { kind = "jobcredits", amount = 5, name = "5 custom-job credits", tier = "mythical" } },
        { weight = 2, reward = { kind = "item", key = "ITEM_806150", name = "Snowglobe Launcher", tier = "mythical" } },
        { weight = 1200, reward = { kind = "toy", id = "courierbell", name = "Courier's Sleigh Bell", tier = "legendary" } },
        { weight = 2, reward = { kind = "item", key = "ITEM_806151", name = "Tinsel Winch", tier = "mythical" } },
        { weight = 2, reward = { kind = "item", key = "ITEM_806152", name = "Hearthfire Lantern", tier = "mythical" } },
    },

    Santa = {
        MinReceiverSeconds = 900,
        MaxReceivedPerDay = 3,
        SenderRewards = { Flakes(50) },
        ReceiverRewards = { Festive(1) },
    },

    RibbonGifts = {
        { need = 6, rewards = { Bag(2), Flakes(100) } },
        { need = 12, rewards = { Festive(1), Flakes(250) } },
        { need = 15, rewards = { Festive(1), Flakes(200) } },
        { need = 18, rewards = { Flakes(750), Bag(1) } },
    },

    Hours = {
        { hours = 10, rewards = { Bag(2) } },
        { hours = 25, rewards = { Festive(1), Flakes(150) } },
        { hours = 50, rewards = { Festive(2), Flakes(150) } },
        { hours = 100, rewards = { Festive(3), Bag(5), Flakes(500) } },
    },

    Finale = {
        Tiers = {
            {
                min = 0,
                name = "Christmas Sack",
                sacks = {
                    { name = "the Festive Sack", rewards = { Festive(1), Flakes(150) } },
                    { name = "the Wardrobe Sack", rewards = { Bag(3), Flakes(100) } },
                    { name = "the Snowflake Sack", rewards = { Flakes(400) } },
                },
            },
            {
                min = 12,
                name = "Silver Sack",
                sacks = {
                    { name = "the Festive Sack", rewards = { Festive(2), Flakes(300) } },
                    { name = "the Wardrobe Sack", rewards = { Bag(5), Flakes(200) } },
                    { name = "the Silver Bells Sack", rewards = { Festive(1), Flakes(200), Bag(1) } },
                },
            },
            {
                min = 18,
                hours = 25,
                name = "Gold Sack",
                sacks = {
                    { name = "the Christmas Pet Egg", rewards = { Egg() } },
                    { name = "the Festive Sack", rewards = { Festive(4), Flakes(500) } },
                    { name = "the Nice List Sack", rewards = { Bag(8), Flakes(500) } },
                },
            },
        },
    },

    Doors = {
        { size = "S", gift = { Festive(1), Bag(1), Flakes(100) }, job = Job("play", 30) },
        { size = "S", gift = { Bag(1), Flakes(80) }, job = Job("present", 3) },
        { size = "S", gift = { Festive(1), Flakes(60) }, job = Job("earn", 100) },
        { size = "S", gift = { Bag(2), Flakes(60) }, job = Job("fish", 15) },
        { size = "M", gift = { Festive(1), Bag(2), Flakes(100) }, job = Job("snowball", 10, true) },
        { size = "L", gift = { Festive(2), Flakes(150) }, community = { Bag(2), Flakes(150) }, job = Job("present", 5, true) },
        { size = "S", gift = { Bag(1), Flakes(80) }, job = Job("unbox", 5) },
        { size = "S", gift = { Festive(1), Flakes(60) }, job = Job("earn", 150) },
        { size = "S", gift = { Bag(2), Flakes(60) }, job = Job("storm", 15) },
        { size = "S", gift = { Festive(1), Flakes(60) }, job = Job("fishxmas", 5) },
        { size = "S", gift = { Bag(1), Flakes(100) }, job = Job("present", 6) },
        { size = "M", gift = { Festive(1), Bag(2), Flakes(120) }, job = Job("brawl", 5, true) },
        { size = "L", gift = { Festive(2), Flakes(175) }, community = { Bag(2), Flakes(175) }, job = Job("earn", 200, true) },
        { size = "S", gift = { Bag(2), Flakes(60) }, job = Job("play", 60) },
        { size = "S", gift = { Festive(1), Flakes(80) }, job = Job("fish", 25) },
        { size = "SANTA", gift = { Wrapped(2), Flakes(100) }, job = Job("santa", 1) },
        { size = "S", gift = { Bag(2), Flakes(80) }, job = Job("minion", 10) },
        { size = "S", gift = { Festive(1), Flakes(100) }, job = Job("present", 8) },
        { size = "M", gift = { Festive(1), Bag(3), Flakes(150) }, job = Job("snowball", 20, true) },
        { size = "L", gift = { Festive(2), Bag(1), Flakes(200) }, community = { Festive(1), Flakes(200) }, job = Job("storm", 20, true) },
        { size = "S", gift = { Bag(2), Flakes(80) }, job = Job("unbox", 10) },
        { size = "S", gift = { Festive(1), Flakes(100) }, job = Job("fishxmas", 8) },
        { size = "S", gift = { Bag(2), Flakes(120) }, job = Job("earn", 250) },
        { size = "XL", gift = { Festive(2), Bag(3), Flakes(300) }, job = Job("present", 10) },
    },
}

C.Trader = {
    Name = "Mr. Frosty",
    Model = "models/zerochain/props_christmas/zpn_shopnpc_snow.mdl",
    FallbackModel = "models/Humans/Group03/male_07.mdl",
    Idle = "idle",
    AnchorClasses = { "scrap_npc" },
    AnchorOffsets = {
        Vector(0, 120, 0),
        Vector(0, -120, 0),
        Vector(-90, 120, 0),
        Vector(-90, -120, 0),
        Vector(0, 200, 0),
        Vector(0, -200, 0),
    },
    UseDistance = 220,
    MaxQuantity = 10,

    Items = {
        { case = 805000, name = "Christmas Accessory Bag", price = 100, blurb = "One random Christmas accessory." },
        { case = 7503, name = "Festive Case", price = 400, blurb = "Open in Unbox to roll from the Festive collection." },
        { case = 69881, name = "Christmas Pet Egg", price = 10000, nodeal = true, blurb = "Hatches a Christmas pet with an ability it keeps all year." },
        { key = "ITEM_805010", name = "Workshop Watch Cap", price = 650, nodeal = true, blurb = "A winter watch cap for the head slot." },
        { key = "ITEM_805011", name = "Pine Needle Kerchief", price = 650, nodeal = true, blurb = "A kerchief worn around the neck." },
        { key = "ITEM_805015", name = "Penguin Daypack", price = 2500, nodeal = true, blurb = "A penguin pack for the back slot." },
        { key = "ITEM_805019", name = "Winter Field Camera", price = 5000, nodeal = true, blurb = "A field camera worn on its strap." },
        { key = "ITEM_805006", name = "Snowline Earmuffs", price = 8500, nodeal = true, blurb = "A pair of alpine earmuffs for the head slot." },
        { wrapped = true, name = "Secret Santa Parcel", price = 500, nodeal = true, model = "models/zerochain/props_christmas/zpn_present03.mdl", tint = Color(206,80,78), blurb = "Send through Advent. Another player gets a Festive Case and you earn 50 Snowflakes." },
    },

    Deal = { Discount = 0.25, Tag = "Today's deal" },

    Mystery = {
        name = "Mystery Present",
        blurb = "Mostly Snowflakes, sometimes a case, and once in a long while a Christmas Pet Egg.",
        price = 50,
        model = "models/zerochain/props_christmas/zpn_present01.mdl",
        tint = Color(191, 76, 104),
        prizes = {
            { weight = 8800, currency = { 15, 55 } },
            { weight = 1000, reward = Bag(1) },
            { weight = 190, reward = Festive(1) },
            { weight = 4, reward = Egg(), jackpot = true },
        },
    },

    Exchange = {
        enabled = true,
        name = "Snowflake Exchange",
        blurb = "Buy Snowflakes with money, up to 1,500 a day.",
        rate = 75000,
        unit = 100,
        max = 5,
        daily = 1500,
    },

    Toys = {
        { id = "snowballs", name = "Snowball Satchel", price = 250, cooldown = 120, blurb = "Ten snowballs. Free refills at Frosty's.", model = "models/zerochain/props_christmas/zpn_present02.mdl", tint = Color(76, 122, 191), give = function(ply) return MutinyXmas.GiveSnowballs(ply, 10) end },
        { id = "pocket_tree", name = "Pocket Tree Kit", price = 180, class = "weapon_mutiny_xmas_pocket_tree", blurb = "Plant a fir. Passersby can switch its lights.", model = "models/zerochain/props_christmas/zpn_tree_small.mdl", tint = Color(94, 158, 113) },
        { id = "cracker", name = "Christmas Cracker", price = 75, class = "weapon_mutiny_xmas_cracker", blurb = "Offer one end to a friend and pull.", model = "models/zerochain/props_crackermaker/zcm_paper_cyl.mdl", workshopModel = "models/mutiny/christmas/trader/christmas_cracker.mdl", tint = Color(190, 84, 77) },
    },
}

C.Tree = {
    Model = "models/zerochain/props_christmas/zpn_tree_large.mdl",
    FallbackModel = "models/zerochain/props_christmas/zpn_tree.mdl",
    AnchorClasses = { "scrap_npc" },
    Tiers = {
        { goal = 600000, name = "First lights", boost = { mul = 1.5, seconds = 3600 } },
        { goal = 1300000, name = "Garlands", boost = { mul = 1.5, seconds = 3600 } },
        { goal = 2200000, name = "Baubles", boost = { mul = 1.5, seconds = 3600 } },
        { goal = 3100000, name = "Silver star", boost = { mul = 1.5, seconds = 5400 } },
        { goal = 4000000, name = "The tree is lit", boost = { mul = 1.5, seconds = 7200 }, rain = { Festive(1) } },
    },
    Weeks = {
        { from = 1, to = 5, sunday = 6, goal = 700000 },
        { from = 7, to = 12, sunday = 13, goal = 800000 },
        { from = 14, to = 19, sunday = 20, goal = 800000 },
    },
}

C.Board = {
    Weeks = {
        { from = 1, to = 7 },
        { from = 8, to = 14 },
        { from = 15, to = 21 },
        { from = 22, to = 28 },
    },
    Size = 10,
    WeeklyPrize = {
        { kind = "item", key = "ITEM_806150", name = "Snowglobe Launcher" },
        { kind = "item", key = "ITEM_806151", name = "Tinsel Winch" },
        { kind = "item", key = "ITEM_806152", name = "Hearthfire Lantern" },
        { kind = "item", key = "ITEM_630063", name = "Mythical Snowshoe Hare" },
    },
    Rewards = {
        [1] = { Egg(), Festive(6), Flakes(1500) },
        [2] = { Egg(), Festive(4), Flakes(800) },
        [3] = { Festive(4), Bag(2), Flakes(650) },
        [4] = { Festive(3), Bag(1), Flakes(450) },
        [5] = { Festive(3), Bag(1), Flakes(450) },
        default = { Festive(2), Bag(1), Flakes(350) },
    },
}

