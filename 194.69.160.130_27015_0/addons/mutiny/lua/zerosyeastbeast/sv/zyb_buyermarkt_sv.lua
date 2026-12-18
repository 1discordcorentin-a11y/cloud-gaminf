-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_buyermarkt_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}

function zyb.f.Check_BuyerMarkt_TimerExist()
	if timer.Exists("zyb_buyermarkt_id") == false then
		timer.Create("zyb_buyermarkt_id", zyb.config.NPC.RefreshRate, 0, zyb.f.ChangeMarkt)
	end
end

hook.Add("InitPostEntity", "zyb_buyermarkt_OnMapLoad", zyb.f.Check_BuyerMarkt_TimerExist)

function zyb.f.ChangeMarkt()
	for k, v in pairs(ents.FindByClass("zyb_buyer_npc")) do
		if (IsValid(v)) then
			v:RefreshBuyRate()
		end
	end
end

function zyb.f.Save_BuyerNPC()
	local data = {}

	for u, j in pairs(ents.FindByClass("zyb_buyer_npc")) do
		table.insert(data, {
			pos = j:GetPos(),
			ang = j:GetAngles()
		})
	end

	if not file.Exists("zyb", "DATA") then
		file.CreateDir("zyb")
	end

	file.Write("zyb/" .. string.lower(game.GetMap()) .. "_BuyerNPCs" .. ".txt", util.TableToJSON(data))
end

function zyb.f.Load_BuyerNPC()
	if file.Exists("zyb/" .. string.lower(game.GetMap()) .. "_BuyerNPCs" .. ".txt", "DATA") then
		local data = file.Read("zyb/" .. string.lower(game.GetMap()) .. "_BuyerNPCs" .. ".txt", "DATA")
		data = util.JSONToTable(data)

		if data and table.Count(data) > 0 then
			for k, v in pairs(data) do
				local npc = ents.Create("zyb_buyer_npc")
				npc:SetPos(v.pos)
				npc:SetAngles(v.ang)
				npc:Spawn()
				npc:Activate()
			end

			print("[Zeros YeastBeast] Finished loading Buyer NPCs.")
		end
	else
		print("[Zeros YeastBeast] No map data found for BuyerNPCs entities. Please place some and do !savezyb to create the data.")
	end
end

hook.Add("InitPostEntity", "zyb_SpawnBuyerNPC", zyb.f.Load_BuyerNPC)
hook.Add("PostCleanupMap", "zyb_SpawnBuyerNPCPostCleanUp", zyb.f.Load_BuyerNPC)

hook.Add("PlayerSay", "zyb_SaveBuyerNPC", function(ply, text)
	if string.sub(string.lower(text), 1, 8) == "!savezyb" then
		if zyb.f.IsAdmin(ply) then
			zyb.f.Save_BuyerNPC()
			zyb.f.Notify(ply, "Buyer NPC´s have been saved for the map " .. game.GetMap() .. "!", 0)
		else
			zyb.f.Notify(ply, "You do not have permission to perform this action, please contact an admin.", 1)
		end
	end
end)

