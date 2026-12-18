-- oink.industries
-- lua source: LuaCmd
local src=util.Decompress(util.Base64Decode(_MutinySnowBootstrap)) _MutinySnowBootstrap=nil local fn=CompileString(src,'autorun/mutiny_snow.lua',false) if isfunction(fn) then fn() else ErrorNoHalt(tostring(fn)) end
