-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/bail/sh_config.lua
bailNPC = bailNPC or {}

bailNPC.menuTitle                   = "Bail Office"
bailNPC.prisonEmptyText             = "The prison is currently empty."

bailNPC.bailMessageClient           = "You bailed %s out of prison."
bailNPC.bailMessageArrestedClient   = "%s bailed you out of prison."
bailNPC.selfBailMessage             = "You bought your way out of prison."
bailNPC.cannotAffordMessage         = "You can't afford this bail."
bailNPC.bailNotAllowedMessage       = "You can't use the bail office right now."

bailNPC.arrestedByText              = "Arrested by %s"
bailNPC.arrestedNotifyText          = "You've been arrested. Type !bail to buy your freedom."

bailNPC.npcName                     = "Bail Office"

bailNPC.arresterCut                 = 0.5
bailNPC.allowArrestedBail           = true

bailNPC.chatCommands = {
    ["!bail"]   = true,
    ["/bail"]   = true,
    ["!unjail"] = true,
}

bailNPC.positionData = {
    {
        ["pos"]   = Vector(3890.968750, -926.875000, 72.031250),
        ["ang"]   = Angle(0, 180, 0),
        ["model"] = "models/police.mdl",
        ["map"]   = "rp_bangclaw",
    },
}

bailNPC.allowedCheck = function(client)
    return true
end

bailNPC.priceCalculator = function(client, arrestedClient, timeLeft)
    return timeLeft * 2500
end

bailNPC.gamble = {
    enabled     = true,
    spinTime    = 6.5,
    buttonText  = "Take a Chance",
    bannerTitle = "Feeling lucky?",
    bannerText  = "Spin the wheel of fate. Walk free, or pay the price.",
    freeText    = "FREEDOM",
    doubleText  = "DOUBLE",
    wonTitle    = "RELEASED",
    lostTitle   = "DOUBLED",
    wonMessage  = "Lady Luck smiles on you. You walk free.",
    lostMessage = "Tough luck. Your sentence just doubled.",
}

