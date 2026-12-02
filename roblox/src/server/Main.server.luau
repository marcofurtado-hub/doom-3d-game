-- Round loop: intermission -> PvE (free, co-op waves) -> intermission -> PvP (costs a token) -> ...
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Arena = require(script.Parent.Arena)
local Tokens = require(script.Parent.Tokens)
local Combat = require(script.Parent.Combat)
local Monsters = require(script.Parent.Monsters)

-- remotes -------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
for _, n in { "Fire", "Tracer", "Hitmark", "Announce", "Feed", "BuyTokens", "Thunder" } do
	local r = Instance.new("RemoteEvent")
	r.Name = n
	r.Parent = remotes
end
remotes.Parent = ReplicatedStorage
local Announce = remotes.Announce :: RemoteEvent
local Feed = remotes.Feed :: RemoteEvent

Players.RespawnTime = Config.RESPAWN_TIME
Players.CharacterAutoLoads = true

Arena.build()
Arena.lightningLoop(function()
	(remotes.Thunder :: RemoteEvent):FireAllClients()
end)
Tokens.start()
Combat.start(remotes)

local function phase(): string
	return Workspace:GetAttribute("Phase") or "Intermission"
end
local function setPhase(p: string)
	Workspace:SetAttribute("Phase", p)
	Workspace:SetAttribute("Wave", 0)
	Workspace:SetAttribute("BossHP", 0)
end
local function announce(title: string, sub: string, secs: number)
	Announce:FireAllClients(title, sub, secs)
end

Combat.canDamagePlayers = function(a: Player, b: Player): boolean
	return phase() == "PvP" and a:GetAttribute("InRound") == true and b:GetAttribute("InRound") == true and a ~= b
end
Combat.canShoot = function(p: Player): boolean
	return not (phase() == "PvP" and p:GetAttribute("InRound") ~= true)
end

local BuyTokens = remotes.BuyTokens :: RemoteEvent
BuyTokens.OnServerEvent:Connect(function(p)
	if not Tokens.promptPurchase(p) then
		Announce:FireClient(p, "LOJA FECHADA", "A compra de fichas ainda não foi configurada", 3)
	end
end)

-- spawning ------------------------------------------------------------------
local function spawnFor(p: Player): CFrame
	if phase() == "PvP" and p:GetAttribute("InRound") ~= true then
		return CFrame.new(Arena.STAND + Vector3.new(0, 3, (math.random() - 0.5) * 40)) * CFrame.Angles(0, math.rad(90), 0)
	end
	-- the open spot farthest from everybody else
	local others = {}
	for _, o in Players:GetPlayers() do
		local r = o ~= p and o.Character and o.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			table.insert(others, r.Position)
		end
	end
	local best, bestD = Arena.randomSpawn(), -1
	for _ = 1, 10 do
		local c = Arena.randomSpawn()
		local m = math.huge
		for _, o in others do
			m = math.min(m, (o - c.Position).Magnitude)
		end
		if m > bestD then
			best, bestD = c, m
		end
	end
	return best
end

local function onCharacter(p: Player, ch: Model)
	local hum = ch:WaitForChild("Humanoid") :: Humanoid
	ch:WaitForChild("HumanoidRootPart")
	task.defer(function()
		ch:PivotTo(spawnFor(p))
	end)
	local ff = Instance.new("ForceField")
	ff.Visible = true
	ff.Parent = ch
	task.delay(2, function()
		ff:Destroy()
	end)
	hum.Died:Connect(function()
		if phase() ~= "PvP" or p:GetAttribute("InRound") ~= true then
			return
		end
		local tag = hum:GetAttribute("LastAttacker")
		local killer = tag and Players:GetPlayerByUserId(tag :: number) or nil
		if killer and killer ~= p and killer:GetAttribute("InRound") == true then
			killer:SetAttribute("RoundKills", (killer:GetAttribute("RoundKills") or 0) + 1)
			Tokens.addKill(killer)
			Feed:FireAllClients(killer.DisplayName, p.DisplayName)
		else
			Feed:FireAllClients("", p.DisplayName)
		end
	end)
end

local function onPlayer(p: Player)
	p:SetAttribute("InRound", false)
	p:SetAttribute("RoundKills", 0)
	p.CharacterAdded:Connect(function(ch)
		onCharacter(p, ch)
	end)
	if p.Character then
		task.spawn(onCharacter, p, p.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	onPlayer(p)
end

Monsters.onKilled = function(m: Model, killer: Player?)
	local def = Config.MONSTERS[m:GetAttribute("Monster") :: string]
	if killer then
		Tokens.addKill(killer)
		killer:SetAttribute("RoundKills", (killer:GetAttribute("RoundKills") or 0) + 1)
	end
	Feed:FireAllClients(killer and killer.DisplayName or "", def and def.name or "?")
end

-- rounds --------------------------------------------------------------------
local function countdown(seconds: number, stop: (() -> boolean)?): boolean
	for t = seconds, 0, -1 do
		Workspace:SetAttribute("TimeLeft", t)
		if stop and stop() then
			return true
		end
		task.wait(1)
	end
	return false
end

local function playerPositions(): { Vector3 }
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			table.insert(out, r.Position)
		end
	end
	return out
end

local function runPvE()
	setPhase("PvE")
	for _, p in Players:GetPlayers() do
		p:SetAttribute("RoundKills", 0)
	end
	announce("SOBREVIVÊNCIA", "Todos contra os monstros · grátis", 3)
	local deadline = os.clock() + Config.PVE_TIME_LIMIT
	local cleared = true
	for wave = 1, Config.PVE_WAVES do
		Workspace:SetAttribute("Wave", wave)
		local last = wave == Config.PVE_WAVES
		announce("ONDA " .. wave, last and "O CHEFÃO VEM AÍ" or "", 2.5)
		task.wait(2.5)
		local np = #Players:GetPlayers()
		local count = 6 + wave * 4 + math.max(0, np - 1) * 3
		local pool = { "capetinha" }
		if wave >= 2 then
			table.insert(pool, "brutamonte")
			table.insert(pool, "olhudo")
		end
		if last then
			Monsters.spawn("chefao", Arena.edgeSpawn(playerPositions()))
		end
		local spawned = 0
		while os.clock() < deadline do
			if spawned < count and Monsters.count() < 24 then
				Monsters.spawn(pool[math.random(#pool)], Arena.edgeSpawn(playerPositions()))
				spawned += 1
			end
			local boss = Monsters.boss()
			if boss then
				local h = boss:FindFirstChildOfClass("Humanoid")
				Workspace:SetAttribute("BossHP", h and h.Health / h.MaxHealth or 0)
			else
				Workspace:SetAttribute("BossHP", 0)
			end
			Workspace:SetAttribute("TimeLeft", math.max(0, math.floor(deadline - os.clock())))
			if spawned >= count and Monsters.count() == 0 then
				break
			end
			if #Players:GetPlayers() == 0 then
				break
			end
			task.wait(0.6)
		end
		if os.clock() >= deadline then
			cleared = false
			break
		end
	end
	Monsters.clear()
	if cleared then
		announce("A PRACINHA SOBREVIVEU", "Próxima: PvP valendo ficha", 4)
	else
		announce("TEMPO ESGOTADO", "Os monstros venceram dessa vez", 4)
	end
	task.wait(4)
end

local function runPvP(inRound: { Player })
	setPhase("PvP")
	Workspace:SetAttribute("KillTarget", Config.PVP_KILL_TARGET)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("RoundKills", 0)
		p:LoadCharacter()
	end
	announce("PvP · TODOS CONTRA TODOS", "Primeiro a " .. Config.PVP_KILL_TARGET .. " abates vence", 3)
	countdown(Config.PVP_DURATION, function()
		local alive = 0
		for _, p in inRound do
			if p.Parent then
				alive += 1
				if (p:GetAttribute("RoundKills") or 0) >= Config.PVP_KILL_TARGET then
					return true
				end
			end
		end
		return alive < 2
	end)
	local winner, best, tie = nil, 0, false
	for _, p in inRound do
		if p.Parent then
			local k = p:GetAttribute("RoundKills") or 0
			if k > best then
				winner, best, tie = p, k, false
			elseif k == best and k > 0 then
				tie = true
			end
		end
	end
	if winner and not tie then
		Tokens.addWin(winner)
		announce("VENCEDOR: " .. winner.DisplayName, best .. " abates · +1 vitória no ranking", 5)
	else
		announce("EMPATE", "Ninguém levou essa", 4)
	end
	setPhase("Results")
	task.wait(5)
	for _, p in Players:GetPlayers() do
		p:SetAttribute("InRound", false)
		p:LoadCharacter()
	end
end

task.spawn(function()
	local nextMode = "PvE"
	while true do
		setPhase("Intermission")
		Workspace:SetAttribute("NextMode", nextMode)
		countdown(Config.INTERMISSION)
		if #Players:GetPlayers() == 0 then
			task.wait(2)
			continue
		end
		if nextMode == "PvP" then
			local paid = {}
			for _, p in Players:GetPlayers() do
				if Tokens.spend(p, Config.PVP_ENTRY_COST) then
					p:SetAttribute("InRound", true)
					table.insert(paid, p)
				else
					p:SetAttribute("InRound", false)
					Announce:FireClient(p, "SEM FICHAS", "Você assiste da arquibancada nesta rodada", 4)
				end
			end
			if #paid < Config.MIN_PLAYERS_PVP then
				for _, p in paid do
					Tokens.add(p, Config.PVP_ENTRY_COST) -- refund
					p:SetAttribute("InRound", false)
				end
				announce("PvP CANCELADO", "Precisa de " .. Config.MIN_PLAYERS_PVP .. " jogadores com ficha · ficha devolvida", 4)
				task.wait(4)
			else
				runPvP(paid)
			end
			nextMode = "PvE"
		else
			runPvE()
			nextMode = #Players:GetPlayers() >= Config.MIN_PLAYERS_PVP and "PvP" or "PvE"
		end
	end
end)
