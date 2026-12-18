-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_bank_printer_npc/cl_init.lua
include("shared.lua")

local icon = Material((MBankPrinters and MBankPrinters.Config and MBankPrinters.Config.NPCIcon) or "icons/bank.png")

function ENT:Draw(flags)
	self:DrawModel(flags)
	if not (MBankPrinters and MBankPrinters.Config and UnifiedNPCOverhead) then return end
	UnifiedNPCOverhead.DrawOverhead(self, MBankPrinters.Config.NPCDisplayName, MutinyNPCIcons.Get("npc_printer", icon))
end

function ENT:DrawTranslucent(flags)
	self:Draw(flags)
end

