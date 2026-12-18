-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/partypopper/sh_load.lua
if SERVER then resource.AddWorkshop("3764955166") end

include("mutiny_core/sh_loader.lua")("mutiny_events/partypopper/", {
    sh = { "sh_partypopper.lua" },
    cl = { "cl_partypopper.lua" },
    sv = { "sv_partypopper.lua" },
})

