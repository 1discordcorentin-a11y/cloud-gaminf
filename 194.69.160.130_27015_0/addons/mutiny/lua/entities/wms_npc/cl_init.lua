-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_npc/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Wine Merchant"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local iconMaterial = Material( "winemaking_system/grapes.png", "smooth mips" )
local npcName = false

function ENT:DrawTranslucent()
    self:DrawModel()

    if not npcName then
        npcName = ( Winemaking and Winemaking.L and Winemaking:L( "NPCName" ) ) or "Wine Merchant"
    end

    if UnifiedNPCOverhead then
        UnifiedNPCOverhead.DrawOverhead( self, npcName, MutinyNPCIcons.Get( "npc_wine", iconMaterial ) )
    end
end

