-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sv/zpiz_save.lua
if (not SERVER) then return end
zpiz = zpiz or {}
zpiz.f = zpiz.f or {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function zpiz.f.PublicEnts_Save(ply)
	local data = {}

	if not file.Exists("zpizmak", "DATA") then
		file.CreateDir("zpizmak")
	end

	for u, j in pairs(ents.FindByClass("zpiz_oven")) do
		if zpiz.f.IsOwner(ply, j) then
			table.insert(data, {
				class = j:GetClass(),
				pos = j:GetPos(),
				ang = j:GetAngles()
			})

			j:SetNWString("zpiz_Owner", "world")
		end
	end

	for u, j in pairs(zpiz.CustomerTables) do
		if zpiz.f.IsOwner(ply, j) then
			table.insert(data, {
				class = j:GetClass(),
				pos = j:GetPos(),
				ang = j:GetAngles()
			})

			j:SetNWString("zpiz_Owner", "world")
		end
	end

	for u, j in pairs(ents.FindByClass("zpiz_fridge")) do
		if zpiz.f.IsOwner(ply, j) then
			table.insert(data, {
				class = j:GetClass(),
				pos = j:GetPos(),
				ang = j:GetAngles()
			})

			j:SetNWString("zpiz_Owner", "world")
		end
	end

	for u, j in pairs(zpiz.Signs) do
		if zpiz.f.IsOwner(ply, j) then
			table.insert(data, {
				class = j:GetClass(),
				pos = j:GetPos(),
				ang = j:GetAngles()
			})

			j:SetNWString("zpiz_Owner", "world")
		end
	end

	file.Write("zpizmak/" .. game.GetMap() .. "_PublicEnts" .. ".txt", util.TableToJSON(data))
	zpiz.f.Notify(ply, "Public PizzaMaker Entities have been saved for the map " .. game.GetMap() .. "!", 0)
end

function zpiz.f.PublicEnts_Load()
	local path = "zpizmak/" .. game.GetMap() .. "_PublicEnts" .. ".txt"

	if file.Exists(path, "DATA") then
		local data = file.Read(path, "DATA")
		data = util.JSONToTable(data)

		if data and istable(data) then
			for k, v in pairs(data) do
				local ent = ents.Create(v.class)
				ent:SetPos(v.pos)
				ent:SetAngles(v.ang)
				ent:Spawn()
				local phys = ent:GetPhysicsObject()

				if (phys:IsValid()) then
					phys:Wake()
					phys:EnableMotion(false)
				end

				if (v.class == "zpiz_fridge") then
					ent:SetPos(v.pos)
					ent.IsPublicEntity = true
				end
			end

			print("[Zeros PizzaMaker] Finished loading Public PizzaMaker entities.")
		end
	else
		print("[Zeros PizzaMaker] No map data found for Public PizzaMaker entities.")
	end
end

hook.Add("InitPostEntity", "zpiz_PublicEnts_OnMapLoad", zpiz.f.PublicEnts_Load)
hook.Add("PostCleanupMap", "zpiz_PublicEnts_PostCleanUp", zpiz.f.PublicEnts_Load)

concommand.Add("zpiz_savepublicentities", function(ply, cmd, args)
	if zpiz.f.IsAdmin(ply) then
		zpiz.f.PublicEnts_Save(ply)
	else
		zpiz.f.Notify(ply, "You do not have permission to perform this action, please contact an admin.", 1)
	end
end)

hook.Add("PlayerSay", "zpiz_HandleConCanCommands", function(ply, text)
	if string.sub(string.lower(text), 1, 15) == "!savepizzamaker" then
		if zpiz.f.IsAdmin(ply) then
			zpiz.f.PublicEnts_Save(ply)
		else
			zpiz.f.Notify(ply, "You do not have permission to perform this action, please contact an admin.", 1)
		end
	end
end)

