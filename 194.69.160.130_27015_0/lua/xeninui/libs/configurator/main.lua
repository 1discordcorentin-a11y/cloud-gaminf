-- oink.industries
-- lua source: lua/xeninui/libs/configurator/main.lua
XeninUI.Configurator = XeninUI.Configurator || {}

function XeninUI.Configurator:PrintMessage(msg)
  MsgC(XeninUI.Theme.Yellow, "[Xenin Configurator] ", color_white, msg .. "\n")
end

