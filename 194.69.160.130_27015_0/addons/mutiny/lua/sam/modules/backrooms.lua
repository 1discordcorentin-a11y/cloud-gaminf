-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/backrooms.lua
local sam, command = sam, sam.command

command.new("backrooms")
	:SetPermission("backrooms", "admin")

	:SetCategory("Utility")

	:Help("Backrooms admin: status, open, exit, history, top, lights, nextbot, clear, debug, beat, tp, demo (drop/pay need backrooms_grant, spawn is superadmin only)")

	:AddArg("text", { hint = "command", optional = true, default = "status" })
	:AddArg("text", { hint = "argument", optional = true, default = "" })
	:AddArg("text", { hint = "argument", optional = true, default = "" })
	:AddArg("text", { hint = "argument", optional = true, default = "" })

	:OnExecute(function(ply, cmd, a1, a2, a3)
		if (CLIENT) then return end
		if (not IsValid(ply)) then return end
		if not (MutinyBackrooms and MutinyBackrooms.Admin) then return end

		local args = {}
		if a1 and a1 ~= "" then args[#args + 1] = a1 end
		if a2 and a2 ~= "" then args[#args + 1] = a2 end
		if a3 and a3 ~= "" then args[#args + 1] = a3 end
		local granted = ply:HasPermission("backrooms_grant")
		MutinyBackrooms.Admin.Run(ply, string.lower(cmd or "status"), args, granted == true)
	end)
:End()

command.new("backrooms_grant")
	:SetPermission("backrooms_grant", "superadmin")

	:SetCategory("Utility")

	:Help("Backrooms reward commands: drop <player> [pay], pay <player>")

	:AddArg("text", { hint = "command", optional = true, default = "status" })
	:AddArg("text", { hint = "argument", optional = true, default = "" })
	:AddArg("text", { hint = "argument", optional = true, default = "" })

	:OnExecute(function(ply, cmd, a1, a2)
		if (CLIENT) then return end
		if (not IsValid(ply)) then return end
		if not (MutinyBackrooms and MutinyBackrooms.Admin) then return end

		local args = {}
		if a1 and a1 ~= "" then args[1] = a1 end
		if a2 and a2 ~= "" then args[2] = a2 end
		MutinyBackrooms.Admin.Run(ply, string.lower(cmd or "status"), args, true)
	end)
:End()

