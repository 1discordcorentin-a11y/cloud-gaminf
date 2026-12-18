-- oink.industries
-- lua source: mutiny/casino.hub.data
local Hub = UnifiedGambling.Hub or {}
UnifiedGambling.Hub = Hub

local Data = Hub.Data or {}
Hub.Data = Data

Data.Me = Data.Me or {wagered = 0, profit = 0, games = 0, won = 0, recent = {}, ready = false}
Data.Feed = Data.Feed or {}
Data.Top = Data.Top or {}
Data.Boards = Data.Boards or {}
Data.Pages = Data.Pages or {}
Data.View = Data.View or {category = "all", sort = "popular"}
Data.List = Data.List or {}
Data.Totals = Data.Totals or {}

local SORT = {"wagered", "games_played", "win_rate", "profit"}
local SORT_ID = {wagered = 1, games_played = 2, win_rate = 3, profit = 4}
local FAV_COOKIE = "mutiny_casino_favourites"
local CATEGORIES = {all = true, slots = true, originals = true, tables = true, pvp = true, favourites = true, recent = true}
local SORTS = {popular = true, az = true, new = true}
local FEED_MAX, TOP_MAX, PAGE = 24, 5, 50

Data.Categories = {"slots", "originals", "tables", "pvp"}
Data.CategoryNames = {all = "All games", slots = "Slots", originals = "Originals", tables = "Tables", pvp = "PvP", favourites = "Favourites", recent = "Recently played"}

local function catalog()
    return UnifiedGambling.Config.Games or {}
end

function Data.Mode()
    local wallet = UnifiedGambling.Wallet
    return wallet and wallet.Mode and wallet.Mode() == "credits" and "credits" or "cash"
end

function Data.PvPOpen()
    local wallet = UnifiedGambling.Wallet
    return wallet and wallet.State and wallet.State.pvpOpen == true or false
end

function Data.Visible(game)
    if not game or not game.enabled then return false end
    if Data.Mode() ~= "credits" then return true end
    return game.credits ~= false and not (game.pvp and not Data.PvPOpen())
end

function Data.Game(id)
    local find = UnifiedGambling.UI.FindGame
    return find and find(id) or nil
end

local favourites
local function loadFavourites()
    favourites = {}
    for id in string.gmatch(cookie.GetString(FAV_COOKIE, ""), "[%w_]+") do favourites[id] = true end
end

function Data.IsFavourite(id)
    if not favourites then loadFavourites() end
    return favourites[id] == true
end

function Data.SetFavourite(id, on)
    if not favourites then loadFavourites() end
    if (favourites[id] == true) == (on == true) then return end
    favourites[id] = on and true or nil
    local list = {}
    for fid in pairs(favourites) do list[#list + 1] = fid end
    table.sort(list)
    cookie.Set(FAV_COOKIE, table.concat(list, ","))
    Data.Rebuild()
end

local function inCategory(game, category, recentSet)
    if category == "all" then return true end
    if category == "favourites" then return Data.IsFavourite(game.id) end
    if category == "recent" then return recentSet[game.id] ~= nil end
    if category == "pvp" then return game.pvp == true end
    return game.cat == category
end

local sorters = {
    az = function(a, b) return a.name < b.name end,
    new = function(a, b)
        if (a.new == true) ~= (b.new == true) then return a.new == true end
        return a.order > b.order
    end,
}

function Data.Query(category, sort)
    local recentSet = {}
    for i, r in ipairs(Data.Me.recent) do recentSet[r.game] = i end
    local counts = UnifiedGambling.PlayerCounts or {}
    local list = {}
    local totals = {all = 0, slots = 0, originals = 0, tables = 0, pvp = 0, favourites = 0, recent = 0}
    for _, game in ipairs(catalog()) do
        if Data.Visible(game) then
            totals.all = totals.all + 1
            if game.cat and totals[game.cat] then totals[game.cat] = totals[game.cat] + 1 end
            if game.pvp then totals.pvp = totals.pvp + 1 end
            if Data.IsFavourite(game.id) then totals.favourites = totals.favourites + 1 end
            if recentSet[game.id] then totals.recent = totals.recent + 1 end
            if inCategory(game, category, recentSet) then list[#list + 1] = game end
        end
    end
    if category == "recent" then
        table.sort(list, function(a, b) return recentSet[a.id] < recentSet[b.id] end)
    elseif sorters[sort] then
        table.sort(list, sorters[sort])
    else
        table.sort(list, function(a, b)
            local ca, cb = counts[a.id] or 0, counts[b.id] or 0
            if ca ~= cb then return ca > cb end
            return a.order < b.order
        end)
    end
    return list, totals
end

function Data.Rebuild()
    local view = Data.View
    Data.List, Data.Totals = Data.Query(view.category, view.sort)
    hook.Run("UnifiedGambling.Hub.ListChanged", Data.List, Data.Totals)
    return Data.List
end

function Data.SetView(category, sort)
    local view = Data.View
    if CATEGORIES[category] then view.category = category end
    if SORTS[sort] then view.sort = sort end
    return Data.Rebuild()
end

function Data.Featured()
    local out = {}
    for _, game in ipairs(catalog()) do
        if game.featured and Data.Visible(game) then out[#out + 1] = game end
    end
    table.sort(out, function(a, b) return a.order < b.order end)
    return out
end

function Data.Recent(limit)
    local out = {}
    for _, r in ipairs(Data.Me.recent) do
        local game = Data.Game(r.game)
        if game and Data.Visible(game) then
            out[#out + 1] = {game = game, net = r.net, time = r.time}
            if limit and #out >= limit then break end
        end
    end
    return out
end

function Data.Rakeback(bucket)
    local all = UnifiedGambling.RewardBalances
    local current = istable(all) and all[Data.Mode()] or nil
    local values = istable(current) and current[bucket or "hub"] or nil
    return istable(values) and tonumber(values.balance) or 0
end

function Data.RequestRakeback()
    net.Start("UnifiedGambling.Rakeback.Sync")
    net.SendToServer()
end

local function readWin()
    return {sid64 = net.ReadString(), game = net.ReadString(), bet = net.ReadDouble(), paid = net.ReadDouble(), mult = net.ReadFloat(), time = net.ReadUInt(32)}
end

local function insertTop(w)
    local list = Data.Top[w.game]
    if not list then
        list = {}
        Data.Top[w.game] = list
    end
    local profit, at = w.paid - w.bet, #list + 1
    for i, other in ipairs(list) do
        if profit > other.paid - other.bet then
            at = i
            break
        end
    end
    if at > TOP_MAX then return end
    table.insert(list, at, w)
    list[TOP_MAX + 1] = nil
end

net.Receive("UnifiedGambling.Hub.Me", function()
    local m = Data.Me
    m.wagered, m.profit, m.games, m.won = net.ReadDouble(), net.ReadDouble(), net.ReadUInt(32), net.ReadUInt(32)
    local recent = {}
    for i = 1, net.ReadUInt(4) do recent[i] = {game = net.ReadString(), net = net.ReadDouble(), time = net.ReadUInt(32)} end
    m.recent, m.ready = recent, true
    Data.Rebuild()
    hook.Run("UnifiedGambling.Hub.MeChanged", m)
end)

net.Receive("UnifiedGambling.Hub.Wins", function()
    local feed = {}
    for i = 1, net.ReadUInt(8) do feed[i] = readWin() end
    local top = {}
    for _ = 1, net.ReadUInt(8) do
        local id = net.ReadString()
        local list = {}
        for i = 1, net.ReadUInt(4) do list[i] = readWin() end
        top[id] = list
    end
    Data.Feed, Data.Top = feed, top
    hook.Run("UnifiedGambling.Hub.FeedChanged", feed, top)
end)

net.Receive("UnifiedGambling.Hub.Win", function()
    local feed = Data.Feed
    for _ = 1, net.ReadUInt(8) do
        local w = readWin()
        table.insert(feed, 1, w)
        insertTop(w)
    end
    for i = #feed, FEED_MAX + 1, -1 do feed[i] = nil end
    hook.Run("UnifiedGambling.Hub.FeedChanged", feed, Data.Top)
end)

local function boardKey(sort, game, credits)
    return (credits and "c" or "m") .. ":" .. game .. ":" .. sort
end

function Data.Board(sort, game, credits)
    return Data.Boards[boardKey(sort, game, credits == true)]
end

function Data.RequestBoard(sort, game, credits)
    game = game or "all"
    net.Start("UnifiedGambling.Hub.Leaderboard")
        net.WriteUInt(SORT_ID[sort] or 1, 3)
        net.WriteString(game)
        net.WriteBool(credits == true)
    net.SendToServer()
    return Data.Board(sort, game, credits)
end

net.Receive("UnifiedGambling.Hub.Leaderboard", function()
    local sort, game, credits = SORT[net.ReadUInt(3)] or "wagered", net.ReadString(), net.ReadBool()
    local rows = {}
    for i = 1, net.ReadUInt(8) do
        rows[i] = {sid64 = net.ReadString(), value = net.ReadDouble(), games = net.ReadUInt(32), won = net.ReadUInt(32), plays = net.ReadString()}
    end
    local board = {sort = sort, game = game, credits = credits, rows = rows, rank = net.ReadUInt(8), mine = net.ReadDouble(), at = RealTime()}
    Data.Boards[boardKey(sort, game, credits)] = board
    hook.Run("UnifiedGambling.Hub.BoardChanged", board)
end)

local function pageKey(global, game, credits)
    return (global and "g" or "m") .. (credits and "c" or "$") .. ":" .. game
end

function Data.Page(global, game, credits)
    return Data.Pages[pageKey(global == true, game or "all", credits == true)]
end

function Data.RequestHistory(global, game, credits, more)
    game = game or "all"
    local key = pageKey(global == true, game, credits == true)
    local page = Data.Pages[key]
    local offset = 0
    if more then
        if not page or not page.more or page.loading then return page end
        offset = #page.rows
        if offset % PAGE ~= 0 then return page end
        page.loading = true
    elseif page then
        page.refreshing = true
    end
    net.Start("UnifiedGambling.Hub.History")
        net.WriteBool(global == true)
        net.WriteString(game)
        net.WriteBool(credits == true)
        net.WriteUInt(offset, 16)
    net.SendToServer()
    return page
end

net.Receive("UnifiedGambling.Hub.History", function()
    local global, game, credits, offset = net.ReadBool(), net.ReadString(), net.ReadBool(), net.ReadUInt(16)
    local key = pageKey(global, game, credits)
    local page = Data.Pages[key]
    if offset == 0 or not page then
        page = {global = global, game = game, credits = credits, rows = {}}
        Data.Pages[key] = page
    elseif #page.rows ~= offset then
        page.loading = false
        return
    end
    local rows = page.rows
    for _ = 1, net.ReadUInt(8) do
        rows[#rows + 1] = {id = net.ReadUInt(32), source = net.ReadUInt(1), sid64 = net.ReadString(), game = net.ReadString(), bet = net.ReadDouble(), paid = net.ReadDouble(), mult = net.ReadFloat(), won = net.ReadBool(), time = net.ReadUInt(32)}
    end
    page.more, page.loading, page.refreshing = net.ReadBool(), false, false
    hook.Run("UnifiedGambling.Hub.HistoryChanged", page)
end)

local lastPvP
hook.Add("UnifiedGambling.PlayerCountsUpdated", "UnifiedGambling.Hub.Data", function()
    if Data.View.sort == "popular" then Data.Rebuild() end
end)
hook.Add("UnifiedGambling.CatalogUpdated", "UnifiedGambling.Hub.Data", function() Data.Rebuild() end)
hook.Add("UnifiedGambling.CurrencyChanged", "UnifiedGambling.Hub.Data", function() Data.Rebuild() end)
hook.Add("UnifiedGambling.CreditsChanged", "UnifiedGambling.Hub.Data", function()
    local open = Data.PvPOpen()
    if open == lastPvP then return end
    lastPvP = open
    Data.Rebuild()
end)

return Data

