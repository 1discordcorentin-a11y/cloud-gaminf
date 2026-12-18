-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_ent_customer.lua
if (not SERVER) then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz.CustomerTables = zpiz.CustomerTables or {}

function zpiz.f.CustomerTable_Initialize(CustomerTable)
	CustomerTable:SetModel(CustomerTable.Model)
	CustomerTable:PhysicsInit( SOLID_VPHYSICS )
	CustomerTable:SetMoveType( MOVETYPE_NONE )
	CustomerTable:SetSolid( SOLID_VPHYSICS )
	CustomerTable:SetUseType(SIMPLE_USE)
	CustomerTable:SetTrigger(true)

	local phys = CustomerTable:GetPhysicsObject()
	if IsValid(phys) then
		phys:Wake()
		phys:EnableMotion(false)
	end

	CustomerTable:UseClientSideAnimation()

	CustomerTable.OpenSign = nil

	table.insert(zpiz.CustomerTables,CustomerTable)

	CustomerTable.Customers = {}

	zpiz.f.CustomerTable_SetupCustomers(CustomerTable,1, CustomerTable:LocalToWorldAngles(Angle(0,0,0)), CustomerTable:LocalToWorld(Vector(-30,0,1)), CustomerTable:LocalToWorld(Vector(-30,0,-20)), CustomerTable:LocalToWorld(Vector(-15,0,18)) )

	zpiz.f.CustomerTable_SetupCustomers(CustomerTable,2, CustomerTable:LocalToWorldAngles(Angle(0,90,0)), CustomerTable:LocalToWorld(Vector(0,-30,1)), CustomerTable:LocalToWorld(Vector(0,-30,-20)), CustomerTable:LocalToWorld(Vector(0,-15,18)))

	zpiz.f.CustomerTable_SetupCustomers(CustomerTable,3,  CustomerTable:LocalToWorldAngles(Angle(0,-90,0)), CustomerTable:LocalToWorld(Vector(0,30,1)), CustomerTable:LocalToWorld(Vector(0,30,-20)), CustomerTable:LocalToWorld(Vector(0,15,18)))

	zpiz.f.CustomerTable_SetupCustomers(CustomerTable,4, CustomerTable:LocalToWorldAngles(Angle(0,180,0)), CustomerTable:LocalToWorld(Vector(30,0,1)), CustomerTable:LocalToWorld(Vector(30,0,-20)), CustomerTable:LocalToWorld(Vector(15,0,18)) )

	timer.Simple(0.1, function()
		if IsValid(CustomerTable) then
			zpiz.f.CustomerTable_FindOpenSign(CustomerTable)
		end
	end)
end

function zpiz.f.CustomerTable_OnRemove(CustomerTable)
	if IsValid(CustomerTable.OpenSign) then
		zpiz.f.Sign_RefreshCustomerCount(CustomerTable.OpenSign)
	end

	table.RemoveByValue(zpiz.CustomerTables,CustomerTable)
end

function zpiz.f.CustomerTable_Touch(CustomerTable,other)
	if not IsValid(other) then return end

	if other:GetClass() ~= "zpiz_pizza" then return end

	if zpiz.f.CollisionCooldown(other) then return end

	if other:GetCurrentState_Index() < 3 then return end

	if other.Delivered == true then return end

	local cook = zpiz.f.GetPizzaCook(other)
	if (cook) then
		zpiz.f.CustomerTable_ServPizza(CustomerTable,other,cook)
	end
end

function zpiz.f.CustomerTable_CreateProp(CustomerTable,class, pos, ang, model)
	local ent = ents.Create(class)
	ent:SetModel(model)
	ent:SetAngles(ang)
	ent:SetPos(pos)
	ent:SetParent(CustomerTable)
	ent:Spawn()
	ent:Activate()
	ent.PhysgunDisabled = true
	ent:SetCollisionGroup(COLLISION_GROUP_IN_VEHICLE)

	return ent
end

function zpiz.f.CustomerTable_SetupCustomers(CustomerTable,num,ang,ChairPos,GuyPos,PlatePos)
	zpiz.f.CustomerTable_CreateProp(CustomerTable,"zpiz_animbase",ChairPos,ang,"models/props_interiors/furniture_chair01a.mdl")

	local  customer = zpiz.f.CustomerTable_CreateProp(CustomerTable,"zpiz_animbase",GuyPos,ang,"models/alyx.mdl")
	customer:SetNoDraw(true)

	zpiz.f.CreateAnimTable(customer,"d1_t03_sit_bed",1)

	local plate = zpiz.f.CustomerTable_CreateProp(CustomerTable,"zpiz_plate",PlatePos,ang,"models/maxofs2d/hover_plate.mdl")
	plate:SetNoDraw(true)

	CustomerTable.Customers[num] = {agent = customer, customerID = 1, agentPlate = plate, agentState = "DISABLED"}
end

function zpiz.f.CustomerTable_FindOpenSign(CustomerTable)
	for k, v in pairs(zpiz.Signs) do
		if (zpiz.f.GetOwnerID(v) == zpiz.f.GetOwnerID(CustomerTable)) then
			CustomerTable.OpenSign = v
			break
		end
	end
end

function zpiz.f.CustomerTable_GetFreeSeat(CustomerTable)
	local seat

	for k, v in pairs(CustomerTable.Customers) do
		if v.agentState == "DISABLED" then
			seat = v
			break
		end
	end
	return seat
end

function zpiz.f.CustomerTable_GetActiveCustomerCount(CustomerTable)
	local customerCount = 0
	for k, v in pairs(CustomerTable.Customers) do
		if (v.agentState == "WAITING") then
			customerCount = customerCount + 1
		end
	end
	return customerCount
end

function zpiz.f.CustomerTable_EnableCustomer(CustomerTable,TheCustomer)
	TheCustomer.served = false

	local customerDataID = math.random( #zpiz.config.Customers )
	local customerData = zpiz.config.Customers[ customerDataID ]
	TheCustomer.agent:SetModel(customerData.Model)
	TheCustomer.customerID = customerDataID

	local sitAnim = customerData.SitAnim[ math.random( #customerData.SitAnim ) ]
	zpiz.f.CreateAnimTable(TheCustomer.agent,sitAnim,1)

	TheCustomer.agent:SetNoDraw(false)
	TheCustomer.agentPlate:SetNoDraw(false)

	local pizzaWish = zpiz.f.CalcPizzaByChance()
	local pizzaData = zpiz.config.Pizzas[pizzaWish]

	local waitTime = pizzaData.BakeTime + zpiz.config.Customer_ExtraWaitTime
	TheCustomer.agentPlate:SetPizzaID(pizzaWish)
	TheCustomer.agentPlate:SetPizzaWaitTime(CurTime() + waitTime)
	TheCustomer.agentState = "WAITING"

	timer.Create("CustomerTable_" .. CustomerTable:EntIndex() .. "_Customer_" .. TheCustomer.agent:EntIndex(), waitTime, 1, function()
		if IsValid(TheCustomer.agent) then
			zpiz.f.CustomerTable_DisableCustomer(CustomerTable,TheCustomer, 0)
		end
	end)
end

function zpiz.f.CustomerTable_DisableCustomer(CustomerTable,customer,income)
	timer.Remove("CustomerTable_" .. CustomerTable:EntIndex() .. "_Customer_" .. customer.agent:EntIndex())
	customer.agent:SetNoDraw(true)
	customer.agentPlate:SetNoDraw(true)
	customer.agentState = "DISABLED"
	customer.agentPlate:SetPizzaWaitTime(-1)
	customer.agentPlate:SetPizzaID(-1)

	if IsValid(CustomerTable.OpenSign) then
		zpiz.f.Sign_CustomerDespawned(CustomerTable.OpenSign,income)
	end
end

function zpiz.f.CustomerTable_DisableAllCustomers(CustomerTable)
	for k, v in pairs(CustomerTable.Customers) do
		if v.agentState ~= "DISABLED" then
			zpiz.f.CustomerTable_DisableCustomer(CustomerTable,v,0)
		end
	end
end

function zpiz.f.CustomerTable_ServPizza(CustomerTable,pizza,ply)
	local pizzaID = pizza:GetPizzaID()
	local pizzaData = zpiz.config.Pizzas[pizzaID]

	local ValidCustomer
	local ValidCustomerTime = 999999
	for k, v in pairs(CustomerTable.Customers) do
		if (not v.served and v.agentPlate:GetPizzaID() == pizzaID and v.agentPlate:GetPizzaWaitTime() < ValidCustomerTime) then
			ValidCustomer = v
			ValidCustomerTime = v.agentPlate:GetPizzaWaitTime()
		end
	end

	if ValidCustomer then
		ValidCustomer.served = true

		pizza.Delivered = true

		local pizzaPrice = zpiz.f.GetPizzaFullIngredientPrice(pizzaID)
		local earnings = pizzaPrice + pizzaData.Price

		if (pizza:GetCurrentState_Index() == 3) then
			zpiz.f.Notify(ply, zpiz.language.Customer_ServPizza_good, 0)

		elseif (pizza:GetCurrentState_Index() == 4) then
			earnings = earnings * zpiz.config.Customer_BurnedPizzaPenalty
			zpiz.f.Notify(ply, zpiz.language.Customer_ServPizza_bad, 1)
		end

		timer.Remove("CustomerTable_" .. CustomerTable:EntIndex() .. "_Customer_" .. ValidCustomer.agent:EntIndex())

		SafeRemoveEntity(pizza)

		local customerData = zpiz.config.Customers[ValidCustomer.customerID]
		local ServAnim = customerData.ServAnim[math.random(#customerData.ServAnim)]
		zpiz.f.CreateAnimTable(ValidCustomer.agent, ServAnim, 1)
		local dur = ValidCustomer.agent:SequenceDuration(ValidCustomer.agent:LookupSequence(ServAnim))

		hook.Run("zpiz_OnPizzaSold" ,ply, earnings, pizzaID, pizza:GetCurrentState_Index() == 4)

		timer.Simple(dur, function()
			if IsValid(CustomerTable) and IsValid(ValidCustomer.agent) then
				zpiz.f.Notify(ply, zpiz.language.Customer_Pays .. "  +" .. zpiz.config.Currency .. tostring(earnings), 0)
				zpiz.f.CustomerTable_DisableCustomer(CustomerTable,ValidCustomer,earnings)
			end
		end)
	end
end


