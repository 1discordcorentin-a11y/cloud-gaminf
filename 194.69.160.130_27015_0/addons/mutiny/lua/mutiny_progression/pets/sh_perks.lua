-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/pets/sh_perks.lua
MUTINY_HALLOWEEN_PET_PERKS = MUTINY_HALLOWEEN_PET_PERKS or {}
local P = MUTINY_HALLOWEEN_PET_PERKS
P.Version = 2
P.FXRead = P.FXRead or {}
P.FXWrite = P.FXWrite or {}
P.ExtraFX = P.ExtraFX or {}
P.RarityScale = {Common = .4, Uncommon = .5, Rare = .6, Epic = .7, Legendary = .8, Glitched = .9, Mythical = 1}
P.Definitions = {}

local formulas, texts, cache = {}, {}, {}

function P.Stats(species, rarity)
    local fn = formulas[species or '']
    if not fn then return end
    local scale = P.RarityScale[rarity or '']
    if not scale then return fn(P.RarityScale.Common) end
    local byRarity = cache[species]
    local stats = byRarity[rarity]
    if not stats then
        stats = fn(scale)
        byRarity[rarity] = stats
    end
    return stats
end

function P.Describe(species, rarity)
    local stats = P.Stats(species, rarity)
    if not stats then return '' end
    return texts[species](stats) .. (rarity ~= 'Mythical' and ' Stronger at higher rarity.' or '')
end

function P.Register(species, definition, formula, text)
    formulas[species], texts[species], cache[species] = formula, text, {}
    local def = table.Copy(definition)
    def.description = P.Describe(species, 'Mythical')
    P.Definitions[species] = def
end

local function Num(value)
    return tostring(math.Round(value, 1))
end
P.Num = Num

P.Register('werewolfpup', {name = 'Blood Moon', color = Color(232, 110, 95)},
    function(f) return {leech = .15 * f, perHit = 12 * f, perSecond = 30 * f} end,
    function(s) return 'Heal for ' .. Num(s.leech * 100) .. '% of combat damage dealt. Up to ' .. Num(s.perHit) .. ' health per hit and ' .. Num(s.perSecond) .. ' per second.' end)
P.Register('candygolem', {name = 'Emergency Treat', color = Color(255, 182, 108)},
    function(f) return {heal = math.Round(35 * f), armour = math.Round(25 * f), cooldown = 60} end,
    function(s) return 'After surviving a combat hit below 40% health, recover ' .. s.heal .. ' health and gain ' .. s.armour .. ' armour. ' .. s.cooldown .. '-second cooldown.' end)
P.Register('nightmarepony', {name = 'Hellstride', color = Color(255, 133, 67)},
    function(f) return {cooldown = math.Round(8 / f)} end,
    function(s) return 'Press jump again in mid-air for an extra jump and forward burst. Once per flight; ' .. s.cooldown .. '-second cooldown.' end)
P.Register('gargoyle', {name = 'Stoneward', color = Color(178, 180, 205)},
    function(f) return {shield = math.Round(60 * f), recharge = 30} end,
    function(s) return 'A stone ward absorbs ' .. s.shield .. ' combat damage. It fully recharges after ' .. s.recharge .. ' seconds without a combat hit.' end)
P.Register('bonebowl', {name = 'Soul Well', color = Color(121, 220, 245)},
    function(f) return {heal = math.Round(12 * f), cooldown = 8} end,
    function(s) return 'Restore ' .. s.heal .. ' health to yourself and nearby gangmates every ' .. s.cooldown .. ' seconds when needed. Also extinguishes you. Allies must be close and visible.' end)
P.Register('bansheekitten', {name = 'Phase Veil', color = Color(186, 201, 255)},
    function(f) return {active = math.Round(3 * f, 1), block = math.Round(75 * f), cooldown = 45} end,
    function(s) return 'A combat hit triggers 80% combat damage resistance for ' .. Num(s.active) .. ' seconds, including that hit, blocking up to ' .. s.block .. ' damage. ' .. s.cooldown .. '-second cooldown.' end)

