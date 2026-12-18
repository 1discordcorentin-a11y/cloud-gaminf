-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/market/cl_sellmarket.lua
local pairs = pairs

SellMarket = SellMarket or {}
SellMarket.PriceHistory = SellMarket.PriceHistory or {}
SellMarket.MoonshinePrice = 0

net.Receive("SellMarket_UpdateMethPrice", function()
    local type = net.ReadUInt(8)
    local newPrice = net.ReadDouble()
    if type and newPrice then
    if (not zmlab2.config) then return end
        zmlab2.config.MethTypes[type].price = newPrice
    end
end)

net.Receive("SellMarket_UpdateFuelPrice", function()
    local type = net.ReadUInt(8)
    local newPrice = net.ReadDouble()
    if type and newPrice then
        if (not zrush) then return end
        zrush.FuelTypes[type].price = newPrice
    end
end)

net.Receive("SellMarket_UpdateFireworkPrice", function()
    local rank = net.ReadString()
    local newPrice = net.ReadDouble()
    if rank and newPrice then
        if (not zcm.config) then return end
        zcm.config.NPC.SellPrice[rank] = newPrice
    end
end)

net.Receive("SellMarket_UpdateMoonshinePrice", function()
    local newPrice = net.ReadDouble()
    if newPrice then
        SellMarket.MoonshinePrice = newPrice
    end
end)

net.Receive("SellMarket_UpdatePillPrice", function()
    local pillName = net.ReadString()
    local newPrice = net.ReadDouble()

    local pillID = nil
    if pillName == "Aspirin" then
        pillID = 1
    elseif pillName == "Ibuprofen" then
        pillID = 2
    elseif pillName == "Naproxen" then
        pillID = 3
    elseif pillName == "Steroid" then
        pillID = 4
    elseif pillName == "Vitamin" then
        pillID = 5
    elseif pillName == "Corticosteroid" then
        pillID = 6
    elseif pillName == "Dianabol" then
        pillID = 7
    elseif pillName == "Anadrol" then
        pillID = 8
    end

    if pillID and BLUES_PHARMA.CONFIG.SellPrices[pillID] then
        BLUES_PHARMA.CONFIG.SellPrices[pillID] = newPrice
    end
end)

net.Receive("SellMarket_UpdateGoldPrice", function()
    local newPrice = net.ReadDouble()
    if newPrice then
        if (not zgw) then return end
        zgw.config.Lantern.GoldValue = newPrice
    end
end)

net.Receive("SellMarket_UpdateLeanPrice", function()
    local newPrice = net.ReadDouble()
    if newPrice then
        lean_updated.sellprice.val = newPrice
    end
end)

local function moonshineFix(npc)
    npc.GetPrice = function()
        return SellMarket.MoonshinePrice
    end
end

for k, v in pairs(ents.FindByClass("zyb_buyer_npc")) do
    moonshineFix(v)
end

hook.Add("OnEntityCreated", "SellMarket_Moonshine", function(ent)
    if ent:GetClass() == "zyb_buyer_npc" then
        timer.Simple(0.5, function()
            moonshineFix(ent)
        end)
    end
end)
