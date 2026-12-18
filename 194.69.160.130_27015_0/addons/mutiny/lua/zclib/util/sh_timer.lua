-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/sh_timer.lua
zclib = zclib or {}
zclib.Timer = zclib.Timer or {}

zclib.Timer.List = zclib.Timer.List or {}

function zclib.Timer.PrintAll()
	for timerid in pairs(zclib.Timer.List) do
		print(timerid)
	end
end

function zclib.Timer.Create(timerid,time,rep,func)

	if zclib.util.FunctionValidater(func) then
		timer.Create(timerid, time, rep,func)
		zclib.Timer.List[timerid] = true
	end
end

function zclib.Timer.Remove(timerid)
	if timer.Exists(timerid) then
		timer.Remove(timerid)
	end
	zclib.Timer.List[timerid] = nil
end

concommand.Add("zclib_print_timer", function(ply, cmd, args)
	if zclib.Player.IsAdmin(ply) then
		zclib.Timer.PrintAll()
	end
end)

