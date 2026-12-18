-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/config/sources.lua
local S = {}

S.Groups = {
    { id = "work", name = "Work" },
    { id = "crime", name = "Crime" },
    { id = "fights", name = "Fights" },
    { id = "events", name = "Events" },
}

S.List = {
    { id = "playtime", group = "work", label = "Time online", hint = "Every 30 min, AFK too", rate = 300, hourly = 600 },
    { id = "printer", group = "work", label = "Printer withdrawals", hint = "Per $100k, AFK too", rate = 15, hourly = 900 },
    { id = "crypto", group = "work", label = "Crypto profit", hint = "Per $100k", rate = 15, hourly = 900 },
    { id = "mining", group = "work", label = "Mineral sales", hint = "Per 25 sold", rate = 15, hourly = 1200 },
    { id = "craft", group = "work", label = "Crafting", hint = "Per item", rate = 30, hourly = 900 },
    { id = "oil", group = "work", label = "Fuel sales", hint = "Per 8 sold", rate = 15, hourly = 1200 },
    { id = "gold", group = "work", label = "Gold sales", hint = "Per $15k", rate = 15, hourly = 900 },
    { id = "wine", group = "work", label = "Wine sales", hint = "Per $8k", rate = 15, hourly = 900 },
    { id = "trash", group = "work", label = "Scrap sales", hint = "Per $25k", rate = 15, hourly = 900 },
    { id = "pizza", group = "work", label = "Pizza sales", hint = "Per pizza", rate = 15, hourly = 450 },
    { id = "smoothie", group = "work", label = "Smoothie sales", hint = "Per smoothie", rate = 15, hourly = 450 },
    { id = "fireworks", group = "work", label = "Firework sales", hint = "Per firework", rate = 15, hourly = 1200 },
    { id = "cigarettes", group = "work", label = "Cigarette runs", hint = "Per 8 sold", rate = 15, hourly = 1200 },
    { id = "govwork", group = "work", label = "Government work", hint = "Per task", rate = 45, hourly = 1125 },
    { id = "cityworker", group = "work", label = "Street repairs", hint = "Per job", rate = 30, hourly = 900 },

    { id = "weed", group = "crime", label = "Weed sales", hint = "Per 5,000 sold", rate = 30, hourly = 1200 },
    { id = "meth", group = "crime", label = "Meth sales", hint = "Per $25k", rate = 15, hourly = 1200 },
    { id = "cocaine", group = "crime", label = "Cocaine sales", hint = "Per $25k", rate = 15, hourly = 1200 },
    { id = "moonshine", group = "crime", label = "Moonshine sales", hint = "Per jar", rate = 30, hourly = 1200 },
    { id = "lean", group = "crime", label = "Lean sales", hint = "Per 3 cups", rate = 15, hourly = 900 },
    { id = "pills", group = "crime", label = "Pill sales", hint = "Per bottle", rate = 60, hourly = 1200 },
    { id = "money_clean", group = "crime", label = "Money washing", hint = "Per $100k", rate = 15, hourly = 900 },
    { id = "pickpocket", group = "crime", label = "Pickpockets", hint = "New target", rate = 50, hourly = 300 },
    { id = "organs", group = "crime", label = "Organ sales", hint = "Per $100k", rate = 15, hourly = 1200 },

    { id = "hitman", group = "fights", label = "Hit contracts", hint = "Per contract", rate = 100, hourly = 500 },
    { id = "kill", group = "fights", label = "Kills", hint = "New target", rate = 30, hourly = 600 },
    { id = "arrest", group = "fights", label = "Wanted arrests", hint = "New target", rate = 60, hourly = 360 },
    { id = "arena", group = "fights", label = "Arena wins", hint = "Per win", rate = 120, hourly = 480 },
    { id = "comp_win", group = "fights", label = "Battles wins", hint = "Per win", rate = 400, hourly = 800 },
    { id = "comp_loss", group = "fights", label = "Battles losses", hint = "Per match", rate = 150, hourly = 300 },

    { id = "bank_vault", group = "events", label = "Bank vault", hint = "Vault pull", rate = 400, hourly = 1200 },
    { id = "bank_vault_crew", group = "events", label = "Bank raid crew", hint = "Per raid", rate = 200, hourly = 600 },
    { id = "mayor_vault", group = "events", label = "Mayor vault", hint = "Per robbery", rate = 300, hourly = 900 },
    { id = "coup_attack", group = "events", label = "Mayor coup", hint = "Per kill", rate = 300, hourly = 600 },
    { id = "coup_defend", group = "events", label = "Coup defence", hint = "Per defence", rate = 150, hourly = 450 },
    { id = "nuke_defuse", group = "events", label = "Device defusal", hint = "By share", rate = 300, hourly = 600 },
    { id = "care_package", group = "events", label = "Care packages", hint = "Per item", rate = 120, hourly = 600 },
    { id = "backrooms", group = "events", label = "Backrooms escape", hint = "Per escape", rate = 500, hourly = 1000 },
}

S.Direct = {
    { group = "work", label = "Daily challenges", xp = "+250" },
    { group = "work", label = "Weekly challenges", xp = "+3,000" },
    { group = "work", label = "Monthly challenges", xp = "+7,000" },
    { group = "work", label = "Fish caught", xp = "+10 to 20" },
    { group = "work", label = "Catch of the Day", xp = "+200 and up" },
    { group = "crime", label = "Weed harvests", xp = "+10 to 15" },
}

S.ByID = {}
for _, src in ipairs(S.List) do
    S.ByID[src.id] = src
end

Leveling.Sources = S

