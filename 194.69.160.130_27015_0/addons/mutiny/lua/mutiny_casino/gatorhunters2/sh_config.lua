-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/gatorhunters2/sh_config.lua
return {
    gameId="gatorhunters2", title="Gator Hunters 2", net="GatorHunters2", protocol="gatorhunters2-1.0.177-v3",
    wagerOptions=include("mutiny_casino/gatorhunters2/sh_sides.lua"), betUnits=100, maxWinX=30000,
    freeBonusMode="FREESPIN_3_SCATTERS", freeBonusBet=625000,
    keepaliveGap=5, maxRoundBytes=524288, maxResponseBytes=62000
}

