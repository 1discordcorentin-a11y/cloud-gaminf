-- oink.industries
-- lua source: addons/mutiny/lua/ldt_radio/client/panels/cl_main_panel.lua
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local RealTime = RealTime
local FrameTime = FrameTime
local Lerp = Lerp
local ipairs = ipairs
local pairs = pairs
local istable = istable
local isstring = isstring
local math = math
local string = string
local surface = surface
local draw = draw

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Green = Color(46, 204, 113),
    Orange = Color(255, 140, 45),
    Gold = Color(255, 195, 0),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
}

local KINDS = {
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local SEARCH_CAP = 150
local ACTION_GAP = 0.55

local starMat = Material("ldt_radio/star.png", "smooth mips")

local function S(v)
    return math.Round(v * (ScrH() / 1080))
end

local created, fontCache, fontScreen = {}, {}, 0

local function jf(n)
    local sh = ScrH()
    if sh ~= fontScreen then
        fontCache = {}
        fontScreen = sh
    end

    local name = fontCache[n]
    if name then return name end

    local size = math.Clamp(math.Round(n * (sh / 1080)), 12, 100)
    if not created[size] then
        created[size] = true
        XeninUI:CreateFont("JobCreator:" .. size, size)
    end

    name = "JobCreator:" .. size
    fontCache[n] = name

    return name
end

local heights, reserves = {}, {}

local function FontH(font)
    local h = heights[font]
    if h then return h end

    surface.SetFont(font)
    local _, th = surface.GetTextSize("Ag")
    heights[font] = th

    return th
end

local function TextW(text, font)
    surface.SetFont(font)

    return (surface.GetTextSize(text))
end

local function Reserve(font)
    local w = reserves[font]
    if w then return w end

    w = TextW("Playing", font) + S(12)
    reserves[font] = w

    return w
end

local function Fit(text, font, maxW)
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end

    local n = #text
    while n > 1 do
        n = n - 1
        local b = string.byte(text, n + 1)
        if b < 128 or b >= 192 then
            local cut = string.TrimRight(string.sub(text, 1, n)) .. "..."
            if surface.GetTextSize(cut) <= maxW then return cut end
        end
    end

    return "..."
end

local function Fitted(pnl, slot, text, font, maxW)
    local c = pnl[slot]
    if c and c[1] == text and c[2] == font and c[3] == maxW then return c[4] end

    local out = Fit(text, font, maxW)
    pnl[slot] = { text, font, maxW, out }

    return out
end

local function Hover(pnl, on)
    pnl.HoverAmt = Lerp(FrameTime() * 12, pnl.HoverAmt or 0, on and 1 or 0)

    return pnl.HoverAmt
end

local function PaintCard(pnl, w, h)
    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
end

local function PaintRow(pnl, w, h, selected)
    draw.RoundedBox(S(6), 0, 0, w, h, selected and C.RowSel or C.Row)
    if selected then return end

    local child = pnl.HoverChild
    local a = Hover(pnl, pnl:IsHovered() or (IsValid(child) and child:IsHovered()))
    if a > 0.01 then
        draw.RoundedBox(S(6), 0, 0, w, h, ColorAlpha(color_white, 8 * a))
    end
end

local function Button(parent, label, kind, onClick)
    local btn = vgui.Create("XeninUI.ButtonV2", parent)
    btn:SetText("")
    btn.Label = label

    btn.SetKind = function(s, k)
        local def = KINDS[k] or KINDS.secondary
        s.Kind = k
        if s.EndAnimations then s:EndAnimations() end
        s:SetSolidColor(def[1])
        s:SetHoverColor(def[2])
        s:SetTextColor(def[3])
        s.TextCol = def[3]
        s:SetCursor(k == "disabled" and "arrow" or "hand")
    end

    btn:SetKind(kind or "secondary")
    btn:SetRoundness(S(6))

    btn.PaintOver = function(s, w, h)
        local font = h < S(34) and jf(14) or jf(16)
        draw.SimpleText(Fitted(s, "FitLabel", s.Label or "", font, w - S(12)), font, w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    return btn
end

local function ScrollTo(scroll, child)
    timer.Simple(0, function()
        if not IsValid(scroll) or not IsValid(child) then return end

        scroll:GetCanvas():InvalidateLayout(true)
        scroll:InvalidateLayout(true)

        local _, y = child:GetPos()
        scroll:GetVBar():SetScroll(math.max(0, y + child:GetTall() / 2 - scroll:GetTall() / 2))
    end)
end

local function Genre(st)
    local g = st[3]
    if not isstring(g) or g == "" or g == "null" then return nil end

    return g
end

local function Station(country, index)
    local radios = LDT_Radio.Radios
    local list = istable(radios) and radios[country]
    local st = istable(list) and list[index]
    if istable(st) and isstring(st[1]) then return st end
end

local function IsBoombox(ent)
    return IsValid(ent) and ent:GetClass() == "ldt_boombox"
end

local function State(ent)
    if IsBoombox(ent) then
        return ent:GetRadioInfoURL() or "", ent:GetRadioInfoCountry() or "", ent:GetRadioInfoRadioIndex() or 1, ent:GetRadioInfoVolume() or 1
    end

    return ent.RadioInfoURL or "", ent.RadioInfoCountry or "", ent.RadioInfoRadioIndex or 1, ent.RadioInfoVolume or 1
end

local function InRange(ent)
    local lp = LocalPlayer()
    if not IsValid(lp) then return false end

    if IsBoombox(ent) then
        return lp:GetPos():DistToSqr(ent:GetPos()) <= LDT_Radio.Config.RadioMusicDistance
    end

    return LDT_Radio.GetVehicle(lp:GetVehicle()) == ent
end

local function SendStop(ent)
    net.Start("LDT_Radio_RadioInfo")
    net.WriteEntity(ent)
    net.WriteString("")
    net.WriteString("")
    net.WriteUInt(1, 16)
    net.SendToServer()
end

local function SendVolume(ent, v)
    net.Start("LDT_Radio_RadioVolumeChanged")
    net.WriteEntity(ent)
    net.WriteFloat(v)
    net.SendToServer()
end

local function SendFavourite(add, country, index)
    net.Start(add and "LDT_Radio_AddFavourite" or "LDT_Radio_RemoveFavourite")
    net.WriteString(country)
    net.WriteUInt(index, 10)
    net.SendToServer()
end

local function Refetch()
    local now = RealTime()
    if now < (LDT_Radio.NextFetch or 0) then return end
    LDT_Radio.NextFetch = now + 60

    LDT_Radio.Fetch(LDT_Radio.Config.RadiosURL, function(body)
        local data = util.JSONToTable(body or "")
        if istable(data) and next(data) then
            LDT_Radio.Radios = data
        end
    end)
end

local catalog = { src = false, countries = {}, stations = {} }

local function Catalog()
    local radios = LDT_Radio.Radios
    if catalog.src == radios then return catalog end

    local countries, stations = {}, {}

    if istable(radios) then
        for country, list in pairs(radios) do
            if isstring(country) and istable(list) then
                local clower = string.lower(country)
                countries[#countries + 1] = { name = country, lower = clower, count = #list }

                for index, st in ipairs(list) do
                    if istable(st) and isstring(st[1]) and isstring(st[2]) then
                        stations[#stations + 1] = { country = country, index = index, lower = string.lower(st[2]), clower = clower }
                    end
                end
            end
        end
    end

    table.sort(countries, function(a, b)
        if a.lower ~= b.lower then return a.lower < b.lower end
        return a.name < b.name
    end)

    table.sort(stations, function(a, b)
        if a.lower ~= b.lower then return a.lower < b.lower end
        if a.clower ~= b.clower then return a.clower < b.clower end
        return a.index < b.index
    end)

    catalog = { src = radios, countries = countries, stations = stations }

    return catalog
end

local PANEL = {}

function PANEL:Init()
    self.View = {}
    self.FavSet = {}
    self.FavCount = -1
    self.FavValid = 0
    self.ListCount = 0
    self.CurURL, self.CurCountry, self.CurIndex, self.CurVolume = "", "", 1, 1
    self.Playing = false

    self:SetSize(S(880), math.min(S(620), ScrH() - S(40)))
    self:Center()
    self:SetTitle("Radio")
    self:MakePopup()
    self:SetAlpha(0)
    self:AlphaTo(255, 0.18, 0)

    self:Build()
end

function PANEL:Build()
    local content = self:Add("Panel")
    content:Dock(FILL)
    content:DockPadding(S(16), S(14), S(16), S(16))

    self:BuildNowPlaying(content)

    local body = content:Add("Panel")
    body:Dock(FILL)

    local side = body:Add("Panel")
    side:Dock(LEFT)
    side:SetWide(S(260))
    side:DockMargin(0, 0, S(10), 0)
    side:DockPadding(S(10), S(10), S(10), S(10))
    side.Paint = PaintCard

    self:BuildSearch(side)

    self.Countries = side:Add("XeninUI.ScrollPanel")
    self.Countries:Dock(FILL)

    local main = body:Add("Panel")
    main:Dock(FILL)
    main:DockPadding(S(12), S(12), S(12), S(12))
    main.Paint = PaintCard

    local header = main:Add("Panel")
    header:Dock(TOP)
    header:SetTall(math.max(S(24), FontH(jf(14)) + S(2)))
    header:DockMargin(0, 0, 0, S(8))
    header.Paint = function(s, w, h)
        self:PaintHeader(s, w, h)
    end

    self.Stations = main:Add("XeninUI.ScrollPanel")
    self.Stations:Dock(FILL)

    self.RowH = math.max(S(52), FontH(jf(16)) + FontH(jf(13)) + S(12))
    self.CountryH = math.max(S(38), FontH(jf(15)) + S(10))
end

function PANEL:BuildNowPlaying(content)
    local pad = S(14)

    local card = content:Add("Panel")
    card:Dock(BOTTOM)
    card:SetTall(math.max(S(76), FontH(jf(18)) + S(2) + FontH(jf(13)) + pad * 2))
    card:DockMargin(0, S(10), 0, 0)
    card:DockPadding(pad, pad, pad, pad)
    card.Paint = PaintCard

    local volume = self:BuildVolume(card)

    local controls = card:Add("Panel")
    controls:Dock(RIGHT)
    controls:DockMargin(0, 0, S(16), 0)

    local font, bh = jf(16), S(36)
    local function Width(label, base)
        return math.max(S(base), TextW(label, font) + S(24))
    end

    self.BtnPrev = Button(controls, "Previous", "disabled", function()
        self:Step(-1)
    end)
    self.BtnPrev:SetSize(Width("Previous", 92), bh)

    self.BtnStop = Button(controls, "Stop", "disabled", function()
        self:StopRadio()
    end)
    self.BtnStop:SetSize(Width("Stop", 76), bh)

    self.BtnNext = Button(controls, "Next", "disabled", function()
        self:Step(1)
    end)
    self.BtnNext:SetSize(Width("Next", 76), bh)

    local buttons = { self.BtnPrev, self.BtnStop, self.BtnNext }
    controls:SetWide(self.BtnPrev:GetWide() + self.BtnStop:GetWide() + self.BtnNext:GetWide() + S(12))
    controls.PerformLayout = function(s, w, h)
        local x = 0
        for _, b in ipairs(buttons) do
            b:SetPos(x, math.floor((h - b:GetTall()) / 2))
            x = x + b:GetWide() + S(6)
        end
    end

    local info = card:Add("Panel")
    info:Dock(FILL)
    info.Paint = function(s, w, h)
        self:PaintNowPlaying(s, w, h)
    end

    self.MutinyMinSize = { math.max(S(640), S(32) + pad * 2 + volume:GetWide() + controls:GetWide() + S(16) + S(120)), S(420) }
end

function PANEL:BuildVolume(card)
    local volume = card:Add("Panel")
    volume:Dock(RIGHT)
    volume:SetWide(S(210))
    volume.Paint = function(s, w, h)
        draw.SimpleText(math.Round(self:ShownVolume() * 100) .. "%", jf(14), w, h / 2, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    volume.OnMouseWheeled = function(s, delta)
        self:SetPendingVolume(self:ShownVolume() + (delta > 0 and 0.1 or -0.1))
        return true
    end

    local slider = volume:Add("Panel")
    slider:SetCursor("hand")

    volume.PerformLayout = function(s, w, h)
        slider:SetSize(S(150), S(24))
        slider:SetPos(0, math.floor((h - S(24)) / 2))
    end

    slider.Apply = function(s)
        local kr = S(7)
        local x = s:CursorPos()
        local frac = math.Clamp((x - kr) / math.max(s:GetWide() - kr * 2, 1), 0, 1)
        self:SetPendingVolume(frac)
    end

    slider.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end
        s.Dragging = true
        s:MouseCapture(true)
        self.VolumeDragging = true
        s:Apply()
    end

    slider.OnMouseReleased = function(s)
        if not s.Dragging then return end
        s.Dragging = false
        s:MouseCapture(false)
        self.VolumeDragging = false
    end

    slider.Think = function(s)
        if not s.Dragging then return end

        if not input.IsMouseDown(MOUSE_LEFT) then
            s:OnMouseReleased(MOUSE_LEFT)
            return
        end

        s:Apply()
    end

    slider.Paint = function(s, w, h)
        local v = self:ShownVolume()
        local kr = S(7)
        local th = math.max(S(6), 2)
        local ty = math.floor((h - th) / 2)
        local x = kr + (w - kr * 2) * v

        draw.RoundedBox(math.floor(th / 2), 0, ty, w, th, XeninUI.Theme.Background)
        draw.RoundedBox(math.floor(th / 2), 0, ty, x, th, C.Second)
        draw.RoundedBox(kr, math.floor(x - kr), math.floor(h / 2 - kr), kr * 2, kr * 2, C.Text)
    end

    return volume
end

function PANEL:BuildSearch(side)
    local font = jf(15)
    local tall = math.max(S(38), FontH(font) + S(14))

    local search = side:Add("XeninUI.TextEntry")
    search:Dock(TOP)
    search:SetTall(tall)
    search:DockMargin(0, 0, 0, S(8))
    search:SetBackgroundColor(XeninUI.Theme.Background)
    search:SetRounded(S(6))
    search:SetFont(font)
    search:SetTextColor(C.Body)
    search:SetPlaceholder("Search stations")
    search:SetIcon(XeninUI.Materials.Search, true)
    search:SetIconColor(C.Muted)
    search:SetUpdateOnType(true)

    local im = math.max(2, math.floor((tall - S(16)) / 2))
    search.icon:DockMargin(S(10), im, 0, im)

    local tm = math.max(0, math.floor((tall - FontH(font) - S(4)) / 2))
    search.textentry:DockMargin(S(8), tm, S(8), tm)

    search.OnValueChange = function(s, text)
        self.PendingQuery = text
        self.QueryAt = RealTime() + 0.15
    end

    self.Search = search
end

function PANEL:SetRadio(ent)
    self.Ent = ent
    self:SetTitle(IsBoombox(ent) and "Radio" or "Car radio")

    if IsValid(ent) then
        self:ReadState()
    end

    self:Reload()
end

function PANEL:ReadState()
    local url, country, index, volume = State(self.Ent)
    self.CurVolume = volume

    if url == self.CurURL and country == self.CurCountry and index == self.CurIndex and self.StateSource == LDT_Radio.Radios then return end

    self.CurURL, self.CurCountry, self.CurIndex = url, country, index
    self.StateSource = LDT_Radio.Radios
    self.Playing = url ~= ""

    local st = self.Playing and Station(country, index)
    local genre = st and Genre(st)

    self.NowName = st and tostring(st[2] or "") or "Unknown station"

    if country ~= "" then
        self.NowMeta = genre and (genre .. ", " .. country) or country
    else
        self.NowMeta = genre
    end
end

function PANEL:IsCurrent(country, index)
    return self.Playing and self.CurCountry == country and self.CurIndex == index
end

function PANEL:SyncFavourites()
    local set, valid = {}, 0
    local list = LDT_Radio.FavouriteRadios

    for _, v in ipairs(list) do
        if istable(v) and v[1] ~= nil and v[2] ~= nil then
            set[v[1] .. "\n" .. v[2]] = true
            if Station(v[1], v[2]) then valid = valid + 1 end
        end
    end

    self.FavSet = set
    self.FavValid = valid
    self.FavCount = #list
end

function PANEL:Reload()
    self.Source = LDT_Radio.Radios
    self:SyncFavourites()
    self:BuildCountries()

    if #Catalog().countries == 0 then
        self.View = {}
        self:BuildStations(false)
        Refetch()
        return
    end

    local view = self.View
    if (view.kind == "country" and istable(LDT_Radio.Radios[view.country])) or view.kind == "fav" then
        self:BuildStations(false)
    else
        self:DefaultView()
    end

    self:ScrollCountries()
end

function PANEL:DefaultView()
    local radios = LDT_Radio.Radios

    if self.Playing and istable(radios[self.CurCountry]) then
        self.View = { kind = "country", country = self.CurCountry }
    elseif self.FavValid > 0 then
        self.View = { kind = "fav" }
    elseif istable(radios["United Kingdom"]) then
        self.View = { kind = "country", country = "United Kingdom" }
    else
        local first = Catalog().countries[1]
        self.View = first and { kind = "country", country = first.name } or {}
    end

    self:BuildStations(true)
end

function PANEL:ScrollCountries()
    local view = self.View
    local row

    if view.kind == "fav" then
        row = self.FavRow
    elseif view.kind == "country" then
        row = self.CountryRows and self.CountryRows[view.country]
    end

    if IsValid(row) then ScrollTo(self.Countries, row) end
end

function PANEL:BuildCountries()
    local scroll = self.Countries
    scroll:Clear()
    scroll:GetVBar():SetScroll(0)

    self.CountryRows = {}
    self.FavRow = nil

    local cat = Catalog()
    if #cat.countries == 0 then
        local empty = vgui.Create("Panel")
        scroll:Add(empty)
        empty:Dock(TOP)
        empty:SetTall(S(60))
        empty.Paint = function(s, w, h)
            draw.SimpleText("Stations are loading", jf(15), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        return
    end

    self.FavRow = self:AddCountryRow(nil)

    for _, entry in ipairs(cat.countries) do
        self.CountryRows[entry.name] = self:AddCountryRow(entry)
    end
end

function PANEL:AddCountryRow(entry)
    local row = vgui.Create("DButton")
    self.Countries:Add(row)
    row:SetText("")
    row:Dock(TOP)
    row:SetTall(self.CountryH)
    row:DockMargin(0, 0, S(6), S(4))
    row.Country = entry and entry.name
    row.Label = entry and entry.name or "Favourites"
    row.CountText = entry and tostring(entry.count)

    row.Paint = function(s, w, h)
        self:PaintCountryRow(s, w, h)
    end

    row.DoClick = function(s)
        if s.Country then
            self:ShowCountry(s.Country)
        else
            self:ShowFavourites()
        end
    end

    return row
end

function PANEL:PaintCountryRow(s, w, h)
    local view = self.View
    local selected = false

    if not self.Query then
        if s.Country then
            selected = view.kind == "country" and view.country == s.Country
        else
            selected = view.kind == "fav"
        end
    end

    PaintRow(s, w, h, selected)

    local right, col
    if not s.Country then
        right, col = tostring(self.FavValid), C.Faint
    elseif self.Playing and self.CurCountry == s.Country then
        right, col = "Playing", C.Green
    else
        right, col = s.CountText, C.Faint
    end

    local pad = S(10)
    local rw = draw.SimpleText(right, jf(13), w - pad, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    local font = jf(15)

    draw.SimpleText(Fitted(s, "FitName", s.Label, font, w - pad * 3 - rw), font, pad, h / 2, selected and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:ClearQuery()
    self.Query = nil
    self.QueryAt = nil
    self.PendingQuery = nil

    if IsValid(self.Search) and self.Search:GetText() ~= "" then
        self.Search:SetText("")
    end
end

function PANEL:SetQuery(text)
    local q = string.lower(string.Trim(text or ""))
    if q == "" then q = nil end
    if q == self.Query then return end

    self.Query = q
    self:BuildStations(q == nil)
end

function PANEL:ShowCountry(country)
    self.View = { kind = "country", country = country }
    self:ClearQuery()
    self:BuildStations(true)
end

function PANEL:ShowFavourites()
    self.View = { kind = "fav" }
    self:ClearQuery()
    self:BuildStations(true)
end

function PANEL:BuildStations(scrollToCurrent)
    local scroll = self.Stations
    scroll:Clear()
    scroll:GetVBar():SetScroll(0)

    self.ListCount = 0
    self.SearchTotal = nil

    local cat = Catalog()
    if #cat.countries == 0 then return end

    if self.Query then
        local q = self.Query
        local names, others = {}, {}

        for _, e in ipairs(cat.stations) do
            if string.find(e.lower, q, 1, true) then
                names[#names + 1] = e
            elseif string.find(e.clower, q, 1, true) then
                others[#others + 1] = e
            end
        end

        for _, group in ipairs({ names, others }) do
            for _, e in ipairs(group) do
                if self.ListCount >= SEARCH_CAP then break end
                self:AddStation(e.country, e.index, true)
            end
        end

        self.SearchTotal = #names + #others

        if self.ListCount == 0 then
            self:AddEmpty("No stations match")
        end

        return
    end

    local view = self.View
    local current

    if view.kind == "fav" then
        for _, v in ipairs(LDT_Radio.FavouriteRadios) do
            if istable(v) then
                local row = self:AddStation(v[1], v[2], true)
                if row and self:IsCurrent(v[1], v[2]) then current = row end
            end
        end

        if self.ListCount == 0 then
            self:AddEmpty("No favourites yet", "Star a station to keep it here")
        end
    elseif view.kind == "country" then
        local list = LDT_Radio.Radios[view.country]

        for index = 1, istable(list) and #list or 0 do
            local row = self:AddStation(view.country, index, false)
            if row and self:IsCurrent(view.country, index) then current = row end
        end

        if self.ListCount == 0 then
            self:AddEmpty("No stations here")
        end
    end

    if scrollToCurrent and current then
        ScrollTo(scroll, current)
    end
end

function PANEL:AddStation(country, index, withCountry)
    local st = Station(country, index)
    if not st then return end

    local genre = Genre(st)
    local meta = genre
    if withCountry then
        meta = genre and (genre .. ", " .. country) or country
    end

    local row = vgui.Create("DButton")
    self.Stations:Add(row)
    row:SetText("")
    row:Dock(TOP)
    row:SetTall(self.RowH)
    row:DockMargin(0, 0, S(6), S(6))
    row.Country = country
    row.Index = index
    row.Name = tostring(st[2] or "")
    row.Meta = meta
    row.FavKey = country .. "\n" .. index

    row.Paint = function(s, w, h)
        self:PaintStationRow(s, w, h)
    end

    row.DoClick = function(s)
        self:ClickStation(s.Country, s.Index)
    end

    local star = vgui.Create("DButton", row)
    star:Dock(RIGHT)
    star:SetWide(S(36))
    star:SetText("")

    star.Paint = function(s, w, h)
        local col = self.FavSet[row.FavKey] and C.Gold or (s:IsHovered() and C.Body or C.Faint)
        local size = S(18)

        surface.SetMaterial(starMat)
        surface.SetDrawColor(col.r, col.g, col.b, 255)
        surface.DrawTexturedRect(math.floor((w - size) / 2), math.floor((h - size) / 2), size, size)
    end

    star.DoClick = function()
        self:ToggleFavourite(row)
    end

    row.Star = star
    row.HoverChild = star

    self.ListCount = self.ListCount + 1

    return row
end

function PANEL:AddEmpty(title, sub)
    local pnl = vgui.Create("Panel")
    self.Stations:Add(pnl)
    pnl:Dock(TOP)
    pnl:SetTall(S(140))

    pnl.Paint = function(s, w, h)
        if sub then
            draw.SimpleText(title, jf(16), w / 2, h / 2 - S(10), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(sub, jf(14), w / 2, h / 2 + S(12), C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(title, jf(16), w / 2, h / 2, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:PaintHeader(s, w, h)
    if #Catalog().countries == 0 then return end

    local view = self.View
    local label

    if self.Query then
        label = "Search"
    elseif view.kind == "fav" then
        label = "Favourites"
    elseif view.kind == "country" then
        label = view.country
    else
        return
    end

    local n = self.ListCount
    local count = n == 1 and "1 station" or (n .. " stations")
    if self.SearchTotal and self.SearchTotal > n then
        count = n .. " of " .. self.SearchTotal .. " stations"
    end

    local font = jf(14)
    local cw = draw.SimpleText(count, font, w - S(2), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    draw.SimpleText(Fitted(s, "FitLabel", string.upper(label), font, w - S(16) - cw), font, S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function PANEL:PaintStationRow(s, w, h)
    local current = self:IsCurrent(s.Country, s.Index)
    PaintRow(s, w, h, current)

    local labelFont = jf(14)
    local right = w - s.Star:GetWide() - S(4)
    local hovered = s:IsHovered()
    local label, col

    if current then
        if hovered then
            label, col = "Stop", C.Body
        else
            label, col = "Playing", C.Green
        end
    elseif hovered then
        label, col = "Play", C.Body
    end

    if label then
        draw.SimpleText(label, labelFont, right, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local x = S(14)
    local maxW = right - Reserve(labelFont) - x
    local nameFont, metaFont = jf(16), jf(13)
    local nameCol = current and C.Text or C.Body
    local name = Fitted(s, "FitName", s.Name, nameFont, maxW)

    if s.Meta then
        local nh = FontH(nameFont)
        local y = math.floor((h - nh - FontH(metaFont) - S(1)) / 2)

        draw.SimpleText(name, nameFont, x, y, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fitted(s, "FitMeta", s.Meta, metaFont, maxW), metaFont, x, y + nh + S(1), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    else
        draw.SimpleText(name, nameFont, x, h / 2, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

function PANEL:PaintNowPlaying(s, w, h)
    if not self.Playing then
        draw.SimpleText("Nothing playing", jf(16), 0, h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        return
    end

    local nameFont, metaFont = jf(18), jf(13)
    local nh = FontH(nameFont)
    local y = math.floor((h - nh - S(2) - FontH(metaFont)) / 2)

    draw.SimpleText(Fitted(s, "FitName", self.NowName or "", nameFont, w), nameFont, 0, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local meta, col = self.NowMeta, C.Muted
    if LDT_Radio.RadiosDisabled then
        meta, col = "Radios are off in your F4 settings", C.Orange
    end

    if meta then
        draw.SimpleText(Fitted(s, "FitMeta", meta, metaFont, w), metaFont, 0, y + nh + S(2), col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end

function PANEL:Act()
    local now = RealTime()
    if now < (self.NextAction or 0) then return false end

    self.NextAction = now + ACTION_GAP
    surface.PlaySound("UI/buttonclick.wav")

    return true
end

function PANEL:ClickStation(country, index)
    if self:IsCurrent(country, index) then
        if self:Act() then SendStop(self.Ent) end
        return
    end

    local st = Station(country, index)
    if not st or not self:Act() then return end

    LDT_Radio.NewStation(st[1], country, index, self.Ent)
end

function PANEL:Step(dir)
    if not self.Playing then return end

    local index = self.CurIndex + dir
    local st = Station(self.CurCountry, index)
    if not st or not self:Act() then return end

    LDT_Radio.NewStation(st[1], self.CurCountry, index, self.Ent)
end

function PANEL:StopRadio()
    if not self.Playing or not self:Act() then return end

    SendStop(self.Ent)
end

function PANEL:ToggleFavourite(row)
    local now = RealTime()
    if now < (self.NextStar or 0) then return end
    self.NextStar = now + ACTION_GAP

    local list = LDT_Radio.FavouriteRadios
    local country, index = row.Country, row.Index
    local found

    for i, v in ipairs(list) do
        if istable(v) and v[1] == country and v[2] == index then
            found = i
            break
        end
    end

    surface.PlaySound("UI/buttonclick.wav")

    if found then
        table.remove(list, found)
        SendFavourite(false, country, index)
    else
        list[#list + 1] = { country, index }
        SendFavourite(true, country, index)
    end

    self:SyncFavourites()

    if found and not self.Query and self.View.kind == "fav" then
        row:Remove()
        self.ListCount = math.max(0, self.ListCount - 1)

        if self.ListCount == 0 then
            self:AddEmpty("No favourites yet", "Star a station to keep it here")
        end
    end
end

function PANEL:ShownVolume()
    return self.PendingVolume or self.CurVolume or 1
end

function PANEL:SetPendingVolume(v)
    self.PendingVolume = math.Clamp(math.Round(v * 10) / 10, 0, 1)
    self.PendingUntil = RealTime() + 3
end

function PANEL:SendPendingVolume(now)
    local pending = self.PendingVolume
    if not pending then return end

    if math.abs(pending - (self.CurVolume or 1)) < 0.05 then
        if not self.VolumeDragging then self.PendingVolume = nil end
        return
    end

    if not self.VolumeDragging and now > (self.PendingUntil or 0) then
        self.PendingVolume = nil
        return
    end

    if now >= (self.NextVolume or 0) then
        self.NextVolume = now + ACTION_GAP
        SendVolume(self.Ent, pending)
    end
end

function PANEL:UpdateControls()
    local playing = self.Playing
    local prev = playing and Station(self.CurCountry, self.CurIndex - 1) and "secondary" or "disabled"
    local nxt = playing and Station(self.CurCountry, self.CurIndex + 1) and "secondary" or "disabled"
    local stop = playing and "secondary" or "disabled"

    if self.BtnPrev.Kind ~= prev then self.BtnPrev:SetKind(prev) end
    if self.BtnNext.Kind ~= nxt then self.BtnNext:SetKind(nxt) end
    if self.BtnStop.Kind ~= stop then self.BtnStop:SetKind(stop) end
end

function PANEL:Think()
    local ent = self.Ent
    if not IsValid(ent) then
        self:Remove()
        return
    end

    local now = RealTime()

    if now >= (self.NextRange or 0) then
        self.NextRange = now + 0.25

        if not InRange(ent) then
            self:Remove()
            return
        end
    end

    self:ReadState()

    if now >= (self.NextData or 0) then
        self.NextData = now + 1

        if LDT_Radio.Radios ~= self.Source then
            self:Reload()
        elseif #Catalog().countries == 0 then
            Refetch()
        end

        if #LDT_Radio.FavouriteRadios ~= self.FavCount then
            self:SyncFavourites()
        end
    end

    if self.QueryAt and now >= self.QueryAt then
        self.QueryAt = nil
        self:SetQuery(self.PendingQuery)
    end

    self:SendPendingVolume(now)
    self:UpdateControls()
end

function PANEL:PerformLayout(w, h)
    local base = vgui.GetControlTable("XeninUI.Frame")
    if base and base.PerformLayout then
        base.PerformLayout(self, w, h)
    end

    local min = self.MutinyMinSize
    if not min then return end

    local nw = math.min(math.max(w, min[1]), ScrW())
    local nh = math.min(math.max(h, min[2]), ScrH())
    if nw == w and nh == h then return end

    local x, y = self:GetPos()
    self:SetSize(nw, nh)
    self:SetPos(math.Clamp(x, 0, math.max(ScrW() - nw, 0)), math.Clamp(y, 0, math.max(ScrH() - nh, 0)))
end

function PANEL:OnRemove()
    if LDT_Radio.mainPanel == self then
        LDT_Radio.mainPanel = nil
    end
end

vgui.Register("LDTRadioFrame", PANEL, "XeninUI.Frame")

function LDT_Radio.OpenMenu(ent)
    if IsValid(LDT_Radio.mainPanel) then
        LDT_Radio.mainPanel:Remove()
    end

    LDT_Radio.TargetedRadio = ent

    local frame = vgui.Create("LDTRadioFrame")
    frame:SetRadio(ent)
    LDT_Radio.mainPanel = frame

    return frame
end

net.Receive("LDT_Radio_OpenRadioUI", function()
    local ent = net.ReadEntity()
    if IsValid(ent) then
        LDT_Radio.OpenMenu(ent)
    end
end)

timer.Remove("LDT_Radio.TimerForVolume")

if IsValid(LDT_Radio.mainPanel) then
    LDT_Radio.mainPanel:Remove()
end

