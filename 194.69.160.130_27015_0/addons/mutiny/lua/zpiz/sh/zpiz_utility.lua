-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_utility.lua
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local PlyGetPos = EntMeta.GetPos

if SERVER then

	function zpiz.f.Destruct(ent)
		local vPoint = ent:GetPos()
		local effectdata = EffectData()
		effectdata:SetStart(vPoint)
		effectdata:SetOrigin(vPoint)
		effectdata:SetScale(1)
		util.Effect("Explosion", effectdata)
	end

	function zpiz.f.Notify(ply, msg, ntfType)
		if not IsValid(ply) then return end
		if DarkRP then
			DarkRP.notify(ply, ntfType, 8, msg)
		else
			ply:ChatPrint(MutinyChat.Format("Pizza", msg))
		end
	end

	function zpiz.f.CalcPizzaByChance()
		local PizzaPool = {}

		for k, v in pairs(zpiz.config.Pizzas) do
			for i = 1, v.SpawnChance do
				table.insert(PizzaPool, k)
			end
		end

		local pizza = PizzaPool[math.random(#PizzaPool)]

		return pizza
	end

	function zpiz.f.IsAdmin(ply)
		if IsValid(ply) and ply:IsPlayer() then

			if xAdmin then

				return ply:IsAdmin()
			else
				if zpiz.config.AdminRanks[zpiz.f.GetPlayerRank(ply)] then
					return true
				else
					return false
				end
			end
		else
			return false
		end
	end

	function zpiz.f.GetPlayerRank(ply)
		return ply:GetUserGroup()
	end

	function zpiz.f.GetPlayerJob(ply)
		return team.GetName( ply:Team() )
	end

	function zpiz.f.SetOwnerID(ent, ply)
		if (IsValid(ent) and IsValid(ply)) then
			ent:SetNWString("zpiz_Owner", ply:SteamID())

			if CPPI then
				ent:CPPISetOwner(ply)
			end
		end
	end
end

if CLIENT then
	function zpiz.f.LoopedSound(ent, soundfile, shouldplay)
		if shouldplay and zpiz.f.InDistance(PlyGetPos(LocalPlayer()), ent:GetPos(), 2000) then
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] == nil then
				ent.Sounds[soundfile] = CreateSound(ent, soundfile)
			end

			if ent.Sounds[soundfile]:IsPlaying() == false then
				ent.Sounds[soundfile]:Play()
				ent.Sounds[soundfile]:ChangeVolume(1, 0)
			end
		else
			if ent.Sounds == nil then
				ent.Sounds = {}
			end

			if ent.Sounds[soundfile] ~= nil and ent.Sounds[soundfile]:IsPlaying() == true then
				ent.Sounds[soundfile]:ChangeVolume(0, 0)
				ent.Sounds[soundfile]:Stop()
				ent.Sounds[soundfile] = nil
			end
		end
	end
end

function zpiz.f.LerpColor(t, c1, c2)
	local c3 = zpiz.default_colors["black04"]
	c3.r = Lerp(t, c1.r, c2.r)
	c3.g = Lerp(t, c1.g, c2.g)
	c3.b = Lerp(t, c1.b, c2.b)
	c3.a = Lerp(t, c1.a, c2.a)

	return c3
end

function zpiz.f.GetPizzaByName(name)
	local pizza = nil

	for k, v in pairs(zpiz.config.Pizzas) do
		if (v.Name == name) then
			pizza = v
			break
		end
	end

	return pizza
end

function zpiz.f.GetIngredientByName(name)
	local ing = nil

	for k, v in pairs(zpiz.config.Ingredients) do
		if (v.id == name) then
			ing = v
			break
		end
	end

	return ing
end

function zpiz.f.GetPizzaFullIngredientPrice(pizzaID)
	local pizza = zpiz.config.Pizzas[pizzaID]

	local pizzaprice = zpiz.config.Ingredients[1].Price

	for k, v in pairs(pizza.Recipe) do
		if (v > 0) then
			pizzaprice = pizzaprice + (zpiz.f.GetIngredientByName(k).Price * v)
		end
	end

	return pizzaprice
end

function zpiz.f.GetOwnerID(ent)
	return ent:GetNWString("zpiz_Owner", "nil")
end

function zpiz.f.GetOwner(ent)
	if (IsValid(ent)) then
		local id = ent:GetNWString("zpiz_Owner", "nil")

		local ply = player.GetBySteamID(id)

		if (IsValid(ply)) then
			return ply
		else
			return false
		end
	else
		return false
	end
end

function zpiz.f.IsOwner(ply, ent)
	if zpiz.config.EquipmentSharing then
		return true
	else
		if (ply:SteamID() == ent:GetNWString("zpiz_Owner", "nil")) then
			return true
		else
			return false
		end
	end
end

function zpiz.f.GetPizzaCook(ITEM)
	local cook = false

	for k, v in pairs(zpiz_PlayerList) do
		if IsValid(v) and zpiz.f.InDistance(v:GetPos(), ITEM:GetPos(), 300) and v:IsPlayer() and v:Alive() and zpiz.f.IsOwner(v, ITEM) and zpiz.f.JobRestriction(v) then
			cook = v
			break
		end
	end
	return cook
end

function zpiz.f.JobRestriction(ply)
	if zpiz.config.JobRestriction and table.Count(zpiz.config.JobRestriction) > 0 then
		if zpiz.config.JobRestriction[zpiz.f.GetPlayerJob(ply)] then
			return true
		else
			return false
		end
	else
		return true
	end
end

function zpiz.f.CollisionCooldown(ent)
	if ent.zpiz_CollisionCooldown == nil then
		ent.zpiz_CollisionCooldown = true

		timer.Simple(0.1,function()
			if IsValid(ent) then
				ent.zpiz_CollisionCooldown = false
			end
		end)

		return false
	else
		if ent.zpiz_CollisionCooldown then
			return true
		else
			ent.zpiz_CollisionCooldown = true

			timer.Simple(0.1,function()
				if IsValid(ent) then
					ent.zpiz_CollisionCooldown = false
				end
			end)
			return false
		end
	end
end

function zpiz.f.FunctionValidater(func)
	if (type(func) == "function") then return true end

	return false
end

function zpiz.f.Timer_Create(timerid,time,rep,func)
	if zpiz.f.FunctionValidater(func) then
		timer.Create(timerid, time, rep,func)
	end
end

function zpiz.f.Timer_Remove(timerid)
	if timer.Exists(timerid) then
		timer.Remove(timerid)
	end
end

function zpiz.f.InDistance(pos01, pos02, dist)
	return pos01:DistToSqr(pos02) < (dist * dist)
end

