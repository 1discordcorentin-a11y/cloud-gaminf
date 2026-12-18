-- oink.industries
-- lua source: addons/mutiny/lua/zbot/generic/sh_coinbase.lua
zbf = zbf or {}
zbf.Coinbase = zbf.Coinbase or {}

zbf.Coinbase.List = zbf.Coinbase.List or {}
zbf.Coinbase.ShortToID = zbf.Coinbase.ShortToID or {}
function zbf.Coinbase.Reg(url,hist_url,OnCatch,OnCatchHist,short)
	local id = table.insert(zbf.Coinbase.List,{
		url = url,
		OnCatch = OnCatch,

		hist_url = hist_url,
		OnCatchHist = OnCatchHist,

		short = short,

	})
	zbf.Coinbase.ShortToID[short] = id
end
function zbf.Coinbase.Get(id) return zbf.Coinbase.List[id] end

local function IsValidPrice(n)
	n = tonumber(n)
	return n and n == n and n ~= math.huge and n ~= -math.huge and n > 0, n
end

function zbf.Coinbase.Fetch(id)
	local data = zbf.Coinbase.Get(id)
	if data == nil then return end
	if data.url == nil then return end

	http.Fetch(data.url, function(bod)
		if bod == nil then
			zbf.Print("zbf.Coinbase.Fetch " .. data.short .. " JSON INVALID!")
			return
		end
		local respone = util.JSONToTable(bod)
		if respone == nil then
			zbf.Print("zbf.Coinbase.Fetch " .. data.short .. " TABLE INVALID!")
			return
		end
		if respone.data == nil then
			zbf.Print("zbf.Coinbase.Fetch " .. data.short .. " DATA INVALID!")
			return
		end

		local ok, val = IsValidPrice(respone.data.amount)
		if not ok then
			zbf.Print("zbf.Coinbase.Fetch " .. data.short .. " INVALID PRICE!")
			return
		end

		data.CachedVar = val

		pcall(data.OnCatch,val)

		if SERVER then
			net.Start("zbf_coinbase_update")
			net.WriteDouble(val)
			net.WriteUInt(id,8)
			net.Broadcast()
		end
	end,function(error)
		zbf.Print("zbf.Coinbase.Fetch " .. data.short .. " " .. error)
	end)

	http.Fetch(data.hist_url, function(bod)
		if bod == nil then return end
		local respone = util.JSONToTable(bod)
		if respone == nil then return end
		if respone.data == nil then return end
		if respone.data.prices == nil or #respone.data.prices == 0 then return end

		local ok, val = IsValidPrice(respone.data.prices[#respone.data.prices].price)
		if not ok then return end

		data.HistoricCachedVar = val

		data.HistoricCache = respone.data

		pcall(data.OnCatchHist,val)

		if SERVER then
			net.Start("zbf_coinbase_update_hist")
			net.WriteDouble(val)
			net.WriteUInt(id,8)
			net.Broadcast()
		end
	end,function(error)
		zbf.Print("zbf.Coinbase.Fetch " .. data.short .. " " .. error)
	end)
end

if SERVER then
	util.AddNetworkString("zbf_coinbase_update")
	util.AddNetworkString("zbf_coinbase_update_hist")
	util.AddNetworkString("zbf_coinbase_full")

	zbf.Coinbase.FirstTimeLoaded = false

	local LOCK_PATH = "zbf/locked_prices.txt"
	file.CreateDir("zbf")

	local function CleanPrice(n)
		n = tonumber(n)
		if not n or n ~= n or n == math.huge or n == -math.huge or n <= 0 then return nil end
		return n
	end

	function zbf.Coinbase.SaveLockedPrices()
		local out = {}
		for id, v in pairs(zbf.Coinbase.List) do
			local cur = CleanPrice(v.CachedVar)
			if v.short and cur then
				out[v.short] = {
					current = cur,
					historic = CleanPrice(v.HistoricCachedVar),
				}
			end
		end
		file.Write(LOCK_PATH, util.TableToJSON(out, true))
		zbf.Print("Locked crypto prices saved to data/" .. LOCK_PATH)
	end

	function zbf.Coinbase.LoadLockedPrices()
		if not file.Exists(LOCK_PATH, "DATA") then return false end
		local raw = file.Read(LOCK_PATH, "DATA")
		if not raw or raw == "" then return false end
		local data = util.JSONToTable(raw)
		if not data then return false end

		local loadedAny = false
		for id, v in pairs(zbf.Coinbase.List) do
			local saved = data[v.short]
			if not saved then continue end

			local cur = tonumber(saved.current)
			if cur and cur == cur and cur ~= math.huge and cur ~= -math.huge and cur > 0 then
				v.CachedVar = cur
				pcall(v.OnCatch, cur)
				loadedAny = true
			end

			local hist = tonumber(saved.historic)
			if hist and hist == hist and hist ~= math.huge and hist ~= -math.huge and hist > 0 then
				v.HistoricCachedVar = hist
				pcall(v.OnCatchHist, hist)
			end
		end

		if loadedAny then
			zbf.Coinbase.FirstTimeLoaded = true
			zbf.Print("Loaded locked crypto prices from data/" .. LOCK_PATH)
		end
		return loadedAny
	end

	function zbf.Coinbase.FetchAll()
		if zbf.Coinbase.LoadLockedPrices() then return end

		local NextUpdate = 0
		local delay = zbf.config.Crypto.http_delay
		for id,_ in pairs(zbf.Coinbase.List) do
			timer.Simple(delay,function()

				zbf.Coinbase.Fetch(id)

				NextUpdate = NextUpdate + 1
				if NextUpdate >= 10 then
					NextUpdate = 0
				end

				if id >= table.Count(zbf.Coinbase.List) then
					zbf.Coinbase.FirstTimeLoaded = true
				end
			end)
			delay = delay + zbf.config.Crypto.http_delay
		end

		timer.Simple(delay + 60, function()
			zbf.Coinbase.SaveLockedPrices()
		end)
	end

	zclib.Timer.Remove("zbf_coinbase_update")

	timer.Simple(5,function() zbf.Coinbase.FetchAll() end)

	concommand.Add("zbf_relock_prices", function(ply)
		if IsValid(ply) and not zclib.Player.IsAdmin(ply) then return end
		if file.Exists(LOCK_PATH, "DATA") then file.Delete(LOCK_PATH) end
		for id, v in pairs(zbf.Coinbase.List) do
			v.CachedVar = nil
			v.HistoricCachedVar = nil
		end
		zbf.Coinbase.FirstTimeLoaded = false
		zbf.Coinbase.FetchAll()
		if IsValid(ply) then
			zclib.Notify(ply, "Refetching and re-locking crypto prices...", 0)
		end
	end)

	function zbf.Coinbase.OnJoin(ply)

		zbf.Print("Send coinbase data to > " .. ply:Nick())

		local send = {}
		for id,v in pairs(zbf.Coinbase.List) do
			if v == nil then continue end
			if v.CachedVar or v.HistoricCachedVar then
				send[#send + 1] = {id = id, cur = v.CachedVar, hist = v.HistoricCachedVar}
			end
		end

		net.Start("zbf_coinbase_full")
		net.WriteUInt(#send,16)
		for _,e in ipairs(send) do
			net.WriteUInt(e.id,8)
			net.WriteBool(e.cur ~= nil)
			if e.cur ~= nil then net.WriteDouble(e.cur) end
			net.WriteBool(e.hist ~= nil)
			if e.hist ~= nil then net.WriteDouble(e.hist) end
		end
		net.Send(ply)
	end
else
	net.Receive("zbf_coinbase_update", function()
		local val = net.ReadDouble()
		local id = net.ReadUInt(8)

		val = math.Round(val,zbf.Currency.GetPrecision(id))

		local data = zbf.Coinbase.Get(id)
		if data == nil then return end

		data.CachedVar = val
		pcall(data.OnCatch,val)
	end)

	net.Receive("zbf_coinbase_update_hist", function()
		local val = net.ReadDouble()
		local id = net.ReadUInt(8)

		val = math.Round(val,zbf.Currency.GetPrecision(id))

		local data = zbf.Coinbase.Get(id)
		if data == nil then return end

		data.HistoricCachedVar = val
		pcall(data.OnCatchHist,val)
	end)

	net.Receive("zbf_coinbase_full", function()
		local count = net.ReadUInt(16)
		for i = 1, count do
			local id = net.ReadUInt(8)

			local hasCur = net.ReadBool()
			local cur
			if hasCur then cur = net.ReadDouble() end

			local hasHist = net.ReadBool()
			local hist
			if hasHist then hist = net.ReadDouble() end

			local data = zbf.Coinbase.Get(id)
			if data == nil then continue end

			if hasCur then
				local val = math.Round(cur,zbf.Currency.GetPrecision(id))
				data.CachedVar = val
				pcall(data.OnCatch,val)
			end

			if hasHist then
				local val = math.Round(hist,zbf.Currency.GetPrecision(id))
				data.HistoricCachedVar = val
				pcall(data.OnCatchHist,val)
			end
		end
	end)

	zbf.Coinbase.HistoricData = {}
	function zbf.Coinbase.FetchHistoricData(short, period, OnFetched, OnFail)

		if zbf.Coinbase.HistoricData[short] and zbf.Coinbase.HistoricData[short][period] and CurTime() < zbf.Coinbase.HistoricData[short][period].NextFetch then
			pcall(OnFetched, zbf.Coinbase.HistoricData[short][period].Data)
			return
		end

		http.Fetch("https://api.coinbase.com/v2/prices/" .. short .. "-" .. (zclib.config.Currency == "€" and "EUR" or "USD") .. "/historic?period=" .. period, function(bod)
			if bod == nil then return end
			local respone = util.JSONToTable(bod)
			if respone == nil then return end
			if respone.data == nil then return end

			if zbf.Coinbase.HistoricData[short] == nil then zbf.Coinbase.HistoricData[short] = {} end

			zbf.Coinbase.HistoricData[short][period] = {
				Data = respone.data,
				NextFetch = CurTime() + 600
			}

			pcall(OnFetched, respone.data)
		end, function(error)
			pcall(OnFail, error)
		end)
	end
end

