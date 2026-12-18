-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/mayorcoup/sh_init.lua
MAYORCOUP = MAYORCOUP or {}

include("sh_config.lua")

MAYORCOUP.STATE_INACTIVE = 0
MAYORCOUP.STATE_COUNTDOWN = 1
MAYORCOUP.STATE_ACTIVE = 2

function MAYORCOUP.FormatMoney(amount)
    if amount >= 1000000000 then
        return string.format("$%.2fB", amount / 1000000000)
    elseif amount >= 1000000 then
        return string.format("$%.2fM", amount / 1000000)
    elseif amount >= 1000 then
        return string.format("$%.2fK", amount / 1000)
    else
        return "$" .. amount
    end
end

function MAYORCOUP.FormatTime(seconds)
    local mins = math.floor(seconds / 60)
    local secs = math.floor(seconds % 60)
    return string.format("%02d:%02d", mins, secs)
end

function MAYORCOUP.GetMayor()
    for _, ply in ipairs(player.GetAll()) do
        if ply:Team() == TEAM_MAYOR then
            return ply
        end
    end
    return nil
end

function MAYORCOUP.IsDefender(ply)
    if not IsValid(ply) then return false end

    if GAMEMODE and GAMEMODE.CivilProtection and GAMEMODE.CivilProtection[ply:Team()] then
        return true
    end
    if ply.isCP and ply:isCP() then return true end

    local jobTable = ply:getJobTable()
    if jobTable and jobTable.category then
        for _, category in ipairs(MAYORCOUP.Config.DefenderCategories) do
            if jobTable.category == category then
                return true
            end
        end
    end

    return false
end

function MAYORCOUP.MayorProtected()
    if mayorInGodModeRaidCheck then return true end
    local mayor = MAYORCOUP.GetMayor and MAYORCOUP.GetMayor() or nil
    if not IsValid(mayor) and CH_Mayor and CH_Mayor.GetMayor then mayor = CH_Mayor.GetMayor() end
    if IsValid(mayor) and (mayor:HasGodMode() or mayor.sam_has_god_mode) then return true end
    return false
end

if CLIENT then
    surface.CreateFont("MayorCoup.Title", {
        font = "Montserrat Bold",
        size = 32,
        weight = 700,
        extended = true
    })

    surface.CreateFont("MayorCoup.Header", {
        font = "Montserrat Bold",
        size = 24,
        weight = 700,
        extended = true
    })

    surface.CreateFont("MayorCoup.Text", {
        font = "Montserrat Medium",
        size = 18,
        weight = 500,
        extended = true
    })

    surface.CreateFont("MayorCoup.TextSmall", {
        font = "Montserrat Medium",
        size = 14,
        weight = 500,
        extended = true
    })

    surface.CreateFont("MayorCoup.Button", {
        font = "Montserrat Bold",
        size = 16,
        weight = 700,
        extended = true
    })

    surface.CreateFont("MayorCoup.HUD", {
        font = "Montserrat Bold",
        size = 28,
        weight = 700,
        extended = true
    })

    surface.CreateFont("MayorCoup.HUDSmall", {
        font = "Montserrat Medium",
        size = 16,
        weight = 500,
        extended = true
    })

    surface.CreateFont("MayorCoup.Huge", {
        font = "Montserrat Bold",
        size = 48,
        weight = 700,
        extended = true
    })
end

