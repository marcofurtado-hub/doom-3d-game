-- Voxel monsters for PvE. Each is a Model of blocks around a HumanoidRootPart; legs and arms hang on
-- Motor6Ds named Hip_L/Hip_R/Sh_L/Sh_R so clients can swing them. AI runs on the server.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Monsters = {}
Monsters.onKilled = nil :: ((model: Model, killer: Player?) -> ())?

local folder = Instance.new("Folder")
folder.Name = "Monsters"
folder.Parent = Workspace
local gibs = Instance.new("Folder")
gibs.Name = "Gibs"
gibs.Parent = Workspace
local shots = Instance.new("Folder")
shots.Name = "MonsterShots"
shots.Parent = Workspace

local function rgb(r: number, g: number, b: number)
	return Color3.fromRGB(r, g, b)
end

-- body plans, in studs at scale 1: { name, size, offset from root centre, colour, material?, joint? }
-- joint = "Hip_L" etc: the part hangs from its top edge on a Motor6D
type Piece = { n: string, s: Vector3, o: Vector3, c: Color3, m: Enum.Material?, j: string? }
local PLANS: { [string]: { leg: number, root: Vector3, pieces: { Piece } } } = {
	capetinha = {
		leg = 1.8,
		root = Vector3.new(1.8, 2, 1),
		pieces = {
			{ n = "Torso", s = Vector3.new(2, 1.9, 1.1), o = Vector3.new(0, 0.95, 0), c = rgb(170, 34, 18) },
			{ n = "Belly", s = Vector3.new(1.4, 1.1, 0.2), o = Vector3.new(0, 0.7, -0.6), c = rgb(210, 70, 40) },
			{ n = "Head", s = Vector3.new(1.5, 1.4, 1.4), o = Vector3.new(0, 2.6, 0), c = rgb(176, 32, 16) },
			{ n = "HornL", s = Vector3.new(0.35, 0.8, 0.35), o = Vector3.new(-0.5, 3.6, 0), c = rgb(110, 14, 8) },
			{ n = "HornR", s = Vector3.new(0.35, 0.8, 0.35), o = Vector3.new(0.5, 3.6, 0), c = rgb(110, 14, 8) },
			{ n = "EyeL", s = Vector3.new(0.3, 0.25, 0.1), o = Vector3.new(-0.35, 2.75, -0.72), c = rgb(255, 230, 40), m = Enum.Material.Neon },
			{ n = "EyeR", s = Vector3.new(0.3, 0.25, 0.1), o = Vector3.new(0.35, 2.75, -0.72), c = rgb(255, 230, 40), m = Enum.Material.Neon },
			{ n = "Mouth", s = Vector3.new(0.9, 0.2, 0.1), o = Vector3.new(0, 2.2, -0.72), c = rgb(30, 4, 4) },
			{ n = "LegL", s = Vector3.new(0.7, 1.8, 0.7), o = Vector3.new(-0.5, -0.9, 0), c = rgb(130, 22, 12), j = "Hip_L" },
			{ n = "LegR", s = Vector3.new(0.7, 1.8, 0.7), o = Vector3.new(0.5, -0.9, 0), c = rgb(130, 22, 12), j = "Hip_R" },
			{ n = "ArmL", s = Vector3.new(0.6, 1.7, 0.6), o = Vector3.new(-1.35, 0.95, 0), c = rgb(170, 34, 18), j = "Sh_L" },
			{ n = "ArmR", s = Vector3.new(0.6, 1.7, 0.6), o = Vector3.new(1.35, 0.95, 0), c = rgb(170, 34, 18), j = "Sh_R" },
		},
	},
	brutamonte = {
		leg = 2,
		root = Vector3.new(2.6, 2, 1.4),
		pieces = {
			{ n = "Torso", s = Vector3.new(3, 2.4, 2), o = Vector3.new(0, 1.2, 0), c = rgb(170, 54, 104) },
			{ n = "Hump", s = Vector3.new(2.4, 1, 1.6), o = Vector3.new(0, 2.6, 0.3), c = rgb(140, 40, 84) },
			{ n = "Head", s = Vector3.new(2.2, 1.8, 1.8), o = Vector3.new(0, 2.4, -1.4), c = rgb(176, 58, 110) },
			{ n = "Jaw", s = Vector3.new(2, 0.6, 1.2), o = Vector3.new(0, 1.4, -1.8), c = rgb(130, 36, 76) },
			{ n = "Teeth", s = Vector3.new(1.8, 0.3, 0.2), o = Vector3.new(0, 1.8, -2.35), c = rgb(240, 236, 220) },
			{ n = "HornL", s = Vector3.new(0.4, 1, 0.4), o = Vector3.new(-0.9, 3.6, -1.4), c = rgb(240, 220, 190) },
			{ n = "HornR", s = Vector3.new(0.4, 1, 0.4), o = Vector3.new(0.9, 3.6, -1.4), c = rgb(240, 220, 190) },
			{ n = "EyeL", s = Vector3.new(0.35, 0.3, 0.1), o = Vector3.new(-0.5, 2.9, -2.32), c = rgb(255, 80, 255), m = Enum.Material.Neon },
			{ n = "EyeR", s = Vector3.new(0.35, 0.3, 0.1), o = Vector3.new(0.5, 2.9, -2.32), c = rgb(255, 80, 255), m = Enum.Material.Neon },
			{ n = "LegL", s = Vector3.new(1, 2, 1), o = Vector3.new(-0.8, -1, 0), c = rgb(130, 34, 68), j = "Hip_L" },
			{ n = "LegR", s = Vector3.new(1, 2, 1), o = Vector3.new(0.8, -1, 0), c = rgb(130, 34, 68), j = "Hip_R" },
		},
	},
	olhudo = {
		leg = 7,
		root = Vector3.new(3, 2, 3),
		pieces = {
			{ n = "Body", s = Vector3.new(4.4, 4, 4), o = Vector3.new(0, 0.5, 0), c = rgb(196, 56, 56) },
			{ n = "Eye", s = Vector3.new(1.4, 1.4, 0.2), o = Vector3.new(0, 1.1, -2.05), c = rgb(70, 255, 70), m = Enum.Material.Neon },
			{ n = "Pupil", s = Vector3.new(0.5, 0.7, 0.1), o = Vector3.new(0, 1.1, -2.16), c = rgb(10, 30, 10) },
			{ n = "Mouth", s = Vector3.new(2.6, 0.7, 0.2), o = Vector3.new(0, -0.6, -2.05), c = rgb(50, 6, 6) },
			{ n = "Teeth", s = Vector3.new(2.4, 0.25, 0.1), o = Vector3.new(0, -0.35, -2.16), c = rgb(240, 236, 220) },
			{ n = "HornL", s = Vector3.new(0.5, 1, 0.5), o = Vector3.new(-1.3, 3, 0), c = rgb(240, 220, 190) },
			{ n = "HornR", s = Vector3.new(0.5, 1, 0.5), o = Vector3.new(1.3, 3, 0), c = rgb(240, 220, 190) },
		},
	},
}
PLANS.chefao = {
	leg = PLANS.capetinha.leg,
	root = PLANS.capetinha.root,
	pieces = table.clone(PLANS.capetinha.pieces),
}
table.insert(PLANS.chefao.pieces, { n = "Crown", s = Vector3.new(1.7, 0.4, 1.6), o = Vector3.new(0, 3.45, 0), c = rgb(230, 180, 40), m = Enum.Material.Metal })
table.insert(PLANS.chefao.pieces, { n = "Plate", s = Vector3.new(2.1, 0.9, 0.2), o = Vector3.new(0, 1.35, -0.62), c = rgb(90, 90, 96), m = Enum.Material.DiamondPlate })

local function build(kind: string, at: Vector3): Model
	local def = Config.MONSTERS[kind]
	local plan = PLANS[kind]
	local s = def.scale
	local model = Instance.new("Model")
	model.Name = kind
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = plan.root * s
	root.Transparency = 1
	root.CanCollide = true
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	local hip = plan.leg * s
	root.CFrame = CFrame.new(at + Vector3.new(0, hip + root.Size.Y / 2 + 0.5, 0))
	root.Parent = model
	model.PrimaryPart = root
	for _, pc in plan.pieces do
		local p = Instance.new("Part")
		p.Name = pc.n
		p.Size = pc.s * s
		p.Color = pc.c
		p.Material = pc.m or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		-- offsets are from the bottom of the root's top half: y = 0 is the hip line
		local off = pc.o * s + Vector3.new(0, -root.Size.Y / 2, 0)
		p.CFrame = root.CFrame * CFrame.new(off)
		p.Parent = model
		if pc.j then
			local m = Instance.new("Motor6D")
			m.Name = pc.j
			m.Part0 = root
			m.Part1 = p
			local top = off + Vector3.new(0, p.Size.Y / 2, 0)
			m.C0 = CFrame.new(top)
			m.C1 = CFrame.new(0, p.Size.Y / 2, 0)
			m.Parent = root
		else
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
	local hum = Instance.new("Humanoid")
	hum.HipHeight = hip
	hum.MaxHealth = def.hp
	hum.Health = def.hp
	hum.WalkSpeed = def.speed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.Parent = model
	model:SetAttribute("Monster", kind)
	model:SetAttribute("Scale", s)
	model.Parent = folder
	root:SetNetworkOwner(nil)
	return model
end

-- the monster falls apart into its blocks
local function shatter(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Motor6D") then
			d:Destroy()
		end
	end
	local root = model.PrimaryPart
	local c = root and root.Position or Vector3.zero
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Massless = false
			p.CanCollide = true
			p.CanQuery = false
			local dir = (p.Position - c)
			dir = Vector3.new(dir.X, math.abs(dir.Y) + 1.5, dir.Z).Unit
			p.AssemblyLinearVelocity = dir * (25 + math.random() * 25)
			p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
		end
	end
	if root then
		root:Destroy()
	end
	model.Parent = gibs
	Debris:AddItem(model, 3)
end

local function alivePlayers(): { { plr: Player, root: BasePart, hum: Humanoid } }
	local out = {}
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		local r = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if h and r and h.Health > 0 and r.Position.X < 106 then -- not on the spectator stand
			table.insert(out, { plr = p, root = r, hum = h })
		end
	end
	return out
end

-- a slow, visible fireball (monsters only)
local function fireball(from: Vector3, dir: Vector3, dmg: number, speed: number)
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(1.6, 1.6, 1.6)
	b.Material = Enum.Material.Neon
	b.Color = Color3.fromRGB(255, 110, 30)
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CastShadow = false
	b.Position = from
	local light = Instance.new("PointLight")
	light.Color = b.Color
	light.Range = 10
	light.Parent = b
	b.Parent = shots
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, gibs, shots }
	local t = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		t += dt
		local step = dir * speed * dt
		local hit = Workspace:Raycast(b.Position, step, params)
		if hit or t > 5 then
			if hit then
				local m = hit.Instance:FindFirstAncestorOfClass("Model")
				local h = m and m:FindFirstChildOfClass("Humanoid")
				if h and Players:GetPlayerFromCharacter(m) then
					h:TakeDamage(dmg)
				end
			end
			conn:Disconnect()
			b:Destroy()
			return
		end
		b.Position += step
	end)
end

local active: { [Model]: { kind: string, hum: Humanoid, root: BasePart, cd: number, fire: number, stuck: number, lastPos: Vector3 } } = {}

function Monsters.spawn(kind: string, at: Vector3): Model
	local m = build(kind, at)
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local entry = { kind = kind, hum = hum, root = m.PrimaryPart :: BasePart, cd = 0, fire = math.random() * 2, stuck = 0, lastPos = at }
	active[m] = entry
	hum.Died:Connect(function()
		active[m] = nil
		local tag = hum:GetAttribute("LastAttacker")
		local killer = tag and Players:GetPlayerByUserId(tag :: number) or nil
		if Monsters.onKilled then
			Monsters.onKilled(m, killer)
		end
		shatter(m)
	end)
	return m
end

function Monsters.count(): number
	local n = 0
	for _ in active do
		n += 1
	end
	return n
end

function Monsters.clear()
	for m in active do
		m:Destroy()
	end
	table.clear(active)
	shots:ClearAllChildren()
end

function Monsters.boss(): Model?
	for m, e in active do
		if e.kind == "chefao" then
			return m
		end
	end
	return nil
end

-- AI tick
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.15 then
		return
	end
	local step = acc
	acc = 0
	local targets = alivePlayers()
	for m, e in active do
		if e.hum.Health <= 0 or not e.root.Parent then
			continue
		end
		local def = Config.MONSTERS[e.kind]
		local pos = e.root.Position
		local best, bestD = nil, math.huge
		for _, t in targets do
			local d = (t.root.Position - pos).Magnitude
			if d < bestD then
				best, bestD = t, d
			end
		end
		e.cd = math.max(0, e.cd - step)
		e.fire -= step
		if not best then
			e.hum:MoveTo(pos)
			continue
		end
		local tp = best.root.Position
		if def.kind == "ranged" then
			-- keep a distance and spit
			local away = (pos - tp) * Vector3.new(1, 0, 1)
			local goal = bestD > 55 and tp or (bestD < 30 and pos + away.Unit * 12 or pos)
			e.hum:MoveTo(goal)
			if e.fire <= 0 and bestD < 120 then
				e.fire = def.fireEvery
				m:SetAttribute("Spit", os.clock())
				local from = pos + Vector3.new(0, 1, 0)
				fireball(from, (tp - from).Unit, def.damage, 60)
			end
		else
			e.hum:MoveTo(tp)
			local reach = def.reach * 0.7 + 1.5 * (def.scale or 1)
			if bestD < reach and e.cd <= 0 then
				e.cd = 0.9
				m:SetAttribute("Attack", os.clock())
				best.hum:TakeDamage(def.damage)
			end
			if def.kind == "boss" and e.fire <= 0 then
				e.fire = def.fireEvery
				m:SetAttribute("Spit", os.clock())
				for i = 1, 12 do
					local a = i / 12 * math.pi * 2
					fireball(pos + Vector3.new(0, 2, 0), Vector3.new(math.cos(a), 0, math.sin(a)), 12, 45)
				end
			end
		end
		-- jump over low cover when stuck
		if (pos - e.lastPos).Magnitude < 0.4 * step * def.speed and bestD > 8 then
			e.stuck += step
			if e.stuck > 0.5 then
				e.hum.Jump = true
				e.stuck = 0
			end
		else
			e.stuck = 0
		end
		e.lastPos = pos
	end
end)

return Monsters
