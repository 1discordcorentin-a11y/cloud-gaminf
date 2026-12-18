-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/sh_custom_hooks.lua

hook.Add("zmlab2_OnMethMade", "zmlab2_OnMethMade_test", function(ply, frezzingTray, methEnt,mType,mAmount,mQuality)
    if not IsValid(ply) then return end

end)

hook.Add("zmlab2_PreMethSell","zmlab2_PreSell_test",function(ply,earning)
    if SERVER and MutinyDrugBoost then
        return MutinyDrugBoost.Payout(ply, earning)
    end
    return earning
end)

hook.Add("zmlab2_PostMethSell","zmlab2_PostMethSell_test",function(ply,earning,methlist)

end)

hook.Add("zmlab2_OnMethObjectDestroyed", "zmlab2_OnMethObjectDestroyed_test", function(methObject,damageinfo)

    if IsValid(methObject) then
        local ply = damageinfo:GetAttacker()

        local Earning = 0
        if methObject:GetClass() == "zmlab2_item_palette" then
            for k,v in pairs(methObject.MethList) do
                Earning = Earning + zmlab2.Meth.GetValue(v.t,v.a,v.q)
            end
        else
            Earning = zmlab2.Meth.GetValue(methObject:GetMethType(),methObject:GetMethAmount(),methObject:GetMethQuality())
        end
        if Earning <= 0 then return end

        if methObject.GetMethType then
            zclib.NetEvent.Create("meth_explo", { [1] = methObject:GetPos(), [2] = methObject:GetMethType()})
        else
            zclib.NetEvent.Create("meth_explo", { [1] = methObject:GetPos(), [2] = 1})
        end

        if IsValid(ply) and ply:IsPlayer() and ply:Alive() and zmlab2.config.Police.Jobs[zclib.Player.GetJob(ply)] then

            Earning = Earning * ( zmlab2.config.NPC.SellRanks[zclib.Player.GetRank(ply)] or zmlab2.config.NPC.SellRanks["default"])

            Earning = Earning * zmlab2.config.Police.PoliceCut
            if MutinyDrugBoost then Earning = MutinyDrugBoost.Scale(Earning) end

            zclib.Money.Give(ply, Earning)
            zclib.Notify(ply, "+" .. zclib.Money.Display(math.Round(Earning)), 0)
        end
    end
end)

hook.Add("zmlab2_OnWanted", "zmlab2_OnWanted_test", function(ply,reason)

    if IsValid(ply) and zmlab2.config.Police.Jobs[ply:Team()] then
        return true
    end
end)

hook.Add("zmlab2_GetSellMode", "zmlab2_GetSellMode_test", function(ply)

    if IsValid(ply) and ply:IsSuperAdmin() then

    end
end)

hook.Add("zmlab2_OnDropOffPoint_Assigned", "zmlab2_OnDropOffPoint_Assigned_test", function(dropoffpoint,ply)

end)

hook.Add("zmlab2_OnMethConsum", "zmlab2_OnMethConsum_test", function(ply, MethType,MethQuality)
    if not IsValid(ply) then return end
end)

hook.Add("zmlab2_Storage_GetItemLimit", "zmlab2_Storage_GetItemLimit_test", function(ply,ItemID)

end)

hook.Add("zmlab2_Equipment_GetItemLimit", "zmlab2_Equipment_GetItemLimit_test", function(ply,ItemID)

    if IsValid(ply) and ply:IsSuperAdmin() then
        return zmlab2.config.Equipment.List[ItemID].limit * 5
    end
end)

