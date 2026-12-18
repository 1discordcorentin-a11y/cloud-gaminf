-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/sh_inventory.lua
local E = MUTINY_EMOTES
local budgets = {Uncommon = 500000, Rare = 300000, Epic = 150000, Legendary = 40000, Glitched = 9000, Mythical = 1000}

function E.InstallInventory()
    local B = BRICKS_SERVER
    local config = B and B.CONFIG and B.CONFIG.UNBOXING
    local dev = B and B.DEVCONFIG
    if not config or not config.Items or not config.Cases or not dev or not dev.UnboxingItemTypes then return false end
    local function define(target, id, prefix, value)
        local lookup = B.UNBOXING and B.UNBOXING.Func and B.UNBOXING.Func.GetItemFromGlobalKey
        local previous = lookup and lookup(prefix .. id) or target[id] or target[tostring(id)]
        if previous and previous.MutinyRelease == E.Release then
            for key in pairs(previous) do previous[key] = nil end
            for key, entry in pairs(value) do previous[key] = entry end
            value = previous
        end
        target[tostring(id)], target[id] = nil, value
    end
    for _, entry in ipairs(E.Catalog) do
        local old = config.Items[entry.item] or config.Items[tostring(entry.item)]
        if old and (old.Type ~= "Emote" or not old.ReqInfo or old.ReqInfo[1] ~= entry.id) then ErrorNoHalt("[MUTINY Emotes] Occupied item ID " .. entry.item .. "\n") return false, true end
    end
    for _, group in ipairs(E.Groups) do
        local old = config.Cases[group.case] or config.Cases[tostring(group.case)]
        if old and old.MutinyEmotes ~= true then ErrorNoHalt("[MUTINY Emotes] Occupied case ID " .. group.case .. "\n") return false, true end
    end
    dev.UnboxingItemTypes.Emote = {Name = "Emote", ReqInfo = {[1] = {"Emote", "integer"}}, ModelDisplay = function(panel, info)
        local entry = E.Catalog[info[1]]
        if not CLIENT or not entry or not IsValid(panel) then return end
        local ent = IsEntity(panel) and panel or panel.Entity
        if not IsValid(ent) then return end
        local sequence = ent:LookupSequence(entry.sequence)
        if sequence < 0 then return end
        ent:ResetSequence(sequence)
        ent:SetCycle(.35)
        if ent == panel then ent:SetModelScale(.45, 0) return end
        panel:SetCamPos(Vector(135, 0, 45))
        panel:SetLookAt(Vector(0, 0, 38))
        panel:SetFOV(40)
        panel.LayoutEntity = function(_, ent) ent:SetAngles(Angle(0, 0, 0)) ent:SetCycle(.35) end
    end}
    for _, entry in ipairs(E.Catalog) do
        define(config.Items, entry.item, "ITEM_", {Name = entry.name, Type = "Emote", Rarity = entry.rarity, ReqInfo = {entry.id}, Model ="models/player/kleiner.mdl", MutinyRelease = E.Release, Description = "Assign this emote to your wheel. Keep a copy in your inventory to use it."})
    end
    for groupID, group in ipairs(E.Groups) do
        local counts, items, used = {}, {}, {}
        for _, entry in ipairs(E.Catalog) do
            if entry.group == groupID then counts[entry.rarity] = (counts[entry.rarity] or 0) + 1 end
        end
        for _, entry in ipairs(E.Catalog) do
            if entry.group == groupID then
                local rarity = entry.rarity
                used[rarity] = (used[rarity] or 0) + 1
                local count, budget = counts[rarity], budgets[rarity]
                items[entry.key] = {math.floor(budget / count) + (used[rarity] <= budget % count and 1 or 0), false}
            end
        end
        define(config.Cases, group.case, "CASE_", {Name = group.name .. " Emote Case", Model = 1, Rarity = "Epic", Color = Color(179, 122, 255), Keys = {}, Items = items, Visible = true, MutinyRelease = E.Release, MutinyEmotes = true})
    end
    for old, replacement in pairs(E.LegacyCases or {}) do
        local existing = config.Cases[old] or config.Cases[tostring(old)]
        if existing and existing.MutinyEmotes then
            local alias = {}
            for key, value in pairs(config.Cases[replacement]) do alias[key] = value end
            alias.Visible, alias.Untradeable, alias.MutinyEmoteReplacement = false, true, replacement
            define(config.Cases, old, "CASE_", alias)
        end
    end
    if SERVER then
        if not B.UNBOXING or not B.UNBOXING.ScrapStore then return false end
        for _, group in ipairs(E.Groups) do
            B.UNBOXING.ScrapStore.cases[group.case] = {name = group.name .. " Emote Case", scrap = group.scrap}
        end
        for old in pairs(E.LegacyCases or {}) do
            local existing = config.Cases[old] or config.Cases[tostring(old)]
            if not existing or existing.MutinyEmotes then B.UNBOXING.ScrapStore.cases[old] = nil end
        end
    end
    E.InventoryReady = true
    return true
end

local function retry()
    local ready, conflict = E.InstallInventory()
    if ready or conflict then timer.Remove("MutinyEmotes.Inventory") end
end

local function install()
    local _, conflict = E.InstallInventory()
    if conflict then timer.Remove("MutinyEmotes.Inventory") return end
    timer.Create("MutinyEmotes.Inventory", .5, 60, retry)
end

for _, event in ipairs({"InitPostEntity", "BRS.Hooks.ConfigLoad", "BRS.Hooks.DevConfigLoad", "BRS.Hooks.ConfigReceived", "OnReloaded"}) do
    hook.Add(event, "MutinyEmotes.Inventory", install)
end
install()

