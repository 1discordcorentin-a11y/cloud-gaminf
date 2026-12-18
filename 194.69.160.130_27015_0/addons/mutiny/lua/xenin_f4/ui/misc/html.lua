-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/misc/html.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

function PANEL:OnSwitchedTo(tbl)
	if (!self.Set) then
		self.Set = true

		self:OpenURL(tbl.url)
	end
end

function PANEL:Paint(w, h)
	XeninUI:DrawLoadingCircle(w / 2, h / 2, MutinyUI.M(128), XeninUI.Theme.Green)
end

vgui.Register("F4Menu.Website", PANEL, "DHTML")

