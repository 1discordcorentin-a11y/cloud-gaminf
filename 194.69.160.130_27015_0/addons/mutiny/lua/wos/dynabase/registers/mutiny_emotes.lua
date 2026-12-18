-- oink.industries
-- lua source: addons/mutiny/lua/wos/dynabase/registers/mutiny_emotes.lua
if not MUTINY_EMOTES or not wOS or not wOS.DynaBase then return end
for id, model in ipairs(MUTINY_EMOTES.Models) do
    local name = "MUTINY Emotes " .. id
    local existing = wOS.DynaBase.Registers and wOS.DynaBase.Registers[name]
    if not existing or existing.Shared ~= model then wOS.DynaBase:RegisterSource({Name = name, Type = WOS_DYNABASE.EXTENSION, Shared = model}) end
end
hook.Add("PreLoadAnimations", "MutinyEmotes.Mount", function(gender)
    if gender ~= WOS_DYNABASE.SHARED then return end
    for _, model in ipairs(MUTINY_EMOTES.Models) do IncludeModel(model) end
end)
hook.Add("PostLoadAnimations", "MutinyEmotes.Cache", function()
    if MUTINY_EMOTES.RefreshSequences then MUTINY_EMOTES.RefreshSequences() else MUTINY_EMOTES.SequenceCache = {} end
end)

