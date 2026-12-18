-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/misc/commands.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local PANEL = {}

function PANEL:Init()
  self:DockMargin(0, 4, 0, 0)
  self.Hover = XeninUI.Theme.Primary
  self.NonHover = XeninUI.Theme.Navbar
end

function PANEL:OnSwitchedTo()
  self:CreateCommands()
end

vgui.Register("F4Menu.Commands.Standalone", PANEL, "F4Menu.Commands")

