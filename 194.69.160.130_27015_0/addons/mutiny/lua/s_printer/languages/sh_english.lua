-- oink.industries
-- lua source: addons/mutiny/lua/s_printer/languages/sh_english.lua
if CLIENT then
    slib.setLang("sprinter", "en", "rack", "Printer Rack")

    slib.setLang("sprinter", "en", "main", "Main")
    slib.setLang("sprinter", "en", "logs", "Logs")
    slib.setLang("sprinter", "en", "upgrades", "Upgrades")
    slib.setLang("sprinter", "en", "settings", "Settings")
    slib.setLang("sprinter", "en", "overclocking", "Overclocking")
    slib.setLang("sprinter", "en", "noisereduction", "Noise reduction")
    slib.setLang("sprinter", "en", "dmgresistance", "Damage resistance")
    slib.setLang("sprinter", "en", "notifications", "Notifications")

    slib.setLang("sprinter", "en", "notify-withdraw", "Notify on withdraw")
    slib.setLang("sprinter", "en", "notify-on-damage", "Notify on damage")
    slib.setLang("sprinter", "en", "notify-low-hp", "Notify on low HP")
    slib.setLang("sprinter", "en", "notify-low-battery", "Notify on low battery")

    slib.setLang("sprinter", "en", "withdrawn-money", "Withdrawn Money")
    slib.setLang("sprinter", "en", "received-damage", "Received Damage")
    slib.setLang("sprinter", "en", "upgraded-printer", "Upgraded Printer")
    slib.setLang("sprinter", "en", "turned-on", "Turned On")
    slib.setLang("sprinter", "en", "turned-off", "Turned Off")

    slib.setLang("sprinter", "en", "are-you-sure", "Are you sure?")
    slib.setLang("sprinter", "en", "this-will-cost", "This will cost %s")

    slib.setLang("sprinter", "en", "nothing-to-show", "Nothing to show here")

    slib.setLang("sprinter", "en", "condition", "Condition")
    slib.setLang("sprinter", "en", "temperature", "Temperature")
    slib.setLang("sprinter", "en", "clockspeed", "Clockspeed")
    slib.setLang("sprinter", "en", "income", "Income(min)")
    slib.setLang("sprinter", "en", "eject", "Eject")
    slib.setLang("sprinter", "en", "withdraw", "Withdraw")
    slib.setLang("sprinter", "en", "repair", "Repair")
    slib.setLang("sprinter", "en", "recharge", "Recharge")

    slib.setLang("sprinter", "en", "agree", "Agree")
    slib.setLang("sprinter", "en", "deny", "Deny")

    slib.setLang("sprinter", "en", "empty", "Empty")

    slib.setLang("sprinter", "en", "swep-name", "Printer Bag")
    slib.setLang("sprinter", "en", "swep-instructions", "Primary fire to holster a printer, secondary fire to drop a printer!")

    slib.setLang("sprinter", "en", "manage_rack", "Manage Rack")

    slib.setLang("sprinter", "en", "management", "Management")
    slib.setLang("sprinter", "en", "authorize", "Authorize")
    slib.setLang("sprinter", "en", "authorization", "Authorization")
    slib.setLang("sprinter", "en", "lock", "Lock")
    slib.setLang("sprinter", "en", "full_hp", "Full HP")

    slib.setLang("sprinter", "en", "use_unlock", "Press USE to unlock")
    slib.setLang("sprinter", "en", "use_hack", "Press USE to hack")

    slib.setLang("sprinter", "en", "locked", "Locked")
else
    slib.setLang("sprinter", "en", "upgraded", "You have upgraded a printer for %s")
    slib.setLang("sprinter", "en", "recharged", "You have recharged a printer for %s")
    slib.setLang("sprinter", "en", "repaired", "You have repaired a printer for %s")
    slib.setLang("sprinter", "en", "repaired-rack", "You have repaired a rack for %s")
    slib.setLang("sprinter", "en", "withdrawn", "You withdrew %s")
    slib.setLang("sprinter", "en", "recharged-all", "You have recharged every printer in the rack for %s")
    slib.setLang("sprinter", "en", "recharged-this-many", "You have recharged %s printer(s) in the rack for %s")
    slib.setLang("sprinter", "en", "repaired-all", "You have repaired every printer in the rack for %s")
    slib.setLang("sprinter", "en", "repaired-this-many", "You have repaired %s printer(s) in the rack for %s")
    slib.setLang("sprinter", "en", "no-eject-space", "There is no space to eject the printer")
    slib.setLang("sprinter", "en", "printer-was-damaged", "Your %s printer has received damage!")
    slib.setLang("sprinter", "en", "printer-low-hp", "Your %s printer has low hp!")
    slib.setLang("sprinter", "en", "someone-has-withdrawn", "Someone has withdrawn money from your %s printer!")
    slib.setLang("sprinter", "en", "battery-low", "Your %s printer has low battery, you should recharge it!")
    slib.setLang("sprinter", "en", "rewarded-on-destroy", "You have received %s as a reward for destroying a printer!")

    slib.setLang("sprinter", "en", "cannot-withdraw", "You cannot withdraw money from this printer!")

    slib.setLang("sprinter", "en", "full-printer-bag", "The printer bag is full!")

    slib.setLang("sprinter", "en", "wthdrew", "Withdrew")
    slib.setLang("sprinter", "en", "upgrded", "Upgraded")

    slib.setLang("sprinter", "en", "log_withdrew", "{1} withdrew money from {2}.")
    slib.setLang("sprinter", "en", "log_upgraded", "{1} upgraded {2}.")

    slib.setLang("sprinter", "en", "exploit_attempted", "Attempted to exploit sPrinter.")
end

slib.setLang("sprinter", "en", "insufficient-permissions", "You have insufficient permissions to do this!")
