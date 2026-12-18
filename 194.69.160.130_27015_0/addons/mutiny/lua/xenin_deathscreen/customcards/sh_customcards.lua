-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/customcards/sh_customcards.lua
XeninDS = XeninDS or {}
XeninDS.CustomCards = XeninDS.CustomCards or {}

local CC = XeninDS.CustomCards

CC.WEB_URL = "https://cards.mty.gg"
CC.WEB_DISPLAY = "cards.mty.gg"
CC.WEB_ICON = "https://cards.mty.gg/deathcard-icon.png"
CC.MAX_SHARED = 5
CC.CATEGORY = "Custom Cards"
CC.DEFAULT_FRAME_TIME = 0.06

function CC:IsValidSID(sid)
    return isstring(sid) and string.match(sid, "^7656119%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

function CC:ParseShared(csv)
    local out = {}
    if not isstring(csv) or csv == "" then return out end
    for _, part in ipairs(string.Explode(",", csv)) do
        local sid = string.Trim(part)
        if self:IsValidSID(sid) then
            out[#out + 1] = sid
        end
    end
    return out
end

function CC:BuildSharedCSV(list)
    local seen, clean = {}, {}
    for _, sid in ipairs(list or {}) do
        sid = string.Trim(tostring(sid))
        if self:IsValidSID(sid) and not seen[sid] then
            seen[sid] = true
            clean[#clean + 1] = sid
            if #clean >= self.MAX_SHARED then break end
        end
    end
    return table.concat(clean, ",")
end

