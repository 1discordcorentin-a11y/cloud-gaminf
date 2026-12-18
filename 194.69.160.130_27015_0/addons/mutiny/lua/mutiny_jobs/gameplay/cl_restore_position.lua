-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/gameplay/cl_restore_position.lua
properties.Add("mty_restore_position", {
	MenuLabel = "Restore Position",
	Order = 999,
	MenuIcon = "icon16/arrow_undo.png",

	Filter = function(self, ent, ply)
		if not IsValid(ent) then return false end
		if ent:IsPlayer() then return false end
		if ent.CPPIGetOwner then
			local owner = ent:CPPIGetOwner()
			return IsValid(owner) and owner == ply
		end
		return false
	end,

	Action = function(self, ent)
		if not IsValid(ent) then return end

		net.Start("MTY_RestorePosition")
			net.WriteEntity(ent)
		net.SendToServer()
	end,
})

local function copyId(ent, text, label)
	SetClipboardText(text)
	surface.PlaySound("garrysmod/content_downloaded.wav")
	notification.AddLegacy("Copied " .. ent:Nick() .. "'s " .. label, NOTIFY_GENERIC, 3)
end

properties.Add("mty_copy_steamid", {
	MenuLabel = "Copy SteamID",
	Order = 5,
	MenuIcon = "icon16/vcard.png",

	Filter = function(self, ent, ply)
		return IsValid(ent) and ent:IsPlayer() and not ent:IsBot()
	end,

	MenuOpen = function(self, option, ent, tr)
		local sub = option:AddSubMenu()

		sub:AddOption("SteamID", function()
			if IsValid(ent) then copyId(ent, ent:SteamID(), "SteamID") end
		end):SetIcon("icon16/page_copy.png")

		sub:AddOption("SteamID64", function()
			if IsValid(ent) then copyId(ent, ent:SteamID64(), "SteamID64") end
		end):SetIcon("icon16/page_copy.png")
	end,

	Action = function(self, ent)
		if not IsValid(ent) then return end
		copyId(ent, ent:SteamID(), "SteamID")
	end,
})

