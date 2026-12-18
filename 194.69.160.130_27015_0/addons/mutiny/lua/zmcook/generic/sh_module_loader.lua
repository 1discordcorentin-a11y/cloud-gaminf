-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/generic/sh_module_loader.lua

zmc = zmc or {}
zmc.Modules = zmc.Modules or {}

zmc.Modules.Append = zmc.Modules.Append or {}
zmc.Modules.Append.Items = zmc.Modules.Append.Items or {}
zmc.Modules.Append.Dishs = zmc.Modules.Append.Dishs or {}

function zmc.Modules.Load()
    for k,v in pairs(zmc.Modules.Append.Items) do

        if zmc.config.Items_ListID[v.uniqueid] then continue end

        zmc.config.Items_ListID[v.uniqueid] = table.insert(zmc.config.Items, v)
    end

    for k,v in pairs(zmc.Modules.Append.Dishs) do

        if zmc.config.Dishs_ListID[v.uniqueid] then continue end

        zmc.config.Dishs_ListID[v.uniqueid] = table.insert(zmc.config.Dishs, v)
    end

end

timer.Simple(5, function()

    zmc.Modules.Load()
end)


