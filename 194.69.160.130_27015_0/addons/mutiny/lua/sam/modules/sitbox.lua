-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/sitbox.lua
local sam, command = sam, sam.command

command.new("sitbox")
	:SetPermission("sitbox", "admin")

	:SetCategory("Utility")

	:Help("Build, save or delete your own staff sit box.")

	:AddArg("text", { hint = "edit/save/cancel/reset/delete/info", optional = true, default = "help" })

	:OnExecute(function(ply, action)
		if (CLIENT) then return end
		if (not IsValid(ply)) then return end

		MutinySitBox.RunAction(ply, action)
	end)
:End()

command.new("sitboxclear")
	:SetPermission("sitboxclear", "superadmin")

	:SetCategory("Utility")

	:Help("Delete another staff member's custom sit box.")

	:AddArg("player", { hint = "staff member", single_target = true })

	:OnExecute(function(ply, targets)
		if (CLIENT) then return end
		if (not IsValid(ply)) then return end

		MutinySitBox.ClearFor(ply, targets[1])
	end)
:End()

