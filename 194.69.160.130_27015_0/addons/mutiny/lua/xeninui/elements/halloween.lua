-- oink.industries
-- lua source: addons/mutiny/lua/xeninui/elements/halloween.lua
MutinyHalloween = MutinyHalloween or {}
local MH = MutinyHalloween

MH.CDN = "https://cdn.mty.gg/halloween/"
MH.DataDir = "mutiny_halloween"
MH.Cookie = "mty_hw_skin"
MH.Mats = MH.Mats or {}
MH.Pending = MH.Pending or {}
MH.FailedAt = MH.FailedAt or {}
MH.Bust = MH.Bust or {}
MH.DiskMiss = MH.DiskMiss or {}

local WEB_ALPHA = 235
local BAR_ALPHA = 235

local ASSETS = {
    hw4_hud_lattice = 1,
    hw5_web = 1,
    hw11_bar_a = 1,
    hw11_bar_b = 1,
    hw11_bar_c = 1,
    hw11_bar_d = 1,
    hw11_bar_e = 1,
    hw11_bar_f = 1,
    ui_star = 1
}

local STRIPS = { "hw11_bar_a", "hw11_bar_b", "hw11_bar_c", "hw11_bar_d", "hw11_bar_e", "hw11_bar_f" }

local NAMES = {}
for id, v in pairs(ASSETS) do
    NAMES[id] = id .. "_v" .. v .. ".png"
end

local function isPng(body)
    if body == nil or #body < 24 then return false end
    if body:sub(1, 4) ~= "\137PNG" then return false end
    return body:find("IEND", #body - 11, true) ~= nil
end

local function loadMat(id, rel)
    local bust = MH.Bust[id]
    local mat = Material("../data/" .. rel, bust and ("smooth mips b" .. bust) or "smooth mips")
    if mat and not mat:IsError() then
        MH.Mats[NAMES[id]] = mat
        MH.DiskMiss[id] = nil
        return mat
    end
    file.Delete(rel)
    MH.DiskMiss[id] = true
    MH.Bust[id] = (MH.Bust[id] or 0) + 1
    MH.FailedAt[id] = CurTime()
end

local function fetchAsset(id)
    if MH.Pending[id] then return end
    if MH.FailedAt[id] and CurTime() - MH.FailedAt[id] < 30 then return end

    MH.Pending[id] = true
    local rel = MH.DataDir .. "/" .. NAMES[id]
    http.Fetch(MH.CDN .. NAMES[id], function(body, _, _, code)
        MH.Pending[id] = nil
        if code ~= 200 or not isPng(body) then
            MH.FailedAt[id] = CurTime()
            return
        end
        file.CreateDir(MH.DataDir)
        file.Write(rel, body)
        loadMat(id, rel)
    end, function()
        MH.Pending[id] = nil
        MH.FailedAt[id] = CurTime()
    end)
end

local function getMat(id)
    local name = NAMES[id]
    local m = MH.Mats[name]
    if m then return m end

    if MH.Pending[id] then return end
    if MH.FailedAt[id] and CurTime() - MH.FailedAt[id] < 30 then return end
    if MH.DiskMiss[id] then
        fetchAsset(id)
        return
    end

    local rel = MH.DataDir .. "/" .. name
    if isPng(file.Read(rel, "DATA")) then
        return loadMat(id, rel)
    end

    MH.DiskMiss[id] = true
    fetchAsset(id)
end

MH.Mode = "off"

function MH.GetMode()
    return MH.Mode
end

function MH.HudPatternMat()
    if MH.Mode == "off" then return end
    return getMat("hw4_hud_lattice")
end

function MH.StarMat()
    return getMat("ui_star")
end

function MH.PaintRegion()
end

function MH.PaintBar(pnl, w, h)
    if MH.Mode == "off" then return end

    local frame = pnl:GetParent()
    if pnl.MtyHwStrip == nil then
        local crc = tonumber(util.CRC(IsValid(frame) and frame:GetClassName() or "")) or 0
        pnl.MtyHwStrip = (crc % #STRIPS) + 1
    end
    local mat = getMat(STRIPS[pnl.MtyHwStrip])
    if not mat then return end
    local x0 = 16
    if IsValid(frame) and IsValid(frame.title) then
        local tx = frame.title:GetPos()
        x0 = tx + frame.title:GetWide() + 8
    end
    local x1 = w - 44
    if x1 - x0 < 80 then return end

    local cw = h * (2048 / 96)
    surface.SetMaterial(mat)

    local x = x0
    while x < x1 do
        local rel = x - x0
        local u0 = (rel % cw) / cw
        local seg = math.min(32, x1 - x, cw - (rel % cw))
        local a = BAR_ALPHA * math.Clamp(math.min(rel, x1 - x - seg) / 60, 0, 1)
        surface.SetDrawColor(255, 255, 255, a)
        surface.DrawTexturedRectUV(math.floor(x), 0, math.ceil(seg), h, u0, 0, u0 + seg / cw, 1)
        x = x + seg
    end
end

function MH.PaintWeb(frame, w, h)
    if MH.Mode == "off" then return end
    if frame.MtyHwWebOptOut then return end
    if w < 360 or h < 180 then return end

    local mat = getMat("hw5_web")
    if not mat then return end

    local s = math.Clamp(ScrH() / 1080, 0.8, 1.5)
    local ws = math.floor(math.min(300 * s, (w - 12) * 0.45, (h - 46) * 0.6))
    if ws < 64 then return end

    surface.SetMaterial(mat)
    surface.SetDrawColor(255, 255, 255, WEB_ALPHA)
    surface.DrawTexturedRect(w - 6 - ws, 40, ws, ws)
end

local FRAME = vgui.GetControlTable("XeninUI.Frame")
if MH.BasePaint then
    FRAME.Paint = MH.BasePaint
end

MH.Gen = (MH.Gen or 0) + 1
MH.TopWrap = function(pnl, tw, th)
    local b = pnl.MtyHwBase
    if b then b(pnl, tw, th) end
    MH.PaintBar(pnl, tw, th)
end

FRAME.PaintOver = function(self, w, h)
    if self.MtyHwOptOut then return end

    local top = self.top
    if IsValid(top) and not top.MtyHwWrap and top.MtyHwGen ~= MH.Gen then
        if not top.MtyHwWrapped then
            top.MtyHwBase = top.Paint
            top.MtyHwWrapped = true
        end
        top.MtyHwGen = MH.Gen
        top.Paint = MH.TopWrap
    end

    MH.PaintWeb(self, w, h)
end

concommand.Add("mutiny_halloween", function(_, _, args)
    local arg = string.lower(args[1] or "")
    local col = Color(230, 130, 40)

    if arg == "debug" then
        MsgC(col, "MUTINY Halloween debug\n")
        MsgC(color_white, "Mode: " .. MH.Mode .. "\n")
        for id in pairs(ASSETS) do
            local state = MH.Mats[NAMES[id]] and "loaded" or (MH.Pending[id] and "pending" or (MH.FailedAt[id] and "failed" or "idle"))
            MsgC(color_white, NAMES[id] .. ": " .. state .. "\n")
        end
        local fr = F4Menu and F4Menu.Frame
        if IsValid(fr) then
            local x, y = fr:GetPos()
            local wrap = "none"
            if IsValid(fr.top) then
                wrap = fr.top.Paint == MH.TopWrap and "current" or (fr.top.MtyHwWrap and "v12" or (fr.top.MtyHwWrapped and "stale" or "none"))
            end
            MsgC(color_white, ("F4: %dx%d at %d,%d visible=%s barwrap=%s\n"):format(fr:GetWide(), fr:GetTall(), x, y, tostring(fr:IsVisible()), wrap))
        else
            MsgC(color_white, "F4: no frame\n")
        end
        MsgC(color_white, "PaintOver attached: " .. tostring(FRAME.PaintOver ~= nil) .. "\n")
        return
    end

    if arg ~= "off" and arg ~= "on" then
        MsgC(col, "MUTINY Halloween: ")
        MsgC(color_white, "usage: mutiny_halloween <on | off | debug>\n")
        return
    end

    cookie.Set(MH.Cookie, arg == "off" and "off" or "auto")
    MsgC(col, "MUTINY Halloween: ")
    MsgC(color_white, "the theme is off until next Halloween\n")
end)

