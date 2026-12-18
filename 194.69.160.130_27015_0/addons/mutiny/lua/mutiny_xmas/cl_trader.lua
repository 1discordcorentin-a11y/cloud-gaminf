-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_trader.lua
local X = MutinyXmas
local T = X.Trader

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Short = Color(232, 92, 110),
    Flake = Color(191, 227, 255),
    Gold = Color(230, 194, 122),
    Money = Color(46, 204, 113),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
}

local KINDS = {
    confirm = { Color(62, 158, 106), Color(74, 176, 120), Color(255, 255, 255) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local white = Material("vgui/white")

local function S(v)
    return math.Round(v * (IsValid(T.Menu) and T.Menu.ShopScale or math.Clamp(ScrH()/900,.72,1.2)))
end

local fonts = {}

local function jf(n)
    local size = math.Clamp(S(n), 12, 100)

    if not fonts[size] then
        fonts[size] = true
        XeninUI:CreateFont("JobCreator:" .. size, size)
    end

    return "JobCreator:" .. size
end


local function Balance()
    return math.max(X.Client.balance or 0, 0)
end

local function Wallet()
    local ply = LocalPlayer()
    if not IsValid(ply) then return 0 end

    return ply:getDarkRPVar("money") or 0
end

local function Cash(amount)
    return DarkRP.formatMoney(amount)
end

local function Fit(text, font, maxWidth)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxWidth then return text end

    local lo, hi = 0, utf8.len(text) or #text
    while lo < hi do
        local mid = math.ceil((lo + hi) / 2)
        if surface.GetTextSize(utf8.sub(text, 1, mid) .. "…") <= maxWidth then lo=mid else hi=mid-1 end
    end
    return utf8.sub(text, 1, lo) .. "…"
end

local function Wrap(text, font, maxWidth)
    surface.SetFont(font)
    text = string.gsub(tostring(text or ""), "\n", " ")

    local lines, cur = {}, ""

    for _, word in ipairs(string.Explode(" ", text)) do
        local try = cur == "" and word or (cur .. " " .. word)

        if cur ~= "" and surface.GetTextSize(try) > maxWidth then
            lines[#lines + 1] = cur
            cur = word
        else
            cur = try
        end
    end

    if cur ~= "" then lines[#lines + 1] = cur end

    return lines
end

local numAdv = {}

local function Num(text, font, x, y, col, ax, ay)
    text = tostring(text)
    surface.SetFont(font)

    local adv = numAdv[font]
    if not adv then
        adv = surface.GetTextSize("0")
        numAdv[font] = adv
    end

    local total = 0
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if ch >= "0" and ch <= "9" then
            total = total + adv
        else
            total = total + surface.GetTextSize(ch)
        end
    end

    local sx = x
    if ax == TEXT_ALIGN_RIGHT then
        sx = x - total
    elseif ax == TEXT_ALIGN_CENTER then
        sx = x - total / 2
    end

    ay = ay or TEXT_ALIGN_TOP

    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if ch >= "0" and ch <= "9" then
            draw.SimpleText(ch, font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
            sx = sx + adv
        else
            draw.SimpleText(ch, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
            sx = sx + surface.GetTextSize(ch)
        end
    end

    return total
end

local function Flake(cx, cy, r, col)
    local width = math.max(1.5, r * 0.16)

    surface.SetMaterial(white)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)

    for i = 0, 5 do
        local a = i * 60 + 90
        local rad = math.rad(a)
        local c, s = math.cos(rad), -math.sin(rad)

        surface.DrawTexturedRectRotated(cx + c * r * 0.5, cy + s * r * 0.5, r, width, a)

        local bx, by = cx + c * r * 0.6, cy + s * r * 0.6
        local twig = r * 0.34
        local ra, rb = math.rad(a + 45), math.rad(a - 45)
        surface.DrawTexturedRectRotated(bx + math.cos(ra) * twig * 0.5, by - math.sin(ra) * twig * 0.5, twig, width, a + 45)
        surface.DrawTexturedRectRotated(bx + math.cos(rb) * twig * 0.5, by - math.sin(rb) * twig * 0.5, twig, width, a - 45)
    end
end

local function DrawFlakes(x, y, text, font, col, alignRight)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local icon = math.Round(th * 0.8)
    local total = icon + S(6) + tw

    local ix = alignRight and (x - total) or x

    Flake(ix + icon / 2, y, icon / 2, col)
    local digits = Num(text, font, ix + icon + S(6), y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    return icon + S(6) + digits
end

local function Strike(text, font, x, y, col)
    surface.SetFont(font)
    local tw = surface.GetTextSize(text)

    draw.SimpleText(text, font, x, y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    surface.SetDrawColor(col)
    surface.DrawRect(x - S(1), y, tw + S(2), math.max(1, S(1)))

    return tw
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

    if btn.SetRoundness then
        btn:SetRoundness(S(6))
    end

    btn.PaintOver = function(s, w, h)
        draw.SimpleText(s.Label or "", h < S(34) and jf(14) or jf(16), w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    return btn
end

local function CaseConfig(id)
    local cases = BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING and BRICKS_SERVER.CONFIG.UNBOXING.Cases

    return cases and cases[id]
end

local function RarityColor(rarity)
    if not rarity or not BRICKS_SERVER or not BRICKS_SERVER.Func or not BRICKS_SERVER.Func.GetRarityInfo then return C.Body end

    return BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(rarity)) or C.Body
end

local function HasModel(path)
    return isstring(path) and file.Exists(path, "GAME")
end

local function StockIndex(entry)
    if entry.kind == T.KIND_CASE or entry.kind == T.KIND_ITEM or entry.kind == T.KIND_GIFT then return entry.index end
end

local function OnDeal(frame, entry)
    local index = StockIndex(entry)
    return index ~= nil and index == frame.DealIndex
end

local function UnitPrice(frame, entry)
    local index = StockIndex(entry)
    if index then
        return T.ItemPrice(index, frame.DealIndex or 0)
    end

    return entry.price
end

local function Stepped(entry)
    return entry ~= nil and (entry.kind == T.KIND_CASE or entry.kind == T.KIND_ITEM or entry.kind == T.KIND_MYSTERY or entry.kind == T.KIND_EXCHANGE)
end

local function StepMax(frame, entry)
    if entry == nil then return 1 end

    local cfg = T.Cfg()

    if entry.kind == T.KIND_EXCHANGE then
        local max = cfg.Exchange.max
        if frame.ExchangeLeft then max = math.min(max, math.floor(frame.ExchangeLeft / cfg.Exchange.unit)) end
        return math.max(1, max)
    end

    return cfg.MaxQuantity or 10
end

local function SetStepper(frame, entry)
    frame.Stepper:SetVisible(Stepped(entry) and StepMax(frame, entry) > 1)
    frame.Stepper:GetParent():InvalidateLayout()
end

local function Quantity(frame, entry)
    if not Stepped(entry) then return 1 end

    return math.Clamp(frame.Quantity or 1, 1, StepMax(frame, entry))
end

local function Status(frame, entry)
    if entry.kind == T.KIND_TOY and frame.OwnedToys[entry.index] then
        return entry.item.class and "Equip" or "Refill", false, true
    end

    if entry.kind == T.KIND_EXCHANGE and frame.ExchangeLeft and frame.ExchangeLeft < T.Cfg().Exchange.unit then
        return "Done for today", true
    end
end

local function Cost(frame, entry)
    if entry.kind == T.KIND_EXCHANGE then
        local ex = T.Cfg().Exchange
        return ex.rate * ex.unit * Quantity(frame, entry)
    end

    return UnitPrice(frame, entry) * Quantity(frame, entry)
end

local function Cta(frame, entry)
    if entry == nil then return "Pick an item", "disabled" end

    local status, blocked, free = Status(frame, entry)
    if blocked then return status, "disabled" end
    if free then return status, "confirm", true end

    local cost = Cost(frame, entry)

    if entry.kind == T.KIND_EXCHANGE then
        local short = cost - Wallet()
        if short > 0 then return Cash(short) .. " short", "disabled" end

        return "Buy Snowflakes", "confirm"
    end

    local short = cost - Balance()
    if short > 0 then return X.Comma(short) .. " short", "disabled" end

    return "Purchase", "confirm"
end

local function Send(frame, entry, quantity)
    if not IsValid(frame) then return end

    net.Start(X.Net.TraderBuy)
    net.WriteUInt(entry.kind, 3)
    net.WriteUInt(entry.index, 8)
    net.WriteUInt(quantity, 8)
    if entry.kind == T.KIND_CASE then net.WriteUInt(frame.DealIndex or 0, 8) end
    net.SendToServer()
end

local function Confirm(frame, entry)
    local quantity = Quantity(frame, entry)
    local cost = Cost(frame, entry)
    local cash = entry.kind == T.KIND_EXCHANGE
    local oldCost = OnDeal(frame, entry) and entry.price * quantity or nil
    local popW, popH = S(420), S(280)

    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(popW)
    popup:SetBackgroundHeight(popH)
    popup:SetTitle("Confirm Purchase")
    popup:MakePopup()

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, S(44))
    body:SetSize(popW, popH - S(44))
    body:DockPadding(S(16), S(6), S(16), S(14))

    local function Close()
        popup:AlphaTo(0, 0.15, nil, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    local card = vgui.Create("Panel", body)
    card:Dock(TOP)
    card:SetTall(S(120))
    card.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
        draw.SimpleText(Fit(entry.name, jf(20), w - S(24)), jf(20), w / 2, S(18), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

        draw.SimpleText(cash and "Snowflakes" or "Quantity", jf(14), S(16), S(56), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        Num(cash and X.Comma(quantity * T.Cfg().Exchange.unit) or (quantity .. "x"), jf(18), S(16), S(76), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("Total", jf(14), w - S(16), S(56), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        local costW = Num(cash and Cash(cost) or X.Comma(cost), jf(18), w - S(16), S(76), cash and C.Money or C.Flake, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        if oldCost then
            local oldText = X.Comma(oldCost)
            surface.SetFont(jf(14))
            local ow = surface.GetTextSize(oldText)
            Strike(oldText, jf(14), w - S(16) - costW - S(8) - ow, S(76) + S(11), C.Faint)
        end
    end

    local balance = vgui.Create("Panel", body)
    balance:Dock(TOP)
    balance:SetTall(S(30))
    balance:DockMargin(0, S(8), 0, 0)
    balance.Paint = function(s, w, h)
        if cash then
            local left = Wallet() - cost
            draw.SimpleText("Money left after this", jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            Num(Cash(math.max(0, left)), jf(16), w - S(2), h / 2, left < 0 and C.Short or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            return
        end

        local left = Balance() - cost
        draw.SimpleText("Snowflakes left after this", jf(14), S(2), h / 2, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        Num(X.Comma(math.max(0, left)), jf(16), w - S(2), h / 2, left < 0 and C.Short or C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(40))
    buttons:DockMargin(0, S(12), 0, 0)

    local cancel = Button(buttons, "Cancel", "secondary", Close)
    cancel:Dock(LEFT)
    cancel:SetWide(S(130))

    local confirm = Button(buttons, "Confirm Purchase", "confirm", function(s)
        if s.Sent then return end
        if not IsValid(frame) or frame.Selected ~= entry or Quantity(frame, entry) ~= quantity or Cost(frame, entry) ~= cost then Close() return end
        local _, current, free = Cta(frame, entry)
        if current == "disabled" or free then Close() return end
        s.Sent = true

        Send(frame, entry, quantity)
        Close()
    end)
    confirm:Dock(FILL)
    confirm:DockMargin(S(8), 0, 0, 0)
end

local function ShowCase(frame, id)
    if not CaseConfig(id) then return end
    if IsValid(frame.Contents) then frame.Contents:Remove() end

    local view = vgui.Create("bricks_server_unboxingmenu_caseview_popup_x", frame)
    view:SetPos(0, 0)
    view:SetSize(frame:GetWide(), frame:GetTall())
    view:CreatePopout()
    view:FillPanel(id, false, false, true)
    frame.Contents = view
end

local function Chance(c)
    local pct = c * 100
    local text = string.format(pct >= 10 and "%.0f%%" or (pct >= 1 and "%.1f%%" or "%.2f%%"), pct)

    if pct < 0.5 then text = "1 in " .. X.Comma(math.Round(1 / c)) end

    return text
end

local function ShowMystery(frame, entry)
    local cfg = entry.item
    local total = 0
    for _, p in ipairs(cfg.prizes) do total = total + p.weight end
    if total <= 0 then return end

    local rows = {}
    for _, p in ipairs(cfg.prizes) do
        local name, col
        if p.reward then
            name = X.RewardText(p.reward)
            local case = p.reward.kind == "case" and CaseConfig(p.reward.id)
            col = case and case.Rarity and RarityColor(case.Rarity) or C.Body
        else
            name = X.Comma(p.currency[1]) .. " to " .. X.Comma(p.currency[2]) .. " " .. X.Config.Currency.Plural
            col = C.Flake
        end
        rows[#rows + 1] = { name = name, col = col, chance = p.weight / total }
    end
    table.sort(rows, function(a, b) return a.chance > b.chance end)

    local rowH, gap = S(40), S(6)
    local popW = S(420)
    local popH = S(44) + S(8) + #rows * (rowH + gap) + S(12) + S(40) + S(16)

    local popup = vgui.Create("XeninUI.Popup")
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.15)
    popup:SetSize(ScrW(), ScrH())
    popup:SetBackgroundWidth(popW)
    popup:SetBackgroundHeight(popH)
    popup:SetTitle(cfg.name)
    popup:MakePopup()

    local body = vgui.Create("Panel", popup.background)
    body:SetPos(0, S(44))
    body:SetSize(popW, popH - S(44))
    body:DockPadding(S(16), S(8), S(16), S(16))

    for _, row in ipairs(rows) do
        local pnl = vgui.Create("Panel", body)
        pnl:Dock(TOP)
        pnl:SetTall(rowH)
        pnl:DockMargin(0, 0, 0, gap)
        pnl.Paint = function(s, w, h)
            draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
            draw.SimpleText(Fit(row.name, jf(16), w - S(120)), jf(16), S(12), h / 2, row.col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            Num(Chance(row.chance), jf(16), w - S(12), h / 2, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local close = Button(body, "Close", "secondary", function()
        popup:AlphaTo(0, 0.15, nil, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end)
    close:Dock(BOTTOM)
    close:SetTall(S(40))
end

local function HasContents(entry)
    if entry == nil then return false end
    if entry.kind == T.KIND_MYSTERY then return true end

    return entry.kind == T.KIND_CASE and CaseConfig(entry.case) ~= nil
end

local glow = Material("sprites/light_glow02_add", "smooth")
local well = Color(32, 33, 35)
local edge = Color(64, 64, 68)
local fern = Color(108, 169, 143)
local berry = Color(204, 95, 114)
local amber = Color(220, 164, 88)
local midnight = Color(108, 150, 209)
local iceBlue = Color(135, 203, 222)
local stageBase = Color(29, 30, 33)
local selection = Color(49, 53, 54)
local ambient = Color(150, 151, 156)
local keyLight = Color(235, 222, 200)
local fillLight = Color(144, 168, 193)
local shade = Color(12, 13, 16, 90)
local defaultView = Vector(0.92, -1, 0.40):GetNormalized()
local caseView = Vector(0.37, -1, 0.30):GetNormalized()
local previewViews = {
    ["models/mutiny/christmas/trader/hatchery_egg.mdl"] = caseView,
    ["models/mutiny/christmas/trader/outfitter_bag.mdl"] = caseView,
    ITEM_805019 = Vector(1, -0.24, 0.30):GetNormalized(),
}
local angles = Angle(0, 0, 0)
local whiteLight = Color(225, 218, 204)
local rarityTints =
    { Uncommon = fern, Rare = midnight, Epic = Color(173, 133, 190), Legendary = amber, Mythical = Color(
        186,
        147,
        176
    ) }
local floorShape = {}
for i = 1, 40 do
    local a = i * math.pi / 20
    floorShape[i] = { x = math.cos(a), y = math.sin(a) }
end

local function Accent(entry)
    if entry.case == 805000 then return berry end
    if entry.case == 69881 then return iceBlue end
    if entry.case == 7503 then return amber end
    if entry.kind == T.KIND_MYSTERY or entry.kind == T.KIND_GIFT then return berry end
    if entry.kind == T.KIND_EXCHANGE then return iceBlue end
    if entry.rarity then return rarityTints[entry.rarity] or iceBlue end
    return entry.tint or entry.item.tint or midnight
end

local function Glow(cx, cy, w, h, color, alpha)
    surface.SetMaterial(glow)
    surface.SetDrawColor(color.r, color.g, color.b, alpha)
    surface.DrawTexturedRect(cx - w / 2, cy - h / 2, w, h)
end

local function FrameModel(mdl, large, viewDir)
    local ent = mdl:GetEntity()
    if not IsValid(ent) then return end
    local lo, hi = ent:GetModelBounds()
    local focus = (lo + hi) * 0.5
    local view = (-viewDir):Angle()
    local right, up = view:Right(), view:Up()
    local fov = 36
    local tangent = math.tan(math.rad(fov * 0.5)) * (large and 1.04 or 1.13)
    local depth = 12
    for _, x in ipairs({ lo.x, hi.x }) do
        for _, y in ipairs({ lo.y, hi.y }) do
            for _, z in ipairs({ lo.z, hi.z }) do
                local p = Vector(x, y, z) - focus
                depth = math.max(
                    depth,
                    p:Dot(viewDir) + math.max(math.abs(p:Dot(right)), math.abs(p:Dot(up))) / tangent
                )
            end
        end
    end
    mdl:SetFOV(fov)
    mdl:SetLookAt(focus)
    mdl:SetCamPos(focus + viewDir * depth)
    mdl:SetAmbientLight(ambient)
    mdl:SetDirectionalLight(BOX_TOP, keyLight)
    mdl:SetDirectionalLight(BOX_FRONT, whiteLight)
    mdl:SetDirectionalLight(BOX_LEFT, fillLight)
    mdl.LayoutEntity = function(_, e) e:SetAngles(angles) end
end

local function ModelPanel(parent, entry, large)
    local case = entry.case and CaseConfig(entry.case)
    local registry = BRICKS_SERVER and BRICKS_SERVER.DEVCONFIG
    local types = registry and registry.UnboxingCaseModels
    local registered = case and types and types[case.Model]
    local model = entry.model or (registered and registered.Model)
    local key = entry.key or (entry.item and entry.item.key)
    if not HasModel(model) and key and BRICKS_SERVER and BRICKS_SERVER.UNBOXING then
        local lookup = BRICKS_SERVER.UNBOXING.Func
        local def = lookup and lookup.GetItemFromGlobalKey and lookup.GetItemFromGlobalKey(key)
        model = def and def.Model
    end
    if not HasModel(model) then return end
    if not large and model == "models/mutiny/christmas_accessories/christmas_bag.mdl" then
        local art = Material("mutiny/christmas_accessories/christmas_bag.png", "smooth")
        if not art:IsError() then
            local thumb = parent:Add("DImage")
            thumb:SetMaterial(art)
            thumb:SetMouseInputEnabled(false)
            return thumb
        end
    end
    local mdl = parent:Add("DModelPanel")
    mdl:SetMouseInputEnabled(false)
    mdl:SetKeyboardInputEnabled(false)
    mdl:SetModel(model)
    local ent = mdl:GetEntity()
    if not IsValid(ent) then
        mdl:Remove()
        return
    end
    ent:SetLOD(0)
    if case then
        local c = case.Color
        if c then ent:SetNWVector("CaseColor", Vector(c.r / 255, c.g / 255, c.b / 255)) end
        if case.ModelIcon and BRICKS_SERVER.Func and BRICKS_SERVER.Func.GetImage then
            BRICKS_SERVER.Func.GetImage(case.ModelIcon, function(mat)
                if IsValid(ent) and IsValid(mdl) and mdl:GetEntity() == ent then
                    ent:SetBodygroup(2, 1)
                    ent.CaseLogo = mat
                end
            end)
        end
    elseif not key and not entry.item.class and IsColor(entry.item.tint) then
        mdl:SetColor(entry.item.tint)
    end
    FrameModel(mdl, large, previewViews[model] or previewViews[key] or defaultView)
    return mdl
end

local function Position(p, x, y, w, h)
    p:SetPos(math.floor(x), math.floor(y))
    p:SetSize(math.max(1, math.floor(w)), math.max(1, math.floor(h)))
end

local function Width(text, font)
    surface.SetFont(font)
    return surface.GetTextSize(text)
end

local function Price(frame, entry)
    local _, blocked, free = Status(frame, entry)
    if free then return entry.item.class and "Owned" or "Free refill", fern end
    if blocked then return "Limit reached", C.Muted end
    if entry.kind == T.KIND_EXCHANGE then return Cash(Cost(frame, entry) / Quantity(frame, entry)), C.Money end
    return X.Comma(UnitPrice(frame, entry)), C.Flake, true
end

local function PriceText(frame, entry, x, y, font)
    local text, color, flakes = Price(frame, entry)
    if flakes then return DrawFlakes(x, y, text, font, color, false) end
    return draw.SimpleText(text, font, x, y, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

local function Plate(parent, entry, large)
    local tint = Accent(entry)
    local plate = parent:Add("Panel")
    plate:SetMouseInputEnabled(false)
    plate:SetKeyboardInputEnabled(false)
    local verts = {}
    if large then
        for i = 1, #floorShape do
            verts[i] = { x = 0, y = 0 }
        end
    end
    plate.Paint = function(_, w, h)
        local max = math.min(w, h * 1.5)
        local cx, cy = w * 0.5, h * 0.47
        if large then
            draw.RoundedBox(S(6), 0, 0, w, h, stageBase)
            Glow(cx, cy, max * 1.72, h * 1.72, tint, 87)
            Glow(cx, cy + h * 0.12, max * 0.95, h * 0.92, tint, 47)
            draw.NoTexture()
            surface.SetDrawColor(shade)
            local rx, ry = math.min(w * 0.20, h * 0.29), h * 0.022
            for i, v in ipairs(floorShape) do
                verts[i].x = cx + rx * v.x
                verts[i].y = h * 0.822 + ry * v.y
            end
            surface.DrawPoly(verts)
        else
            Glow(cx, cy, max * 1.55, h * 1.68, tint, 75)
        end
        if entry.kind == T.KIND_EXCHANGE then
            Flake(cx, h * 0.52, math.min(w, h) * (large and 0.23 or 0.27), C.Flake)
        elseif plate.Missing and entry.kind == T.KIND_GIFT then
            Flake(cx, cy, math.min(w, h) * 0.2, tint)
        end
    end
    plate.PerformLayout = function(s, w, h)
        if not IsValid(s.Model) then return end
        local side = math.min(w, h)
        Position(s.Model, (w - side) / 2, (h - side) / 2, side, side)
    end
    function plate:Mount()
        if IsValid(self.Model) or self.Missing or entry.kind == T.KIND_EXCHANGE then return end
        self.Model = ModelPanel(self, entry, large)
        self.Missing = not IsValid(self.Model)
        self:InvalidateLayout(true)
    end
    if large then plate:Mount() end
    return plate
end

local function StockCard(frame, grid, list, entry)
    local card = grid:Add("DButton")
    card:SetText("")
    card:SetCursor("hand")
    card.Entry = entry
    local plate = Plate(card, entry, false)
    card.PerformLayout = function(s, w, h)
        local font = jf(16)
        s.Lines = Wrap(entry.name, font, w - S(22))
        if #s.Lines > 2 then s.Lines = { s.Lines[1], Fit(table.concat(s.Lines, " ", 2), font, w - S(22)) } end
        s.NameY = h - S(31) - #s.Lines * draw.GetFontHeight(font)
        Position(plate, 2, 2, w - 4, s.NameY - 2)
    end
    card.Think = function(s)
        if (s.NextGate or 0) > RealTime() then return end
        s.NextGate = RealTime() + 0.18
        local _, y = s:LocalToScreen(0, 0)
        local _, top = list:LocalToScreen(0, 0)
        if frame.Catalogue:IsVisible() and y + s:GetTall() >= top and y < top + list:GetTall() then
            plate:Mount()
        elseif IsValid(plate.Model) then
            plate.Model:Remove()
            plate.Model = nil
        end
    end
    card.Paint = function(s, w, h)
        local selected = frame.Selected == entry
        draw.RoundedBox(S(6), 0, 0, w, h, selected and fern or s:IsHovered() and edge or C.Row)
        draw.RoundedBox(S(5), 1, 1, w - 2, h - 2, selected and selection or well)
        local pad = S(12)
        local font = jf(16)
        for i, name in ipairs(s.Lines or {}) do
            draw.SimpleText(name, font, pad, s.NameY + (i - 1) * draw.GetFontHeight(font), C.Text)
        end
        PriceText(frame, entry, pad, h - S(18), jf(15))
        if OnDeal(frame, entry) then
            draw.SimpleText(
                "−" .. math.Round(T.Cfg().Deal.Discount * 100) .. "%",
                jf(14),
                w - pad,
                h - S(18),
                C.Gold,
                TEXT_ALIGN_RIGHT,
                TEXT_ALIGN_CENTER
            )
        end
    end
    card.DoClick = function() frame:Select(entry, true) end
    return card
end

local function Catalog(frame, body)
    local catalogue = body:Add("Panel")
    frame.Catalogue = catalogue
    local nav = catalogue:Add("Panel")
    local list = catalogue:Add("XeninUI.ScrollPanel")
    local grid = list:Add("Panel")
    grid:Dock(TOP)
    local tabs, sections, cards = {}, {}, {}
    local all = {}
    for _, section in ipairs(frame.Sections) do
        for _, entry in ipairs(section.items) do
            all[#all + 1] = entry
        end
    end
    sections[1] = { label = "All", items = all }
    for _, section in ipairs(frame.Sections) do
        sections[#sections + 1] = section
    end
    local function choose(i)
        if frame.Filter == i then return end
        frame.Filter = i
        grid:Clear()
        cards = {}
        for _, entry in ipairs(sections[i].items) do
            cards[#cards + 1] = StockCard(frame, grid, list, entry)
        end
        grid:InvalidateLayout(true)
        local bar = list:GetVBar()
        if IsValid(bar) then bar:SetScroll(0) end
    end
    for i, section in ipairs(sections) do
        local tab = nav:Add("DButton")
        tab:SetText("")
        tab:SetCursor("hand")
        tab.Paint = function(s, w, h)
            local active = frame.Filter == i
            if active or s:IsHovered() then draw.RoundedBox(S(5), 0, 0, w, h, active and C.RowSel or C.Row) end
            draw.SimpleText(
                section.label,
                jf(15),
                w / 2,
                h / 2,
                active and C.Text or C.Second,
                TEXT_ALIGN_CENTER,
                TEXT_ALIGN_CENTER
            )
        end
        tab.DoClick = function() choose(i) end
        tabs[i] = tab
    end
    nav.PerformLayout = function(_, w, h)
        local gap = S(3)
        local natural = {}
        local total = 0
        for i, section in ipairs(sections) do
            natural[i] = Width(section.label, jf(15)) + S(20)
            total = total + natural[i]
        end
        local scale = math.min(1, (w - gap * (#tabs - 1)) / total)
        local x = 0
        for i, tab in ipairs(tabs) do
            local width = math.floor(natural[i] * scale)
            Position(tab, x, 0, width, h)
            x = x + width + gap
        end
    end
    grid.PerformLayout = function(s, w)
        local gap = S(8)
        local cols = math.Clamp(math.floor((w + gap) / (S(150) + gap)), 2, 4)
        local cardW = (w - gap * (cols - 1)) / cols
        local cardH = math.floor(math.Clamp(cardW * 0.90, S(143), S(176)))
        for i, card in ipairs(cards) do
            local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
            Position(
                card,
                col * (cardW + gap),
                row * (cardH + gap),
                math.floor((col + 1) * (cardW + gap)) - math.floor(col * (cardW + gap)) - gap,
                cardH
            )
        end
        s:SetTall(math.max(1, math.ceil(#cards / cols) * (cardH + gap) - gap))
    end
    catalogue.PerformLayout = function(_, w, h)
        local navH = S(36)
        Position(nav, 0, 0, w, navH)
        Position(list, 0, navH + S(8), w, h - navH - S(8))
    end
    choose(1)
    return catalogue
end

local kinds = {
    [805000] = "Accessory bag",
    [69881] = "Pet egg",
    [7503] = "Festive case",
}

local function ItemType(entry)
    if entry.kind == T.KIND_CASE then return kinds[entry.case] or "Case" end
    if entry.kind == T.KIND_ITEM then return entry.rarity and entry.rarity .. " accessory" or "Accessory" end
    if entry.kind == T.KIND_TOY then return "Workshop toy" end
    if entry.kind == T.KIND_EXCHANGE then return "Cash exchange" end
    if entry.kind == T.KIND_GIFT then return "Gift to send" end
    if entry.kind == T.KIND_MYSTERY then return "Mystery gift" end
end

local function Detail(frame, body)
    local detail = body:Add("Panel")
    detail.Paint = function(_, w, h) draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar) end
    local title = detail:Add("Panel")
    title.Paint = function(_, w, h)
        local entry = frame.Selected
        if not entry then return end
        draw.SimpleText(Fit(entry.name, jf(23), w), jf(23), 0, 0, C.Text)
        local text = ItemType(entry)
        local color = Accent(entry)
        draw.SimpleText(text, jf(14), 0, h, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
        if entry.kind == T.KIND_EXCHANGE and frame.ExchangeLeft then
            local stock = X.Comma(frame.ExchangeLeft) .. " left today"
            draw.SimpleText(stock, jf(14), w, h, C.Second, TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
        end
    end
    local stage = detail:Add("Panel")
    frame.Stage = stage
    stage.PerformLayout = function(_, w, h)
        if IsValid(stage.Plate) then Position(stage.Plate, 0, 0, w, h) end
    end
    local info = detail:Add("Panel")
    info.Paint = function(_, w)
        local entry = frame.Selected
        if not entry then return end
        local y = 0
        for _, line in ipairs(info.Lines or {}) do
            draw.SimpleText(line, jf(15), 0, y, C.Body)
            y = y + draw.GetFontHeight(jf(15))
        end
    end
    local footer = detail:Add("Panel")
    footer.Paint = function(_, w, h)
        surface.SetDrawColor(edge)
        surface.DrawRect(0, 0, w, 1)
        local entry = frame.Selected
        if not entry then return end
        local quantity = Quantity(frame, entry)
        local _, _, free = Status(frame, entry)
        local cy = h * 0.52
        if free then
            draw.SimpleText(
                entry.item.class and "Owned" or "Free refill",
                jf(19),
                0,
                cy,
                fern,
                TEXT_ALIGN_LEFT,
                TEXT_ALIGN_CENTER
            )
        elseif entry.kind == T.KIND_EXCHANGE then
            Num(Cash(Cost(frame, entry)), jf(23), 0, cy, C.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            local used = DrawFlakes(0, cy, X.Comma(Cost(frame, entry)), jf(23), C.Flake, false)
            if OnDeal(frame, entry) then
                Strike(X.Comma(entry.price * quantity), jf(14), used + S(10), cy, C.Muted)
            end
        end
    end
    local contents = Button(footer, "Contents", "secondary", function()
        local selected = frame.Selected
        if not selected then return end
        if selected.kind == T.KIND_MYSTERY then
            ShowMystery(frame, selected)
        elseif selected.kind == T.KIND_CASE then
            ShowCase(frame, selected.case)
        end
    end)
    frame.ContentsButton = contents
    footer.PerformLayout = function(_, w, h)
        local cw = Width("Contents", jf(15)) + S(24)
        Position(contents, w - cw, S(7), cw, h - S(14))
    end
    local controls = detail:Add("Panel")
    local stepper = controls:Add("Panel")
    frame.Stepper = stepper
    stepper.Paint = function(_, w, h)
        draw.RoundedBox(S(5), 0, 0, w, h, C.Stage)
        local q = Quantity(frame, frame.Selected)
        if frame.Selected and frame.Selected.kind == T.KIND_EXCHANGE then q = q * T.Cfg().Exchange.unit end
        draw.SimpleText(X.Comma(q), jf(16), w / 2, h / 2, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    local function step(by)
        if frame.Selected then
            frame.Quantity = math.Clamp(Quantity(frame, frame.Selected) + by, 1, StepMax(frame, frame.Selected))
        end
    end
    local minus = Button(stepper, "−", "secondary", function() step(-1) end)
    local plus = Button(stepper, "+", "secondary", function() step(1) end)
    stepper.PerformLayout = function(_, w, h)
        local side = math.min(h - 4, math.floor(w * 0.29))
        Position(minus, 2, 2, side, h - 4)
        Position(plus, w - side - 2, 2, side, h - 4)
    end
    local buy = Button(controls, "Purchase", "disabled", function()
        local entry = frame.Selected
        if not entry then return end
        local _, kind, free = Cta(frame, entry)
        if kind == "disabled" then return end
        if free then
            Send(frame, entry, 1)
        else
            Confirm(frame, entry)
        end
    end)
    frame.BuyButton = buy
    controls.PerformLayout = function(_, w, h)
        local sw = stepper:IsVisible() and S(116) or 0
        Position(stepper, 0, 0, sw, h)
        local start = sw > 0 and sw + S(8) or 0
        Position(buy, start, 0, w - start, h)
    end
    controls.Think = function()
        local label, kind = Cta(frame, frame.Selected)
        buy.Label = label
        if kind ~= buy.Kind then buy:SetKind(kind) end
    end
    detail.PerformLayout = function(_, w, h)
        if not frame.Selected then return end
        local pad = S(14)
        local wide = w - pad * 2
        local headingH = draw.GetFontHeight(jf(23)) + draw.GetFontHeight(jf(14)) + S(3)
        local actionH = S(41)
        local priceH = S(45)
        info.Lines = Wrap(frame.Selected.blurb, jf(15), wide)
        local wordsH = #info.Lines * draw.GetFontHeight(jf(15))
        local yAction = h - pad - actionH
        local yPrice = yAction - priceH - S(3)
        local yInfo = yPrice - S(10) - wordsH
        local yStage = pad + headingH + S(13)
        Position(title, pad, pad, wide, headingH)
        Position(stage, pad, yStage, wide, yInfo - yStage - S(10))
        Position(info, pad, yInfo, wide, wordsH)
        Position(footer, pad, yPrice, wide, priceH)
        Position(controls, pad, yAction, wide, actionH)
        controls:InvalidateLayout()
    end
    return detail
end

local function Apply(frame, state)
    frame.DealIndex = state.deal
    frame.ExchangeLeft = state.exchange
    frame.OwnedToys = state.toys or {}
    if frame.Selected then
        frame.Quantity = Quantity(frame, frame.Selected)
        SetStepper(frame, frame.Selected)
    end
end

function T.OpenMenu(npc, state, preview)
    if IsValid(T.Menu) then T.Menu:Remove() end
    local cfg = T.Cfg()
    local frame = vgui.Create("XeninUI.Frame")
    T.Menu = frame
    frame.NPC = npc
    local previewEnds = preview and (RealTime() + 300)
    frame.Quantity = 1
    frame.Sections = T.Sections()
    Apply(frame, state)
    local scale = math.Clamp(math.min(ScrW() / 1200, ScrH() / 795), 0.78, 1.20)
    frame:SetSize(math.min(ScrW() - 18, math.Round(1072 * scale)), math.min(ScrH() - 18, math.Round(663 * scale)))
    frame:Center()
    frame:SetTitle(cfg.Name .. "'s Workshop")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.15)

    local content = frame:Add("Panel")
    content:Dock(FILL)
    local header = content:Add("Panel")
    local back = Button(header, "‹  Shop", "secondary", function()
        frame.Choosing = false
        content:InvalidateLayout(true)
    end)
    local links = {}
    if X.Menu and X.Menu.Open then
        for _, link in ipairs({ { "Advent", "advent" }, { "Nice List", "board" } }) do
            links[#links + 1] = Button(header, link[1], "secondary", function()
                if IsValid(frame) then frame:Remove() end
                X.Menu.Open(link[2])
            end)
        end
    end
    header.Paint = function(_, w, h)
        local x = back:IsVisible() and back:GetWide() + S(12) or 0
        local used = DrawFlakes(x, h / 2, X.Comma(Balance()), jf(20), C.Flake, false)
        draw.SimpleText("Snowflakes", jf(15), x + used + S(7), h / 2, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    header.PerformLayout = function(_, w, h)
        Position(back, 0, 0, S(90), h)
        local right = w
        for i = #links, 1, -1 do
            local b = links[i]
            local width = Width(b.Label, jf(16)) + S(23)
            right = right - width
            Position(b, right, 0, width, h)
            right = right - S(5)
        end
    end
    local catalogue = Catalog(frame, content)
    local detail = Detail(frame, content)
    frame.Detail = detail
    content.PerformLayout = function(_, w, h)
        frame.ShopScale = math.Clamp(math.min(w / 1020, h / 590), 0.75, 1.2)
        frame.Compact = w < 710
        local pad, gap = S(13), S(12)
        local headH = S(34)
        Position(header, pad, pad, w - pad * 2, headH)
        local y = pad + headH + gap
        local space = w - 2 * pad
        local height = h - y - pad
        local split = math.floor(space * 0.55)
        local single = frame.Compact
        catalogue:SetVisible(not single or not frame.Choosing)
        detail:SetVisible(not single or frame.Choosing == true)
        back:SetVisible(single and frame.Choosing == true)
        Position(catalogue, pad, y, single and space or split, height)
        local detailX = single and pad or pad + split + gap
        Position(detail, detailX, y, w - pad - detailX, height)
        catalogue:InvalidateLayout()
        detail:InvalidateLayout()
        header:InvalidateLayout()
    end
    function frame:Select(entry, browse)
        if not entry then return end
        self.Quantity = 1
        self.Selected = entry
        if browse then self.Choosing = true end
        if IsValid(self.Stage.Plate) then self.Stage.Plate:Remove() end
        self.Stage.Plate = Plate(self.Stage, entry, true)
        self.Stage:InvalidateLayout(true)
        self.ContentsButton:SetVisible(HasContents(entry))
        SetStepper(self, entry)
        detail:InvalidateLayout(true)
        content:InvalidateLayout(true)
    end
    local standard, deal
    for _, section in ipairs(frame.Sections) do
        standard = standard or section.items[1]
        for _, entry in ipairs(section.items) do
            if OnDeal(frame, entry) then deal = entry end
        end
    end
    frame:Select(deal or standard)
    local think = frame.Think
    frame.Think = function(s)
        if think then think(s) end
        if previewEnds and RealTime() < previewEnds then return end
        local ply = LocalPlayer()
        if
            not IsValid(s.NPC)
            or not IsValid(ply)
            or ply:GetPos():DistToSqr(s.NPC:GetPos()) > (cfg.UseDistance + 80) ^ 2
        then
            s:Remove()
        end
    end
end


local function ReadState()
    local state = { toys = {} }

    state.deal = net.ReadUInt(8)
    X.Client.balance = net.ReadUInt(32)

    local items = net.ReadUInt(6)
    for i = 1, items do
        if net.ReadBool() then net.ReadUInt(16) end
    end

    if net.ReadBool() then state.exchange = net.ReadUInt(16) end

    for i = 1, net.ReadUInt(6) do
        state.toys[i] = net.ReadBool()
    end

    return state
end

net.Receive(X.Net.Trader, function()
    local open = net.ReadBool()

    if open then
        local npc = net.ReadEntity()
        local state = ReadState()
        local preview = net.ReadBool()
        if preview or IsValid(npc) then T.OpenMenu(npc, state, preview) end
        return
    end

    local state = ReadState()
    if IsValid(T.Menu) then Apply(T.Menu, state) end
end)

local frostyIcon = Material("scb/emojis/snowman.png", "smooth mips")

local ENT = scripted_ents.GetStored("mutiny_xmas_trader")
ENT = ENT and ENT.t

if ENT then
    function ENT:Draw(flags)
        self:DrawModel(flags)

        if not UnifiedNPCOverhead or not UnifiedNPCOverhead.DrawOverhead then return end

        local _, maxs = self:GetModelBounds()

        UnifiedNPCOverhead.DrawOverhead(self, self:GetTitle() ~= "" and self:GetTitle() or T.Cfg().Name, frostyIcon, maxs.z + 10)
    end
end


