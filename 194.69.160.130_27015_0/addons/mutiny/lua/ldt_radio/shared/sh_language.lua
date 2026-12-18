-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/shared/sh_language.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

LDT_Radio.Language = LDT_Radio.Language or {}

LDT_Radio.Language = {
    en = {
        CountriesTitle = "Countries",
        InteractText = "Press [KEY] to interact",
        PlayText = "Play",
        StopText = "Stop",
        OpenText = "Open",
        FilterText = "Filter",
        FavouriteRadios = "Favourite Radios",
        NotificationText = "Press [KEY] to open the radio!"
    },
}
