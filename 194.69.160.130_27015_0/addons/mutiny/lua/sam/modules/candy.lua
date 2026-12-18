-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/candy.lua
local sam, command = sam, sam.command

local MAX_POINTS = 5000000

local function steamID64From(input)
	if sam.is_steamid(input) then return util.SteamIDTo64(input) end
	if sam.is_steamid64(input) then return input end
end

local function findOnline(ply, input)
	if not sam.isconsole(ply) then
		if input == "^" then return ply end
		if input == "@" then
			local ent = ply:GetEyeTrace().Entity
			if IsValid(ent) and ent:IsPlayer() then return ent end
			return
		end
	end

	local sid64 = steamID64From(input)
	if sid64 then
		local target = player.GetBySteamID64(sid64)
		if IsValid(target) then return target end
		return
	end

	if input:sub(1, 1) == "%" and #input > 1 then input = input:sub(2) end

	return sam.player.find_by_name(input)
end

local function giveOffline(sid64, amount)
	local path = "zpn/data/" .. sid64 .. ".txt"
	local data = util.JSONToTable(file.Read(path, "DATA") or "") or {}

	local points = math.floor(tonumber(data.Points) or 0)
	if data.Earned == nil or points < 0 or points > MAX_POINTS then points = 0 end

	local total = points + amount
	if total > MAX_POINTS then return false, total end

	data.Points = total
	data.Score = tonumber(data.Score) or 0
	data.Earned = math.floor(tonumber(data.Earned) or 0)
	data.OwnedItems = istable(data.OwnedItems) and data.OwnedItems or {}

	if not file.Exists("zpn", "DATA") then file.CreateDir("zpn") end
	if not file.Exists("zpn/data", "DATA") then file.CreateDir("zpn/data") end

	file.Write(path, util.TableToJSON(data))

	return true, total
end

local function giveOnline(target, amount)
	if not target.zpn_DataLoaded then return giveOffline(target:SteamID64(), amount) end

	local total = zpn.Candy.ReturnPoints(target) + amount
	if total > MAX_POINTS then return false, total end

	zpn.Candy.AddPoints(target, amount)

	return true, total
end

command.new("givecandy")
	:SetPermission("givecandy", "superadmin")

	:SetCategory("Utility")

	:Help("Give candy to a player. Offline players are targeted by SteamID or SteamID64.")

	:AddArg("text", { hint = "player or steamid" })
	:AddArg("number", { hint = "amount", min = 1, max = MAX_POINTS, round = true })

	:OnExecute(function(ply, input, amount)
		if (CLIENT) then return end

		local target = findOnline(ply, input)

		if sam.istable(target) then
			ply:sam_send_message("found_multi_players", { T = target })
			return
		end

		if IsValid(target) then
			local ok, total = giveOnline(target, amount)

			if not ok then
				sam.player.send_message(ply, "{T} would end up with {S} candy, the cap is {S_2}.", {
					T = { target }, S = string.Comma(total), S_2 = string.Comma(MAX_POINTS)
				})
				return
			end

			sam.player.send_message(ply, "{A} gave {V} candy to {T}, they now have {S}.", {
				A = ply, V = string.Comma(amount), T = { target }, S = string.Comma(total)
			})
			sam.player.send_message(target, "{A} gave you {V} candy.", {
				A = ply, V = string.Comma(amount)
			})
			return
		end

		if input == "@" then
			sam.player.send_message(ply, "You are not looking at a player.")
			return
		end

		local sid64 = steamID64From(input)
		if not sid64 then
			sam.player.send_message(ply, "{S} is not online. Use a SteamID or SteamID64 for offline players.", {
				S = input
			})
			return
		end

		local ok, total = giveOffline(sid64, amount)

		if not ok then
			sam.player.send_message(ply, "{S} would end up with {S_2} candy, the cap is {S_3}.", {
				S = sid64, S_2 = string.Comma(total), S_3 = string.Comma(MAX_POINTS)
			})
			return
		end

		sam.player.send_message(ply, "{A} gave {V} candy to offline player {S}, they now have {S_2}.", {
			A = ply, V = string.Comma(amount), S = sid64, S_2 = string.Comma(total)
		})
	end)
:End()

