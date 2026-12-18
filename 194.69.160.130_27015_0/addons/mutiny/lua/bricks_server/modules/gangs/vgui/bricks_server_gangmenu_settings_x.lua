-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/gangs/vgui/bricks_server_gangmenu_settings_x.lua
local PANEL = {}

local ENDINGS = { ".png", ".jpg", ".jpeg" }
local presetMats = {}

local function GUI()
    return BRICKS_SERVER.GangUI
end

local function Presets()
    return BRICKS_SERVER.DEVCONFIG.PresetGangIcons or {}
end

local function IsPreset(icon)
    return icon ~= nil and icon ~= "" and table.HasValue(Presets(), icon)
end

local function NameLengthOK(name)
    local len = string.len(name or "")

    return len >= BRICKS_SERVER.DEVCONFIG.GangNameCharMin and len <= BRICKS_SERVER.DEVCONFIG.GangNameCharMax
end

local function NameCharsOK(name)
    return not string.match(string.Replace(name or "", " ", ""), "[%W]")
end

local function IconEndingOK(icon)
    if IsPreset(icon) then return true end

    for _, ending in ipairs(ENDINGS) do
        if string.EndsWith(icon or "", ending) then return true end
    end

    return false
end

local function IconSiteOK(icon)
    if IsPreset(icon) then return true end

    for _, prefix in ipairs(BRICKS_SERVER.DEVCONFIG.GangURLWhitelist or {}) do
        if string.StartWith(icon or "", prefix) then return true end
    end

    return false
end

local function IconLengthOK(icon)
    return IsPreset(icon) or string.len(icon or "") <= (BRICKS_SERVER.DEVCONFIG.GangIconCharLimit or 200)
end

local function NameIssue(name)
    if name == "" then return "Enter a name" end

    local len = string.len(name)
    if len < BRICKS_SERVER.DEVCONFIG.GangNameCharMin then return "Name too short" end
    if len > BRICKS_SERVER.DEVCONFIG.GangNameCharMax then return "Name too long" end
    if not NameCharsOK(name) then return "Letters and numbers only" end
end

local function IconIssue(icon)
    if icon == "" then return "Pick an icon" end
    if not IconEndingOK(icon) then return "Not an image link" end
    if not IconSiteOK(icon) then return "Site not allowed" end
    if not IconLengthOK(icon) then return "Link too long" end
end

local function AllowedSites()
    local sites = {}

    for _, prefix in ipairs(BRICKS_SERVER.DEVCONFIG.GangURLWhitelist or {}) do
        local host = string.gsub(prefix, "^https?://", "")
        host = string.gsub(host, "/$", "")
        sites[#sites + 1] = host
    end

    return table.concat(sites, ", ")
end

local function IconMat(icon)
    if not icon or icon == "" then return nil end

    if IsPreset(icon) then
        presetMats[icon] = presetMats[icon] or Material(icon, "noclamp smooth")

        return presetMats[icon]
    end

    if not string.StartWith(icon, "http") then return nil end

    local mat = BRICKS_SERVER.CachedMaterials and BRICKS_SERVER.CachedMaterials[icon]
    if type(mat) == "IMaterial" and not mat:IsError() then return mat end
end

local function DrawMat(mat, w, h, frac)
    if not mat then return end

    local size = math.floor(math.min(w, h) * frac)
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(mat)
    surface.DrawTexturedRect(math.floor((w - size) / 2), math.floor((h - size) / 2), size, size)
end

local function PaintDots(w, h)
    local G = GUI()
    local S, C = G.S, G.C

    local size, gap = S(6), S(5)
    local total = size * 3 + gap * 2
    local active = math.floor(CurTime() * 4) % 3
    local x = math.floor(w / 2 - total / 2)
    local y = math.floor(h / 2 - size / 2)

    for i = 0, 2 do
        draw.RoundedBox(math.floor(size / 2), x + i * (size + gap), y, size, size, i == active and C.Muted or C.Faint)
    end
end

local function PaintPreview(icon, loading, w, h)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    G.PaintWell(0, 0, w, h, S(6))

    local mat = IconMat(icon)
    if mat then
        if IsPreset(icon) then
            DrawMat(mat, w, h, 0.72)
        else
            G.PaintIcon(mat, 0, 0, w, h, S(6))
        end
        return
    end

    if loading then
        PaintDots(w, h)
        return
    end

    if w >= S(64) then
        draw.SimpleText(icon == "" and "None" or "No image", jf(13), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function FitCard(card)
    local _, top, _, bottom = card:GetDockPadding()
    local h = top + bottom

    for _, child in ipairs(card:GetChildren()) do
        local _, mt, _, mb = child:GetDockMargin()
        h = h + child:GetTall() + mt + mb
    end

    card:SetTall(h)
end

local function Requirements(card, items)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local row = vgui.Create("Panel", card)
    row:Dock(TOP)
    row:SetTall(S(20))
    row:DockMargin(0, S(10), 0, 0)
    row.Paint = function(s, w, h)
        local x = S(2)

        for _, item in ipairs(items) do
            local col = C.Muted
            if not item.idle() then
                col = item.pass() and C.Green or C.Red
            end

            draw.SimpleText(item.label, jf(14), x, h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            x = x + G.TextW(item.label, jf(14)) + S(24)
        end
    end

    return row
end

local function NameCard(scroll, draft)
    local G = GUI()
    local S, jf = G.S, G.Font

    local card = G.Card()
    scroll:Add(card)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, S(10))

    G.Section(card, "Gang name", nil, true)

    local entry = G.Entry(card, "Type a name", jf(18), function(text)
        draft.name = string.Trim(text)
    end)
    entry:Dock(TOP)
    entry:SetTall(S(44))
    entry:SetText(draft.name)

    local function Idle()
        return draft.name == ""
    end

    Requirements(card, {
        {
            label = BRICKS_SERVER.DEVCONFIG.GangNameCharMin .. " to " .. BRICKS_SERVER.DEVCONFIG.GangNameCharMax .. " characters",
            pass = function() return NameLengthOK(draft.name) end,
            idle = Idle,
        },
        {
            label = "Letters and numbers only",
            pass = function() return NameCharsOK(draft.name) end,
            idle = Idle,
        },
    })

    card.SetDraftName = function(s, name)
        draft.name = name or ""
        entry:SetText(draft.name)
    end

    FitCard(card)

    return card
end

local function IconCard(scroll, draft)
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    local card = G.Card()
    scroll:Add(card)
    card:Dock(TOP)
    card:DockMargin(0, 0, 0, S(10))
    card.LoadIcon = nil
    card.LoadStart = 0

    card.Loading = function(s)
        return s.LoadIcon ~= nil and s.LoadIcon == draft.icon and CurTime() - s.LoadStart < 8
    end

    local function Request(icon)
        if icon == "" or IsPreset(icon) or IconIssue(icon) then return end

        card.LoadIcon = icon
        card.LoadStart = CurTime()
        BRICKS_SERVER.Func.GetImage(icon)
    end

    G.Section(card, "Gang icon", nil, true)

    local top = vgui.Create("Panel", card)
    top:Dock(TOP)
    top:SetTall(S(72))

    local preview = vgui.Create("Panel", top)
    preview:Dock(LEFT)
    preview:SetWide(S(72))
    preview.Paint = function(s, w, h)
        PaintPreview(draft.icon, card:Loading(), w, h)
    end

    for i, path in ipairs(Presets()) do
        local btn = vgui.Create("DButton", top)
        btn:Dock(LEFT)
        btn:SetWide(S(56))
        btn:DockMargin(i == 1 and S(16) or S(8), S(8), 0, S(8))
        btn:SetText("")
        btn.Paint = function(s, w, h)
            if draft.icon == path then
                draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Accent)
            else
                G.PaintWell(0, 0, w, h, S(6))
                G.HoverOverlay(s, w, h, S(6))
            end

            DrawMat(IconMat(path), w, h, 0.6)
        end
        btn.DoClick = function()
            surface.PlaySound("UI/buttonclick.wav")
            card:SetDraftIcon(draft.icon == path and "" or path)
        end
    end

    G.Section(card, "Custom link")

    local entry = G.Entry(card, "Paste an image link", jf(15), function(text)
        if card.Syncing then return end

        draft.icon = string.Trim(text)
        Request(draft.icon)
    end)
    entry:Dock(TOP)
    entry:SetTall(S(44))

    local function Idle()
        return draft.icon == "" or IsPreset(draft.icon)
    end

    Requirements(card, {
        {
            label = "Ends in .png, .jpg or .jpeg",
            pass = function() return IconEndingOK(draft.icon) end,
            idle = Idle,
        },
        {
            label = "Hosted on an allowed site",
            pass = function() return IconSiteOK(draft.icon) end,
            idle = Idle,
        },
    })

    local sitesText = "Allowed sites: " .. AllowedSites()

    local sites = vgui.Create("Panel", card)
    sites:Dock(TOP)
    sites:SetTall(S(18))
    sites:DockMargin(0, S(4), 0, 0)
    sites.Paint = function(s, w, h)
        draw.SimpleText(G.Fit(sitesText, jf(13), w - S(4)), jf(13), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    card.SetDraftIcon = function(s, icon)
        draft.icon = icon or ""

        s.Syncing = true
        entry:SetText((draft.icon == "" or IsPreset(draft.icon)) and "" or draft.icon)
        s.Syncing = false

        Request(draft.icon)
    end

    card:SetDraftIcon(draft.icon)
    FitCard(card)

    return card
end

function PANEL:Init()
end

function PANEL:IsDirty()
    if not self.Saved or not self.Draft then return false end

    return self.Draft.name ~= self.Saved.name or self.Draft.icon ~= self.Saved.icon
end

function PANEL:SaveState()
    if not GUI().Can("EditSettings") then return "No permission", "disabled" end
    if not self:IsDirty() then return "No changes", "disabled" end

    local issue = NameIssue(self.Draft.name) or IconIssue(self.Draft.icon)
    if issue then return issue, "disabled" end

    return "Save changes", "confirm"
end

function PANEL:Save()
    local _, kind = self:SaveState()
    if kind ~= "confirm" then return end

    if (self.NextSave or 0) > CurTime() then return end
    self.NextSave = CurTime() + 1

    net.Start("BRS.Net.SaveGangSettings")
        net.WriteString(self.Draft.name)
        net.WriteString(self.Draft.icon)
    net.SendToServer()
end

function PANEL:ResetDraft()
    if not self.Saved then return end

    if IsValid(self.NameCard) then self.NameCard:SetDraftName(self.Saved.name) end
    if IsValid(self.IconCard) then self.IconCard:SetDraftIcon(self.Saved.icon) end
end

function PANEL:Resync()
    local gang = GUI().Gang()
    if not gang or not self.Saved or not self.Draft then return end

    local old = self.Saved
    self.Saved = { name = gang.Name or "", icon = gang.Icon or "" }

    if IsValid(self.NameCard) and self.Draft.name == old.name then
        self.NameCard:SetDraftName(self.Saved.name)
    end

    if IsValid(self.IconCard) and self.Draft.icon == old.icon then
        self.IconCard:SetDraftIcon(self.Saved.icon)
    end
end

function PANEL:FillPanel()
    local G = GUI()
    local S, jf, C = G.S, G.Font, G.C

    G.Page(self)

    local gang = G.Gang()
    if not gang then return end

    G.Header(self, "Settings", "Change how your gang shows up")

    self.Saved = { name = gang.Name or "", icon = gang.Icon or "" }
    self.Draft = { name = self.Saved.name, icon = self.Saved.icon }

    local bar = vgui.Create("Panel", self)
    bar:Dock(BOTTOM)
    bar:SetTall(S(64))
    bar:DockMargin(0, S(10), 0, 0)
    bar:DockPadding(S(12), S(12), S(12), S(12))
    bar.Paint = function(s, w, h)
        G.PaintCard(w, h)

        if self:IsDirty() then
            draw.SimpleText("Unsaved changes", jf(15), S(16), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local save = G.Button(bar, "No changes", "disabled", function()
        self:Save()
    end)
    save:Dock(RIGHT)
    save:SetWide(S(200))

    local reset = G.Button(bar, "Reset", "secondary", function()
        self:ResetDraft()
    end)
    reset:Dock(RIGHT)
    reset:SetWide(S(110))
    reset:DockMargin(0, 0, S(8), 0)
    reset:SetVisible(false)

    bar.Think = function(s)
        local label, kind = self:SaveState()
        if save.Label ~= label then save.Label = label end
        if save.Kind ~= kind then save:SetKind(kind) end

        local dirty = self:IsDirty()
        if reset:IsVisible() ~= dirty then
            reset:SetVisible(dirty)
            s:InvalidateLayout()
        end
    end

    local scroll = G.Scroll(self)

    self.NameCard = NameCard(scroll, self.Draft)
    self.IconCard = IconCard(scroll, self.Draft)

    hook.Add("BRS.Hooks.RefreshGang", self, function(self2, valuesChanged)
        if not IsValid(self2) then
            hook.Remove("BRS.Hooks.RefreshGang", self2)
            return
        end

        if not valuesChanged or not (valuesChanged["Name"] or valuesChanged["Icon"]) then return end

        self2:Resync()
    end)
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_gangmenu_settings_x", PANEL, "DPanel")

