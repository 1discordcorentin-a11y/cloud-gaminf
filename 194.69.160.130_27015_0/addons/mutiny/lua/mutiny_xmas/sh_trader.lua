-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_trader.lua
local X = MutinyXmas

X.Trader = X.Trader or {}

local T = X.Trader

T.KIND_CASE = 0
T.KIND_MYSTERY = 1
T.KIND_ITEM = 2
T.KIND_TOY = 3
T.KIND_EXCHANGE = 4
T.KIND_GIFT = 5

function T.Cfg()
    return X.Config.Trader
end

function T.DealIndex()
    local cfg = T.Cfg()
    if (cfg.Deal.Discount or 0) <= 0 then return 0 end

    local pool = {}
    for index, item in ipairs(cfg.Items) do
        if not item.nodeal then pool[#pool + 1] = index end
    end

    if #pool == 0 then return 0 end

    return pool[X.DayKey() % #pool + 1]
end

function T.ItemPrice(index, dealIndex)
    local cfg = T.Cfg()
    local item = cfg.Items[index]
    if not item then return 0 end
    if index ~= (dealIndex or T.DealIndex()) then return item.price end

    return math.Round(item.price * (1 - cfg.Deal.Discount))
end

function T.ExchangeOpen()
    local ex = T.Cfg().Exchange

    return ex ~= nil and ex.enabled == true and ex.rate > 0 and ex.unit > 0
end

function T.Sections()
    local cfg = T.Cfg()
    local sections = {}

    local cases, wearables = {}, {}
    for index, item in ipairs(cfg.Items) do
        if item.case then
            cases[#cases + 1] = { kind = T.KIND_CASE, index = index, item = item, name = X.CaseName(item.case) or item.name, blurb = item.blurb, price = item.price, case = item.case }
        elseif item.key then
            local name, def = X.ItemName(item.key)
            if def and def.Model then
                wearables[#wearables + 1] = {kind = T.KIND_ITEM, index = index, item = item, key = item.key, name = name, blurb = item.blurb, price = item.price, rarity = def.Rarity, model = def.Model, tint = def.Color}
            end
        elseif item.wrapped and X.Advent.Open_() then
            cases[#cases + 1] = {kind = T.KIND_GIFT, index = index, item = item, name = item.name, blurb = item.blurb, price = item.price, model = item.model, tint = item.tint}
        end
    end

    if cfg.Mystery then
        cases[#cases + 1] = { kind = T.KIND_MYSTERY, index = 0, item = cfg.Mystery, name = cfg.Mystery.name, blurb = cfg.Mystery.blurb, price = cfg.Mystery.price, model = cfg.Mystery.model }
    end

    sections[#sections + 1] = { label = "Gifts", items = cases }
    if #wearables > 0 then sections[#sections + 1] = { label = "Outfitters", items = wearables } end

    local toys = {}
    for index, toy in ipairs(cfg.Toys) do
        toys[#toys + 1] = { kind = T.KIND_TOY, index = index, item = toy, name = toy.name, blurb = toy.blurb, price = toy.price, model = X.TraderToyModel and X.TraderToyModel(toy) or toy.model }
    end

    if #toys > 0 then
        sections[#sections + 1] = { label = "Toys", items = toys }
    end

    if T.ExchangeOpen() then
        sections[#sections + 1] = { label = "Exchange", items = {
            { kind = T.KIND_EXCHANGE, index = 0, item = cfg.Exchange, name = cfg.Exchange.name, blurb = cfg.Exchange.blurb, price = cfg.Exchange.rate * cfg.Exchange.unit, model = cfg.Exchange.model },
        } }
    end

    return sections
end

local ENT = {}
ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "Santa's Workshop"
ENT.Category = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.AutomaticFrameAdvance = true

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "Title")
end

if SERVER then
    function ENT:Initialize()
        local cfg = T.Cfg()
        local model = util.IsValidModel(cfg.Model) and cfg.Model or cfg.FallbackModel

        self:SetModel(model)
        self:SetHullType(HULL_HUMAN)
        self:SetHullSizeNormal()
        self:SetNPCState(NPC_STATE_SCRIPT)
        self:SetSolid(SOLID_BBOX)
        self:CapabilitiesAdd(CAP_ANIMATEDFACE + CAP_TURN_HEAD)
        self:SetUseType(SIMPLE_USE)
        self:DropToFloor()
        self:SetTitle(cfg.Name)

        local seq = self:LookupSequence(cfg.Idle or "idle_all_01")
        if seq and seq > 0 then self:ResetSequence(seq) end
    end

    function ENT:AcceptInput(name, activator)
        if name == "Use" and IsValid(activator) and activator:IsPlayer() then
            T.Open(activator, self)
        end
    end

    function ENT:OnTakeDamage()
        return 0
    end
else
    function ENT:Draw()
        self:DrawModel()
    end
end

scripted_ents.Register(ENT, "mutiny_xmas_trader")

