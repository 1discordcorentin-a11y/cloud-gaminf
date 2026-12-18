-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/sh_loader.lua
if SERVER then AddCSLuaFile() end

return function(root, files)
    for _, name in ipairs(files.sh or {}) do
        if SERVER then AddCSLuaFile(root .. name) end
        include(root .. name)
    end

    if SERVER then
        for _, name in ipairs(files.cl or {}) do AddCSLuaFile(root .. name) end
        for _, name in ipairs(files.sv or {}) do include(root .. name) end
        return
    end

    for _, name in ipairs(files.cl or {}) do include(root .. name) end
end

