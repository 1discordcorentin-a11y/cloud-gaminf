-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/libs/language/sh_lang.lua
local LANG = {}

function RDV.LIBRARY.AddLang(lang, note)
    if lang != "en" then return end

    for k, v in pairs(note) do
        LANG[k] = v
    end
end

function RDV.LIBRARY.GetLang(lang, note, replacements)
    local text = LANG[note]

    if !text then
        return note
    end

    if replacements and istable(replacements) then
        text = text:format(unpack(replacements))
    end

    return text
end

