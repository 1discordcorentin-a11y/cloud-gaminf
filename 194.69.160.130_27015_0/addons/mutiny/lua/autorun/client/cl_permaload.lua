-- oink.industries
-- lua source: addons/mutiny/lua/autorun/client/cl_permaload.lua

local pairs = pairs

if not PermaProps then PermaProps = {} end

print("---------------------------------")
print("| Loading ClientSide PermaProps |")
print("---------------------------------")

for k, v in pairs(file.Find("permaprops/cl_*.lua", "LUA")) do

	include("permaprops/".. v)
	print("permaprops/".. v)

end

print("---------------------------------")
print("| Loading Shared PermaProps |")
print("---------------------------------")

for k, v in pairs(file.Find("permaprops/sh_*.lua", "LUA")) do

	include("permaprops/".. v)
	print("permaprops/".. v)

end

print("---------------------------------")
