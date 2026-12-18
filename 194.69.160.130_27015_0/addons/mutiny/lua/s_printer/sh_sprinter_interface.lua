-- oink.industries
-- lua source: addons/mutiny/lua/s_printer/sh_sprinter_interface.lua
sPrinter = sPrinter or {}
sPrinter.config = sPrinter.config or {}

sPrinter.config.addMoney = function(ply, money)
    return ply:addMoney(money, "Printer Collect")
end

sPrinter.config.canAfford = function(ply, money)
    return ply:canAfford(money)
end
