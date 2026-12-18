-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/sh_config.lua
MReactor = MReactor or {}
MReactor.Sim = MReactor.Sim or {}
MReactor.Econ = MReactor.Econ or {}
MReactor.Net = MReactor.Net or {}
MReactor.UI = MReactor.UI or {}

MReactor.STATE_OFFLINE = 0
MReactor.STATE_ONLINE = 1
MReactor.STATE_SCRAM = 2
MReactor.STATE_MELTDOWN = 3

MReactor.ALARM_PERIOD = 1
MReactor.ALARM_POWER = 2
MReactor.ALARM_REACTIVITY = 3
MReactor.ALARM_ORM = 4
MReactor.ALARM_FLOW = 5
MReactor.ALARM_PRESSURE = 6
MReactor.ALARM_DRUM = 7
MReactor.ALARM_FUELTEMP = 8
MReactor.ALARM_PEAK = 9
MReactor.ALARM_XENON = 10
MReactor.ALARM_VOID = 11
MReactor.ALARM_CAVITATION = 12
MReactor.ALARM_RELIEFWEAR = 13

MReactor.ALARM_COUNT = 13

local C = {}

C.Zones = 7

C.RatedPowerMW = 3200
C.RatedElectricMW = 1000
C.Source = 1.0e-7

C.ExcessPerRod = 0.0100

C.XenonTimeScale = 12
C.IodineHalfLife = 6.6 * 3600
C.XenonHalfLife = 9.2 * 3600
C.IodineYield = 0.064
C.XenonYield = 0.0025
C.XenonAbsorption = 5.5e-5

C.PeakRuptureFactor = 2.55

C.PressureRupture = 11.0
C.PressureAlarmHigh = 7.9
C.PressureAlarmLow = 6.0

C.MarketBase = 0.72
C.CapScaleMin = 0.12
C.MarketTol = 0.08

C.PeriodScramThreshold = 8
C.PowerScram = 1.20
C.FuelTempAlarm = 1100
C.FuelTempRupture = 1700
C.OrmNormal = 28
C.OrmFloor = 15
C.OrmPowerThreshold = 0.05

C.MeltdownRadiationRadius = 500
C.MeltdownRadiationTime = 300

C.RadReleaseRadius = 360
C.LinkDistance = 600

MReactor.Config = C

local E = {}

E.FuelRodSlots = 8
E.FuelRodPrice = 12500000

MReactor.Config.Econ = E
