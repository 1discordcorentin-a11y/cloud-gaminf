-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_validate_client.lua
if CLIENT then

	local function ClientValidChecker()

		if IsValid(LocalPlayer()) then

			net.Start("sv_easyskins_SetClientValid")
			net.SendToServer()

			hook.Remove("Think","sh_easyskins_ClientValidChecker")

		end

	end
	hook.Add("Think","sh_easyskins_ClientValidChecker", ClientValidChecker)

end

if SERVER then

	local ply = FindMetaTable('Player')

	local function SetClientValid(ply)
		ply.__isClientValid = true
	end
	MutinyNet.Receive("sv_easyskins_SetClientValid", {}, SetClientValid, { rate = 1, burst = 3 })

	function ply:IsClientValid()
		return self.__isClientValid or false
	end

end

