-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/addsits.lua
local sam, command = sam, sam.command

local PREFIX = "{blue MUTINY Sits |} "

command.new("addsit")
	:SetPermission("addtosit", "superadmin")

	:AddArg("player", {hint = "player", optional = false, check = sam.player.find, multiple = false})

	:OnExecute(function(ply, target_players)
		if (CLIENT) then return end

		if #target_players ~= 1 then
			sam.player.send_message(ply, PREFIX .. "You can only add one player to a sit at a time.")
			return
		end

		local ok, err = MutinyReports.AddToSit(ply, target_players[1])
		sam.player.send_message(ply, PREFIX .. (ok and "Added player to the sit" or err))
	end)
:End()

command.new("removesit")
	:SetPermission("removesit", "superadmin")

	:AddArg("player", {hint = "player", optional = false, check = sam.player.find, multiple = false})

	:OnExecute(function(ply, target_players)
		if (CLIENT) then return end

		if #target_players ~= 1 then
			sam.player.send_message(ply, PREFIX .. "You can only remove one player from a sit at a time.")
			return
		end

		local ok, err = MutinyReports.RemoveFromSit(ply, target_players[1])
		sam.player.send_message(ply, PREFIX .. (ok and "Removed player from the sit" or err))
	end)
:End()

