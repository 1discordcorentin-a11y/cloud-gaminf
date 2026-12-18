-- oink.industries
-- lua source: gamemodes/darkrp/gamemode/modules/banker/sh_interface.lua
DarkRP.PLAYER.isBanker = DarkRP.stub{
    name = "isBanker",
    description = "Whether this player is a banker.",
    parameters = {
    },
    returns = {
        {
            name = "answer",
            description = "Whether this player is a banker.",
            type = "boolean"
        }
    },
    metatable = DarkRP.PLAYER
}

