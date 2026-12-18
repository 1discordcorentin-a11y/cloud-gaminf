-- oink.industries
-- lua source: addons/mutiny/lua/entities/guurgle_bailnpc.lua
AddCSLuaFile()

ENT.Base            = "guurgle_basenpc"
ENT.Type            = "ai"
ENT.PrintName       = "gBail NPC"
ENT.Author          = "Guurgle (STEAM_0:1:66459838)"
ENT.Contact         = "N/A"
ENT.Purpose         = "N/A"
ENT.Category        = "Roleplay"

ENT.DefaultModel    = "models/police.mdl"

ENT.Spawnable = true
ENT.AdminOnly = true
local iconMaterial = Material("icons/gang.png")
function ENT:InitializeNPC() end
function ENT:OnUseCheck(client) return bailNPC.canOpenMenu(client, true) end
function ENT:OnUseNPC(client) if (CLIENT) then bailNPC.openMenu() end end
function ENT:Draw(flags)
	self:DrawModel(flags)
UnifiedNPCOverhead.DrawOverhead(self, "Jail Bailer", MutinyNPCIcons.Get("npc_bail", iconMaterial))
end

