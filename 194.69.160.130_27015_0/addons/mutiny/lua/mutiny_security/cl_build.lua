-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_security/cl_build.lua
hook.Add("InitPostEntity", "MutinySecurity.Hello", function()
    net.Start("MutinySecurity.Hello")
    net.WriteString(MutinySecurity.Build)
    net.SendToServer()
end)

