-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/christmascasino/sh_games.lua
local config = {}
local levels = {1000,1500,2000,2500,3000,4000,5000,6000,7500,10000,15000,20000,25000,30000,
    40000,50000,60000,75000,100000,150000,200000,250000,300000,400000,500000,600000,750000,
    1000000,1250000,1500000,2000000,2500000,3000000,4000000,5000000,6000000,7500000,
    10000000,12500000,15000000,17500000,20000000,22500000,25000000,30000000,35000000,40000000}

config.legiftgrabber={title="Le Gift Grabber",desc="Golden squares and Santa sacks",net="LeGiftGrabber",color=Color(109,196,92),
    view="mutiny_casino/christmascasino/cl_gift.lua",maxWinX=15000,
    freeBonusMode="fs_2",freeBonusBet=80000,freeTitle="Sticky Fingers",freeLabel="mutiny legiftgrabber free bonus",freeGameType="legiftgrabber free bonus",
    commands={"!legiftgrabber","/legiftgrabber","!giftgrabber","/giftgrabber"},
    modes={{id="base",name="Base game",cost=1},{id="mod_bonus",name="BonusHunt",cost=3},
    {id="mod_rainbow",name="Wrap It Up",cost=50},{id="mod_epic",name="Chimney Epic Drop",cost=500},
    {id="fs",name="Naughty by Night",cost=60},{id="fs_2",name="Sticky Fingers",cost=250}}}
config.planesxmas={title="Aviamasters X-Mas",desc="Land Santa's sleigh on the ice floe",net="PlanesXmas",color=Color(87,186,226),
    view="mutiny_casino/christmascasino/cl_flight.lua",maxWinX=250,
    commands={"!planesxmas","/planesxmas","!aviaxmas","/aviaxmas"},
    modes={{id="base",name="Flight",cost=1}}}

for id,c in pairs(config) do
    c.gameId,c.name,c.protocol,c.release=id,c.title,id.."-v1","christmas-20261128"
    c.label="mutiny "..id
    c.enabled,c.cashEnabled,c.creditsEnabled=true,true,true
    c.maxBet,c.minBet,c.levels,c.betUnits=20000000,1000,levels,100
    c.maxAmount,c.maxRoundBytes,c.maxPackedRound,c.maxResponseBytes=1e15,524288,59000,62000
    c.spinCooldown,c.buyCooldown,c.finishCooldown,c.configCooldown=.3,1,.25,.25
    c.keepaliveGap,c.settleBase,c.settlePerFreeSpin,c.maxSettleSeconds=5,150,14,3600
    c.retryDelay,c.recoverDelay,c.historyLimit,c.keepSeconds=30,15,16,259200
    c.announceWinMin,c.announceXMin=50000000,50
end
return config

