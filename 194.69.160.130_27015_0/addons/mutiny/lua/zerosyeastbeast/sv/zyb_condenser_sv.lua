-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_condenser_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}

util.AddNetworkString("zyb_UpgradeMenu_Open_net")
util.AddNetworkString("zyb_UpgradeMenu_ForceClose_net")

function zyb.f.OpenUpgradeMenu(ply, condenser)

    local boardString = util.TableToJSON(condenser.InstalledUpgrades)
    local boardCompressed = util.Compress(boardString)

    net.Start("zyb_UpgradeMenu_Open_net")
    net.WriteEntity(condenser)
    net.WriteUInt(#boardCompressed, 16)
    net.WriteData(boardCompressed, #boardCompressed)
    net.Send(ply)

    zyb.f.debug("zyb.f.OpenUpgradeMenu")
end

function zyb.f.ForceClose_UpgradeMenu(ply)
    net.Start("zyb_UpgradeMenu_ForceClose_net")
    net.Send(ply)
end

local F = MutinyNet.Field
MutinyNet.Receive("zyb_UpgradeMenu_Buy_net", { F.Entity("zyb_distillery_condenser", 200), F.Int(16) }, function(ply, ent, u_id)
    if ply.ZYBNWTimeout and ply.ZYBNWTimeout > CurTime() then return end

    if zyb.f.IsOwner(ply, ent) then
        zyb.f.UpgradeMenu_Buy(ply, ent, u_id)
    end

    ply.ZYBNWTimeout = CurTime() + ZYB_NW_TIMEOUT
end, { rate = 2, burst = 5, busy = "zyb_upgrade" })

function zyb.f.UpgradeMenu_Buy(ply, condenser,uID)

    if table.Count(condenser.InstalledUpgrades) >= 3 then
        return
    end

    if zyb.config.UpgradeStacking == false and zyb.f.HasModuleType(condenser.InstalledUpgrades,uID) then
        return
    end

    local UpgradeData = zyb.config.Upgrades[uID]

    if UpgradeData == nil then return end

    if table.Count(UpgradeData.u_ranks) > 0 and not table.HasValue(UpgradeData.u_ranks, zyb.f.GetPlayerRank(ply)) then
        zyb.f.Notify(ply, zyb.language.General["WrongUserGroup"], 1)
        return
    end

    if not zyb.f.HasMoney(ply, UpgradeData.u_price) then
        zyb.f.Notify(ply, zyb.language.General["NoMoney"], 1)
        return
    end

    zyb.f.TakeMoney(ply, UpgradeData.u_price)

    local buyInfo = zyb.language.General["BuyInfo"]
    buyInfo = string.Replace(buyInfo, "$ItemName", UpgradeData.u_name)
    buyInfo = string.Replace(buyInfo, "$Currency", zyb.config.Currency)
    buyInfo = string.Replace(buyInfo, "$ItemPrice", UpgradeData.u_price)
    zyb.f.Notify(ply, buyInfo, 0)

    table.insert(condenser.InstalledUpgrades, uID)

    condenser:EmitSound("zyb_cash")

    zyb.f.UpdateCondenserEntity(condenser)
end

MutinyNet.Receive("zyb_UpgradeMenu_Sell_net", { F.Entity("zyb_distillery_condenser", 200), F.Int(16) }, function(ply, ent, u_idPos)
    if ply.ZYBNWTimeout and ply.ZYBNWTimeout > CurTime() then return end
    if zyb.f.IsOwner(ply, ent) then
        zyb.f.UpgradeMenu_Sell(ply, ent,u_idPos)
    end
    ply.ZYBNWTimeout = CurTime() + ZYB_NW_TIMEOUT
end, { rate = 2, burst = 5, busy = "zyb_upgrade" })

function zyb.f.UpgradeMenu_Sell(ply, condenser,u_idPos)

    local UpgradeData = zyb.config.Upgrades[condenser.InstalledUpgrades[u_idPos]]

    if UpgradeData == nil then return end

    zyb.f.GiveMoney(ply, UpgradeData.u_price)

    local sellInfo = zyb.language.General["SellInfo"]
    sellInfo = string.Replace(sellInfo, "$ItemName", UpgradeData.u_name)
    sellInfo = string.Replace(sellInfo, "$Currency", zyb.config.Currency)
    sellInfo = string.Replace(sellInfo, "$ItemPrice", UpgradeData.u_price)
    zyb.f.Notify(ply, sellInfo, 0)

    table.remove(condenser.InstalledUpgrades, u_idPos )

    condenser:EmitSound("zyb_cash")

    zyb.f.UpdateCondenserEntity(condenser)
end

function zyb.f.UpdateCondenserEntity(condenser)
    for i = 1, 3 do
        condenser.UpgradeEnts[i]:SetNoDraw(true)
        condenser.UpgradeEnts[i]:SetUpgradeID(-1)
        condenser.UpgradeEnts[i]:SetIsDirty(false)
        condenser.UpgradeEnts[i]:SetSkin(0)
    end

    for i = 1, table.Count(condenser.InstalledUpgrades) do
        local u_data = zyb.config.Upgrades[condenser.InstalledUpgrades[i]]
        condenser.UpgradeEnts[i]:SetUpgradeID(condenser.InstalledUpgrades[i])
        condenser.UpgradeEnts[i]:SetNoDraw(false)
        condenser.UpgradeEnts[i]:SetColor(u_data.u_color)
    end

    zyb.f.UpdateBoostValues(condenser)
end

function zyb.f.UpdateBoostValues(condenser)
    local speedBoost = 0
    local productionBoost = 0

    for k, v in pairs(condenser.UpgradeEnts) do
        if IsValid(v) and v:GetNoDraw() == false then
            local val = v:GetUpgradeID()
            local boostAmount = zyb.config.Upgrades[val].u_amount

            if v:GetIsDirty() then
                boostAmount = boostAmount / 2
            end

            zyb.f.debug(zyb.config.Upgrades[val].u_name .. " | BoostAmount: " .. boostAmount .. " | IsDirty: " .. tostring(v:GetIsDirty()) .. " | FinalBoostAmount: " .. boostAmount)

            if zyb.config.Upgrades[val].u_type == 1 then
                speedBoost = speedBoost + boostAmount
            elseif zyb.config.Upgrades[val].u_type == 2 then
                productionBoost = productionBoost + boostAmount
            end
        end
    end

    condenser:SetSpeedBoost(speedBoost)
    condenser:SetProductionBoost(productionBoost)
end

