-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_hooks.lua
if not SERVER then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

hook.Add("zpiz_OnPizzaSold", "zpiz_OnPizzaSold_Test", function(ply, earning, pizzaID, isburned)
    if IsValid(ply) then
        ply:AddChallengeProgressMultiple("daily_pizza600", "daily_pizza700", "daily_pizza800", "weekly_sell_4200_pizzas", "weekly_sell_4900_pizzas", "weekly_sell_5600_pizzas", "monthly_sell_18000_pizzas", "monthly_sell_21000_pizzas", "monthly_sell_24000_pizzas", 1)
    end
end)

hook.Add("zpiz_OnPizzaReady", "zpiz_OnPizzaReady_Test", function(pizza, pizzaowner, pizzaID, oven)

end)

hook.Add("zpiz_OnPizzaBurned", "zpiz_OnPizzaBurned_Test", function(pizza, pizzaowner, pizzaID)

end)

hook.Add("zpiz_OnPizzaEaten", "zpiz_OnPizzaEaten_Test", function(ply, pizzaID)

end)

