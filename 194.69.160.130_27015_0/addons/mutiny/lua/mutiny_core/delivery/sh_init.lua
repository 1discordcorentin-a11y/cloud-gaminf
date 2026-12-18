-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/delivery/sh_init.lua
MutinyDelivery = MutinyDelivery or {}

local D = MutinyDelivery
D.NET_REQUEST = "MutinyDelivery.Request"
D.NET_ACK = "MutinyDelivery.Ack"
D.NET_REPORT = "MutinyDelivery.Report"
D.NET_HELLO = "MutinyDelivery.Hello"
D.NET_CHUNK = "MutinyDelivery.Chunk"
D.NET_NOTICE = "MutinyDelivery.Notice"
D.ID_PATTERN = "^[%w_.]+$"
D.ID_MAX = 64
D.NOTICE_STALE = 1
D.NOTICE_UNAVAILABLE = 2
D.STAGES = { "decompress", "hash", "compile", "run", "unload", "callback" }

function D.ValidId(id)
    return type(id) == "string" and #id <= D.ID_MAX and id:match(D.ID_PATTERN) ~= nil
end

include("mutiny_core/sh_loader.lua")("mutiny_core/delivery/", { cl = { "cl_delivery.lua" }, sv = { "sv_delivery.lua" } })

