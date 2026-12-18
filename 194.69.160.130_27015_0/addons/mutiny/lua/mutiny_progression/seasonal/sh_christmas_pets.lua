-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/sh_christmas_pets.lua
local R = MutinySeasonal

MUTINY_CHRISTMAS_PETS = MUTINY_CHRISTMAS_PETS or {}
local C = MUTINY_CHRISTMAS_PETS
C.ReleaseID = "christmas_pets_2026"
C.Base = 630001
C.CaseID = 69881
C.CaseSlot = 12
C.CaseName = "Christmas Pet Egg"
C.WorkshopID = "3519876518"
C.Root = "models/mutiny/pets/christmas/"
local originalEgg = C.Root .. "egg/christmas_egg.mdl"
C.EggModel = "models/mutiny/christmas/trader/hatchery_egg.mdl"
C.EggFallback = "models/egg_of_frost.mdl"
C.PetLadder = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Glitched", "Mythical"}
C.LadderWeight = {800, 500, 300, 200, 140, 100, 60}

C.Pets = {
    {species = "reindeercalf", name = "Reindeer Calf", weight = 1.2, buffs = {"run", "jump"}, metric = "sleighrun", scale = .85},
    {species = "gingerhound", name = "Gingerbread Hound", weight = 1.2, buffs = {"run", "regen"}, metric = "crumbs"},
    {species = "yulecat", name = "Yule Cat", weight = .8, buffs = {"sneak", "jump"}, metric = "yulewatch"},
    {species = "krampusimp", name = "Krampus Imp", weight = .7, buffs = {"run", "fall"}, metric = "mischief"},
    {species = "frostsprite", name = "Frost Sprite", weight = .65, buffs = {"jump", "fall"}, metric = "flurry"},
    {species = "puddingslime", name = "Pudding Slime", weight = 1, buffs = {"regen", "swim"}, metric = "simmer"},
}

local fair = {
    {species = "lanternfox", name = "Lamplighter Fox", weight = .7, buffs = {"run", "jump"}, metric = "sleighrun"},
    {species = "postpenguin", name = "Penny Post Penguin", weight = .85, buffs = {"swim", "run"}, metric = "crumbs"},
    {species = "snowshoehare", name = "Snowshoe Hare", weight = .9, buffs = {"jump", "fall"}, metric = "flurry"},
}

local function FairModel(species)
    return C.Root .. "winter/fair/" .. species .. "/" .. species .. ".mdl"
end

local original = C.Pets
local function RefreshRoster()
    local mounted = true
    for _, group in ipairs({original, fair}) do
        for _, pet in ipairs(group) do
            if not file.Exists(FairModel(pet.species), "WORKSHOP") then mounted = false break end
        end
        if not mounted then break end
    end
    if C.FairMounted == mounted and C.Pets[1] == original[1] and #C.Pets == #original + (mounted and #fair or 0) then return end
    C.FairMounted = mounted
    C.Pets = {}
    table.Add(C.Pets, original)
    if mounted then table.Add(C.Pets, fair) end
end
RefreshRoster()

C.Metrics = {
    sleighrun = {label = "Distance Trotted", target = 24192000, base = "distance"},
    crumbs = {label = "Crumb Runs", target = 100, base = "scavenge"},
    yulewatch = {label = "Time on Watch", target = 18000, base = "lurk"},
    mischief = {label = "Mischief Made", target = 600, base = "sneakups"},
    flurry = {label = "Time on the Wind", target = 12000, base = "airtime"},
    simmer = {label = "Time Simmering", target = 144000, base = "still"},
}

function C.ModelFor(species)
    local path = species .. "/" .. species .. ".mdl"
    if C.FairMounted then return FairModel(species) end
    local winter = C.Root .. "winter/" .. path
    return file.Exists(winter, "WORKSHOP") and winter or C.Root .. path
end

local HasModel = R.HasModel

C.ItemFallback = HasModel(C.EggFallback) and C.EggFallback or "models/props_junk/watermelon01.mdl"

local function BuildDefinitions()
    local items, loot = {}, {}
    for s, pet in ipairs(C.Pets) do
        pet.base = C.Base + (s - 1) * 7
        pet.model = C.ModelFor(pet.species)
        local shown = HasModel(pet.model) and pet.model or C.ItemFallback
        for r, rarity in ipairs(C.PetLadder) do
            local id = pet.base + r - 1
            items[tostring(id)] = {Type = "GrowthPet", ReqInfo = {pet.species}, Name = pet.name, Rarity = rarity, Model = shown, MutinyRelease = C.ReleaseID, GiveawayOnly = true}
            loot["ITEM_" .. id] = {math.floor(C.LadderWeight[r] * pet.weight + .5), false}
        end
    end
    local case = {Keys = {}, Rarity = "Festive", Color = {r = 196, g = 34, b = 48, a = 255}, Items = loot, Model = C.CaseSlot, Name = C.CaseName, Visible = true, GiveawayOnly = true, MutinyRelease = C.ReleaseID}
    return {Items = items, Cases = {[tostring(C.CaseID)] = case}}
end
C.Definitions = BuildDefinitions()

local ReadID, Key = R.ReadID, R.Key
local Fail = R.Failer(C, "Christmas pets")
local Matches = R.Matcher({Visible = true, Model = true, Color = true})

function C.InstallPetGameplay()
    local definitions = {}
    for _, pet in ipairs(C.Pets) do definitions[pet.species] = {buffs = pet.buffs, metric = pet.metric} end
    return R.InstallPetGameplay(definitions, C.Metrics, Fail, Matches, true)
end

function C.Install()
    C.Installed = false
    local cfg = BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING
    local dev = BRICKS_SERVER and BRICKS_SERVER.DEVCONFIG
    if not cfg or not cfg.Items or not cfg.Cases or not dev or not dev.UnboxingCaseModels then return false end
    if not PetGrowth or not PetGrowth.ByBase or not PetGrowth.SpeciesDisplay or not PetGrowth.SpeciesScale then return false end
    RefreshRoster()
    if not C.InstallPetGameplay() then return false end
    C.Definitions = BuildDefinitions()
    for section, definitions in pairs(C.Definitions) do
        for id, definition in pairs(definitions) do
            local old, valid = ReadID(cfg[section], tonumber(id))
            if not valid then return Fail("duplicate numeric/string " .. section .. " ID " .. id) end
            if old and old.MutinyRelease ~= C.ReleaseID then return Fail("occupied " .. section .. " ID " .. id) end
            if old and section == "Cases" then
                if not Matches(old, definition, true, true) then
                    local other = table.Copy(definition)
                    for n, pet in ipairs(fair) do
                        for r, weight in ipairs(C.LadderWeight) do
                            local key = "ITEM_" .. (C.Base + (#original + n - 1) * #C.PetLadder + r - 1)
                            other.Items[key] = not C.FairMounted and {math.floor(weight * pet.weight + .5), false} or nil
                        end
                    end
                    if not Matches(old, other, true, true) then return Fail("release egg mismatch " .. id) end
                end
            elseif old and not Matches(old, definition, true, true) then
                return Fail("release roster mismatch " .. id)
            end
        end
    end
    local model = file.Exists(C.EggModel, "WORKSHOP") and C.EggModel or HasModel(originalEgg) and originalEgg or C.EggFallback
    local oldSlot, validSlot = ReadID(dev.UnboxingCaseModels, C.CaseSlot)
    if not validSlot or dev.UnboxingCaseModels[tostring(C.CaseSlot)] ~= nil then return Fail("invalid case model slot " .. C.CaseSlot) end
    if oldSlot and oldSlot.Model ~= C.EggModel and oldSlot.Model ~= originalEgg and oldSlot.Model ~= C.EggFallback then return Fail("occupied case model slot " .. C.CaseSlot) end
    for _, pet in ipairs(C.Pets) do
        local display = PetGrowth.SpeciesDisplay[pet.species]
        if display and display ~= pet.name then return Fail("occupied pet species " .. pet.species) end
        for n, rarity in ipairs(C.PetLadder) do
            local old = PetGrowth.ByBase[pet.base + n - 1]
            if old and (old.species ~= pet.species or old.rarity ~= rarity) then return Fail("occupied pet base ID " .. (pet.base + n - 1)) end
        end
    end
    for section, definitions in pairs(C.Definitions) do
        for id, definition in pairs(definitions) do
            local key = Key(cfg[section], tonumber(id))
            if not cfg[section][key] then
                local copy = table.Copy(definition)
                if copy.Color then copy.Color = Color(copy.Color.r, copy.Color.g, copy.Color.b, copy.Color.a) end
                cfg[section][key] = copy
            elseif section == "Items" then
                cfg[section][key].Model = definition.Model
            else
                cfg[section][key].Items = table.Copy(definition.Items)
            end
        end
    end
    local egg = oldSlot or {Name = C.CaseName, FOV = 60}
    egg.Model = model
    dev.UnboxingCaseModels[C.CaseSlot] = egg
    for _, pet in ipairs(C.Pets) do
        PetGrowth.SpeciesDisplay[pet.species] = pet.name
        for n, rarity in ipairs(C.PetLadder) do PetGrowth.ByBase[pet.base + n - 1] = {species = pet.species, rarity = rarity} end
        if pet.scale then PetGrowth.SpeciesScale[pet.species] = pet.scale end
    end
    BRS_UNBOXING_HIDDEN_CASES = BRS_UNBOXING_HIDDEN_CASES or {}
    BRS_UNBOXING_HIDDEN_CASES[C.CaseID], BRS_UNBOXING_HIDDEN_CASES[tostring(C.CaseID)] = nil, nil
    cfg.Cases[Key(cfg.Cases, C.CaseID)].Visible = true
    C.Installed = true
    if CLIENT then hook.Run("MutinyChristmasPets.RosterReady") end
    return true
end

R.Arm(C, "MutinyChristmasPets.Install", {"GameContentChanged", "InitPostEntity", "OnReloaded", "BRS.Hooks.ConfigLoad", "BRS.Hooks.DevConfigLoad", "BRS.Hooks.ConfigReceived"})
if CLIENT and not C.FairMounted then
    timer.Create("MutinyChristmasPets.Workshop", 5, 120, function()
        if C.FairMounted then timer.Remove("MutinyChristmasPets.Workshop") return end
        if file.Exists(FairModel(fair[1].species), "WORKSHOP") then C.Install() end
    end)
end

