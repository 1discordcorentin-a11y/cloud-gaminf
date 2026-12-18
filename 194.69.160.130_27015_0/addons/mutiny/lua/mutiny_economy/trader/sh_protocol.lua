-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/trader/sh_protocol.lua
MutinyEconomyTrader = MutinyEconomyTrader or {}
local MET = MutinyEconomyTrader

MET.ProtocolVersion = 3
MET.Net = {
    Open = "MET.Open.v1",
    InventoryRequest = "MET.InventoryRequest.v1",
    InventoryResponse = "MET.InventoryResponse.v1",
    QuoteRequest = "MET.QuoteRequest.v1",
    QuoteResponse = "MET.QuoteResponse.v1",
    QuoteAccept = "MET.QuoteAccept.v1",
    StoreRequest = "MET.StoreRequest.v1",
    StoreResponse = "MET.StoreResponse.v1",
    StoreBuy = "MET.StoreBuy.v1",
    ActionResult = "MET.ActionResult.v1",
}

function MET.CleanText(value, maxLength)
    if not isstring(value) then return "" end
    value = string.gsub(value, "[%c]", " ")
    value = string.Trim(value)
    return string.sub(value, 1, maxLength or 160)
end

