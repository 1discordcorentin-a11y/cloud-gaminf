-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/bricks_unboxing/sh_clientconfig.lua

if( BRICKS_SERVER.Func.IsModuleEnabled( "unboxing" ) ) then
    BRICKS_SERVER.BASECLIENTCONFIG.UnboxingMenuBind = { BRICKS_SERVER.Func.L( "unboxingMenuBind" ), "bind", 0 }
end
