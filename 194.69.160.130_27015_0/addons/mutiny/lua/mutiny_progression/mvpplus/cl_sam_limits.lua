-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/mvpplus/cl_sam_limits.lua
local PLAYER = FindMetaTable("Player")
local ourWrap

local function wrapClientGetLimit()
    if ourWrap and PLAYER.GetLimit == ourWrap then return end

    local original = PLAYER.GetLimit

    ourWrap = function(self, limit_type)
        if limit_type == "props" then
            local nwLimit = self:GetNWInt("MVPPlusPropLimit", 0)
            if nwLimit > 0 then return nwLimit end
        end
        if original then return original(self, limit_type) end
        return 0
    end
    PLAYER.GetLimit = ourWrap
end

hook.Add("MVPPlus.FinishedLoading", "MVPPlus.ClientLimitOverride", wrapClientGetLimit)
hook.Add("SAM.LoadedRestrictions", "MVPPlus.ClientLimitOverride", wrapClientGetLimit)
timer.Simple(5, wrapClientGetLimit)
timer.Simple(15, wrapClientGetLimit)

