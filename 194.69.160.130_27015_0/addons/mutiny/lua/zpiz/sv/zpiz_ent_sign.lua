-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_ent_sign.lua
if (not SERVER) then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpiz.Signs = zpiz.Signs or {}

function zpiz.f.Sign_Initialize(Sign)
	Sign:SetModel(Sign.Model)
	Sign:PhysicsInit(SOLID_VPHYSICS)
	Sign:SetMoveType(MOVETYPE_VPHYSICS)
	Sign:SetSolid(SOLID_VPHYSICS)
	Sign:SetUseType(SIMPLE_USE)
	local phys = Sign:GetPhysicsObject()

	if (phys:IsValid()) then
		phys:Wake()
		phys:EnableMotion(true)
	end

	Sign:UseClientSideAnimation()
	Sign.ActiveCustomerCount = 0

	table.insert(zpiz.Signs,Sign)

	timer.Simple(0.1, function()
		if IsValid(Sign) then
			zpiz.f.Sign_FindTables(Sign)
			zpiz.f.Sign_RefreshCustomerCount(Sign)
		end
	end)
end

function zpiz.f.Sign_OnRemove(Sign)
	table.RemoveByValue(zpiz.Signs,Sign)
end

function zpiz.f.Sign_TakeDamage(Sign, dmg)
	zpiz.f.Debug("zpn.f.Sign_TakeDamage")
	if not IsValid(Sign) then return end

	if (not Sign.m_bApplyingDamage) then

		Sign.m_bApplyingDamage = true

		Sign:TakePhysicsDamage(dmg)
		local damage = dmg:GetDamage()
		local entHealth = zpiz.config.Damage["zpiz_opensign"]

		if (entHealth > 0) then
			Sign.CurrentHealth = (Sign.CurrentHealth or entHealth) - damage

			if (Sign.CurrentHealth <= 0) then
				zpiz.f.Destruct(Sign)

				local earnedMoney = Sign:GetSessionEarnings()
				if (earnedMoney > 0) then
					zpiz.f.Notify(dmg:GetAttacker(), zpiz.language.OpenSign_RevenueMessage .. zpiz.config.Currency .. earnedMoney, 0)

					if DarkRP and zpiz.config.RevenueSpawn then
						DarkRP.createMoneyBag(Sign:GetPos() + Sign:GetUp() * 20, earnedMoney)
					end
				end

				Sign:Remove()
			end
		end

		Sign.m_bApplyingDamage = false
	end
end

function zpiz.f.Sign_FindTables(Sign)
	for k, v in pairs(zpiz.CustomerTables) do
		if IsValid(v) and zpiz.f.GetOwnerID(v) == zpiz.f.GetOwnerID(Sign) then
			v.OpenSign = Sign
		end
	end
end

function zpiz.f.Sign_OnUse(Sign, ply)
	if zpiz.f.JobRestriction(ply) == false then return end
	if not zpiz.f.IsOwner(ply, Sign) then return end

	Sign:SetSignState(not Sign:GetSignState())

	if (Sign:GetSignState() == false) then
		local earnedMoney = Sign:GetSessionEarnings()

		if (earnedMoney > 0) then
			zpiz.f.Notify(ply, zpiz.language.OpenSign_RevenueMessage .. zpiz.config.Currency .. earnedMoney, 0)

			if DarkRP then
				if zpiz.config.RevenueSpawn then
					DarkRP.createMoneyBag(Sign:GetPos() + Sign:GetUp() * 20, earnedMoney)
				else
					zpiz.f.GiveMoney(ply, earnedMoney)
				end
			else
				zpiz.f.GiveMoney(ply, earnedMoney)
			end
		end

		Sign:SetSessionEarnings(0)

		for k, v in pairs(zpiz.CustomerTables) do
			if (IsValid(v) and zpiz.f.GetOwnerID(v) == zpiz.f.GetOwnerID(Sign)) then
				zpiz.f.CustomerTable_DisableAllCustomers(v)
			end
		end
	end
end

function zpiz.f.Sign_NextCustomerCheck(Sign)
	if (not Sign:GetSignState()) then return end

	zpiz.f.Sign_RefreshCustomerCount(Sign)

	if (Sign.ActiveCustomerCount < zpiz.config.Customer_Limit) then

		local PlayerCFreeTables = {}

		for k, v in pairs(zpiz.CustomerTables) do
			if (IsValid(v) and zpiz.f.GetOwnerID(v) == zpiz.f.GetOwnerID(Sign)) then
				table.insert(PlayerCFreeTables, v)
			end
		end

		local freeSeats = {}

		for k, v in pairs(PlayerCFreeTables) do
			if (IsValid(v)) then
				local aFreeSeat = zpiz.f.CustomerTable_GetFreeSeat(v)

				if (aFreeSeat ~= nil) then
					table.insert(freeSeats, aFreeSeat)
				end
			end
		end

		local freeSeat = freeSeats[math.random(#freeSeats)]

		if (freeSeat ~= nil) then
			local cTable = freeSeat.agent:GetParent()
			zpiz.f.CustomerTable_EnableCustomer(cTable,freeSeat)

			zpiz.f.Sign_RefreshCustomerCount(Sign)
		end
	end
end

function zpiz.f.Sign_RefreshCustomerCount(Sign)
	local count = 0

	for k, v in pairs(zpiz.CustomerTables) do
		if (IsValid(v) and zpiz.f.GetOwnerID(v) == zpiz.f.GetOwnerID(Sign)) then
			count = count + zpiz.f.CustomerTable_GetActiveCustomerCount(v)
		end
	end

	Sign.ActiveCustomerCount = count
end

function zpiz.f.Sign_CustomerDespawned(Sign,earning)
	Sign:SetSessionEarnings(Sign:GetSessionEarnings() + earning)
	zpiz.f.Sign_RefreshCustomerCount(Sign)
end

local function zpiz_CustomerSpawner()
	for k, v in pairs(zpiz.Signs) do
		if IsValid(v) then
			zpiz.f.Sign_NextCustomerCheck(v)
		end
	end
end

local function CheckCustomerPlaceTimerExist()
	if timer.Exists("zpiz_customertable_id") == false then
		timer.Remove("zpiz_customertable_id")
	end

	timer.Create("zpiz_customertable_id", zpiz.config.Customer_RespawnRate, 0, zpiz_CustomerSpawner)
end

hook.Add("InitPostEntity", "zpiz_customertable_spawn_OnMapLoad", CheckCustomerPlaceTimerExist)

