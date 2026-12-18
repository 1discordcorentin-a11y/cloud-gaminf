-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_gun_rentals.lua
BRS_RENTALS = BRS_RENTALS or {}
BRS_RENTALS.Held = BRS_RENTALS.Held or {}
BRS_RENTALS.MyListings = BRS_RENTALS.MyListings or {}
BRS_RENTALS.Browse = BRS_RENTALS.Browse or {}
BRS_RENTALS.History = BRS_RENTALS.History or {}
BRS_RENTALS.HistoryTotals = BRS_RENTALS.HistoryTotals or {}
BRS_RENTALS.HistoryEarned = BRS_RENTALS.HistoryEarned or 0
BRS_RENTALS.HistoryRentals = BRS_RENTALS.HistoryRentals or 0

BRS_RENTALS.MinHours = 1
BRS_RENTALS.MaxHours = 720
BRS_RENTALS.DefaultMinHours = 1
BRS_RENTALS.DefaultMaxHours = 24

function BRS_RENTALS.IsRentableGun()
    return false
end

function BRS_RENTALS.IsRented(globalKey)
    return isstring(globalKey) and string.sub(globalKey, 1, 7) == "RENTED_"
end

function BRS_RENTALS.FormatHours(hours)
    hours = math.floor(tonumber(hours) or 0)
    if hours <= 0 then return "0 hours" end

    if hours % 24 == 0 then
        local days = hours / 24
        return days .. (days == 1 and " day" or " days")
    end

    return hours .. (hours == 1 and " hour" or " hours")
end

function BRS_RENTALS.FormatTimeLeft(expiry)
    local now = (BRICKS_SERVER.Func.GetServerTime and BRICKS_SERVER.Func.GetServerTime()) or os.time()
    local left = (expiry or 0) - now
    if left <= 0 then return "expired" end

    local days = math.floor(left / 86400)
    local hours = math.floor((left % 86400) / 3600)
    local mins = math.floor((left % 3600) / 60)

    if days > 0 then
        return days .. "d " .. hours .. "h left"
    elseif hours > 0 then
        return hours .. "h " .. mins .. "m left"
    elseif mins > 0 then
        return mins .. "m left"
    end
    return "under a minute left"
end

net.Receive("BRS.Net.RentPlayerSync", function()
    local data = net.ReadTable() or {}
    BRS_RENTALS.Held = data.held or {}
    BRS_RENTALS.MyListings = data.listings or {}
    BRS_RENTALS.Earnings = tonumber(data.earnings) or 0
    if not data.quiet then hook.Run("BRS.Hooks.FillUnboxingInventory") end
    hook.Run("BRS.Hooks.RentalsUpdated")
end)

if express and express.Receive then
    express.Receive("BRS.Net.RentBrowse", function(data)
        if not data or not istable(data) then return end
        BRS_RENTALS.Browse = data.list or {}
        BRS_RENTALS.BrowseLoaded = true
        hook.Run("BRS.Hooks.RentalsBrowseUpdated")
    end)
end

function BRS_RENTALS.RequestBrowse()
    net.Start("BRS.Net.RentBrowseRequest")
    net.SendToServer()
end

function BRS_RENTALS.FormatWhen(ts)
    ts = math.floor(tonumber(ts) or 0)
    if ts <= 0 then return "" end

    local now = (BRICKS_SERVER.Func.GetServerTime and BRICKS_SERVER.Func.GetServerTime()) or os.time()
    local ago = now - ts
    if ago < 60 then return "just now" end

    local days = math.floor(ago / 86400)
    if days >= 1 then
        return days .. (days == 1 and " day ago" or " days ago")
    end

    local hours = math.floor(ago / 3600)
    if hours >= 1 then
        return hours .. (hours == 1 and " hour ago" or " hours ago")
    end

    local mins = math.floor(ago / 60)
    return mins .. (mins == 1 and " min ago" or " mins ago")
end

function BRS_RENTALS.RequestHistory()
    net.Start("BRS.Net.RentHistoryRequest")
    net.SendToServer()
end

net.Receive("BRS.Net.RentHistory", function()
    local totals = {}
    local totalEarned, totalRentals = 0, 0

    local totalCount = net.ReadUInt(12)
    for i = 1, totalCount do
        local itemKey = net.ReadString()
        local rentals = net.ReadUInt(16)
        local earned = net.ReadDouble()
        local paid = net.ReadDouble()

        totals[itemKey] = { rentals = rentals, earned = earned, paid = paid }
        totalEarned = totalEarned + earned
        totalRentals = totalRentals + rentals
    end

    local list = {}
    local count = net.ReadUInt(12)
    for i = 1, count do
        list[i] = {
            itemKey = net.ReadString(),
            renterSID = net.ReadString(),
            renterName = net.ReadString(),
            hours = net.ReadUInt(16),
            paid = net.ReadDouble(),
            earned = net.ReadDouble(),
            ts = net.ReadUInt(32),
        }
    end

    BRS_RENTALS.History = list
    BRS_RENTALS.HistoryTotals = totals
    BRS_RENTALS.HistoryEarned = totalEarned
    BRS_RENTALS.HistoryRentals = totalRentals
    BRS_RENTALS.HistoryLoaded = true

    hook.Run("BRS.Hooks.RentalsHistoryUpdated")
end)

