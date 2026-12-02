-- Client: first-person guns, fast tracers, HUD, sounds, monster limb animation.
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Fire = Remotes:WaitForChild("Fire") :: RemoteEvent
local Tracer = Remotes:WaitForChild("Tracer") :: RemoteEvent
local Hitmark = Remotes:WaitForChild("Hitmark") :: RemoteEvent
local Announce = Remotes:WaitForChild("Announce") :: RemoteEvent
local Feed = Remotes:WaitForChild("Feed") :: RemoteEvent
local BuyTokens = Remotes:WaitForChild("BuyTokens") :: RemoteEvent
local Thunder = Remotes:WaitForChild("Thunder") :: RemoteEvent

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
UserInputService.MouseIconEnabled = false

local fx = Instance.new("Folder")
fx.Name = "ClientFX"
fx.Parent = Workspace

-- sounds ----------------------------------------------------------------------
local function sound(name: string, volume: number, at: Vector3?)
	local id = Config.SOUNDS[name]
	if not id or id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = 0.92 + math.random() * 0.16 -- no two shots sound the same
	if at then
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
		p.Size = Vector3.one
		p.Position = at
		p.Parent = fx
		s.Parent = p
		s.RollOffMaxDistance = 300
		s.Ended:Connect(function()
			p:Destroy()
		end)
		Debris:AddItem(p, 6)
	else
		s.Parent = SoundService
		s.Ended:Connect(function()
			s:Destroy()
		end)
		Debris:AddItem(s, 6)
	end
	s:Play()
end
if Config.MUSIC ~= "" then
	local m = Instance.new("Sound")
	m.SoundId = Config.MUSIC
	m.Looped = true
	m.Volume = 0.35
	m.Parent = SoundService
	m:Play()
end
Thunder.OnClientEvent:Connect(function()
	sound("thunder", 0.8)
end)

-- view-model guns (blocky, local only) ---------------------------------------------
local GUN_PLANS = {
	-- {size, offset, colour, material?} ; the part named Tip marks the muzzle
	[1] = {
		{ Vector3.new(0.28, 0.32, 1.3), Vector3.new(0, 0.05, -0.4), Color3.fromRGB(60, 62, 70) },
		{ Vector3.new(0.3, 0.12, 1.32), Vector3.new(0, 0.26, -0.4), Color3.fromRGB(34, 34, 38) },
		{ Vector3.new(0.24, 0.6, 0.32), Vector3.new(0, -0.35, 0.05), Color3.fromRGB(70, 44, 28), Enum.Material.Wood },
		{ Vector3.new(0.12, 0.12, 0.12), Vector3.new(0, 0.08, -1.1), Color3.fromRGB(20, 20, 20), nil, "Tip" },
	},
	[2] = {
		{ Vector3.new(0.34, 0.3, 2.2), Vector3.new(0, 0.1, -0.9), Color3.fromRGB(58, 58, 64), Enum.Material.Metal },
		{ Vector3.new(0.3, 0.26, 1), Vector3.new(0, -0.14, -0.9), Color3.fromRGB(110, 70, 38), Enum.Material.Wood },
		{ Vector3.new(0.3, 0.36, 0.9), Vector3.new(0, -0.1, 0.45), Color3.fromRGB(96, 60, 32), Enum.Material.Wood },
		{ Vector3.new(0.12, 0.12, 0.12), Vector3.new(0, 0.12, -2.05), Color3.fromRGB(20, 20, 20), nil, "Tip" },
	},
	[3] = {
		{ Vector3.new(0.5, 0.5, 1.4), Vector3.new(0, 0, -0.4), Color3.fromRGB(52, 54, 60), Enum.Material.Metal },
		{ Vector3.new(0.36, 0.36, 1.3), Vector3.new(0, 0.02, -1.6), Color3.fromRGB(80, 82, 90), Enum.Material.Metal },
		{ Vector3.new(0.5, 0.16, 0.6), Vector3.new(0, 0.33, -0.2), Color3.fromRGB(230, 190, 40) },
		{ Vector3.new(0.3, 0.55, 0.3), Vector3.new(0, -0.45, 0), Color3.fromRGB(34, 34, 38) },
		{ Vector3.new(0.12, 0.12, 0.12), Vector3.new(0, 0.02, -2.3), Color3.fromRGB(20, 20, 20), nil, "Tip" },
	},
}
local guns: { [number]: Model } = {}
for id, plan in GUN_PLANS do
	local m = Instance.new("Model")
	m.Name = "Gun" .. id
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(0.1, 0.1, 0.1)
	base.Transparency = 1
	base.Anchored, base.CanCollide, base.CanQuery, base.CastShadow = true, false, false, false
	base.Parent = m
	m.PrimaryPart = base
	for _, pc in plan do
		local p = Instance.new("Part")
		p.Size = pc[1]
		p.Color = pc[3]
		p.Material = pc[4] or Enum.Material.SmoothPlastic
		p.Name = pc[5] or "Body"
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
		p.CFrame = CFrame.new(pc[2])
		p.Parent = m
	end
	-- pieces are placed relative to the origin; PivotTo moves the whole gun
	m:PivotTo(CFrame.new())
	guns[id] = m
end
local flash = Instance.new("Part")
flash.Size = Vector3.new(0.5, 0.5, 0.5)
flash.Material = Enum.Material.Neon
flash.Color = Color3.fromRGB(255, 210, 120)
flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CastShadow = true, false, false, false
flash.Transparency = 1
local flashLight = Instance.new("PointLight")
flashLight.Color = flash.Color
flashLight.Range = 16
flashLight.Brightness = 0
flashLight.Parent = flash
flash.Parent = camera

local current = 1
local function equip(id: number)
	current = id
	for gid, g in guns do
		g.Parent = gid == id and camera or nil
	end
end
equip(1)

-- shooting ----------------------------------------------------------------------
local firing, nextShot, recoil, kickBack, raise = false, 0, 0, 0, 0
local tracers: { { part: BasePart, from: Vector3, to: Vector3, t: number, len: number, impact: boolean } } = {}

local function tipPosition(): Vector3
	local tip = guns[current]:FindFirstChild("Tip") :: BasePart?
	return tip and tip.Position or camera.CFrame.Position
end

local function impact(at: Vector3, normal: Vector3?, blood: boolean)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.lookAt(at, at + (normal or Vector3.yAxis))
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Speed = NumberRange.new(12, 26)
	e.Lifetime = NumberRange.new(0.15, 0.35)
	e.SpreadAngle = Vector2.new(50, 50)
	e.EmissionDirection = Enum.NormalId.Front
	e.Size = NumberSequence.new(blood and 0.35 or 0.18, 0)
	e.LightEmission = blood and 0 or 1
	e.Color = ColorSequence.new(blood and Color3.fromRGB(150, 20, 20) or Color3.fromRGB(255, 220, 140))
	e.Acceleration = Vector3.new(0, -60, 0)
	e.Parent = p
	p.Parent = fx
	e:Emit(blood and 10 or 7)
	Debris:AddItem(p, 0.6)
end

local function addTracer(from: Vector3, to: Vector3, impactAtEnd: boolean)
	local p = Instance.new("Part")
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 233, 170)
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
	local dist = (to - from).Magnitude
	local len = math.min(7, dist)
	p.Size = Vector3.new(0.09, 0.09, len)
	p.Parent = fx
	table.insert(tracers, { part = p, from = from, to = to, t = 0, len = len, impact = impactAtEnd })
end

local function shoot()
	local w = Config.WEAPONS[current]
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local camCF = camera.CFrame
	local origin = camCF.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ch :: Instance, fx, camera }
	local dirs = {}
	local tip = tipPosition()
	for _ = 1, w.pellets do
		local d = (camCF.LookVector + camCF.RightVector * (math.random() - 0.5) * 2 * w.spread + camCF.UpVector * (math.random() - 0.5) * 2 * w.spread).Unit
		table.insert(dirs, d)
		local res = Workspace:Raycast(origin, d * w.range, params)
		local hitPos = res and res.Position or origin + d * w.range
		addTracer(tip, hitPos, res ~= nil)
		if res then
			local m = res.Instance:FindFirstAncestorOfClass("Model")
			local isBody = m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
			task.delay((hitPos - tip).Magnitude / 900, impact, hitPos, res.Normal, isBody)
		end
	end
	Fire:FireServer(current, origin, dirs)
	sound(w.sound, 0.7)
	recoil += math.rad(w.kick)
	kickBack = math.min(0.35, kickBack + 0.12 + w.kick * 0.04)
	flash.Transparency = 0
	flash.Size = Vector3.one * (0.4 + math.random() * 0.3 + (current == 2 and 0.4 or 0))
	flashLight.Brightness = 3
end

local function tryShoot()
	local now = os.clock()
	if now >= nextShot then
		nextShot = now + Config.WEAPONS[current].rate
		shoot()
	end
end

ContextActionService:BindAction("Atirar", function(_, state)
	if state == Enum.UserInputState.Begin then
		firing = true
		tryShoot()
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		firing = false
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
ContextActionService:SetTitle("Atirar", "TIRO")
ContextActionService:SetPosition("Atirar", UDim2.new(1, -170, 1, -170))

local function switchTo(id: number)
	if id ~= current and guns[id] then
		equip(id)
		raise = 1
		nextShot = os.clock() + 0.25
	end
end
ContextActionService:BindAction("Arma", function(_, state)
	if state == Enum.UserInputState.Begin then
		switchTo(current % #Config.WEAPONS + 1)
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)
ContextActionService:SetTitle("Arma", "ARMA")
ContextActionService:SetPosition("Arma", UDim2.new(1, -250, 1, -110))

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.One then
		switchTo(1)
	elseif input.KeyCode == Enum.KeyCode.Two then
		switchTo(2)
	elseif input.KeyCode == Enum.KeyCode.Three then
		switchTo(3)
	elseif input.KeyCode == Enum.KeyCode.B then
		BuyTokens:FireServer()
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		switchTo((current - (input.Position.Z > 0 and 2 or 0)) % #Config.WEAPONS + 1)
	end
end)

-- other players' shots
Tracer.OnClientEvent:Connect(function(_shooter: Player, wid: number, origin: Vector3, ends: { Vector3 })
	local w = Config.WEAPONS[wid]
	for _, e in ends do
		addTracer(origin + (e - origin).Unit * 1.5, e, true)
	end
	if w then
		sound(w.sound, 0.6, origin)
	end
end)

-- HUD ---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local FONT = Enum.Font.Arcade
local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = FONT
	l.TextColor3 = Color3.fromRGB(255, 230, 200)
	l.TextStrokeTransparency = 0.3
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = props.Parent or gui
	return l
end

local cross = label({ Text = "+", TextSize = 30, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40) })
local status = label({ Text = "", TextSize = 26, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.fromOffset(700, 34) })
local bossBack = Instance.new("Frame")
bossBack.AnchorPoint = Vector2.new(0.5, 0)
bossBack.Position = UDim2.new(0.5, 0, 0, 84)
bossBack.Size = UDim2.fromOffset(420, 14)
bossBack.BackgroundColor3 = Color3.fromRGB(40, 10, 10)
bossBack.BorderSizePixel = 0
bossBack.Visible = false
bossBack.Parent = gui
local bossBar = Instance.new("Frame")
bossBar.Size = UDim2.fromScale(1, 1)
bossBar.BackgroundColor3 = Color3.fromRGB(220, 40, 30)
bossBar.BorderSizePixel = 0
bossBar.Parent = bossBack

local tokenBox = Instance.new("Frame")
tokenBox.Position = UDim2.fromOffset(18, 70)
tokenBox.Size = UDim2.fromOffset(250, 120)
tokenBox.BackgroundColor3 = Color3.fromRGB(20, 8, 10)
tokenBox.BackgroundTransparency = 0.25
tokenBox.BorderSizePixel = 0
tokenBox.Parent = gui
local tokenLbl = label({ Text = "FICHAS 3", TextSize = 30, TextColor3 = Color3.fromRGB(255, 200, 40), Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(230, 34), TextXAlignment = Enum.TextXAlignment.Left, Parent = tokenBox })
local regenLbl = label({ Text = "", TextSize = 16, Position = UDim2.fromOffset(12, 42), Size = UDim2.fromOffset(230, 20), TextXAlignment = Enum.TextXAlignment.Left, Parent = tokenBox })
local buy = Instance.new("TextButton")
buy.Position = UDim2.fromOffset(12, 70)
buy.Size = UDim2.fromOffset(226, 38)
buy.BackgroundColor3 = Color3.fromRGB(190, 30, 30)
buy.BorderSizePixel = 0
buy.Font = FONT
buy.TextSize = 16
buy.TextColor3 = Color3.new(1, 1, 1)
buy.Text = "[B] +" .. Config.TOKEN_PRODUCT_AMOUNT .. " FICHAS (ROBUX)"
buy.Parent = tokenBox
buy.Activated:Connect(function()
	BuyTokens:FireServer()
end)

local wepLbl = label({ Text = "", TextSize = 20, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(700, 28) })
local killsLbl = label({ Text = "", TextSize = 26, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -24), Size = UDim2.fromOffset(300, 30), TextXAlignment = Enum.TextXAlignment.Left })
local standLbl = label({ Text = "ARQUIBANCADA · SEM FICHA NESTA RODADA", TextSize = 22, TextColor3 = Color3.fromRGB(255, 120, 100), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 110), Size = UDim2.fromOffset(700, 30), Visible = false })
local bigTitle = label({ Text = "", TextSize = 64, TextColor3 = Color3.fromRGB(255, 60, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromOffset(900, 70), TextTransparency = 1, TextStrokeTransparency = 1 })
local bigSub = label({ Text = "", TextSize = 24, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.32, 56), Size = UDim2.fromOffset(900, 30), TextTransparency = 1, TextStrokeTransparency = 1 })
local feedFrame = Instance.new("Frame")
feedFrame.AnchorPoint = Vector2.new(1, 0)
feedFrame.Position = UDim2.new(1, -18, 0, 70)
feedFrame.Size = UDim2.fromOffset(360, 160)
feedFrame.BackgroundTransparency = 1
feedFrame.Parent = gui
local list = Instance.new("UIListLayout")
list.HorizontalAlignment = Enum.HorizontalAlignment.Right
list.Parent = feedFrame

local announceUntil = 0
Announce.OnClientEvent:Connect(function(title: string, sub: string, secs: number)
	bigTitle.Text, bigSub.Text = title, sub
	announceUntil = os.clock() + secs
end)
Feed.OnClientEvent:Connect(function(killer: string, victim: string)
	local l = label({ Text = (killer ~= "" and killer .. "  ✕  " or "✕  ") .. victim, TextSize = 18, Size = UDim2.fromOffset(360, 24), TextXAlignment = Enum.TextXAlignment.Right, Parent = feedFrame })
	if killer == player.DisplayName then
		l.TextColor3 = Color3.fromRGB(255, 210, 60)
	end
	Debris:AddItem(l, 5)
	local items = feedFrame:GetChildren()
	if #items > 7 then
		for _, c in items do
			if c:IsA("TextLabel") then
				c:Destroy()
				break
			end
		end
	end
end)
local hitT = 0
Hitmark.OnClientEvent:Connect(function(_dmg: number, head: boolean)
	hitT = 0.12
	cross.TextColor3 = head and Color3.fromRGB(255, 220, 40) or Color3.fromRGB(255, 70, 60)
	sound(head and "headshot" or "hit", 0.6)
end)

local function mmss(t: number): string
	t = math.max(0, math.floor(t))
	return string.format("%d:%02d", t // 60, t % 60)
end

-- monster limb animation -----------------------------------------------------------------
local baseC0: { [Motor6D]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local walkPhase: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local monsterFolder = Workspace:WaitForChild("Monsters")

-- frame update ---------------------------------------------------------------------------
local bob = 0
RunService:BindToRenderStep("ArenaView", Enum.RenderPriority.Camera.Value + 1, function(dt)
	-- recoil: an extra pitch on top of the camera, decaying
	recoil *= math.exp(-dt * 14)
	if recoil > 0.0005 then
		camera.CFrame *= CFrame.Angles(recoil, 0, 0)
	end
	if firing and Config.WEAPONS[current].auto then
		tryShoot()
	end
	-- gun placement: walk bob, kick back, raise after switching
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local speed = root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
	bob += dt * math.min(speed, 24) * 0.45
	kickBack *= math.exp(-dt * 12)
	raise *= math.exp(-dt * 10)
	local mv = math.min(1, speed / 16)
	local gunCF = camera.CFrame
		* CFrame.new(0.95 + math.sin(bob) * 0.05 * mv, -0.95 - math.abs(math.cos(bob)) * 0.06 * mv - raise * 1.2, -1.5 + kickBack)
		* CFrame.Angles(kickBack * 0.6, 0, 0)
	guns[current]:PivotTo(gunCF)
	flash.CFrame = CFrame.new(tipPosition())
	flash.Transparency = math.min(1, flash.Transparency + dt * 18)
	flashLight.Brightness = math.max(0, flashLight.Brightness - dt * 60)

	-- tracers fly at 900 studs/s
	for i = #tracers, 1, -1 do
		local tr = tracers[i]
		tr.t += dt * 900
		local dist = (tr.to - tr.from).Magnitude
		local head = math.min(tr.t, dist)
		local tail = math.max(0, head - tr.len)
		local dir = (tr.to - tr.from).Unit
		if tail >= dist - 0.01 then
			tr.part:Destroy()
			table.remove(tracers, i)
		else
			local a, b = tr.from + dir * tail, tr.from + dir * head
			tr.part.Size = Vector3.new(0.09, 0.09, math.max(0.05, (b - a).Magnitude))
			tr.part.CFrame = CFrame.lookAt((a + b) / 2, b)
		end
	end

	-- HUD
	hitT -= dt
	if hitT <= 0 then
		cross.TextColor3 = Color3.fromRGB(255, 230, 200)
		cross.Text = "+"
	else
		cross.Text = "×"
	end
	local ph = Workspace:GetAttribute("Phase") or "Intermission"
	local tl = Workspace:GetAttribute("TimeLeft") or 0
	if ph == "Intermission" then
		local nm = Workspace:GetAttribute("NextMode")
		status.Text = "INTERVALO · PRÓXIMO: " .. (nm == "PvP" and "PvP (1 FICHA)" or "SOBREVIVÊNCIA") .. " · " .. tl
	elseif ph == "PvE" then
		status.Text = "SOBREVIVÊNCIA · ONDA " .. (Workspace:GetAttribute("Wave") or 1) .. " · " .. mmss(tl)
	elseif ph == "PvP" then
		status.Text = "PvP · " .. mmss(tl) .. " · META " .. (Workspace:GetAttribute("KillTarget") or 15)
	else
		status.Text = "FIM DA RODADA"
	end
	local bhp = Workspace:GetAttribute("BossHP") or 0
	bossBack.Visible = bhp > 0
	bossBar.Size = UDim2.fromScale(bhp, 1)
	local inRound = player:GetAttribute("InRound") == true
	standLbl.Visible = ph == "PvP" and not inRound
	killsLbl.Text = (ph == "PvP" or ph == "PvE") and ("ABATES " .. (player:GetAttribute("RoundKills") or 0)) or ""
	tokenLbl.Text = "FICHAS " .. (player:GetAttribute("Tokens") or 0)
	local nt = player:GetAttribute("NextToken") or 0
	regenLbl.Text = nt > 0 and ("+1 grátis em " .. mmss(nt)) or "recarga grátis cheia"
	local names = {}
	for _, w in Config.WEAPONS do
		table.insert(names, (w.id == current and "[" .. w.id .. " " .. w.name .. "]" or (w.id .. " " .. w.name)))
	end
	wepLbl.Text = table.concat(names, "   ")
	local a = os.clock() < announceUntil and 0 or math.min(1, bigTitle.TextTransparency + dt * 3)
	bigTitle.TextTransparency, bigTitle.TextStrokeTransparency = a, a
	bigSub.TextTransparency, bigSub.TextStrokeTransparency = a, a

	-- monsters: legs swing with speed, arms lunge right after an attack
	local now = os.clock()
	for _, m in monsterFolder:GetChildren() do
		local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not r then
			continue
		end
		local v = (r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local ph2 = (walkPhase[m :: Model] or math.random() * 6) + dt * math.min(v, 30) * 0.5
		walkPhase[m :: Model] = ph2
		local amp = math.min(1, v / 8)
		local atkAt = m:GetAttribute("Attack") :: number?
		-- attributes use the server's clock: approximate "recent" by watching it change
		local lunge = 0
		if atkAt and m:GetAttribute("_seenAtk") ~= atkAt then
			m:SetAttribute("_seenAtk", atkAt)
			m:SetAttribute("_lungeT", now)
		end
		local lt = m:GetAttribute("_lungeT") :: number?
		if lt and now - lt < 0.35 then
			lunge = math.sin((now - lt) / 0.35 * math.pi)
		end
		for _, mo in r:GetChildren() do
			if mo:IsA("Motor6D") then
				local b = baseC0[mo]
				if not b then
					b = mo.C0
					baseC0[mo] = b
				end
				local s = math.sin(ph2)
				local ang = 0
				if mo.Name == "Hip_L" then
					ang = s * 0.75 * amp
				elseif mo.Name == "Hip_R" then
					ang = -s * 0.75 * amp
				elseif mo.Name == "Sh_L" then
					ang = -s * 0.5 * amp - lunge * 1.7
				elseif mo.Name == "Sh_R" then
					ang = s * 0.5 * amp - lunge * 1.4
				end
				mo.C0 = b * CFrame.Angles(ang, 0, 0)
			end
		end
	end
end)
