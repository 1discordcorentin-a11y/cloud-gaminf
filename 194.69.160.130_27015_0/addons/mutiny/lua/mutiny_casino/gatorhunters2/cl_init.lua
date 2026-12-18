-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/gatorhunters2/cl_init.lua
local key="Mutiny.GatorHunters2"
local installed=false

local function install()
    local ug=UnifiedGambling
    if installed or not ug or not ug.FinishedLoading or not GetGlobal2Bool(key,false) or not ug.UI or not ug.UI.VectorIcons then return end
    local c=include("mutiny_casino/gatorhunters2/sh_config.lua")
    ug.UI.CoverMaterial(c.gameId)
    ug.UI.MaxWinX[c.gameId]=c.maxWinX
    installed=true
end

hook.Add("UnifiedGambling.FinishedLoading",key,install)
hook.Add("InitPostEntity",key,install)
timer.Create(key,1,60,function()
    install()
    if installed then timer.Remove(key) end
end)

