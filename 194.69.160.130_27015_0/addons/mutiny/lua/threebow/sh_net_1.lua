-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_net.lua

local meta = {}
meta.__index = meta

if(SERVER) then
	function meta:Send(target, ...)
		net.Start(self.Name)
		self:Write(...)
		net.Send(target)
	end
else
	function meta:Send(...)
		net.Start(self.Name)
		self:Write(...)
		net.SendToServer()
	end
end

function meta:Broadcast(...)
	net.Start(self.Name)
	self:Write(...)
	net.Broadcast()
end

function meta:Read()
	local tbl = {}
	for k, reader in ipairs(self.ReadersTbl || {}) do
		local val = reader()
		assert(val != nil, "The net reader " .. self.Name .. " returned nil for one of the reader functions!")
		tbl[k] = val
	end
	return tbl
end

function meta:Write(...)
	local inputs = {...}
	for k, writer in ipairs(self.WritersTbl || {}) do
		writer(inputs[k])
	end
end

function meta:Callback(callback)
	self.CallbackFn = callback
	return self
end

function meta:Verify(verify, response)
	self.VerifyFn = verify
	self.VerifyResponse = response
	return self
end

function meta:RegisterReceiver()
	net.Receive(self.Name, function(len, ply)
		if(SERVER && !self.CallbackFn) then return end
		local tbl = self:Read()

		if(self.VerifyFn && !self.VerifyFn(ply, unpack(tbl))) then
			if(self.VerifyResponse) then self.VerifyResponse(ply, unpack(tbl)) end
			return
		end

		assert(self.CallbackFn, "Net message "..self.Name.." does not have a callback function!")

		if(SERVER) then
			self.CallbackFn(ply, unpack(tbl))
		else
			self.CallbackFn(unpack(tbl))
		end
	end)
end

function meta:Readers(...)
	self.ReadersTbl = {...}

	for k, fn in ipairs(self.ReadersTbl) do
		if(fn == nil) then
			error("Reader function "..k.." is nil on "..self.Name.."!")
		end
	end

	return self
end

function meta:Writers(...)
	self.WritersTbl = {...}

	for k, fn in ipairs(self.WritersTbl) do
		if(fn == nil) then
			error("Writer function "..k.." is nil on "..self.Name.."!")
		end
	end

	return self
end

function Threebow.NetMessage(name, readers, writers)
	local msg = setmetatable({
		Name = name
	}, meta)

	msg:RegisterReceiver()

	return msg
end

function Threebow.RegisterNet(name)
	if(SERVER) then util.AddNetworkString(name) end
	return Threebow.NetMessage(name)
end

function Threebow.IntReader(size)
	return function() return net.ReadInt(size) end
end

function Threebow.IntWriter(size)
	return function(val) net.WriteInt(val, size) end
end

function Threebow.UIntReader(size)
	return function() return net.ReadUInt(size) end
end

function Threebow.UIntWriter(size)
	return function(val) net.WriteUInt(val, size) end
end
