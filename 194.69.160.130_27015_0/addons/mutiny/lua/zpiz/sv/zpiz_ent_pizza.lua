-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_ent_pizza.lua
if (not SERVER) then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function zpiz.f.Pizza_Initialize(Pizza)
	Pizza:SetModel(Pizza.Model)
	Pizza:PhysicsInit( SOLID_VPHYSICS )
	Pizza:SetMoveType( MOVETYPE_VPHYSICS )
	Pizza:SetSolid( SOLID_VPHYSICS )
	Pizza:SetUseType(SIMPLE_USE)
	Pizza:SetCollisionGroup(COLLISION_GROUP_WEAPON )
	Pizza:SetTrigger(true)
	local phys = Pizza:GetPhysicsObject()
	if (phys:IsValid()) then
		phys:Wake()
		phys:EnableMotion(true)
	end
	Pizza:UseClientSideAnimation()

	Pizza.NeededIngredients = {}
	Pizza.InOven = false
	Pizza.Delivered = false
end

function zpiz.f.Pizza_OnUse(Pizza,ply)
	local pizzaState = Pizza:GetCurrentState_Index()
	if (pizzaState == 3 or pizzaState == 4) then

		if (Pizza.InOven == false) then
			zpiz.f.Pizza_Eat(Pizza,ply)
		end
	elseif (Pizza:GetOccupied() == false and zpiz.f.IsOwner(ply, Pizza) and zpiz.f.JobRestriction(ply) and Pizza:GetCurrentState_Index() == 0) then

		net.Start("zpiz_pizzadough_net")
		net.WriteEntity(Pizza)
		net.Send(ply)

		ply._zpiz_dough = Pizza
		Pizza:SetOccupied(true)
	end
end

function zpiz.f.Pizza_Touch(Pizza,other)
	if not IsValid(other) then return end

	if other:GetClass() ~= "zpiz_ingredient" then return end

	if zpiz.f.CollisionCooldown(other) then return end

	local cook = zpiz.f.GetPizzaCook(other)
	if (cook and Pizza:GetCurrentState_Index() == 1) then
		zpiz.f.Pizza_AddIngredient(Pizza,other)
	end
end

function zpiz.f.Pizza_SelectRecipe(Pizza,pizzaID)
	local pizzaData = zpiz.config.Pizzas[pizzaID]
	Pizza.SelectedRecipe = pizzaData.Name
	Pizza:SetPizzaID(pizzaID)
	table.Empty(Pizza.NeededIngredients)

	for k, v in pairs(pizzaData.Recipe) do
		for i = 1, v do
			table.insert(Pizza.NeededIngredients, k)
		end
	end

	net.Start("zpiz_update_cl_ingredients")
	net.WriteEntity(Pizza)
	net.WriteTable(Pizza.NeededIngredients)
	net.Broadcast()

	Pizza:SetCurrentState_Index(1)
	zpiz.f.Pizza_UpdateVisuals(Pizza)
end

function zpiz.f.Pizza_ForceCloseUI(Pizza,ply)
	net.Start("zpiz_vgui_forceclose")
	net.Send(ply)

	zpiz.f.Pizza_AbortSelection(Pizza,ply)
end

function zpiz.f.Pizza_AbortSelection(Pizza,ply)
	ply._zpiz_dough = nil
	Pizza:SetOccupied(false)
end

function zpiz.f.Pizza_AddIngredient(Pizza,ing)
	local itemIng = ing:GetIngredient_Type()

	if zpiz.f.Pizza_NeedsIngredient(Pizza,itemIng) then

		if IsValid(ing.Fridge) then
			table.RemoveByValue(ing.Fridge.SpawnedIngredients, ing)
		end

		SafeRemoveEntity(ing)

		table.remove(Pizza.NeededIngredients, table.KeyFromValue(Pizza.NeededIngredients, itemIng))

		net.Start("zpiz_update_cl_ingredients")
		net.WriteEntity(Pizza)
		net.WriteTable(Pizza.NeededIngredients)
		net.SendPVS(Pizza:GetPos())

		net.Start("zpiz_add_cl_ingredient")
		net.WriteEntity(Pizza)
		net.WriteString(itemIng)
		net.SendPVS(Pizza:GetPos())

		if (table.Count(Pizza.NeededIngredients) <= 0) then

			Pizza:SetCurrentState_Index(2)
			zpiz.f.Pizza_UpdateVisuals(Pizza)
		end
	end
end

function zpiz.f.Pizza_NeedsIngredient(Pizza,ing)
	local correctIngredient = false

	for k, v in pairs(Pizza.NeededIngredients) do
		if (v == ing) then
			correctIngredient = true
			break
		end
	end

	return correctIngredient
end

function zpiz.f.Pizza_UpdateVisuals(Pizza)
	local state = Pizza:GetCurrentState_Index()

	if (state == 1) then
		Pizza:SetModel("models/zerochain/props_pizza/zpizmak_pizza.mdl")
		Pizza:PhysicsInit(SOLID_VPHYSICS)
		Pizza:SetMoveType(MOVETYPE_VPHYSICS)
		Pizza:SetSolid(SOLID_VPHYSICS)
		local phys = Pizza:GetPhysicsObject()

		if IsValid(phys) then
			phys:Wake()
			phys:EnableMotion(true)
		end

		Pizza:SetAngles(Angle(0, 0, 0))
	elseif (state == 2) then
		Pizza:SetSkin(1)
	elseif (state == 3) then
		Pizza:SetColor(zpiz.default_colors["brown01"])
	elseif (state == 4) then
		Pizza:SetColor(zpiz.default_colors["brown02"])
	end
end

function zpiz.f.Pizza_Eat(Pizza,ply)
	local pizzaData = zpiz.config.Pizzas[Pizza:GetPizzaID()]
	local health = pizzaData.ConsumHealth
	local healthCap = pizzaData.HealthCap

	if (health > 0) then
		if (pizzaState == 4) then
			health = health * 0.3
		end

		if (zpiz.config.UseHungermod) then
			local newEnergy = math.Clamp((ply:getDarkRPVar("Energy") or 100) + (health or 1), 1, 100)
			ply:setDarkRPVar("Energy", newEnergy)
		else
			local newHealth = ply:Health() + health

			if zpiz.config.HealthCap then
				newHealth = math.Clamp(newHealth, 1, healthCap)
			end

			ply:SetHealth(newHealth)
		end
	end

	if (pizzaState == 3) then
		zpiz.f.Notify(ply, zpiz.language.PizzaConsum_Good[ math.random( #zpiz.language.PizzaConsum_Good ) ], 0)
	elseif (pizzaState == 4) then
		zpiz.f.Notify(ply, zpiz.language.PizzaConsum_Bad[ math.random( #zpiz.language.PizzaConsum_Bad ) ], 1)
	end

	hook.Run("zpiz_OnPizzaEaten" ,ply, Pizza:GetPizzaID())

	SafeRemoveEntity(Pizza)
end

util.AddNetworkString("zpiz_pizzadough_net")
util.AddNetworkString("zpiz_vgui_forceclose")
util.AddNetworkString("zpiz_update_cl_ingredients")
util.AddNetworkString("zpiz_add_cl_ingredient")

local F = MutinyNet.Field
MutinyNet.Receive("zpiz_select_pizza", { F.Int(16, -1), F.Entity("zpiz_pizza", 300) }, function(ply, val, zpiz_pizzadough)
	if zpiz.f.NW_Player_Timeout(ply) then return end

	if val ~= -1 and not zpiz.config.Pizzas[val] then return end

	if val == -1 then
		zpiz.f.Pizza_AbortSelection(zpiz_pizzadough,ply)
	else
		zpiz.f.Pizza_SelectRecipe(zpiz_pizzadough,val)
		zpiz.f.Pizza_AbortSelection(zpiz_pizzadough,ply)
	end
end, { rate = 5, burst = 10, alive = true })

