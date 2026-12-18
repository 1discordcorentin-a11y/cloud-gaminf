-- oink.industries
-- lua source: addons/mutiny/lua/entities/bank_npc/cl_init.lua

include("shared.lua")
include("shared.lua")
local iconMaterial = Material("icons/bank.png")
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Draw(flags)
	self:DrawModel(flags)
	UnifiedNPCOverhead.DrawOverhead(self, "Item Bank", MutinyNPCIcons.Get("npc_bank", iconMaterial))
end

net.Receive("XeninInventory.Bank.Open", function(len)
  if IsValid(XeninInventory.Bank) then return end
  local lp = LocalPlayer()
  if (!XeninInventory:CanUseInventory(lp)) then
    lp:XeninInventory():Message(XeninInventory:GetPhrase("ChatCommand.AccessRestricted"))

    return
  end

  local frame = vgui.Create("XeninInventory.Bank.Frame")
  frame:SetSize(ScrW(), ScrH())
  frame:Center()
  frame:MakePopup()
end)

