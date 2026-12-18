-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_sellsystem_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}

function zyb.f.IsMoonshineProducer(ply)
    if BaseWars then
        return true
    else
        if table.Count(zyb.config.MoonShine_Customer) > 0 then
            if table.HasValue(zyb.config.MoonShine_Customer,zyb.f.GetPlayerJob(ply)) then
                return true
            else
                return false
            end
        else
            return true
        end
    end
end

function zyb.f.SellMoonshine(npc,ply)

        local jarCount = ply:zyb_GetMoonshineJars()
        print("jar count")
        print(jarCount)
        if jarCount > 0 then

            local earning = jarCount * npc:GetPrice()

            ply:AddChallengeProgressMultiple(
                "daily_moonshine_50",
                "daily_moonshine_75",
                "daily_moonshine_100",
                "weekly_moonshine_150",
                "weekly_moonshine_250",
                "weekly_moonshine_400",
                "monthly_moonshine_300",
                "monthly_moonshine_500",
                "monthly_moonshine_750",
                jarCount
            )

            zyb.f.GiveMoney(ply, earning)

            if ply.AddXP then
                local xpReward = jarCount * 2
                ply:AddXP(xpReward, "for selling " .. jarCount .. " moonshine jars!")
            end

            hook.Run("zyb_OnMoonshineSold" ,ply, npc, earning, jarCount)

            ply:ChatPrint("{orange MUTINY Moonshine} | Sold {yellow " .. jarCount .. "} jars for {green " .. DarkRP.formatMoney(math.Round(earning)) .. "}")

            npc:EmitSound("zyb_npc_sell")

            ply:zyb_AddMoonshineJarSold(jarCount)
            ply:zyb_Reset_MoonshineJar()
        else
            zyb.f.Notify(ply, zyb.language.NPC["NoMoonshine"], 1)
            npc:EmitSound("zyb_npc_wrongjob")
        end

    end
