-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_ent_oven.lua
if (not SERVER) then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function zpiz.f.Oven_Initialize(Oven)
	Oven:SetModel(Oven.Model)
	Oven:PhysicsInit(SOLID_VPHYSICS)
	Oven:SetMoveType(MOVETYPE_VPHYSICS)
	Oven:SetSolid(SOLID_VPHYSICS)
	Oven:SetUseType(SIMPLE_USE)
	Oven:SetTrigger(true)

	local phys = Oven:GetPhysicsObject()

	if IsValid(phys) then
		phys:Wake()
		phys:EnableMotion(true)
	end

	Oven:UseClientSideAnimation()

	local door01 = zpiz.f.Oven_CreateProp(Oven,"zpiz_animbase", Oven:LocalToWorld(Vector(22.3,-4,38.6)), Oven:LocalToWorldAngles(Angle(0,0,0)))

	local door02 = zpiz.f.Oven_CreateProp(Oven,"zpiz_animbase", Oven:LocalToWorld(Vector(22.3,-4,56.6)), Oven:LocalToWorldAngles(Angle(0,0,0)))

	Oven.PizzaCount = 0

	Oven.Busy = false

	Oven.PizzaSpots = {
		[1] = {
			ent = nil,
			door = door01
		},
		[2] = {
			ent = nil,
			door = door02
		},
	}
end

function zpiz.f.Oven_CreateProp(Oven,class, pos, ang)
	local ent = ents.Create(class)
	ent:SetModel("models/zerochain/props_pizza/zpizmak_ovendoor.mdl")
	ent:SetAngles(ang)
	ent:SetPos(pos)
	ent:SetParent(Oven)
	ent:Spawn()
	ent:Activate()
	ent.PhysgunDisabled = true

	return ent
end

function zpiz.f.Oven_StartTouch(Oven,other)
	if not IsValid(Oven) then return end
	if Oven.Busy == true then return end

	if not IsValid(other) then return end
	if other:GetClass() ~= "zpiz_pizza" then return end

	if zpiz.f.CollisionCooldown(other) then return end

	local cook = zpiz.f.GetPizzaCook(other)

	if (cook and other:GetCurrentState_Index() == 2 and other.InOven == false) then
		local freeID = zpiz.f.Oven_HasFreeSpot(Oven)

		if (freeID) then
			DropEntityIfHeld(other)
			timer.Simple(0,function()
				if IsValid(Oven) and IsValid(other) and freeID then
					zpiz.f.Oven_AddPizza(Oven,other, freeID)
				end
			end)
		end
	end
end

function zpiz.f.Oven_OnUse(Oven,ply)

	if not IsValid(Oven) then return end

	if Oven.Busy == true then return end

	if zpiz.f.JobRestriction(ply) == false then return end

	if not zpiz.f.IsOwner(ply, Oven) then return end

	local tr = ply:GetEyeTrace()

	if (tr and tr.Hit and zpiz.f.InDistance(ply:GetPos(), tr.HitPos, 300) and IsValid(tr.Entity) and tr.Entity == Oven) then
		zpiz.f.Oven_UseLogic(Oven,tr)
	end
end

function zpiz.f.Oven_TakeDamage(Oven, dmg)
	zpiz.f.Debug("zpn.f.Oven_TakeDamage")
	if not IsValid(Oven) then return end

	if (not Oven.m_bApplyingDamage) then

		Oven.m_bApplyingDamage = true
		Oven:TakeDamageInfo(dmg)
		local damage = dmg:GetDamage()
		local entHealth = zpiz.config.Damage["zpiz_oven"]

		if (entHealth <= 0) then return end

		Oven.CurrentHealth = (Oven.CurrentHealth or entHealth) - damage

		if Oven.CurrentHealth <= 0 then
			zpiz.f.Destruct(Oven)

			if table.Count(Oven.PizzaSpots) > 0 then
				for k, v in pairs(Oven.PizzaSpots) do
					if IsValid(v.ent) and v.ent:GetClass() == "zpiz_pizza" then
						SafeRemoveEntity(v.ent)
					end
				end
			end

			SafeRemoveEntity(Oven)
		end

		Oven.m_bApplyingDamage = false
	end
end

function zpiz.f.Oven_UseLogic(Oven,trace)
	local lTrace = Oven:WorldToLocal(trace.HitPos)

	if zpiz.f.Oven_CalcWorldElementPos(lTrace, 27, -27, 70, 55) and IsValid(Oven.PizzaSpots[2].ent) then
		zpiz.f.Oven_RemovePizza(Oven,Oven.PizzaSpots[2].ent, 2)
	end

	if zpiz.f.Oven_CalcWorldElementPos(lTrace, 27, -27, 55, 38) and IsValid(Oven.PizzaSpots[1].ent) then
		zpiz.f.Oven_RemovePizza(Oven,Oven.PizzaSpots[1].ent, 1)
	end
end

function zpiz.f.Oven_CalcWorldElementPos(trace, xStart, xEnd, yStart, yEnd)
	if trace.y < xStart and trace.y > xEnd and trace.z < yStart and trace.z > yEnd then
		return true
	else
		return false
	end
end

function zpiz.f.Oven_AddPizza(Oven,pizza, PosID)
	zpiz.f.CreateAnimTable(Oven.PizzaSpots[PosID].door, "close", 1)

	local attach = Oven:GetAttachment(PosID)

	pizza:SetPos(attach.Pos)
	pizza:SetParent(Oven, PosID)
	pizza:SetAngles(attach.Ang)

	Oven.PizzaSpots[PosID].ent = pizza
	pizza.InOven = true

	if PosID == 1 then
		Oven:SetPizzaSlot01(pizza)
	else
		Oven:SetPizzaSlot02(pizza)
	end

	DropEntityIfHeld(pizza)

	Oven.PizzaCount = math.Clamp(Oven.PizzaCount + 1,0,2)

	zpiz.f.Oven_BakeTimerCheck(Oven)
end

function zpiz.f.Oven_RemovePizza(Oven,pizza, pos)
	Oven.Busy = true

	zpiz.f.CreateAnimTable(Oven.PizzaSpots[pos].door, "open", 1)
	Oven.PizzaSpots[pos].ent = nil

	if pos == 1 then
		Oven:SetPizzaSlot01(NULL)
	else
		Oven:SetPizzaSlot02(NULL)
	end

	Oven.PizzaCount = math.Clamp(Oven.PizzaCount - 1,0,2)

	timer.Simple(0.5, function()
		if IsValid(Oven) then
			pizza:SetParent(nil)
			pizza:SetPos(Oven:GetPos() + Oven:GetUp() * 35 + Oven:GetForward() * 50)
			pizza:PhysicsInit(SOLID_VPHYSICS)
			pizza:SetMoveType(MOVETYPE_VPHYSICS)
			pizza:SetSolid(SOLID_VPHYSICS)

			local phys = pizza:GetPhysicsObject()
			if phys:IsValid(phys) then
				phys:Wake()
				phys:EnableMotion(true)
			end

			pizza.InOven = false

			Oven.Busy = false
		end
	end)

	zpiz.f.Oven_BakeTimerCheck(Oven)
end

function zpiz.f.Oven_HasFreeSpot(Oven)
	local hasFreeSpot

	for k, v in pairs(Oven.PizzaSpots) do
		if not IsValid(v.ent) then
			hasFreeSpot = k
			break
		end
	end

	return hasFreeSpot
end

function zpiz.f.Oven_BakePizza(Pizza)
	Pizza:SetBakeTime(Pizza:GetBakeTime() + 1)

	local currentBakeTime = Pizza:GetBakeTime()
	local ply = zpiz.f.GetOwner(Pizza)

	local pizzaState = Pizza:GetCurrentState_Index()

	local pizzaID = Pizza:GetPizzaID()
	local pizzaData = zpiz.config.Pizzas[pizzaID]
	local needBakeTime = pizzaData.BakeTime

	if (currentBakeTime >= needBakeTime + zpiz.config.PizzaBurnTime) then
		zpiz.f.Notify(ply, zpiz.language.Pizza_Burned, 1)

		hook.Run("zpiz_OnPizzaBurned" ,Pizza, ply,pizzaID)

		if pizzaState == 3 then
			Pizza:SetCurrentState_Index(4)
			zpiz.f.Pizza_UpdateVisuals(Pizza)
		end
	elseif (currentBakeTime == needBakeTime) then

		hook.Run("zpiz_OnPizzaReady" ,Pizza, ply,pizzaID,Pizza:GetParent())

		zpiz.f.Notify(ply, zpiz.language.Pizza_Ready, 0)
		zpiz.f.CreateEffectTable(nil, "zpiz_sfx_ovendone", Pizza, Pizza:GetAngles(), Pizza:GetPos())

		if pizzaState == 2 then
			Pizza:SetCurrentState_Index(3)
			zpiz.f.Pizza_UpdateVisuals(Pizza)
		end
	end

	local t = 0
	local pizzaColor = zpiz.default_colors["brown03"]

	if pizzaState == 2 then
		t = (1 / needBakeTime) * currentBakeTime
		pizzaColor = zpiz.f.LerpColor(t, Color(255, 255, 255), Color(200, 150, 119))
	elseif pizzaState == 3 then
		t = (1 / zpiz.config.PizzaBurnTime) * (currentBakeTime - needBakeTime)
		pizzaColor = zpiz.f.LerpColor(t, Color(200, 150, 119), Color(48, 32, 23))
	end

	Pizza:SetColor(pizzaColor)
end

function zpiz.f.Oven_BakeTimerCheck(Oven)
	local timerID = "zpiz_oven_bake_" .. Oven:EntIndex() .. "_timer"

	if Oven.PizzaCount <= 0 then
		zpiz.f.Timer_Remove(timerID)
		return
	end

	zpiz.f.Timer_Remove(timerID)
	zpiz.f.Timer_Create(timerID,1,0,function()

		if IsValid(Oven) then

			for k, v in pairs(Oven.PizzaSpots) do
				if IsValid(v.ent) and v.ent:GetCurrentState_Index() < 4 then
					zpiz.f.CreateEffectTable("zpizmak_oven_main", nil, Oven, v.ent:GetAngles(), v.ent:GetPos())
					zpiz.f.Oven_BakePizza(v.ent)
				end
			end
		end
	end)
end

