-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/gatorhunters2/sh_sides.lua
local names={"KILL_M1","KILL_M2","KILL_M3","KILL_M4","SUPER_SCATTER","SUPER_EATER","MULTIPLIER_100","MULTIPLIER_200"}
local options={
    base={{80,2430},{80,2185},{80,1905},{80,1735},{100,2110},{100,7595},{20,102200},{20,705460}},
    BOOSTED_BET={{100,2330},{100,2130},{100,1905},{100,1770},{120,385},{120,6010},{25,18795},{25,116225}},
    BOOSTED_BET_STATE_10={{240,6325},{240,5690},{240,4980},{240,4555},{300,5965},{300,18480},{60,8390},{60,23510}},
    BOOSTED_BET_STATE_1000={{50000,677500},{50000,595000},{50000,512000},{50000,461000},{20000,248500},{20000,709000},{100000,362000},{100000,362000}},
    BOOSTED_BET_STATE_50={{2000,40925},{2000,36615},{2000,31825},{2000,28950},{3000,52230},{3000,148865},{5000,46220},{5000,114690}},
    FREESPIN_3_SCATTERS={{4000,5775},{4000,5430},{4000,5040},{4000,4825},{5000,7390},{5000,14625},{1000,33390},{1000,425155}},
    FREESPIN_4_SCATTERS={{32000,37970},{32000,36370},{32000,34660},{32000,33790},{40000,44220},{40000,45590},{18000,26600},{18000,113040}},
    LUCKY_DRAW={{15000,20200},{15000,19130},{15000,17920},{15000,17280},{18000,23930},{18000,34620},{8000,32760},{8000,148140}},
    FREESPIN_BULLETS={{20000,29190},{20000,27400},{20000,25390},{20000,24300},{25000,36960},{25000,73710},{10000,20350},{10000,65660}},
}

local function cost(mode,base,bet,mask)
    local row=options[mode]
    if not row or type(mask)~="number" or mask<0 or mask>255 or mask~=math.floor(mask) then return end
    local cents=base*100
    for i,pair in ipairs(row) do
        if math.floor(mask/2^(i-1))%2==1 then cents=cents+pair[1] end
    end
    return bet*cents/100
end

return {names=names,options=options,cost=cost}

