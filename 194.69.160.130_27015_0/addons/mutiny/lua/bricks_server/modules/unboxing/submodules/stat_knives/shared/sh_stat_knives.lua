-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/stat_knives/shared/sh_stat_knives.lua
BRICKS_SERVER.UNBOXING = BRICKS_SERVER.UNBOXING or {}
BRICKS_SERVER.UNBOXING.StatKnives = BRICKS_SERVER.UNBOXING.StatKnives or {}
local StatKnives = BRICKS_SERVER.UNBOXING.StatKnives

StatKnives.AbsorbDamageRatio = 5

StatKnives.RarityStatLimits = {
    ["Common"]    = { speed = {min = 1.00, max = 1.05}, absorb = {min =  4, max =  10}, recharge = {min =  4, max =  6} },
    ["Uncommon"]  = { speed = {min = 1.03, max = 1.10}, absorb = {min =  9, max =  16}, recharge = {min =  7, max = 10} },
    ["Rare"]      = { speed = {min = 1.08, max = 1.18}, absorb = {min = 15, max =  24}, recharge = {min = 12, max = 16} },
    ["Epic"]      = { speed = {min = 1.15, max = 1.25}, absorb = {min = 22, max =  34}, recharge = {min = 17, max = 22} },
    ["Legendary"] = { speed = {min = 1.25, max = 1.33}, absorb = {min = 34, max =  50}, recharge = {min = 22, max = 26} },
    ["Glitched"]  = { speed = {min = 1.34, max = 1.40}, absorb = {min = 56, max =  72}, recharge = {min = 26, max = 29} },
    ["Mythical"]  = { speed = {min = 1.42, max = 1.50}, absorb = {min = 84, max = 100}, recharge = {min = 30, max = 33} },
}

StatKnives.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Glitched", "Mythical" }

StatKnives.KnifeTypes = {
    karambit  = { display = "Karambit Knife",   class_prefix = "csgo_karambit"  },
    bayonet   = { display = "Bayonet Knife",    class_prefix = "csgo_bayonet"   },
    butterfly = { display = "Butterfly Knife",  class_prefix = "csgo_butterfly" },
    huntsman  = { display = "Huntsman Knife",   class_prefix = "csgo_huntsman"  },
    falchion  = { display = "Falchion Knife",   class_prefix = "csgo_falchion"  },
    m9        = { display = "M9 Bayonet Knife", class_prefix = "csgo_m9"        },
    flip      = { display = "Flip Knife",       class_prefix = "csgo_flip"      },
    daggers   = { display = "Shadow Daggers",   class_prefix = "csgo_daggers"   },
}

local KnifeClassLookup = nil
function StatKnives:IsStatKnifeWeaponClass(class)
    if not class then return false end
    if not KnifeClassLookup then
        KnifeClassLookup = {}
        for k, kt in pairs(self.KnifeTypes) do
            KnifeClassLookup[kt.class_prefix] = k
        end
    end
    for prefix, key in pairs(KnifeClassLookup) do
        if class == prefix or string.sub(class, 1, #prefix + 1) == prefix .. "_" then
            return true, key
        end
    end
    return false
end

StatKnives.ShortStatIDs = {
    ["speed"]    = "sp",
    ["absorb"]   = "ab",
    ["recharge"] = "rg",
    ["sp"]       = "speed",
    ["ab"]       = "absorb",
    ["rg"]       = "recharge",
}

local function StripNonNumbers(s)
    s = tostring(s or "")
    return (s:gsub("%D", ""))
end

function StatKnives:StripRentPrefix(id)
    if type(id) ~= "string" then return id end
    if string.sub(id, 1, 10) == "RENTED_SK_" then return string.sub(id, 8) end
    return id
end

function StatKnives:DecodeID(id)
    if type(id) ~= "string" then return end
    id = self:StripRentPrefix(id)
    if string.sub(id, 1, 3) ~= "SK_" then return end

    local rest = string.sub(id, 4)
    local parts = string.Explode("-", rest)
    if #parts < 5 then return end

    local globalKey = tonumber(parts[1])
    if not globalKey then return end

    local stats = {}
    for i = 2, 4 do
        local seg = parts[i] or ""
        local short = string.sub(seg, 1, 2)
        local valStr = string.sub(seg, 3)
        local valNum = tonumber(valStr)
        local longKey = self.ShortStatIDs[short]
        if longKey and valNum then
            if longKey == "speed" then
                stats.speed = valNum / 100
            elseif longKey == "absorb" then
                stats.absorb = valNum
            elseif longKey == "recharge" then
                stats.recharge = valNum / 10
            end
        end
    end

    if not (stats.speed and stats.absorb and stats.recharge) then return end

    local randomID    = parts[5]
    local steamID64   = parts[6]
    local time        = parts[7] and tonumber(parts[7], 16) or nil

    return {
        globalKey = globalKey,
        stats = stats,
        randomID = randomID,
        steamID64 = steamID64,
        time = time,
    }
end

function StatKnives:IsStatKnifeID(id)
    if type(id) ~= "string" then return false end
    return string.sub(id, 1, 3) == "SK_" or string.sub(id, 1, 10) == "RENTED_SK_"
end

function StatKnives:GetItemFromGlobalKey(globalKey)
    if isstring(globalKey) and self:IsStatKnifeID(globalKey) then
        local decoded = self:DecodeID(globalKey)
        if not decoded then return end
        return BRICKS_SERVER.CONFIG.UNBOXING.Items[decoded.globalKey], decoded
    end
    local n = tonumber(StripNonNumbers(globalKey))
    if not n then return end
    return BRICKS_SERVER.CONFIG.UNBOXING.Items[n]
end

function StatKnives:GetStatRollQuality(rarity, statKey, value)
    local limits = self.RarityStatLimits[rarity]
    if not limits or not limits[statKey] then return 0.5 end
    local lo, hi = limits[statKey].min, limits[statKey].max
    if hi == lo then return 1.0 end
    return math.Clamp((value - lo) / (hi - lo), 0, 1)
end

