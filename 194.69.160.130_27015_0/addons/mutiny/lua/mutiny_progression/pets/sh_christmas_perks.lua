-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/pets/sh_christmas_perks.lua
local P = MUTINY_HALLOWEEN_PET_PERKS
MUTINY_CHRISTMAS_PET_PERKS = MUTINY_CHRISTMAS_PET_PERKS or {}
local XP = MUTINY_CHRISTMAS_PET_PERKS
XP.VEIL = "MutinyXmas.PetVeil"
XP.SniffLife = 10
XP.VeilSpeed = 1.25

local Num = P.Num

local function Metres(units)
    return math.Round(units * .01905)
end

P.Register("lanternfox", {name = "Lamplight", color = Color(230, 175, 94), icon = "scb/emojis/izakaya_lantern.png", christmas = true},
    function(f) return {cooldown = 14, range = math.Round(2150 * f), marks = 1} end,
    function(s) return "The lantern lights your path. Every " .. s.cooldown .. " seconds it marks the closest Christmas present within " .. Metres(s.range) .. " metres." end)
P.Register("postpenguin", {name = "Special Delivery", color = Color(110, 167, 177), icon = "scb/emojis/incoming_envelope.png", christmas = true},
    function(f) return {relief = math.Round(.75 * f, 2)} end,
    function(s) return "Carrying a Christmas present slows you " .. math.Round(s.relief * 100) .. "% less." end)
P.Register("snowshoehare", {name = "Soft Landing", color = Color(218, 205, 184), icon = "scb/emojis/footprints.png", christmas = true},
    function(f) return {cushion = math.Round(18 * f), cooldown = 25} end,
    function(s) return "Your snowshoes absorb up to " .. s.cushion .. " fall damage on landing. Recharges in " .. s.cooldown .. " seconds." end)
P.Register("reindeercalf", {name = "Sleigh Bound", color = Color(226, 72, 72), icon = "scb/emojis/bell.png", christmas = true},
    function(f) return {cooldown = math.Round(8 / f), push = 330, carry = 2} end,
    function(s) return "Jump while sprinting to bound far forward like a sleigh reindeer. Recharges in " .. s.cooldown .. " seconds. During Christmas you can carry two presents at once." end)
P.Register("gingerhound", {name = "Good Nose", color = Color(222, 150, 84), icon = "bricks_server/search.png", christmas = true},
    function(f) return {cooldown = 20, range = math.Round(3000 * f), marks = 3} end,
    function(s) return "Every " .. s.cooldown .. " seconds your hound sniffs out the nearest loot within " .. Metres(s.range) .. " metres, such as dropped money, care packages, ore rocks, trash and presents, and marks up to " .. s.marks .. " for you for " .. XP.SniffLife .. " seconds." end)
P.Register("yulecat", {name = "Ninth Life", color = Color(255, 204, 72), icon = "bricks_server/heart.png", christmas = true},
    function(f) return {absorb = math.Round(30 * f), heal = math.Round(30 * f), cooldown = 150} end,
    function(s) return "A combat hit that would kill you leaves you on 1 health instead, as long as it overkills by " .. s.absorb .. " or less, then you heal " .. s.heal .. ". Recharges in " .. s.cooldown .. " seconds." end)
P.Register("krampusimp", {name = "Naughty List", color = Color(206, 60, 52), icon = "bricks_server/flag.png", christmas = true},
    function(f) return {active = math.Round(6 * f, 1)} end,
    function(s) return "Anyone who lands a combat hit on you goes on your naughty list and is marked for you through walls for " .. Num(s.active) .. " seconds." end)
P.Register("frostsprite", {name = "Snow Veil", color = Color(130, 206, 255), icon = "scb/emojis/snowflake.png", christmas = true},
    function(f) return {active = math.Round(4 * f, 1), cooldown = 90, slow = math.Round(1 - f, 2)} end,
    function(s)
        local snow = s.slow <= 0 and "snowballs cannot slow you" or ("snowballs slow you " .. math.Round((1 - s.slow) * 100) .. "% less")
        return "Dropping below 40% health from a combat hit bursts you into a thick snow cloud for " .. Num(s.active) .. " seconds and quickens your step. Recharges in " .. s.cooldown .. " seconds. During Christmas " .. snow .. "."
    end)
P.Register("puddingslime", {name = "Second Helping", color = Color(180, 120, 255), icon = "scb/emojis/custard.png", christmas = true},
    function(f) return {heal = math.Round(35 * f), armour = math.Round(25 * f), cooldown = 30} end,
    function(s) return "Combat kills restore " .. s.heal .. " health and " .. s.armour .. " armour. Recharges in " .. s.cooldown .. " seconds." end)

local VEIL, SPEED, CurTime = XP.VEIL, XP.VeilSpeed, CurTime
hook.Add("SetupMove", "MutinyChristmasPetPerks.Veil", function(ply, mv)
    if ply:GetNW2Float(VEIL, 0) <= CurTime() then return end
    mv:SetMaxSpeed(mv:GetMaxSpeed() * SPEED)
    mv:SetMaxClientSpeed(mv:GetMaxClientSpeed() * SPEED)
end)

