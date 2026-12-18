-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/vgui/ui_mgm_rules.lua
if not (MGM and MGM.Kit and MGM.UIState) then return end

local K = MGM.Kit
local S = K.S
local jf = K.Font
local C = K.C

local PANEL = {}

function PANEL:Init()
    self.Entries = {}

    hook.Add("MGM.PanelUpdated", self, function(s)
        s:QueueRefresh()
    end)
    hook.Add("MGM.ModeChanged", self, function(s)
        s:QueueRefresh()
    end)

    self:Rebuild()
end

function PANEL:OnSwitchedTo()
    K.SetTab("Rules")

    if self.Dirty then
        self.Dirty = nil
        self:QueueRefresh()
    end
end

function PANEL:AnyFocused()
    for _, entry in ipairs(self.Entries) do
        if K.Focused(entry) then return true end
    end
    return false
end

function PANEL:QueueRefresh()
    if not self:IsVisible() then
        self.Dirty = true
        return
    end
    if self:AnyFocused() then
        self.Pending = true
        return
    end
    self:Rebuild()
end

function PANEL:Think()
    if self.Pending and not self:AnyFocused() then
        self.Pending = nil
        self:Rebuild()
    end
end

local function rowPaint(def)
    return function(s, w, h)
        K.PaintRow(s, w, h, false, false)

        local maxW = w - S(14) - (s.Reserve or 0) - S(14)
        draw.SimpleText(K.Fit(def.label or def.key, jf(16), maxW), jf(16), S(14), S(12), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(K.Fit(def.desc or "", jf(14), maxW), jf(14), S(14), S(34), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end

function PANEL:BoolRow(parent, def)
    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(60))
    row:DockMargin(0, 0, 0, S(8))
    row.Reserve = S(72)
    row.Paint = rowPaint(def)

    local btn = K.Button(row, function()
        return MGM.GetSetting(def.key) == true and "On" or "Off"
    end, MGM.GetSetting(def.key) == true and "confirm" or "raised", function(s)
        if (s.NextClick or 0) > CurTime() then return end
        s.NextClick = CurTime() + 0.6
        MGM.SendSetting(def.key, not (MGM.GetSetting(def.key) == true))
    end)
    btn.Think = function(s)
        local want = MGM.GetSetting(def.key) == true and "confirm" or "raised"
        if s.Kind ~= want then s:SetKind(want) end
    end

    row.PerformLayout = function(s, w, h)
        local bw, bh = S(72), S(34)
        btn:SetSize(bw, bh)
        btn:SetPos(w - S(14) - bw, math.floor((h - bh) / 2))
    end
end

function PANEL:NumberRow(parent, def)
    local row = vgui.Create("Panel", parent)
    row:Dock(TOP)
    row:SetTall(S(60))
    row:DockMargin(0, 0, 0, S(8))
    row.Reserve = S(120) + S(8) + S(72)
    row.Paint = rowPaint(def)

    local entry, btn

    local function save()
        local value = string.Trim(entry:GetText() or "")
        local n = tonumber(value)
        if not n then
            notification.AddLegacy("Enter a number first", NOTIFY_ERROR, 4)
            return
        end
        if n == tonumber(MGM.GetSetting(def.key)) then return end
        MGM.SendSetting(def.key, value)
    end

    local current = MGM.GetSetting(def.key)
    local placeholder = string.Comma(tonumber(def.min) or 0) .. " to " .. string.Comma(tonumber(def.max) or 0)

    entry = K.Entry(row, placeholder, {
        value = current ~= nil and tostring(current) or "",
        numeric = true,
        onEnter = function()
            save()
        end,
    })

    btn = K.Button(row, "Save", "raised", function()
        save()
    end)
    btn.Think = function(s)
        local typed = tonumber(string.Trim(entry:GetText() or ""))
        local want = (typed and typed ~= tonumber(MGM.GetSetting(def.key))) and "raised" or "disabled"
        if s.Kind ~= want then s:SetKind(want) end
    end

    row.PerformLayout = function(s, w, h)
        local bh = S(34)
        local y = math.floor((h - bh) / 2)
        btn:SetSize(S(72), bh)
        btn:SetPos(w - S(14) - S(72), y)
        entry:SetSize(S(120), bh)
        entry:SetPos(w - S(14) - S(72) - S(8) - S(120), y)
    end

    self.Entries[#self.Entries + 1] = entry
end

function PANEL:Rebuild()
    K.Wipe(self)
    self.Entries = {}

    local ev = K.Event()
    local mode = ev and ev.mode or K.Mode()

    K.Header(self, "Rules", ev and "Changes apply to the running event" or "Saved for the next event")

    local card = K.Card(self)
    card:Dock(FILL)

    local scroll = vgui.Create("XeninUI.ScrollPanel", card)
    scroll:Dock(FILL)

    for _, def in ipairs(MGM.Config.SettingDefs or {}) do
        if MGM.SettingVisible(def, mode) then
            if def.type == "bool" then
                self:BoolRow(scroll, def)
            else
                self:NumberRow(scroll, def)
            end
        end
    end

    if mode ~= "teams" then
        local hint = vgui.Create("Panel", scroll)
        hint:Dock(TOP)
        hint:SetTall(S(24))
        hint.Paint = function(s, w, h)
            draw.SimpleText(K.Fit("Friendly fire only applies to team events", jf(14), w - S(4)), jf(14), S(2), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

vgui.Register("MGM.TabRules", PANEL, "EditablePanel")

