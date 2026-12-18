-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/shop/cl_shop.lua
zgo2 = zgo2 or {}
zgo2.Shop = zgo2.Shop or {}

net.Receive("zgo2.Shop.Update", function(len,ply)
    zclib.Debug_Net("zgo2.Shop.Update", len)

	local ent = net.ReadEntity()
	if not IsValid(ent) then return end
	if not ent:IsValid() then return end

	local price = net.ReadUInt(32)
	if not price then return end

	ent.zgo2_shop_price = price
end)

