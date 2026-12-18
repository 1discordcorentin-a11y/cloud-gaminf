-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/nadal/sh_config.lua
MNadal = MNadal or {}
MNadal.Store = MNadal.Store or {}
MNadal.Event = MNadal.Event or {}

MNadal.RodBuyback = 12500000

MNadal.Config = {
    Siphon = 0.10,
    DeviceReq = 200000000,
    DefuseReward = 100000000,
    DetonateReward = 200000000,

    DetonateTime = 300,
    ArmTime = 12,
    DefuseHold = 15,
    DeviceInteract = 110,
    BaseDoorRadius = 750,
    MinSpawnDist = 1200,
    BlastRadius = 6000,

    QuizKnowledge = 6,
    QuizPass = 10,
    QuizCooldown = 3600,

    InteractDist = 200,
}

MNadal.Catalog = {
    { id = "core",  class = "mutiny_reactor_core",  name = "Nuclear Reactor (RBMK)", price = 25000,
      model = "models/mutiny_reactor/reactor_core.mdl",  desc = "The reactor vessel. Holds 8 fuel rods." },
    { id = "panel", class = "mutiny_reactor_panel", name = "Reactor Control Panel",  price = 8000,
      model = "models/mutiny_reactor/control_panel.mdl", desc = "Operate the reactor from here." },
    { id = "rod",   class = "mutiny_fuel_rod",      name = "Nuclear Fuel Rod",       price = 12500000,
      model = "models/mutiny_reactor/fuel_rod.mdl",      desc = "Fresh fuel. A full core of eight runs about 100 million. Loading is free." },
    { id = "pump",  class = "mutiny_reactor_pump",  name = "Reactor Coolant Pump",   price = 18000,
      model = "models/mutiny_reactor/reactor_pump.mdl",  desc = "Feeds one coolant loop. Needs a generator." },
    { id = "gen",   class = "mutiny_reactor_gen",   name = "Diesel Generator",       price = 14000,
      model = "models/mutiny_reactor/reactor_generator.mdl", desc = "Powers one coolant pump. Start it with E." },
}

function MNadal.CatalogByID(id)
    for _, v in ipairs(MNadal.Catalog) do
        if v.id == id then return v end
    end
end

function MNadal.XenonFraction(xe)
    local C = MReactor and MReactor.Config
    if not C then return 0 end
    local ln2 = 0.6931471805599453
    local LambdaXe = ln2 / C.XenonHalfLife
    local SigmaXe = C.XenonAbsorption
    local XeEquilFull = (C.XenonYield + C.IodineYield) / (LambdaXe + SigmaXe)
    if XeEquilFull <= 0 then return 0 end
    return math.Clamp((xe or 0) / XeEquilFull, 0, 1)
end

function MNadal.RodRefund(burn, xe)
    local burnFactor = 1 - math.Clamp(burn or 0, 0, 1)
    local xeFactor = 1 - 0.5 * MNadal.XenonFraction(xe)
    return math.max(0, math.floor(MNadal.RodBuyback * burnFactor * xeFactor / 100) * 100)
end

MNadal.ReadyTopics = { "nadal_who", "nadal_country", "nadal_reactor", "nadal_danger", "nadal_energy", "nadal_job" }

