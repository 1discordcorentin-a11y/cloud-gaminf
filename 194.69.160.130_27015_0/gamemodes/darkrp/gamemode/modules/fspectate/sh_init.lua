-- oink.industries
-- lua source: gamemodes/darkrp/gamemode/modules/fspectate/sh_init.lua
if not CAMI then return end

CAMI.RegisterPrivilege{
    Name = "FSpectate",
    MinAccess = "admin"
}

CAMI.RegisterPrivilege{
    Name = "FSpectateTeleport",
    MinAccess = "admin"
}

