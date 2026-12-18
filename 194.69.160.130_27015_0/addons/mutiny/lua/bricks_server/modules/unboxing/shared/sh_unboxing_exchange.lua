-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/shared/sh_unboxing_exchange.lua
BRICKS_SERVER.UNBOXING.Exchange = BRICKS_SERVER.UNBOXING.Exchange or {}
local E = BRICKS_SERVER.UNBOXING.Exchange
E.Protocol = 2
E.MaxOrders = 20
E.MaxBookOrders = 10000
E.MaxPrice = 1000000000000
E.MaxValue = 1000000000000
E.MaxWallet = 4000000000000000
E.MaxStack = 2147483647
E.ItemLimit = 1000000
E.ScrapLimit = 2000000000
E.CollectCash = 10000000000000
E.DepthLevels = 8
E.TradeHistory = 12
E.OpenHistory = 20
E.ClosedHistory = 20
E.Buy, E.Sell = 0, 1
E.Action = {Open = 0, Place = 1, Cancel = 2, Collect = 3, Close = 4}
E.Categories = {"Cases", "Pet eggs", "Keys", "Emotes", "Accessories", "Consumables", "Currency"}
E.Assets = E.Assets or {}
E.Catalogue = E.Catalogue or {}
E.Revision = E.Revision or 0

local itemCategories = {SprayCan = "Consumables", Charm = "Consumables", Emote = "Emotes", Accessory = "Accessories"}
local categoryOrder = {}
for index, name in ipairs(E.Categories) do categoryOrder[name] = index end

function E.Whole(value, maximum)
    return type(value) == "number" and value == value and value >= 1 and value <= maximum and value == math.floor(value)
end

function E.Owner(value)
    return type(value) == "string" and #value == 17 and string.match(value, "^7656119%d+$") ~= nil
end

function E.Nonce(value)
    return type(value) == "string" and #value >= 8 and #value <= 32 and string.match(value, "^%w+$") ~= nil
end

local function blocked(cfg)
    return type(cfg) ~= "table" or cfg.Rarity == "Antique" or cfg.Untradeable or cfg.Untradable or cfg.Tradeable == false or cfg.Tradable == false
end

local function canonical(digits)
    local number = tonumber(digits)
    return number and string.format("%.0f", number) == digits and number or nil
end

local function record(key, cfg, category, kind, limit)
    return {key = key, name = tostring(cfg.Name or key), category = category, kind = kind, limit = limit, rarity = cfg.Rarity, model = cfg.Model}
end

function E.Describe(key)
    if type(key) ~= "string" or #key < 4 or #key > 64 then return end
    if key == "scrap" then return {key = "scrap", name = "Scrap", category = "Currency", kind = "scrap", limit = E.ScrapLimit} end
    local B = BRICKS_SERVER
    local config = B.CONFIG and B.CONFIG.UNBOXING
    local lookup = B.UNBOXING and B.UNBOXING.Func and B.UNBOXING.Func.GetItemFromGlobalKey
    if not config or not lookup then return end
    local digits = string.match(key, "^CASE_(%d+)$")
    if digits then
        local id = canonical(digits)
        local cfg = id and config.Cases and (config.Cases[id] or config.Cases[digits])
        if blocked(cfg) or cfg.MutinyEmoteReplacement or cfg.MutinyEmotes and cfg.Visible == false then return end
        return record(key, cfg, string.find(string.lower(tostring(cfg.Name or "")), "egg", 1, true) and "Pet eggs" or "Cases", "item", E.ItemLimit)
    end
    digits = string.match(key, "^KEY_(%d+)$")
    if digits then
        local id = canonical(digits)
        local cfg = id and config.Keys and (config.Keys[id] or config.Keys[digits])
        if blocked(cfg) then return end
        return record(key, cfg, "Keys", "item", E.ItemLimit)
    end
    digits = string.match(key, "^ITEM_(%d+)$")
    if digits then
        local id = canonical(digits)
        local cfg = id and config.Items and (config.Items[id] or config.Items[digits])
        local category = cfg and itemCategories[cfg.Type]
        if not category or blocked(cfg) then return end
        return record(key, cfg, category, "item", E.ItemLimit)
    end
    if key == "NAMETAG" then
        local cfg = lookup(key)
        if blocked(cfg) then return end
        return record(key, cfg, "Consumables", "item", E.ItemLimit)
    end
    local crystals = BRS_CRYSTALS
    if crystals and crystals.IsCrystalKey and crystals.IsCrystalKey(key) then
        local crystal = crystals.TypeFromGlobalKey(key)
        if not crystal or crystals.GlobalKey(crystal) ~= key then return end
        local cfg = lookup(key)
        if blocked(cfg) then return end
        return record(key, cfg, "Consumables", "item", E.ItemLimit)
    end
end

function E.Kind(key)
    if key == "cash" then return "cash" end
    if key == "scrap" then return "scrap" end
    if type(key) ~= "string" or #key > 64 then return end
    if string.match(key, "^CASE_%d+$") or string.match(key, "^KEY_%d+$") or string.match(key, "^ITEM_%d+$") or key == "NAMETAG" or string.match(key, "^CRYSTAL_[%w_]+$") then
        local lookup = BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
        return lookup and lookup(key) and "item" or nil
    end
end

function E.BuildCatalogue()
    local B = BRICKS_SERVER
    local config = B and B.CONFIG and B.CONFIG.UNBOXING
    if not config or not config.Cases or not config.Items or not B.UNBOXING or not B.UNBOXING.Func or not B.UNBOXING.Func.GetItemFromGlobalKey then return false end
    local assets, list = {}, {}
    local function add(key)
        local asset = not assets[key] and E.Describe(key)
        if not asset then return end
        assets[key] = asset
        list[#list + 1] = asset
    end
    add("scrap")
    for id in pairs(config.Cases) do add("CASE_" .. tostring(id)) end
    for id in pairs(config.Keys or {}) do add("KEY_" .. tostring(id)) end
    for id, cfg in pairs(config.Items) do
        if type(cfg) == "table" and itemCategories[cfg.Type] then add("ITEM_" .. tostring(id)) end
    end
    add("NAMETAG")
    if BRS_CRYSTALS and BRS_CRYSTALS.Types then
        for crystal in pairs(BRS_CRYSTALS.Types()) do add(BRS_CRYSTALS.GlobalKey(crystal)) end
    end
    table.sort(list, function(a, b)
        local ca, cb = categoryOrder[a.category] or 99, categoryOrder[b.category] or 99
        if ca ~= cb then return ca < cb end
        if a.name ~= b.name then return a.name < b.name end
        return a.key < b.key
    end)
    local keys = {}
    for index, asset in ipairs(list) do keys[index] = asset.key end
    E.Assets = assets
    E.Catalogue = keys
    E.Revision = tonumber(util.CRC(table.concat(keys, ","))) or 0
    E.CatalogueBuilt = CurTime()
    return true
end

function E.Name(key)
    if key == "cash" then return "Cash" end
    local asset = E.Assets[key] or E.Describe(key)
    if asset then return asset.name end
    local lookup = BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
    local cfg = lookup and E.Kind(key) and lookup(key)
    return cfg and tostring(cfg.Name or key) or tostring(key)
end

function E.Comma(amount)
    local text = string.format("%.0f", math.floor(tonumber(amount) or 0))
    local sign, digits = string.match(text, "^(%-?)(%d+)$")
    if not digits then return "0" end
    local out = string.reverse((string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")))
    if string.sub(out, 1, 1) == "," then out = string.sub(out, 2) end
    return sign .. out
end

function E.Money(amount)
    return "$" .. E.Comma(amount)
end

function E.Amount(amount, key)
    if key == "cash" then return E.Money(amount) end
    return E.Comma(amount)
end

E.Messages = {
    loading = "The exchange is loading.",
    paused = "New orders are paused.",
    inventory = "Your inventory is still loading.",
    asset = "That item cannot be traded here.",
    request = "That request was not valid.",
    quantity = "Enter a whole quantity.",
    price = "Enter a whole dollar price.",
    value = "Orders are limited to " .. E.Money(E.MaxValue) .. ".",
    cash = "You don't have enough cash.",
    items = "You don't have enough of that item.",
    scrap = "You don't have enough scrap.",
    custom = "Unequip it and remove its customisations.",
    loan = "That item is securing a loan.",
    orders = "You already have " .. E.MaxOrders .. " open orders.",
    full = "The exchange is full. Try again later.",
    selfsell = "You have a sell order at or below that price.",
    selfbuy = "You have a buy order at or above that price.",
    pending = "Your last request is still saving.",
    used = "That request was already used.",
    missing = "Order not found.",
    closed = "That order is already closed.",
    empty = "Nothing to collect.",
    wallet = "Your wallet is saving. Try again in a moment.",
    save = "The exchange could not save. Try again.",
    wait = "Wait a moment.",
    review = "A transfer is waiting for staff review.",
    saving = "Saving order.",
    placed = "Order placed.",
    filled = "Order filled.",
    partial = "Order partly filled.",
    cancelling = "Cancelling order.",
    cancelled = "Order cancelled.",
    collected = "Collected.",
    failed = "Order not placed. Nothing was taken.",
    uncollected = "Could not collect that. It is still in Collect."
}

E.Success = {saving = true, placed = true, filled = true, partial = true, cancelling = true, cancelled = true, collected = true}

