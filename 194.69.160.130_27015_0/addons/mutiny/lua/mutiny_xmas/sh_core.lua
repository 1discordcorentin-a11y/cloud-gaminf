-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_core.lua
MutinyXmas = MutinyXmas or {}

local X = MutinyXmas

X.Net = {
    State = "MutinyXmas.State",
    Gain = "MutinyXmas.Gain",
    Advent = "MutinyXmas.Advent",
    AdventOpen = "MutinyXmas.AdventOpen",
    AdventReveal = "MutinyXmas.AdventReveal",
    Trader = "MutinyXmas.Trader",
    TraderBuy = "MutinyXmas.TraderBuy",
    Event = "MutinyXmas.Event",
    Present = "MutinyXmas.Present",
    Krampus = "MutinyXmas.Krampus",
    KrampusFX = "MutinyXmas.KrampusFX",
    Snowman = "MutinyXmas.Snowman",
    Snowball = "MutinyXmas.Snowball",
    Tree = "MutinyXmas.Tree",
    Board = "MutinyXmas.Board",
    PetPerk = "MutinyXmas.PetPerk",
    PetFX = "MutinyXmas.PetFX",
    Notice = "MutinyXmas.Notice",
    Menu = "MutinyXmas.Menu",
    Gift = "MutinyXmas.Gift",
    GiftReceived = "MutinyXmas.GiftReceived",
    Feed = "MutinyXmas.Feed",
}

if SERVER then
    for _, name in pairs(X.Net) do
        util.AddNetworkString(name)
    end

    local function Clock()
        SetGlobalInt("MutinyXmas.Clock", os.time() - math.floor(CurTime()))
    end

    Clock()
    timer.Create("MutinyXmas.Clock", 30, 0, Clock)
end

function X.Cfg()
    return X.Config
end

function X.Now()
    if SERVER then return os.time() end

    local base = GetGlobalInt("MutinyXmas.Clock", 0)
    if base == 0 then return os.time() end

    return base + math.floor(CurTime())
end

function X.Override()
    return GetGlobalInt("MutinyXmas.DayOverride", 0)
end

function X.Day(t)
    local forced = X.Override()
    if forced ~= 0 then return forced end

    local d = os.date("!*t", t or X.Now())
    local year = X.Config.Season.Year

    if d.year < year or (d.year == year and d.month < 12) then return 0 end
    if d.year > year then return 99 end

    return d.day
end

function X.DayKey(t)
    local forced = X.Override()
    if forced ~= 0 then return X.Config.Season.Year * 10000 + 1200 + forced end

    local d = os.date("!*t", t or X.Now())

    return d.year * 10000 + d.month * 100 + d.day
end

function X.SecondsToReset(t)
    local now = t or X.Now()
    local d = os.date("!*t", now)

    return 86400 - (d.hour * 3600 + d.min * 60 + d.sec)
end

function X.SeasonStart()
    return os.time({ year = X.Config.Season.Year, month = 12, day = 1, hour = 0, min = 0, sec = 0, isdst = false }) - X.UTCOffset()
end

function X.UTCOffset()
    if X._utcOffset then return X._utcOffset end

    local now = os.time()
    local utc = os.date("!*t", now)
    utc.isdst = false
    X._utcOffset = os.time(utc) - now

    return X._utcOffset
end

function X.Active()
    if GetGlobalBool("MutinyXmas.Forced", false) then return true end

    local day = X.Day()

    return day >= 1 and day <= X.Config.Season.LastDay
end

function X.Before()
    return not X.Active() and X.Day() == 0
end

function X.Comma(n)
    return string.Comma(math.floor(tonumber(n) or 0))
end

function X.Currency(n, short)
    local c = X.Config.Currency
    n = math.floor(tonumber(n) or 0)

    if short then return X.Comma(n) end

    return X.Comma(n) .. " " .. (math.abs(n) == 1 and c.Single or c.Plural)
end

function X.Clock(seconds)
    seconds = math.max(0, math.floor(seconds or 0))

    if seconds >= 86400 then
        return string.format("%dd %02dh", math.floor(seconds / 86400), math.floor(seconds / 3600) % 24)
    end

    if seconds >= 3600 then
        return string.format("%dh %02dm", math.floor(seconds / 3600), math.floor(seconds / 60) % 60)
    end

    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function X.CaseName(id)
    local cases = BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING and BRICKS_SERVER.CONFIG.UNBOXING.Cases
    local case = cases and cases[tonumber(id) or id]

    return case and case.Name
end

function X.ItemName(key)
    if not isstring(key) then return nil end

    local fn = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func and BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey
    if not fn then return nil end

    local ok, item = pcall(fn, key)
    if ok and istable(item) then return item.Name, item end
end

function X.NiceListRewards(week, rank)
    local board = X.Config.Board
    if not board.Weeks[week] or rank < 1 or rank > board.Size then return {} end
    local list = table.Copy(board.Rewards[rank] or board.Rewards.default)
    if rank == 1 then table.insert(list, 1, board.WeeklyPrize[week]) end
    return list
end

X.RetiredTitleFlakes = 75

function X.RewardText(reward)
    if not istable(reward) then return "" end

    local kind = reward.kind
    local n = reward.amount or 1

    if kind == "currency" then return X.Currency(n) end
    if kind == "money" then return DarkRP and DarkRP.formatMoney(n) or ("$" .. X.Comma(n)) end
    if kind == "case" then
        local name = reward.name or X.CaseName(reward.id) or "Case"
        return (n > 1 and (n .. "x ") or "") .. name
    end
    if kind == "item" then
        local accessories = MUTINY_CHRISTMAS_ACCESSORIES
        local accessory = accessories and accessories.ByKey and accessories.ByKey[reward.key]
        local name = (accessory and accessory.name) or reward.name or X.ItemName(reward.key) or "Item"
        return (n > 1 and (n .. "x ") or "") .. name
    end
    if kind == "boost" then return reward.name or (math.floor((reward.mul or 2) * 100 - 100) .. "% " .. X.Config.Currency.Plural .. " for " .. math.floor((reward.seconds or 3600) / 60) .. " minutes") end
    if kind == "title" then return X.Currency(X.RetiredTitleFlakes) end
    if kind == "toy" then return reward.name or "Toy" end

    return reward.name or ""
end

function X.RewardListText(rewards)
    local names = {}
    for _, reward in ipairs(rewards) do names[#names + 1] = X.RewardText(reward) end
    return table.concat(names, ", ")
end

function X.Color(name)
    return X.Config.Colors[name] or color_white
end

