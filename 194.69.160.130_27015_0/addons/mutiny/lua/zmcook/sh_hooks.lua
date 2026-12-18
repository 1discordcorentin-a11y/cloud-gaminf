-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/sh_hooks.lua

hook.Add("zmc_CanCookDish","zmc_CanCookDish_test",function(ply,DishID)

end)

if SERVER then

    hook.Add("zmc_OnDishSold","zmc_OnDishSold_test",function(DishID,Ordertable,IsReadyToGoFood,Customertable)

    end)

    hook.Add("zmc_OnDishSoldToPlayer","zmc_OnDishSoldToPlayer_test",function(DishID,Ordertable,steamid64)

    end)

    hook.Add("zmc_OnDishMade","zmc_OnDishMade_test",function(Dishtable,DishID,DishEnt)

    end)

    hook.Add("zmc_GetItemLimit","zmc_GetItemLimit_test",function(ply)

    end)

    hook.Add("zmc_Buildkit_GetItemLimit","zmc_Buildkit_GetItemLimit_test",function(ply,ItemID)

    end)
end


