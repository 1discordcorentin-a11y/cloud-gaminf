-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/trader/cl_trader.lua
local MET = MutinyEconomyTrader
local NPC_NAME = "Silas Sable"
local icon = Material("icon16/money.png", "smooth")

scripted_ents.Register({
    Type = "ai",
    Base = "base_ai",
    PrintName = NPC_NAME,
    Category = "MUTINY",
    Spawnable = true,
    AdminOnly = true,
    AutomaticFrameAdvance = true,
    Draw = function(entity)
        entity:DrawModel()
        UnifiedNPCOverhead.DrawOverhead(entity, NPC_NAME, icon)
    end,
}, MET.Config.NPCClass)

net.Receive(MET.Net.Open, function()
    if net.ReadUInt(8) ~= MET.ProtocolVersion then return end
    local backendReady = net.ReadBool()
    local mutationsEnabled = net.ReadBool()
    local environment = MET.CleanText(net.ReadString(), 24)
    MutinyDelivery.Require("economy.trader", function(Client)
        Client.Open(backendReady, mutationsEnabled, environment)
    end)
end)

