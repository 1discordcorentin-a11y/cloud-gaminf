-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_advent.lua
local X = MutinyXmas

X.Advent = X.Advent or {}

local A = X.Advent

A.LOCKED = 0
A.READY = 1
A.LATE = 2
A.OPENED = 3
A.RIBBON = 4

A.FINALE = 25
A.DOORS = 24

function A.Open_()
    local day = X.Day()
    return X.Active() and day >= 1 and day <= A.Cfg().LastDay
end

function X.PetModel(species)
    local catalog = MUTINY_CHRISTMAS_PETS
    if catalog and catalog.ModelFor then return catalog.ModelFor(species) end
    return "models/mutiny/pets/christmas/" .. species .. "/" .. species .. ".mdl"
end

function A.Cfg()
    return X.Config.Advent
end

function A.Door(day)
    return A.Cfg().Doors[day]
end

function A.Key(day)
    return "d" .. day
end

function A.Size(day)
    local door = A.Door(day)

    return door and door.size or "S"
end

function A.Job(day)
    local door = A.Door(day)

    return door and door.job
end

function A.JobText(job)
    if not job then return "" end
    if job.text then return job.text end

    local def = X.Config.Tasks[job.type]
    if not def then return "" end

    return string.format(def.text, X.Comma(job.goal))
end

function A.Tier(ribbons, minutes)
    local tiers = A.Cfg().Finale.Tiers
    local pick = 1

    for i, tier in ipairs(tiers) do
        if ribbons >= tier.min and (minutes or 0) >= (tier.hours or 0) * 60 then pick = i end
    end

    return pick, tiers[pick]
end

function A.Gift(door, ontime)
    local skip = (not ontime and A.Cfg().LateSkip) or {}
    local out = {}

    for _, r in ipairs(door and door.gift or {}) do
        if not (r.kind == "case" and skip[r.id]) then out[#out + 1] = r end
    end

    return out
end

function A.NextGift(ribbons)
    for _, gift in ipairs(A.Cfg().RibbonGifts) do
        if ribbons < gift.need then return gift end
    end
end

function A.DrawPool(entries)
    local cfg, pool = A.Cfg(), {}
    for slot, base in ipairs(cfg.DrawSlots) do
        if not entries or not entries[A.Key(slot)] then
            local bundle = cfg.Draws[base]
            local alternate = bundle.alternative and math.random(bundle.oneIn) == 1
            pool[#pool + 1] = alternate and bundle.alternative or base
        end
    end
    return pool
end

function A.DoorGift(day, draw, ontime)
    local door = A.Door(day)
    if not draw or draw == 0 then return A.Gift(door, ontime) end
    local rewards = A.Gift(A.Cfg().Draws[draw], ontime)
    for _, r in ipairs(door.gift) do
        if r.kind == "wrapped" then rewards[#rewards + 1] = r end
    end
    return rewards
end

function A.Status(entry, day, today)
    if entry then
        return entry.o and A.RIBBON or A.OPENED
    end

    if day == A.FINALE then
        if today >= A.FINALE then return A.READY end
        return A.LOCKED
    end

    if day > today then return A.LOCKED end
    if day == today then return A.READY end

    return A.LATE
end

function A.CountdownSetup()
    MutinyAdventCountdown = MutinyAdventCountdown or {}
    local D = MutinyAdventCountdown
    local X = MutinyXmas
    D.Enabled = true
    if SERVER then SetGlobalBool("MutinyAdvent26.Suspended",not D.Enabled) end
    D.Workshop = "3844549626"
    D.Start = 1795404600
    D.Finish = 1796083200
    D.StateNet = "MutinyAdvent26.State"
    D.ActionNet = "MutinyAdvent26.Action"
    D.ToyNet = "MutinyAdvent26.Toy"
    D.Version = 2026112302

    function D.Active(t)
        t = t or X.Now()
        return D.Enabled and not GetGlobalBool("MutinyAdvent26.Suspended",false) and t >= D.Start and t < D.Finish and X.Before()
    end

    function D.Visible()
        local now = X.Now()
        return D.Enabled and not GetGlobalBool("MutinyAdvent26.Suspended",false) and now >= D.Start - 86400 and now < D.Finish and X.Before()
    end

    function D.Elapsed(previous, current)
        if not D.Enabled then return 0 end
        return math.max(0, math.min(current,D.Finish) - math.max(previous,D.Start))
    end

    D.Rewards = {
        {hours=8, name="Christmas Accessory Bag", art="bag", kind="Accessory bag", tradeable=true, text="One random Christmas accessory."},
        {hours=24, name="Peppermint Specs", art="specs", kind="Eyewear", rarity="Rare", tradeable=true, text=""},
        {hours=48, name="Wind-Up Krampus", art="krampus", kind="Reusable toy", text="Put the box down and Krampus pops out."},
        {hours=72, name="North Pole Postbag", art="postbag", kind="Back accessory", rarity="Epic", tradeable=true, text="Letters fall out as you run.", extra="1 Festive Case"},
        {hours=96, name="Peppermint Hound", art="hound", kind="Cosmetic companion", rarity="Epic", tradeable=true, text="Leaves red and white pawprints."},
        {hours=120, name="Aurora Antlers", art="antlers", kind="Headwear", rarity="Epic", tradeable=true, text="An aurora arcs between the antlers."},
        {hours=160, name="Aurora Reindeer Calf", art="calf", kind="Pet", rarity="Mythical", text="Jump while sprinting to leap forward. Carry two Christmas presents at once."}
    }
    D.Looks = {
        {name="Aurora", art="calf"},
        {name="North Star Harness", art="harness"},
        {name="First Light Coat", art="first_light"}
    }

    D.Rewards[1].items = {"CASE_805000"}
    D.Rewards[2].items = {"ITEM_806101"}
    D.Rewards[4].items = {"ITEM_806102","CASE_7503"}
    D.Rewards[5].items = {"ITEM_806103"}
    D.Rewards[6].items = {"ITEM_806104"}
    D.Pet = {species="reindeercalf", rarity="Mythical"}
    D.Calf = "advent_auroracalf"
    D.Hound = "advent_pepperhound"

    local wearables = {
        {806101,"specs",2,"ValveBiped.Bip01_Head1",Vector(3.43,4.81,0),Angle(0,-80.1,-90),2,"Rare"},
        {806102,"postbag",8,"ValveBiped.Bip01_Spine2",Vector(.17,5.3,0),Angle(0,-89.13,-90),4,"Epic"},
        {806104,"antlers",1,"ValveBiped.Bip01_Head1",Vector(6,0,0),Angle(0,-80.1,-90),6,"Epic"},
    }
    local helmetFits = {
        ["models/player/police.mdl"] = {specs = Vector(.36, 2.07, 0), antlers = Vector(.54, -.40, 0)},
        ["models/player/combine_soldier.mdl"] = {specs = Vector(.24, 1.38, 0), antlers = Vector(1.20, -.97, 0)},
    }
    D.AccessoryKeys = {}
    for _,w in ipairs(wearables) do D.AccessoryKeys["advent26_"..w[2]]="ITEM_"..w[1] end

    function D.Install()
        local brs=BRICKS_SERVER
        local items=brs and brs.CONFIG and brs.CONFIG.UNBOXING and brs.CONFIG.UNBOXING.Items
        if not items or not SH_ACC or not SH_ACC.List or not SH_ACC.AddAccessory then return false end
        local defs={}
        for _,w in ipairs(wearables) do
            local key="advent26_"..w[2]
            local model="models/mutiny/advent26/"..w[2]..".mdl"
            defs[w[1]]={Type="Accessory",ReqInfo={key},Name=D.Rewards[w[7]].name,Rarity=w[8],Model=model}
        end
        defs[806103]={Type="Pet",ReqInfo={D.Hound},Name=D.Rewards[5].name,Rarity="Epic",Model=X.PetModel("gingerhound")}
        for id,def in pairs(defs) do
            local existing=items[id] or items[tostring(id)]
            if existing and existing.MutinyRelease~="advent_2026" then return false end
            def.MutinyRelease="advent_2026"
            def.GiveawayOnly=true
            if existing then
                table.Merge(existing,def)
                def=existing
            end
            items[id]=def
            local get=brs.UNBOXING and brs.UNBOXING.Func and brs.UNBOXING.Func.GetItemFromGlobalKey
            local cached=get and get("ITEM_"..id)
            if cached and cached~=def and cached.MutinyRelease=="advent_2026" then table.Merge(cached,def) end
            if items[tostring(id)] then items[tostring(id)]=nil end
        end
        for _,w in ipairs(wearables) do
            local def=defs[w[1]]
            local key=def.ReqInfo[1]
            local acc=SH_ACC.List[key] or SH_ACC:AddAccessory(key,{name=def.Name,mdl=def.Model,slots=w[3],price=0,skin=0,bodygroups={},scale=1})
            acc.canPurchase,acc.canSell=false,false
            if CLIENT and SH_ACC.DefineOffsetEasy then
                SH_ACC:DefineOffsetEasy(def.Model,w[4],w[5],w[6])
                local offsets = SH_ACC.Offsets[def.Model]
                offsets.default.scale = 1
                for model, fits in pairs(helmetFits) do
                    local delta = fits[w[2]]
                    if delta then offsets[model] = {bone=w[4], pos=w[5]+delta, ang=w[6], scale=1} end
                end
            end
        end
        if CLIENT and SH_ACC.GetOffset then
            for _, ply in ipairs(player.GetAll()) do
                for id, model in pairs(ply.SH_Accessories or {}) do
                    if D.AccessoryKeys[id] and IsValid(model) then model.m_Offset = SH_ACC:GetOffset(model.m_sModel, ply) end
                end
            end
        end
        D.Installed=true
        return true
    end

    local function installSoon()
        timer.Create("MutinyAdvent26.Items",.5,120,function()
            if D.Install() then timer.Remove("MutinyAdvent26.Items") end
        end)
    end

    if not D.Enabled then
        timer.Remove("MutinyAdvent26.Items")
        for _,event in ipairs({"InitPostEntity","OnReloaded","BRS.Hooks.ConfigLoad","BRS.Hooks.DevConfigLoad","BRS.Hooks.ConfigReceived"}) do
            hook.Remove(event,"MutinyAdvent26.Items")
        end
        hook.Remove("SH_ACC.CanChangeEquipment","MutinyAdvent26.Owned")
        return
    end

    for _,event in ipairs({"InitPostEntity","OnReloaded","BRS.Hooks.ConfigLoad","BRS.Hooks.DevConfigLoad","BRS.Hooks.ConfigReceived"}) do
        hook.Add(event,"MutinyAdvent26.Items",installSoon)
    end
    if not D.Install() then installSoon() end

    if SERVER then
        resource.AddWorkshop(D.Workshop)
        util.AddNetworkString(D.StateNet)
        util.AddNetworkString(D.ActionNet)
        util.AddNetworkString(D.ToyNet)
        hook.Add("SH_ACC.CanChangeEquipment","MutinyAdvent26.Owned",function(ply,id,equip)
            local key=D.AccessoryKeys[id]
            if not equip or not key then return end
            local inv=IsValid(ply) and ply.GetUnboxingInventory and ply:GetUnboxingInventory()
            if not inv or (tonumber(inv[key]) or 0)<1 then return false end
        end)
    end
end

A.CountdownSetup()

