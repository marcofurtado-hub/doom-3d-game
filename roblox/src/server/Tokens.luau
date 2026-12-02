-- Fichas: saved per player, free recharge up to a cap, bought with a Developer Product.
-- In Studio without "Enable Studio Access to API Services" the DataStore is unavailable:
-- everything still works for the session, nothing is saved.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Tokens = {}

type Data = { tokens: number, lastRegen: number, wins: number, kills: number, saveOk: boolean }
local data: { [Player]: Data } = {}

local store: DataStore? = nil
local receipts: DataStore? = nil
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore("Fichas_v1")
	end)
	if ok then
		store = res
	end
	local ok2, res2 = pcall(function()
		return DataStoreService:GetDataStore("Recibos_v1")
	end)
	if ok2 then
		receipts = res2
	end
end

local function publish(plr: Player)
	local d = data[plr]
	if not d then
		return
	end
	plr:SetAttribute("Tokens", d.tokens)
	local nextIn = 0
	if d.tokens < Config.FREE_TOKEN_CAP then
		nextIn = math.max(0, Config.TOKEN_REGEN_SECONDS - (os.time() - d.lastRegen))
	end
	plr:SetAttribute("NextToken", nextIn)
	local ls = plr:FindFirstChild("leaderstats")
	if ls then
		(ls:FindFirstChild("Vitorias") :: IntValue).Value = d.wins;
		(ls:FindFirstChild("Abates") :: IntValue).Value = d.kills
	end
end

local function regen(d: Data)
	if d.tokens >= Config.FREE_TOKEN_CAP then
		d.lastRegen = os.time()
		return
	end
	local elapsed = os.time() - d.lastRegen
	local gained = math.floor(elapsed / Config.TOKEN_REGEN_SECONDS)
	if gained > 0 then
		d.tokens = math.min(Config.FREE_TOKEN_CAP, d.tokens + gained)
		d.lastRegen += gained * Config.TOKEN_REGEN_SECONDS
		if d.tokens >= Config.FREE_TOKEN_CAP then
			d.lastRegen = os.time()
		end
	end
end

local function save(plr: Player)
	local d = data[plr]
	if not d or not store or not d.saveOk then
		return
	end
	pcall(function()
		(store :: DataStore):SetAsync("p_" .. plr.UserId, { tokens = d.tokens, lastRegen = d.lastRegen, wins = d.wins, kills = d.kills })
	end)
end

local function load(plr: Player)
	local d: Data = { tokens = Config.START_TOKENS, lastRegen = os.time(), wins = 0, kills = 0, saveOk = store ~= nil }
	if store then
		local ok, saved = pcall(function()
			return (store :: DataStore):GetAsync("p_" .. plr.UserId)
		end)
		if ok and type(saved) == "table" then
			d.tokens = tonumber(saved.tokens) or d.tokens
			d.lastRegen = tonumber(saved.lastRegen) or d.lastRegen
			d.wins = tonumber(saved.wins) or 0
			d.kills = tonumber(saved.kills) or 0
		elseif not ok then
			d.saveOk = false -- never overwrite a save we could not read
		end
	end
	regen(d)
	data[plr] = d

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local k = Instance.new("IntValue")
	k.Name = "Abates"
	k.Parent = ls
	local w = Instance.new("IntValue")
	w.Name = "Vitorias"
	w.Parent = ls
	ls.Parent = plr
	publish(plr)
end

function Tokens.get(plr: Player): number
	local d = data[plr]
	return d and d.tokens or 0
end

function Tokens.spend(plr: Player, n: number): boolean
	local d = data[plr]
	if not d then
		return false
	end
	regen(d)
	if d.tokens < n then
		return false
	end
	local wasFull = d.tokens >= Config.FREE_TOKEN_CAP
	d.tokens -= n
	if wasFull then
		d.lastRegen = os.time() -- the recharge clock starts when you drop below the cap
	end
	publish(plr)
	save(plr)
	return true
end

function Tokens.add(plr: Player, n: number)
	local d = data[plr]
	if not d then
		return
	end
	d.tokens += n
	publish(plr)
	save(plr)
end

function Tokens.addWin(plr: Player)
	local d = data[plr]
	if d then
		d.wins += 1
		publish(plr)
		save(plr)
	end
end

function Tokens.addKill(plr: Player)
	local d = data[plr]
	if d then
		d.kills += 1
		publish(plr)
	end
end

function Tokens.promptPurchase(plr: Player): boolean
	if Config.TOKEN_PRODUCT_ID == 0 then
		return false
	end
	MarketplaceService:PromptProductPurchase(plr, Config.TOKEN_PRODUCT_ID)
	return true
end

function Tokens.start()
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		save(p)
		data[p] = nil
	end)
	game:BindToClose(function()
		for p in data do
			save(p)
		end
	end)
	-- recharge tick + periodic save
	task.spawn(function()
		local n = 0
		while true do
			task.wait(5)
			n += 1
			for p, d in data do
				local before = d.tokens
				regen(d)
				publish(p)
				if d.tokens ~= before or n % 24 == 0 then
					save(p)
				end
			end
		end
	end)
	-- Robux purchase: each receipt is granted exactly once (recorded before granting)
	MarketplaceService.ProcessReceipt = function(info)
		if info.ProductId ~= Config.TOKEN_PRODUCT_ID then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local plr = Players:GetPlayerByUserId(info.PlayerId)
		if not plr or not data[plr] then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local key = "r_" .. info.PurchaseId
		local already = false
		if receipts then
			local ok = pcall(function()
				(receipts :: DataStore):UpdateAsync(key, function(old)
					if old then
						already = true
						return nil
					end
					return true
				end)
			end)
			if not ok then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
		end
		if not already then
			Tokens.add(plr, Config.TOKEN_PRODUCT_AMOUNT)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Tokens
