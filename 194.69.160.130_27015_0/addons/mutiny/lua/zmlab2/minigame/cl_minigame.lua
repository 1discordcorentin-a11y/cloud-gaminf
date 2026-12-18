-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/minigame/cl_minigame.lua
if not CLIENT then return end
zmlab2 = zmlab2 or {}
zmlab2.MiniGame = zmlab2.MiniGame or {}

local Challenges = {}

net.Receive("zmlab2.MiniGame.GameID", function(len)
    zclib.Debug_Net("zmlab2.MiniGame.GameID",len)

	local MiniGame_Ent = net.ReadEntity()
	local GameID = net.ReadString()
	if MiniGame_Ent and IsValid(MiniGame_Ent) and MiniGame_Ent:IsValid() and GameID then
		MiniGame_Ent.GameID = GameID
	end
end)

net.Receive("zmlab2_MiniGame", function(len)
    zclib.Debug_Net("zmlab2_MiniGame",len)

	local GameID = net.ReadString()
    local MiniGame_Ent = net.ReadEntity()

	local c = { id = net.ReadUInt(32), start = net.ReadDouble(), data = {}, times = {}, picks = {} }
	for i = 1, net.ReadUInt(3) do c.data[i] = net.ReadUInt(4) end
	c.open = CurTime() - c.start
	Challenges[MiniGame_Ent] = c

	zmlab2.MiniGame.List[GameID]:OnStart(MiniGame_Ent,ply)

	zmlab2.MiniGame.List[GameID]:Interface(MiniGame_Ent,ply)
end)

function zmlab2.MiniGame.Data(Machine)
	return Challenges[Machine].data
end

function zmlab2.MiniGame.Input(Machine,Pick)
	local c = Challenges[Machine]
	if c == nil or #c.times >= 7 then return end
	c.times[#c.times + 1] = CurTime() - c.start
	c.picks[#c.picks + 1] = Pick or 0
end

function zmlab2.MiniGame.Finish(GameID,Machine,Result)

	zmlab2.MiniGame.List[ GameID ]:OnFinish(Machine, LocalPlayer(), Result)

	local c = Challenges[Machine]
	if c == nil then return end
	Challenges[Machine] = nil

	net.Start("zmlab2_MiniGame")
	net.WriteUInt(c.id, 32)
	net.WriteDouble(c.open)
	net.WriteUInt(#c.times, 3)
	for i = 1, #c.times do net.WriteDouble(c.times[i]) end
	net.WriteUInt(#c.picks, 3)
	for i = 1, #c.picks do net.WriteUInt(c.picks[i], 4) end
	net.SendToServer()
end

