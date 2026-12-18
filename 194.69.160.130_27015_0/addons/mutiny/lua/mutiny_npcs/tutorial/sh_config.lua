-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/tutorial/sh_config.lua
MutinyTutorial = MutinyTutorial or {}

MutinyTutorial.Config = {
    Reward = {
        Money = 10000000,
        Cases = {
            { key = "CASE_800000", amount = 2 },
            { key = "CASE_400009", amount = 1 },
        },
    },

    Offer = {
        Title = "Welcome to MUTINY",
        Body = "Finish the tour to earn a starter pack. Your cash reward and eligibility for cases depend on your account and the steps you complete.",
        Accept = "Start the tour",
        Decline = "Decline",
        DeclineSeconds = 5,
        DeclineNote = "Not now? Type !tutorial any time to start it.",
    },

    Steps = {
        {
            id = "welcome",
            title = "Welcome to MUTINY",
            dwell = 7,
        },
        {
            id = "unbox",
            title = "Cases",
            passAfter = 120,
            objectives = {
                { kind = "menu", text = "Type !unbox in chat", key = "!unbox", panel = "BRICKS_SERVER_UNBOXINGMENU", hold = 1 },
                { kind = "ui", ui = "unbox_store", text = "Open the Store" },
                { kind = "ui", ui = "unbox_case", text = "Look inside a case" },
                { kind = "ui", ui = "unbox_drops", text = "Check the drops", hold = 5 },
                { kind = "ui", ui = "unbox_inventory", text = "Open your Inventory" },
            },
        },
        {
            id = "casino",
            title = "Casino",
            passAfter = 120,
            objectives = {
                { kind = "menu", text = "Open the casino", key = "!gambling", panel = "UnifiedGambling.Frame", hold = 3 },
            },
        },
        {
            id = "challenges",
            title = "Challenges and levels",
            target = { class = "challenge_npc", pos = Vector(719.4, -1686.5, -196), label = "Challenges", icon = "npc_challenge" },
            passAfter = 90,
            objectives = {
                { kind = "arrive", text = "Go to the Challenges NPC" },
                { kind = "menu", text = "Open your challenges", key = "E", panel = "Challenges.Frame", hold = 3 },
            },
        },
        {
            id = "job",
            title = "Get a job",
            passAfter = 90,
            objectives = {
                { kind = "menu", text = "Open the menu", key = "F4", panel = "F4Menu.Frame", hold = 1, optional = true },
                { kind = "event", event = "job", job = "Cigarette Crafter", text = "Become a Cigarette Crafter", guide = "f4_job", prefer = { "Cigarette Crafter" } },
            },
        },
        {
            id = "door",
            title = "Find a building",
            target = { door = true, label = "Free door", icon = "map_property" },
            passAfter = 120,
            objectives = {
                { kind = "arrive", text = "Go to the marker", optional = true },
                { kind = "event", event = "door", text = "Buy a door", key = "F2" },
            },
        },
        {
            id = "cig_setup",
            title = "Set up a cigarette machine",
            job = "Cigarette Crafter",
            passAfter = 150,
            objectives = {
                { kind = "event", event = "buy", class = "cf_cigarette_machine", text = "Buy a Cigarette Machine", key = "F4", guide = "f4_shop", prefer = { "Cigarette Machine" } },
                { kind = "event", event = "buy", class = "cf_roll_paper", text = "Buy Cigarette Paper", key = "F4", guide = "f4_shop", prefer = { "Cigarette Paper" } },
                { kind = "event", event = "buy", class = "cf_tobacco_pack", text = "Buy Cigarette Tobacco", key = "F4", guide = "f4_shop", prefer = { "Cigarette Tobacco" } },
                { kind = "event", event = "cf_paper", text = "Put the paper in the machine", guide = "cf_paper" },
                { kind = "event", event = "cf_tobacco", text = "Put the tobacco in the machine", guide = "cf_tobacco" },
            },
        },
        {
            id = "cig_run",
            title = "Make and sell cigarettes",
            job = "Cigarette Crafter",
            target = { class = "cf_export_van", label = "Export Van", icon = "map_van" },
            passAfter = 180,
            objectives = {
                { kind = "event", event = "buy", class = "cf_delievery_box", text = "Buy a Delivery Box", key = "F4", guide = "f4_shop", prefer = { "Delivery Box" } },
                { kind = "ui", ui = "cf_place", text = "Put the box by the machine" },
                { kind = "ui", ui = "cf_on", text = "Turn the machine on", key = "E" },
                { kind = "ui", ui = "cf_box", text = "Catch packs in the box" },
                { kind = "ui", ui = "cf_carry", text = "Pick up the packs", key = "E" },
                { kind = "arrive", text = "Go to the Export Van", optional = true },
                { kind = "event", event = "cf_sold", text = "Sell them at the van", key = "E", guide = "cf_van" },
            },
        },
        {
            id = "printers",
            title = "Money printers",
            passAfter = 150,
            objectives = {
                { kind = "event", event = "buy", class = "sprinter_*", base = "sprinter_base", text = "Buy a Bronze Printer", key = "F4", guide = "f4_shop", prefer = { "Bronze Printer" } },
                { kind = "event", event = "printer_upgrade", text = "Upgrade the printer", key = "E", guide = "sp_upgrade" },
                { kind = "event", event = "buy", class = "sprinter_rack", text = "Buy a Printer Rack", key = "F4", guide = "f4_shop", prefer = { "Printer Rack" } },
                { kind = "event", event = "rack", text = "Put the printer in the rack", guide = "sp_rack" },
            },
        },
        {
            id = "props",
            title = "Build",
            passAfter = 120,
            objectives = {
                { kind = "event", event = "prop", text = "Spawn props", key = "Q", count = 3 },
            },
        },
        {
            id = "lock",
            title = "Lock it up",
            passAfter = 180,
            objectives = {
                { kind = "ui", ui = "kp_tool", tool = "bkeypads", text = "Pick the Keypad tool", key = "Q" },
                { kind = "ui", ui = "kp_faceid", text = "Pick Face ID" },
                { kind = "event", event = "keypad", text = "Put the keypad on a prop", key = "Left click", guide = "kp_place" },
                { kind = "event", event = "fadelink", text = "Link it to a fading door", guide = "kp_link" },
            },
        },
        {
            id = "dupes",
            title = "Dupe Market",
            passAfter = 120,
            objectives = {
                { kind = "menu", text = "Open the Dupe Market", key = "!dm", panel = "DupeMarket.Frame", hold = 1 },
                { kind = "ui", ui = "dm_pick", text = "Pick a dupe" },
                { kind = "ui", ui = "dm_buy", text = "See how to buy or rent", hold = 6 },
                { kind = "ui", ui = "dm_owned", text = "Open My Purchases", hold = 5 },
            },
        },
        {
            id = "map",
            title = "More ways to earn",
            passAfter = 120,
            objectives = {
                { kind = "menu", text = "Open the map", key = "M", panel = "MutinyMap.BigMapOpen", hold = 3 },
                { kind = "ui", ui = "map_close", text = "Close the map", key = "M" },
            },
        },
        {
            id = "gangs",
            title = "Gangs",
            passAfter = 120,
            objectives = {
                { kind = "menu", text = "Open the gang menu", key = "!gang", panel = "BRICKS_SERVER_GANGMENU", hold = 2 },
            },
        },
        {
            id = "discord",
            title = "Find a gang",
            discord = true,
            free = true,
            passAfter = 240,
            objectives = {
                { kind = "event", event = "discord_link", text = "Link your Discord", key = "!auth", chat = false, guide = "discord_link" },
                { kind = "event", event = "discord_claim", text = "Claim your $1,000,000", key = "!authclaim" },
            },
        },
        {
            id = "rules",
            title = "Rules",
            dwell = 8,
        },
    },
}

function MutinyTutorial.Dist2D(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

