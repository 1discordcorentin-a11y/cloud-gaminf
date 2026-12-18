-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/sh_reactor.lua
MReactor = MReactor or {}


MReactor.StateNames = {
    [MReactor.STATE_OFFLINE] = "OFFLINE",
    [MReactor.STATE_ONLINE] = "ONLINE",
    [MReactor.STATE_SCRAM] = "SCRAM",
    [MReactor.STATE_MELTDOWN] = "MELTDOWN",
}

MReactor.AlarmNames = {
    [MReactor.ALARM_PERIOD] = "SHORT PERIOD",
    [MReactor.ALARM_POWER] = "OVERPOWER",
    [MReactor.ALARM_REACTIVITY] = "REACTIVITY HIGH",
    [MReactor.ALARM_ORM] = "LOW MARGIN (ORM)",
    [MReactor.ALARM_FLOW] = "COOLANT FLOW LOW",
    [MReactor.ALARM_PRESSURE] = "STEAM PRESSURE",
    [MReactor.ALARM_DRUM] = "DRUM LEVEL",
    [MReactor.ALARM_FUELTEMP] = "FUEL TEMP HIGH",
    [MReactor.ALARM_PEAK] = "FLUX PEAKING",
    [MReactor.ALARM_XENON] = "XENON POISON",
    [MReactor.ALARM_VOID] = "VOID FRACTION HIGH",
    [MReactor.ALARM_CAVITATION] = "PUMP CAVITATION",
    [MReactor.ALARM_RELIEFWEAR] = "RELIEF VALVE WEAR",
}

MReactor.AlarmHints = {
    [MReactor.ALARM_PERIOD] = "Power is rising too fast. Ease rods in until the period lengthens.",
    [MReactor.ALARM_POWER] = "Above rated power. Insert rods before it runs away.",
    [MReactor.ALARM_REACTIVITY] = "Too much positive reactivity in play. Back rods in and kill the trend.",
    [MReactor.ALARM_ORM] = "Rods are nearly all out. Control margin is thin and a scram would spike hard.",
    [MReactor.ALARM_FLOW] = "Flow is short of what this power needs. Raise pumps or drop power.",
    [MReactor.ALARM_PRESSURE] = "Pressure is off nominal. High risks rupture, low starves the turbine.",
    [MReactor.ALARM_DRUM] = "Separator level is off band and steam quality suffers. Adjust feedwater.",
    [MReactor.ALARM_FUELTEMP] = "Fuel is overheating. More flow or less power before channels rupture.",
    [MReactor.ALARM_PEAK] = "One zone carries too much flux. Level the zones before it ruptures.",
    [MReactor.ALARM_XENON] = "Xenon is heavy. Response will be sluggish and margin keeps shrinking.",
    [MReactor.ALARM_VOID] = "Heavy boiling in the core. Add flow or cut power before feedback bites.",
    [MReactor.ALARM_CAVITATION] = "Pumps are cavitating on low drum level. Restore level or lose flow.",
    [MReactor.ALARM_RELIEFWEAR] = "The relief valve is wearing out from dumping steam. Cut core power to match what you sell or it fails.",
}

function MReactor.FormatPeriod(t)
    if t == nil then return "0.0" end
    if t >= 9999 or t <= -9999 then return "INF" end
    if math.abs(t) >= 1000 then return tostring(math.Round(t)) end
    return string.format("%.1f", t)
end

MReactor.FuelPortR = 28
MReactor.FuelPortTopZ = 47
MReactor.FuelSeatZ = 6
MReactor.CoreBandR = 39.5
MReactor.CoreBandZ = 2

function MReactor.FuelPortLocal(slot)
    local a = (slot - 1) / MReactor.Config.Econ.FuelRodSlots * math.pi * 2
    return Vector(math.cos(a) * MReactor.FuelPortR, math.sin(a) * MReactor.FuelPortR, MReactor.FuelPortTopZ)
end

function MReactor.FuelSeatLocal(slot)
    local p = MReactor.FuelPortLocal(slot)
    p.z = MReactor.FuelSeatZ
    return p
end

local MR_NOINV = {
    mutiny_fuel_rod = true,
    mutiny_reactor_core = true,
    mutiny_reactor_panel = true,
    mutiny_reactor_pump = true,
    mutiny_reactor_gen = true,
    mutiny_nuke_device = true,
}

local function mrClearStowBlacklist()
    if not (XeninInventory and XeninInventory.Config and XeninInventory.Config.Blacklist) then return end
    for class in pairs(MR_NOINV) do
        XeninInventory.Config.Blacklist[class] = nil
    end
end
mrClearStowBlacklist()
timer.Simple(0, mrClearStowBlacklist)

local function mrTrue() return true end

local function mrMarkNoInv(e)
    if IsValid(e) and MR_NOINV[e:GetClass()] then
        e.ignoreInv = true
        e.GetIgnoreInventory = mrTrue
    end
end

hook.Add("OnEntityCreated", "MReactor.NoInv", mrMarkNoInv)

for class in pairs(MR_NOINV) do
    for _, e in ipairs(ents.FindByClass(class)) do mrMarkNoInv(e) end
end

