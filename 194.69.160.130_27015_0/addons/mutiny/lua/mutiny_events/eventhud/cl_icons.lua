-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/eventhud/cl_icons.lua
local CDN = "https://cdn.mty.gg/"
local DDIR = "mutiny_evticons"
local MAP = {
    ["icon16/money.png"]              = "mty_evt_money",
    ["icon16/money_dollar.png"]       = "mty_evt_dollar",
    ["icon16/money_delete.png"]       = "mty_evt_money",
    ["icon16/shield.png"]             = "mty_evt_shield",
    ["icon16/award_star_gold_3.png"]  = "mty_evt_medal",
    ["icon16/award_star_silver_3.png"]= "mty_evt_medal",
    ["icon16/award_star_bronze_3.png"]= "mty_evt_medal",
    ["icon16/star.png"]               = "mty_evt_star",
    ["icon16/clock.png"]              = "mty_evt_clock",
    ["icon16/comments.png"]           = "mty_evt_comments",
    ["icon16/lightning.png"]          = "mty_evt_lightning",
    ["icon16/heart.png"]              = "mty_evt_heart",
    ["icon16/error.png"]              = "mty_evt_error",
    ["icon16/exclamation.png"]        = "mty_evt_exclamation",
    ["icon16/information.png"]        = "mty_evt_information",
    ["icon16/weather_sun.png"]        = "mty_evt_sun",
    ["icon16/weather_clouds.png"]     = "mty_evt_clouds",
    ["icon16/world.png"]              = "mty_evt_world",
    ["icon16/group.png"]              = "mty_evt_group",
    ["icon16/bomb.png"]               = "mty_evt_bomb",
    ["icon16/coins.png"]              = "mty_evt_coins",
    ["icon16/pill.png"]               = "u/pqramufvhv",
}

file.CreateDir(DDIR)

MutinyEvent = MutinyEvent or {}

local mats = {}
local fetching = {}

local function isPng(b) return b and #b > 8 and b:sub(1, 4) == "\137PNG" end
local function relFor(id) return DDIR .. "/" .. id:gsub("[^%w_%-]", "_") .. ".png" end

local function tryLoad(silk, id)
    local rel = relFor(id)
    if file.Exists(rel, "DATA") then
        local mat = Material("../data/" .. rel, "smooth mips")
        if mat and not mat:IsError() then
            mats[silk] = mat
            return mat
        end
        file.Delete(rel)
    end
    return nil
end

local function ensure(silk)
    if not silk or silk == "" then return nil end
    local id = MAP[silk]
    if not id then return nil end
    if mats[silk] then return mats[silk] end
    local mat = tryLoad(silk, id)
    if mat then return mat end
    if not fetching[id] then
        fetching[id] = true
        http.Fetch(CDN .. id .. ".png", function(body, _, _, code)
            fetching[id] = nil
            if code == 200 and isPng(body) then
                file.Write(relFor(id), body)
                tryLoad(silk, id)
            end
        end, function() fetching[id] = nil end)
    end
    return nil
end

function MutinyEvent.HQIcon(silk)
    return ensure(silk)
end

function MutinyEvent.HQPath(silk)
    if ensure(silk) then
        return "../data/" .. relFor(MAP[silk])
    end
    return nil
end

for silk in pairs(MAP) do ensure(silk) end

local function InstallShowWrap()
    if MutinyEvent._showWrapped or not isfunction(MutinyEvent.Show) then return end
    local orig = MutinyEvent.Show
    MutinyEvent.Show = function(opts)
        if istable(opts) and opts.icon and opts.icon ~= "" then
            if MTLuck.Titles[tostring(opts.title or "")] then
                opts.icon = ""
            else
                local hq = MutinyEvent.HQPath(opts.icon)
                if hq then opts.icon = hq end
            end
        end
        return orig(opts)
    end
    MutinyEvent._showWrapped = true
end

hook.Add("PostGamemodeLoaded", "MutinyEvent.HQShow", InstallShowWrap)
if GAMEMODE then InstallShowWrap() end

