-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/games/sh_credits.lua
UnifiedGambling = UnifiedGambling or {}
UnifiedGambling.Credits = UnifiedGambling.Credits or {}
UnifiedGambling.Wallet = UnifiedGambling.Wallet or {}

local C, W = UnifiedGambling.Credits, UnifiedGambling.Wallet

W.CASH, W.CREDITS = "cash", "credits"

C.XeninId = { cash = "DarkRP", credits = "Credits" }

C.HiddenGames = {
    coinflip = true,
    russianroulette = true,
    jackpot = true,
}

C.PvPGames = { coinflip = true, russianroulette = true, jackpot = true }

C.Config = C.Config or {}
C.Config.MinDeposit = 100000
C.Config.PoolDecay = 1
C.Config.PvPRake = 0.05
C.Config.PageSize = 48

C.Reasons = {
    not_item = "This item cannot be deposited",
    not_accepted = "Cases, keys, nametags and currency items cannot be deposited",
    antique = "Antique items cannot be deposited",
    storage_rented = "Storage units and rentals cannot be deposited",
    collateral = "This item is locked as loan collateral",
    default_booster = "Your default gun cannot be deposited",
    booster_loading = "Loading your guns, try again in a moment",
    legacy_key = "Old item version, it cannot be deposited",
    no_price = "No price for this item yet",
    price_stale = "Prices are updating, try again soon",
    too_cheap = "Worth less than the " .. string.Comma(C.Config.MinDeposit) .. " CR minimum",
    below_rarity = "Only Legendary or better items and crystals can be deposited",
    not_wanted = "The shop only takes guns players want, so scrap or sell this one instead",
    not_wanted_item = "The shop only takes items players want, so sell or keep this one instead",
    too_new = "Too new to deposit, try again later",
    out_of_spec = "Stats are outside the usual range for this rarity",
    bad_stats = "The stats on this item could not be read, ask staff",
    duplicate = "A duplicate copy of this item was found, ask staff",
    burned_dupe = "A copy of this item was already destroyed by the shop, ask staff",
    crystal_unpriced = "The crystal on this gun has no price yet",
    pool_full = "The shop has enough of these right now",
    mint_budget = "Deposits are full for today, try again tomorrow",
    whole_stack = "Customised stacks must be deposited whole",
    trade_active = "Finish your trade first",
    trade_banned = "You are trade banned",
    frozen = "Your credits are on hold, ask staff",
    in_arena = "Leave the arena first",
    inventory_loading = "Your inventory is still loading",
    account_loading = "Checking your account, try again in a few seconds",
    db_busy = "Inventory sync is busy, try again",
    busy = "Finishing your last request",
    not_owned = "Inventory changed, try again",
    disabled = "Deposits are closed right now",
}

C.ShortReason = {
    picked = "Picked",
    too_cheap = "Too cheap",
    below_rarity = "Too low",
    not_wanted = "Not wanted",
    not_wanted_item = "Not wanted",
    too_new = "Too new",
    no_price = "No price",
    price_stale = "Updating",
    crystal_unpriced = "No price",
    inventory_loading = "Loading",
    booster_loading = "Loading",
    account_loading = "Loading",
    db_busy = "Busy",
    busy = "Busy",
    not_item = "Locked",
    not_accepted = "Locked",
    antique = "Antique",
    storage_rented = "Locked",
    collateral = "Loan",
    default_booster = "Default",
    legacy_key = "Old item",
    out_of_spec = "Odd stats",
    bad_stats = "Odd stats",
    duplicate = "Duplicate",
    burned_dupe = "Duplicate",
    pool_full = "Shop full",
    mint_budget = "Closed",
    whole_stack = "Stack",
    trade_active = "Trading",
    trade_banned = "Banned",
    frozen = "On hold",
    in_arena = "In arena",
    not_owned = "Changed",
    disabled = "Closed",
}

local function finiteOrZero(n)
    n = tonumber(n) or 0
    if n ~= n or n == math.huge or n == -math.huge then return 0 end
    return n
end

local function wholeTowardZero(n)
    if n < 0 then return -math.floor(-n) end
    return math.floor(n)
end

function W.Format(n, cur)
    n = finiteOrZero(n)
    if cur == W.CREDITS then
        return string.Comma(wholeTowardZero(n)) .. " CR"
    end
    if DarkRP and DarkRP.formatMoney then
        return DarkRP.formatMoney(n)
    end
    return "$" .. string.Comma(wholeTowardZero(n))
end

function W.Short(n, cur)
    n = finiteOrZero(n)
    local sign = n < 0 and "-" or ""
    local a = math.abs(n)
    local credits = cur == W.CREDITS
    local body
    if a >= 1e9 then
        body = string.format("%.2fB", a / 1e9)
    elseif a >= 1e6 then
        body = string.format("%.2fM", a / 1e6)
    elseif a >= 1e3 then
        body = string.format("%.1fK", a / 1e3)
    else
        body = string.Comma(credits and math.floor(a) or a)
    end
    if credits then
        return sign .. body .. " CR"
    end
    return sign .. "$" .. body
end

