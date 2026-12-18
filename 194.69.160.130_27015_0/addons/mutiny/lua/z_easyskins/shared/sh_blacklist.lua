-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_blacklist.lua
local blacklist = {}

function SH_EASYSKINS.GetMatBlacklist()
	return blacklist
end

function SH_EASYSKINS.IsDefaultBlacklistMat(mat)
	return SH_EASYSKINS.MATBLACKLIST[mat]
end

function SH_EASYSKINS.IsBlackListMat(mat)
	return table.HasValue(blacklist, mat)
end

function SH_EASYSKINS.IsMatBlacklisted(mat)
	return SH_EASYSKINS.IsDefaultBlacklistMat(mat) or SH_EASYSKINS.IsBlackListMat(mat)
end

if CLIENT then

	local function UpdateClientMatBlacklist()
		blacklist = net.ReadTable()

		local ply = LocalPlayer()
		if IsValid(ply) then
			for _, wep in pairs(ply:GetWeapons()) do
				if wep.__invalidateIndexes then
					wep.__invalidateIndexes[1] = true
					wep.__invalidateIndexes[2] = true
				end
				wep.__skinSet = false
			end
		end
	end
	net.Receive("cl_easyskins_UpdateClientMatBlacklist", UpdateClientMatBlacklist)

end

if SERVER then

	util.AddNetworkString("cl_easyskins_UpdateClientMatBlacklist")
	function SV_EASYSKINS.UpdateClientMatBlacklist(targets)
		targets = targets or player.GetHumans()
		net.Start("cl_easyskins_UpdateClientMatBlacklist")
			net.WriteTable(SH_EASYSKINS.GetMatBlacklist())
		net.Send(targets)
	end

	function SV_EASYSKINS.SetMatBlacklist(matBlacklist)
		blacklist = matBlacklist
		SV_EASYSKINS.UpdateClientMatBlacklist()
	end

end

