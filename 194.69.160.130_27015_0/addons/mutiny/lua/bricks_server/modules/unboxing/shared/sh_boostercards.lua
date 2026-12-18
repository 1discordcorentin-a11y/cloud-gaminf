-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/shared/sh_boostercards.lua
BRICKS_SERVER.UNBOXING.BoosterCards = BRICKS_SERVER.UNBOXING.BoosterCards or {}
BoosterCards = BRICKS_SERVER.UNBOXING.BoosterCards

BoosterCards.RarityBoostLimits = {
    ["Common"] = {
        rpm = {min = 0.93, max = 1.03},
        recoil = {min = 0.9, max = 1.1},
        accuracy = {min = 0.93, max = 1.03},
        damage = {min = 0.94, max = 1.04},
        mag = {min = 0.93, max = 1.13}
    },

    ["Uncommon"] = {
        rpm = {min = 0.95, max = 1.05},
        recoil = {min = 0.93, max = 1.23},
        accuracy = {min = 0.98, max = 1.58},
        damage = {min = 0.98, max = 1.08},
        mag = {min = 0.95, max = 1.25}
    },

    ["Rare"] = {
        rpm = {min = 1.07, max = 1.17},
        recoil = {min = 1.05, max = 1.45},
        accuracy = {min = 1.25, max = 1.45},
        damage = {min = 1.01, max = 1.11},
        mag = {min = 1.13, max = 1.43}
    },

    ["Epic"] = {
        rpm = {min = 1.15, max = 1.35},
        recoil = {min = 1.11, max = 1.71},
        accuracy = {min = 1.45, max = 1.65},
        damage = {min = 1.03, max = 1.13},
        mag = {min = 1.23, max = 1.43}
    },

    ["Legendary"] = {
        rpm = {min = 1.2, max = 1.40},
        recoil = {min = 1.33, max = 1.93},
        accuracy = {min = 1.55, max = 1.75},
        damage = {min = 1.17, max = 1.27},
        mag = {min = 1.43, max = 1.73}
    },

    ["Mythical"] = {
        rpm = {min = 1.37, max = 1.56},
        recoil = {min = 1.87, max = 2.07},
        accuracy = {min = 1.91, max = 2.07},
        damage = {min = 1.35, max = 1.45},
        mag = {min = 1.71, max = 1.81}
    },

    ["Glitched"] = {
        rpm = {min = 1.45, max = 1.48},
        recoil = {min = 1.49, max = 2.05},
        accuracy = {min = 1.75, max = 2.05},
        damage = {min = 1.23, max = 1.39},
        mag = {min = 1.61, max = 1.81}
    },

    ["Spooky"] = {
        rpm = {min = 1.37, max = 1.60},
        recoil = {min = 1.87, max = 2.07},
        accuracy = {min = 1.91, max = 2.01},
        damage = {min = 1.35, max = 1.50},
        mag = {min = 1.71, max = 1.81}
    },

    ["Festive"] = {
        rpm = {min = 1.37, max = 1.60},
        recoil = {min = 1.87, max = 2.07},
        accuracy = {min = 1.91, max = 2.01},
        damage = {min = 1.35, max = 1.50},
        mag = {min = 1.71, max = 1.81}
    },

    ["Candy"] = {
        rpm = {min = 1.37, max = 1.60},
        recoil = {min = 1.87, max = 2.07},
        accuracy = {min = 1.91, max = 2.01},
        damage = {min = 1.35, max = 1.50},
        mag = {min = 1.71, max = 1.81}
    },

    ["Ethereal"] = {
    rpm = {min = 1.51, max = 1.73},
    recoil = {min = 2.06, max = 2.28},
    accuracy = {min = 2.10, max = 2.21},
    damage = {min = 1.49, max = 1.65},
    mag = {min = 1.88, max = 1.99}
},

    ["Summer"] = {
        rpm = {min = 1.37, max = 1.60},
        recoil = {min = 1.87, max = 2.07},
        accuracy = {min = 1.91, max = 2.01},
        damage = {min = 1.35, max = 1.50},
        mag = {min = 1.71, max = 1.81}
    },

    ["Anniversary"] = {
    rpm = {min = 1.51, max = 1.73},
    recoil = {min = 2.06, max = 2.28},
    accuracy = {min = 2.10, max = 2.21},
    damage = {min = 1.49, max = 1.65},
    mag = {min = 1.88, max = 1.99}
    },

    ["Royal"] = {
    rpm = {min = 1.51, max = 1.73},
    recoil = {min = 2.06, max = 2.28},
    accuracy = {min = 2.10, max = 2.21},
    damage = {min = 1.49, max = 1.65},
    mag = {min = 1.88, max = 1.99}
    }

}

local shortBoostIDs = {
    ["rpm"] = "rp",
    ["recoil"] = "rc",
    ["accuracy"] = "ac",
    ["damage"] = "dm",
    ["mag"] = "ma",

    ["rp"] = "rpm",
    ["rc"] = "recoil",
    ["ac"] = "accuracy",
    ["dm"] = "damage",
    ["ma"] = "mag"
}
BoosterCards.ShortBoostIDs = shortBoostIDs

local DECODE_MAX = 50000
local decodeCache, decodeSize = {}, 0
function BoosterCards:DecodeItem(ID)
    if decodeCache[ID] then
        return decodeCache[ID]
    end

    if decodeSize >= DECODE_MAX then
        decodeCache, decodeSize = {}, 0
    end
    decodeSize = decodeSize + 2

    local originalID = ID

    if string.match(ID, "^BC_%d+S") then
        ID = ID:gsub("^(BC_%d+)S", "%1")
        if decodeCache[ID] then
            decodeCache[originalID] = decodeCache[ID]
            return decodeCache[ID]
        end
    end

    if not ID or string.sub(ID, 1, 3) ~= "BC_" then return end

    local data = {}
    local parts = string.Split(ID, "-")

    data["BaseID"] = tonumber(string.sub(parts[1], 4))
    data["Boosts"] = {}

    for i = 2, #parts do
        local code, digits = string.match(parts[i], "^(%a%a)(%d+)$")
        local id = code and shortBoostIDs[code]

        if not id then continue end

        data["Boosts"][id] = tonumber(digits) / 100
    end

    if #parts == 9 then
        data["UUID"] = parts[#parts - 2]
        data["UnboxerSteamID64"] = parts[#parts - 1]
        data["CreatedAt"] = tonumber(parts[#parts], 16)
    else
        data["UUID"] = parts[#parts - 1]
        data["CreatedAt"] = tonumber(parts[#parts], 16)
    end

    decodeCache[ID] = data
    if originalID ~= ID then
        decodeCache[originalID] = data
    end

    return data
end

