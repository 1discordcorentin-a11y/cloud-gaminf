-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_ent_fridge.lua
if (not SERVER) then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function zpiz.f.Fridge_Initialize(Fridge)
	Fridge:SetModel(Fridge.Model)
	Fridge:PhysicsInit(SOLID_VPHYSICS)
	Fridge:SetMoveType(MOVETYPE_VPHYSICS)
	Fridge:SetSolid(SOLID_VPHYSICS)
	Fridge:SetUseType(SIMPLE_USE)
	local phys = Fridge:GetPhysicsObject()

	if (phys:IsValid()) then
		phys:Wake()
		phys:EnableMotion(true)
	end

	Fridge:UseClientSideAnimation()
	Fridge:SetPos(Fridge:GetPos() + Vector(0, 0, 25))
	Fridge.SpawnedIngredients = {}
	Fridge.IsPublicEntity = false
end

function zpiz.f.Fridge_OnUse(Fridge,ply)
	if zpiz.f.JobRestriction(ply) == false then return end
	if zpiz.f.IsOwner(ply, Fridge) == false then return end

	net.Start("zpiz_fridge_net")
	net.WriteEntity(Fridge)
	net.Send(ply)

	ply._zpiz_fridge = Fridge
end

function zpiz.f.Fridge_TakeDamage(Fridge, dmg)
	zpiz.f.Debug("zpiz.f.Fridge_TakeDamage")
	if not IsValid(Fridge) then return end

	if (not Fridge.m_bApplyingDamage) then
		Fridge.m_bApplyingDamage = true
		Fridge:TakeDamageInfo(dmg)

		local damage = dmg:GetDamage()
		local entHealth = zpiz.config.Damage["zpiz_fridge"]

		if (entHealth <= 0) then return end

		Fridge.CurrentHealth = (Fridge.CurrentHealth or entHealth) - damage

		if Fridge.CurrentHealth <= 0 then
			zpiz.f.Destruct(Fridge)

			for k, v in pairs(zpiz_PlayerList) do
				if IsValid(v) and v:IsPlayer() and v:Alive() and v._zpiz_fridge == Fridge then
					Fridge:ForceCloseUI(v)
				end
			end

			SafeRemoveEntity(Fridge)
		end

		Fridge.m_bApplyingDamage = false
	end
end

util.AddNetworkString( "zpiz_fridge_net" )
local F = MutinyNet.Field

MutinyNet.Receive("zpiz_fridge_buy", { F.Int(16, 1), F.Entity("zpiz_fridge", 300) }, function(ply, val, fridge)
	if zpiz.f.NW_Player_Timeout(ply) then return end

	if not zpiz.config.Ingredients or val > #zpiz.config.Ingredients then return end
	local item = zpiz.config.Ingredients[val]
	if not item or not item.Price then return end

	if zpiz.f.JobRestriction(ply) == false then return end
	if zpiz.f.IsOwner(ply, fridge) == false then return end

	if zpiz.f.HasMoney(ply, item.Price) == false then
		zpiz.f.Notify(ply, zpiz.language.FridgeShop_NoMoney, 1)
		return
	end

	local ownerCount = zpiz.f.Ingredient_CountForOwner and zpiz.f.Ingredient_CountForOwner(ply) or 0
	if ownerCount >= zpiz.config.Ingredient.Limit then
		zpiz.f.Notify(ply, zpiz.language.FridgeShop_LimitReached, 1)
		return
	end

	if fridge.SpawnedIngredients and table.Count(fridge.SpawnedIngredients) >= zpiz.config.Ingredient.Limit then
		zpiz.f.Notify(ply, zpiz.language.FridgeShop_LimitReached, 1)
		return
	end

	zpiz.f.TakeMoney(ply, item.Price)

	zpiz.f.Fridge_BuyIngredient(fridge,item,ply)

	local message = string.Replace(zpiz.language.FridgeShop_BoughtItem, "$ItemName", tostring(item.Name))
	message = string.Replace(message, "$ItemPrice", zpiz.config.Currency .. tostring(item.Price))
	zpiz.f.Notify(ply, message, 2)
end, { rate = 3, burst = 6, alive = true, busy = "zpiz_fridge" })

function zpiz.f.Fridge_BuyIngredient(Fridge,ingredientData,ply)
	local class = "zpiz_ingredient"

	if (ingredientData.id == "dough") then
		class = "zpiz_pizza"
	else
		class = "zpiz_ingredient"
	end

	local ent = ents.Create(class)
	ent:SetAngles(Fridge:GetAngles())
	ent:SetPos(Fridge:GetPos() + Fridge:GetForward() * 50 + Vector(0, 0, 40))
	ent:Spawn()
	ent:Activate()

	if (ingredientData.id ~= "dough") then
		ent:SetModel(ingredientData.Model)
		ent:SetIngredient_Type(ingredientData.id)
	end

	ent:PhysicsInit(SOLID_VPHYSICS)
	ent:SetMoveType(MOVETYPE_VPHYSICS)
	ent:SetSolid(SOLID_VPHYSICS)
	ent:SetUseType(SIMPLE_USE)
	ent:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	local phys = ent:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:EnableMotion(true)
		phys:EnableDrag(true)
		phys:SetDragCoefficient(1)
	end

	ent.Fridge = Fridge

	zpiz.f.SetOwnerID(ent, ply)

	if zpiz.f.Ingredient_Add then
		zpiz.f.Ingredient_Add(ent, ply)
	end

	table.insert(Fridge.SpawnedIngredients, ent)
end

function zpiz.f.Fridge_ForceCloseUI(ply)
	net.Start("zpiz_vgui_forceclose")
	net.Send(ply)
	ply._zpiz_fridge = nil
end

