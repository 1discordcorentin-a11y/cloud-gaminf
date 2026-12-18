-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/gameplay/sh_scrap_currency.lua
BRICKS_SERVER = BRICKS_SERVER or {}
BRICKS_SERVER.DEVCONFIG = BRICKS_SERVER.DEVCONFIG or {}
BRICKS_SERVER.DEVCONFIG.Currencies = BRICKS_SERVER.DEVCONFIG.Currencies or {}

local function getScrap(ply)
    if not IsValid(ply) then return 0 end
    if SERVER then
        return math.max((ply.BRS_SCRAP_CACHED or 0) - (ply.BRS_SCRAP_INFLIGHT or 0), 0)
    end
    if ply == LocalPlayer() then
        return BRS_PLAYER_SCRAP or 0
    end
    return 0
end

local function addScrap(ply, amount, callback)
    if not IsValid(ply) or not SERVER then return end
    amount = math.floor(tonumber(amount) or 0)
    if amount == 0 then return end
    if amount > 0 then
        ply:AddScrap(amount)
        return
    end

    local sid = ply:SteamID64()
    ply:TakeScrap(-amount, function(ok)
        if not ok then
            ErrorNoHalt("[BRS Scrap] Atomic debit of " .. (-amount) .. " scrap failed for " .. sid .. "\n")
            if IsValid(ply) then
                BRICKS_SERVER.Func.SendTopNotification(ply, "Your scrap could not be taken, you did not have enough.", 5, Color(255, 0, 0))
            end
        end
        if callback then callback(ok) end
    end)
end

local function formatScrap(amount)
    return string.Comma(math.floor(amount or 0)) .. " Scrap"
end

BRICKS_SERVER.DEVCONFIG.Currencies["scrap"] = {
    Title = "Scrap",
    getFunction = getScrap,
    addFunction = addScrap,
    atomic = true,
    formatFunction = formatScrap,
}

