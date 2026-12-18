-- oink.industries
-- lua source: addons/mutiny/lua/rdv_spawns/core/sh_functions.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function RDV.SPAWNS.GetLanguage(LANG, TAB2)
    local LANGUAGE = ( RDV.SPAWNS.LANG.SELECTED or "eng" )

    if !RDV.SPAWNS.LANG.LIST[LANGUAGE] then
        return "NOT FOUND"
    end

    local TAB = RDV.SPAWNS.LANG.LIST[LANGUAGE][LANG]
    local NEWLANG = TAB

    if !TAB then
        return "NOT FOUND"
    elseif TAB and !TAB2 then
        return TAB
    end

    if istable(TAB2) then
        for k, v in ipairs(TAB2) do
            if !v.Replacement then
                continue
            end

            NEWLANG = string.Replace(NEWLANG, v.Name, v.Replacement)
        end
    end

    return (NEWLANG or "NOT FOUND")
end

CAMI.RegisterPrivilege({
    Name = "[RDV Spawns] - Admin",
    MinAccess = "superadmin"
})
