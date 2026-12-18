-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/util/player/sh_player.lua

zmc = zmc or {}
zmc.Player = zmc.Player or {}

function zmc.Player.IsCook(ply)

    if zmc.config.Jobs and table.Count(zmc.config.Jobs) > 0 then

        return zmc.config.Jobs[ply:Team()] == true
    else
        return true
    end
end


