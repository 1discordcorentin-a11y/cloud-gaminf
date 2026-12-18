-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/bricks_gangs/sh_clientconfig.lua

if( BRICKS_SERVER.Func.IsModuleEnabled( "gangs" ) ) then
    BRICKS_SERVER.BASECLIENTCONFIG.GangMenuBind = { BRICKS_SERVER.Func.L( "gangMenuBind" ), "bind", 0 }
end
