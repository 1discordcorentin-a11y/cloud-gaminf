-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/bail/sh_bail.lua
function bailNPC.timeLeft(arrestedClient)
    if (not IsValid(arrestedClient)) then return 0 end

    local bailEnd  = arrestedClient:GetNWFloat("bailEnd", 0)
    local timeLeft = bailEnd - CurTime()

    if (timeLeft ~= timeLeft) or (timeLeft == math.huge) or (timeLeft == -math.huge) then timeLeft = 0 end

    if (SERVER and timeLeft <= 0 and arrestedClient:IsPlayer()) then
        local id = arrestedClient:SteamID64() .. "jailtimer"
        if (timer.Exists(id)) then
            local t = timer.TimeLeft(id)
            if (t and t == t and t ~= math.huge and t > 0) then timeLeft = t end
        end
    end

    return math.max(0, math.Round(timeLeft))
end

function bailNPC.calculatePrice(client, arrestedClient)
    if (not IsValid(arrestedClient) or not arrestedClient:isArrested()) then return 0 end

    local price = bailNPC.priceCalculator(client, arrestedClient, bailNPC.timeLeft(arrestedClient))
    price = tonumber(price) or 0

    if (price ~= price) or (price == math.huge) then price = 0 end

    return math.max(0, math.floor(price))
end

function bailNPC.isAtNPC(client)
    return gCore.isInRange(client, "guurgle_bailnpc")
end

function bailNPC.canOpenMenu(client, notify)
    if (not IsValid(client)) then return false end

    if (bailNPC.allowedCheck and not bailNPC.allowedCheck(client)) then
        if (notify) then bailNPC.tell(client, bailNPC.bailNotAllowedMessage, true) end
        return false
    end

    local selfBail = client:isArrested() and bailNPC.allowArrestedBail
    if (selfBail or bailNPC.isAtNPC(client)) then return true end

    if (notify) then bailNPC.tell(client, bailNPC.bailNotAllowedMessage, true) end
    return false
end

function bailNPC.canBail(client, arrestedClient)
    if (not IsValid(client) or not IsValid(arrestedClient)) then return false end
    if (not arrestedClient:isArrested()) then return false end

    return bailNPC.canOpenMenu(client, false)
end

function bailNPC.tell(client, message, isError)
    if (SERVER) then
        DarkRP.notify(client, isError and 1 or 0, 4, message)
    else
        if (XeninUI and XeninUI.PushNotify) then
            XeninUI:PushNotify(message, isError and "error" or "success", 4)
        else
            notification.AddLegacy(message, isError and NOTIFY_ERROR or NOTIFY_GENERIC, 4)
        end
    end
end

