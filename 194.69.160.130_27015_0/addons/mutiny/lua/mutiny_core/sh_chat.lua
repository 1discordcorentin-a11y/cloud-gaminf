-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/sh_chat.lua
MutinyChat = MutinyChat or {}
local C = MutinyChat
C.Version = 2026101801

local blue = Color(52, 152, 219)
local white = Color(255, 255, 255)
local aliases = {
    Accessories = { "SH Accessories" },
    Admin = { "SAM", "GAS", "GModAdminSuite" },
    Ammo = { "UniversalAmmo", "Universal Ammo" },
    Arena = { "tArena" },
    Bank = { "UnifiedVault" },
    Beartrap = { "Bear Trap" },
    Blackjack = { "Live Blackjack" },
    Blacklist = { "JBlacklist" },
    ["Case Battles"] = { "MUTINY BATTLES" },
    Chess = { "Checkers", "a board game" },
    Competitive = { "MUTINY Comp" },
    Decals = { "BLUE'S DECALS" },
    Duplicator = { "AdvDupe2", "Advanced Duplicator 2" },
    Keypads = { "bKeypads" },
    Lean = { "Lean Production" },
    Permissions = { "OpenPermissions" },
    Pharmacy = { "BP", "Dr Kleiner", "Dr. Kleiner" },
    Redsushi = { "SLOT" },
    Refunds = { "Refund" },
    Reports = { "Report" },
    Tax = { "Tax System" },
    ["Third Person"] = { "!ThirdPerson", "ThirdPerson" },
    Titles = { "Title Store" },
    Trader = { "Silas" },
    Vault = { "Vault Display", "PerfectVault" },
    Casino = { "PerfectCasino", "mutiny_gambling_report" },
    Addons = { "RDV", "zclib" },
    Coup = { "MayorCoup" }
}
local colours = { blue = true, white = true, red = true, green = true, orange = true, yellow = true, purple = true, pink = true, cyan = true, grey = true, gray = true, black = true }
local function label(value)
    return string.lower((value:gsub("^%s+", ""):gsub("%s+$", "")))
end
local function known(value, feature)
    value = label(value)
    if value == "mutiny" or value:match("^mutiny%s+") or value == label(feature) then return true end
    for _, name in ipairs(aliases[feature] or {}) do
        if value == label(name) then return true end
    end
    return false
end
local function project(raw)
    local chars, offsets = {}, {}
    local i = 1
    while i <= #raw and #chars < 256 do
        local stop = raw:find("}", i, true)
        local colour, body = raw:sub(i):match("^%{([%a]+)%s*(.-)%}")
        if raw:sub(i, i) == "{" and stop and colours[colour] then
            local begin = stop - #body
            for j = begin, stop - 1 do
                chars[#chars + 1] = raw:sub(j, j)
                offsets[#chars] = j
            end
            if #chars > 0 then offsets[#chars] = stop end
            i = stop + 1
        else
            chars[#chars + 1] = raw:sub(i, i)
            offsets[#chars] = i
            i = i + 1
        end
    end
    return table.concat(chars), offsets
end
local function prefix(raw, feature)
    local plain, offsets = project(raw)
    local finish = plain:match("^%s*MUTINY%s*[^|%[%]{}:\r\n]*|%s*()")
    if finish then return offsets[finish - 1] or 0, true end
    local name
    name, finish = plain:match("^%s*%[([^%]]+)%]%s*[:|]?%s*()")
    if not name then name, finish = plain:match("^%s*%(([^%)]+)%)%s*[:|]?%s*()") end
    if not name then name, finish = plain:match("^%s*([^|:\r\n]+)%s*[:|]%s*()") end
    if name and known(name, feature) then return offsets[finish - 1] or 0, false end
    return 0, false
end

function C.Format(feature, message)
    message = tostring(message or "")
    local consumed, formatted = prefix(message, feature)
    if formatted then
        if message:match("^%s*MUTINY") then
            return "{blue " .. message:sub(1, consumed):gsub("%s+$", "") .. "} " .. message:sub(consumed + 1)
        end
        return message
    end
    return "{blue MUTINY " .. feature .. " |} " .. message:sub(consumed + 1)
end

function C.Parts(feature, ...)
    local count = select("#", ...)
    local args, text = { ... }, {}
    local length = 0
    for i = 1, count do
        local value = args[i]
        if isstring(value) then
            text[#text + 1] = value
            length = length + #value
            if length >= 256 then break end
        elseif value ~= nil and value ~= false and value ~= chat and not IsColor(value) then
            break
        end
    end
    local consumed, formatted = prefix(table.concat(text), feature)
    if formatted then return ... end
    local out = { blue, "MUTINY " .. feature .. " | ", white }
    local n = 3
    for i = 1, count do
        local value = args[i]
        if isstring(value) and consumed > 0 then
            local take = math.min(consumed, #value)
            consumed = consumed - take
            value = value:sub(take + 1)
        end
        if value ~= chat then
            n = n + 1
            out[n] = value
        end
    end
    return unpack(out, 1, n)
end

function C.AddText(feature, ...)
    return chat.AddText(C.Parts(feature, ...))
end

function C.SAMParts(message, values, ...)
    if message == "pm_to" or message == "pm_from" or message == "to_admins" then return ... end
    local report = isstring(message) and message:match("^report_") or istable(values) and values.S == "Report"
    return C.Parts(report and "Reports" or "Admin", ...)
end

function C.SAM(message, values, ...)
    return chat.AddText(C.SAMParts(message, values, ...))
end

