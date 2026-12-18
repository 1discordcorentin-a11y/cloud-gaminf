-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_ingredient_cleanup.lua
if not SERVER then return end

zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz.Ingredients = zpiz.Ingredients or {}
zpiz.OwnedIngredients = zpiz.OwnedIngredients or {}

local function resolveOwnerKey(ent, ply)
	if IsValid(ply) then return ply:SteamID() end
	if ent and ent.ZpizOwnerSteamID then return ent.ZpizOwnerSteamID end
	if ent and zpiz.f.GetOwnerID then
		local key = zpiz.f.GetOwnerID(ent)
		if key and key ~= "nil" then return key end
	end
	return nil
end

function zpiz.f.Ingredient_Add(ing, ply)
	if not IsValid(ing) then return end

	if not ing.ZpizGlobalTracked then
		table.insert(zpiz.Ingredients, ing)
		ing.ZpizGlobalTracked = true
	end

	local key = resolveOwnerKey(ing, ply)
	if not key then return end

	if ing.ZpizOwnerSteamID and ing.ZpizOwnerSteamID ~= key then
		local oldPool = zpiz.OwnedIngredients[ing.ZpizOwnerSteamID]
		if oldPool then
			table.RemoveByValue(oldPool, ing)
			if #oldPool == 0 then zpiz.OwnedIngredients[ing.ZpizOwnerSteamID] = nil end
		end
	end

	ing.ZpizOwnerSteamID = key
	zpiz.OwnedIngredients[key] = zpiz.OwnedIngredients[key] or {}

	local pool = zpiz.OwnedIngredients[key]
	for i = 1, #pool do
		if pool[i] == ing then return end
	end
	table.insert(pool, ing)
end

function zpiz.f.Ingredient_Remove(ing)
	if not ing then return end

	table.RemoveByValue(zpiz.Ingredients, ing)
	ing.ZpizGlobalTracked = nil

	local key = ing.ZpizOwnerSteamID
	if not key then return end

	local pool = zpiz.OwnedIngredients[key]
	if not pool then return end

	table.RemoveByValue(pool, ing)
	if #pool == 0 then zpiz.OwnedIngredients[key] = nil end
end

function zpiz.f.Ingredient_CountForOwner(ply)
	if not IsValid(ply) then return 0 end
	local key = ply:SteamID()
	local pool = zpiz.OwnedIngredients[key]
	if not pool then return 0 end

	local count = 0
	for i = #pool, 1, -1 do
		local ent = pool[i]
		if IsValid(ent) then
			count = count + 1
		else
			table.remove(pool, i)
		end
	end

	if count == 0 then zpiz.OwnedIngredients[key] = nil end
	return count
end

function zpiz.f.IngredientChecker()
	for i = #zpiz.Ingredients, 1, -1 do
		local v = zpiz.Ingredients[i]
		if not IsValid(v) then
			table.remove(zpiz.Ingredients, i)
		elseif v.SpawnTime and v.SpawnTime < CurTime() then
			SafeRemoveEntity(v)
			table.remove(zpiz.Ingredients, i)
		end
	end
end

function zpiz.f.Check_IngredientChecker_TimerExist()
	if timer.Exists("zpiz_ingredientcleanup_timer") then return end
	local period = 5
	if zpiz.config and zpiz.config.Ingredient and zpiz.config.Ingredient.Despawn and zpiz.config.Ingredient.Despawn > 0 then
		period = math.Clamp(zpiz.config.Ingredient.Despawn / 6, 2, 10)
	end
	zpiz.f.Timer_Create("zpiz_ingredientcleanup_timer", period, 0, function()
		zpiz.f.IngredientChecker()
	end)
end

hook.Add("InitPostEntity", "zpiz_ingredientdeleter_spawn_OnMapLoad", zpiz.f.Check_IngredientChecker_TimerExist)
zpiz.f.Check_IngredientChecker_TimerExist()

hook.Add("PlayerDisconnected", "zpiz_ClearOwnedIngredientsOnDisconnect", function(ply)
	if not IsValid(ply) then return end
	local key = ply:SteamID()
	local pool = zpiz.OwnedIngredients[key]
	if not pool then return end
	for i = #pool, 1, -1 do
		local ent = pool[i]
		if IsValid(ent) then SafeRemoveEntity(ent) end
	end
	zpiz.OwnedIngredients[key] = nil
end)

