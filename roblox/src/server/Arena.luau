-- Builds the arena at server start: a small-town square at the end of the world.
-- 210 x 150 studs, stepped hills, a bandstand, a fountain, lamps, trees, cars, hedges, a spectator stand,
-- a red apocalyptic sky with lightning.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Arena = {}

local W, D, WALL_H = 210, 150, 30
Arena.W, Arena.D = W, D
Arena.STAND = Vector3.new(124, 36, 0) -- spectator stand (outside the east wall, above it)

local folder: Folder

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = props.Parent or folder
	return p
end

local function box(size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?, extra: { [string]: any }?): Part
	local props: { [string]: any } = { Size = size, Position = pos, Color = color, Material = material or Enum.Material.SmoothPlastic }
	if extra then
		for k, v in extra do
			props[k] = v
		end
	end
	return part(props)
end

-- nested slabs, each 0.8 high: walkable from every side by players and monsters
local function mound(cx: number, cz: number, w: number, d: number, steps: number)
	for i = 1, steps do
		local h = i * 0.8
		local grow = (steps - i) * 5
		box(Vector3.new(w + grow, h, d + grow), Vector3.new(cx, h / 2, cz), Color3.fromRGB(78, 74, 78), Enum.Material.Cobblestone)
	end
	return steps * 0.8
end

local function lamp(x: number, z: number, y: number?)
	local by = y or 0
	box(Vector3.new(0.6, 12, 0.6), Vector3.new(x, by + 6, z), Color3.fromRGB(25, 25, 28), Enum.Material.Metal)
	box(Vector3.new(2, 0.4, 2), Vector3.new(x, by + 12.2, z), Color3.fromRGB(25, 25, 28), Enum.Material.Metal)
	local bulb = box(Vector3.new(1.4, 1.2, 1.4), Vector3.new(x, by + 11.4, z), Color3.fromRGB(255, 176, 90), Enum.Material.Neon)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 150, 80)
	l.Range = 28
	l.Brightness = 1.6
	l.Shadows = false
	l.Parent = bulb
end

local function tree(x: number, z: number, dead: boolean, y: number?)
	local by = y or 0
	local h = 14 + math.random() * 6
	box(Vector3.new(2.4, h, 2.4), Vector3.new(x, by + h / 2, z), Color3.fromRGB(52, 38, 32), Enum.Material.Wood)
	if dead then
		box(Vector3.new(6, 0.8, 0.8), Vector3.new(x + 2, by + h - 3, z), Color3.fromRGB(52, 38, 32), Enum.Material.Wood)
		box(Vector3.new(0.8, 0.8, 5), Vector3.new(x, by + h - 6, z - 2), Color3.fromRGB(52, 38, 32), Enum.Material.Wood)
	else
		local leaf = Color3.fromRGB(28, 64, 44)
		box(Vector3.new(11, 5, 11), Vector3.new(x, by + h + 1, z), leaf, Enum.Material.Grass)
		box(Vector3.new(7, 4, 7), Vector3.new(x + 1, by + h + 5, z - 1), Color3.fromRGB(40, 84, 52), Enum.Material.Grass)
		box(Vector3.new(4, 3, 4), Vector3.new(x, by + h + 8, z), leaf, Enum.Material.Grass)
	end
end

local function car(x: number, z: number, rotY: number, color: Color3)
	local m = Instance.new("Model")
	m.Name = "Car"
	m.Parent = folder
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	local function p(size: Vector3, off: Vector3, c: Color3, mat: Enum.Material?)
		local q = box(size, Vector3.zero, c, mat)
		q.CFrame = cf * CFrame.new(off)
		q.Parent = m
		return q
	end
	p(Vector3.new(14, 3.2, 6.4), Vector3.new(0, 2.6, 0), color, Enum.Material.Metal)
	p(Vector3.new(7, 2.6, 5.8), Vector3.new(-1, 5.4, 0), color, Enum.Material.Metal)
	p(Vector3.new(7.2, 2, 6), Vector3.new(-1, 5.4, 0), Color3.fromRGB(16, 22, 30), Enum.Material.Glass)
	for _, sx in { -4.5, 4.5 } do
		for _, sz in { -3.2, 3.2 } do
			p(Vector3.new(2.6, 2.6, 1), Vector3.new(sx, 1.3, sz), Color3.fromRGB(14, 14, 16))
		end
	end
	p(Vector3.new(0.3, 0.8, 1.4), Vector3.new(7.1, 3, 2), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
	p(Vector3.new(0.3, 0.8, 1.4), Vector3.new(7.1, 3, -2), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
	p(Vector3.new(0.3, 0.6, 1.2), Vector3.new(-7.1, 3, 2), Color3.fromRGB(255, 30, 20), Enum.Material.Neon)
	p(Vector3.new(0.3, 0.6, 1.2), Vector3.new(-7.1, 3, -2), Color3.fromRGB(255, 30, 20), Enum.Material.Neon)
end

local function bench(x: number, z: number, rotY: number)
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rotY), 0)
	local wood, iron = Color3.fromRGB(106, 68, 38), Color3.fromRGB(28, 28, 32)
	box(Vector3.new(7, 0.5, 2.2), Vector3.zero, wood, Enum.Material.Wood).CFrame = cf * CFrame.new(0, 1.8, 0)
	box(Vector3.new(7, 2, 0.4), Vector3.zero, wood, Enum.Material.Wood).CFrame = cf * CFrame.new(0, 3, -1)
	box(Vector3.new(0.4, 1.8, 2), Vector3.zero, iron, Enum.Material.Metal).CFrame = cf * CFrame.new(-3, 0.9, 0)
	box(Vector3.new(0.4, 1.8, 2), Vector3.zero, iron, Enum.Material.Metal).CFrame = cf * CFrame.new(3, 0.9, 0)
end

local function housesAlong(axis: string, fixed: number, from: number, to: number, facing: number)
	-- a row of brick house fronts painted on the boundary wall, with a few lit windows
	for a = from, to, 22 do
		local pos = axis == "x" and Vector3.new(a, 0, fixed) or Vector3.new(fixed, 0, a)
		for row = 0, 1 do
			for col = -1, 1, 2 do
				local lit = math.random() < 0.35
				local off = axis == "x" and Vector3.new(col * 5, 9 + row * 9, facing * 0.8) or Vector3.new(facing * 0.8, 9 + row * 9, col * 5)
				local size = axis == "x" and Vector3.new(4, 5, 0.4) or Vector3.new(0.4, 5, 4)
				local win = box(size, pos + off, lit and Color3.fromRGB(255, 170, 70) or Color3.fromRGB(14, 14, 22), lit and Enum.Material.Neon or Enum.Material.Glass)
				win.CanCollide = false
			end
		end
	end
end

local function sky()
	for _, c in Lighting:GetChildren() do
		c:Destroy()
	end
	Lighting.ClockTime = 18.7
	Lighting.Brightness = 1.6
	Lighting.Ambient = Color3.fromRGB(70, 28, 32)
	Lighting.OutdoorAmbient = Color3.fromRGB(110, 46, 46)
	Lighting.FogColor = Color3.fromRGB(60, 12, 18)
	Lighting.GlobalShadows = true
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.42
	atm.Offset = 0.1
	atm.Color = Color3.fromRGB(190, 60, 52)
	atm.Decay = Color3.fromRGB(70, 10, 24)
	atm.Glare = 0.6
	atm.Haze = 2.4
	atm.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.TintColor = Color3.fromRGB(255, 214, 214)
	cc.Contrast = 0.18
	cc.Saturation = -0.08
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.4
	bloom.Parent = Lighting
	local sk = Instance.new("Sky")
	sk.CelestialBodiesShown = false
	sk.StarCount = 1500
	sk.Parent = Lighting
end

function Arena.build()
	local old = Workspace:FindFirstChild("Arena")
	if old then
		old:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Arena"
	folder.Parent = Workspace
	sky()

	-- ground and boundary
	box(Vector3.new(W + 40, 2, D + 40), Vector3.new(0, -1, 0), Color3.fromRGB(70, 68, 74), Enum.Material.Cobblestone)
	local brick = Color3.fromRGB(120, 58, 44)
	box(Vector3.new(W + 4, WALL_H, 2), Vector3.new(0, WALL_H / 2, -D / 2 - 1), brick, Enum.Material.Brick)
	box(Vector3.new(W + 4, WALL_H, 2), Vector3.new(0, WALL_H / 2, D / 2 + 1), brick, Enum.Material.Brick)
	box(Vector3.new(2, WALL_H, D), Vector3.new(-W / 2 - 1, WALL_H / 2, 0), brick, Enum.Material.Brick)
	box(Vector3.new(2, WALL_H, D), Vector3.new(W / 2 + 1, WALL_H / 2, 0), brick, Enum.Material.Brick)
	-- invisible barrier above the walls so nobody climbs out or drops in from the stand
	for _, s in { { Vector3.new(W + 4, 80, 2), Vector3.new(0, WALL_H + 40, -D / 2 - 1) }, { Vector3.new(W + 4, 80, 2), Vector3.new(0, WALL_H + 40, D / 2 + 1) },
		{ Vector3.new(2, 80, D), Vector3.new(-W / 2 - 1, WALL_H + 40, 0) }, { Vector3.new(2, 80, D), Vector3.new(W / 2 + 1, WALL_H + 40, 0) } } do
		box(s[1], s[2], Color3.new(), nil, { Transparency = 1 })
	end
	housesAlong("x", -D / 2, -W / 2 + 12, W / 2 - 12, 1)
	housesAlong("x", D / 2, -W / 2 + 12, W / 2 - 12, -1)
	housesAlong("z", -W / 2, -D / 2 + 14, D / 2 - 14, 1)

	-- hills and terraces
	local bandY = mound(0, -48, 26, 22, 4)
	local cornerY = mound(84, 54, 22, 18, 3)
	mound(-84, 54, 22, 18, 3)
	mound(-84, -54, 18, 16, 2)
	mound(84, -54, 18, 16, 2)

	-- bandstand on the north hill
	local floorY = bandY + 2
	box(Vector3.new(20, 2, 16), Vector3.new(0, bandY + 1, -48), Color3.fromRGB(116, 100, 86), Enum.Material.WoodPlanks)
	for _, sx in { -9, 9 } do
		for _, sz in { -7, 7 } do
			box(Vector3.new(1, 13, 1), Vector3.new(sx, floorY + 6.5, -48 + sz), Color3.fromRGB(220, 210, 196), Enum.Material.Marble)
		end
	end
	box(Vector3.new(24, 1.2, 20), Vector3.new(0, floorY + 13.6, -48), Color3.fromRGB(110, 26, 30), Enum.Material.Wood)
	box(Vector3.new(14, 3, 12), Vector3.new(0, floorY + 15.6, -48), Color3.fromRGB(110, 26, 30), Enum.Material.Wood)
	box(Vector3.new(20, 0.5, 0.4), Vector3.new(0, floorY + 3, -55.8), Color3.fromRGB(220, 210, 196), Enum.Material.Marble)

	-- fountain to the south (rim is low cover, the centre column blocks)
	local stone = Color3.fromRGB(150, 150, 156)
	box(Vector3.new(18, 2.6, 1.6), Vector3.new(0, 1.3, 40 - 8.2), stone, Enum.Material.Concrete)
	box(Vector3.new(18, 2.6, 1.6), Vector3.new(0, 1.3, 40 + 8.2), stone, Enum.Material.Concrete)
	box(Vector3.new(1.6, 2.6, 15), Vector3.new(-8.2, 1.3, 40), stone, Enum.Material.Concrete)
	box(Vector3.new(1.6, 2.6, 15), Vector3.new(8.2, 1.3, 40), stone, Enum.Material.Concrete)
	box(Vector3.new(15, 0.4, 15), Vector3.new(0, 1.8, 40), Color3.fromRGB(90, 14, 20), Enum.Material.Glass, { CanCollide = false, Transparency = 0.15 })
	box(Vector3.new(2.4, 9, 2.4), Vector3.new(0, 4.5, 40), stone, Enum.Material.Concrete)
	box(Vector3.new(7, 0.8, 7), Vector3.new(0, 8.6, 40), stone, Enum.Material.Concrete)

	-- hedges: low cover you can jump over
	for _, h in { { 30, 18, 24, 2.4 }, { -30, 18, 24, 2.4 }, { 30, -18, 24, 2.4 }, { -30, -18, 24, 2.4 }, { 60, 0, 2.4, 22 }, { -60, 0, 2.4, 22 } } do
		box(Vector3.new(h[3], 4, h[4]), Vector3.new(h[1], 2, h[2]), Color3.fromRGB(32, 74, 38), Enum.Material.Grass)
	end
	-- cover blocks
	for _, c in { { 18, 0 }, { -18, 0 }, { 45, 30 }, { -45, -30 }, { 45, -30 }, { -45, 30 } } do
		box(Vector3.new(5, 5, 5), Vector3.new(c[1], 2.5, c[2]), Color3.fromRGB(96, 72, 44), Enum.Material.WoodPlanks)
	end

	for _, l in { { 22, 22 }, { -22, 22 }, { 22, -22 }, { -22, -22 }, { 70, 30 }, { -70, 30 }, { 70, -30 }, { -70, -30 }, { 0, 66 } } do
		lamp(l[1], l[2])
	end
	lamp(84, 54, cornerY)
	tree(-84, 54, false, 2.4)
	tree(92, -60, true, 1.6)
	for _, t in { { 40, 60, false }, { -40, 60, false }, { 95, 10, true }, { -95, -10, false }, { -60, -62, true }, { 60, -62, false } } do
		tree(t[1], t[2], t[3] :: boolean)
	end
	car(-70, -10, 90, Color3.fromRGB(120, 26, 26))
	car(74, 16, 0, Color3.fromRGB(30, 60, 110))
	car(-20, 62, 15, Color3.fromRGB(110, 110, 50))
	bench(14, 28, 180)
	bench(-14, 28, 180)
	bench(14, -28, 0)
	bench(-14, -28, 0)

	-- spectator stand, above and outside the east wall
	local sx = W / 2 + 18
	box(Vector3.new(26, 2, 60), Vector3.new(sx, Arena.STAND.Y - 2, 0), Color3.fromRGB(40, 40, 46), Enum.Material.DiamondPlate)
	box(Vector3.new(26, 12, 2), Vector3.new(sx, Arena.STAND.Y + 5, -31), Color3.fromRGB(40, 40, 46), Enum.Material.DiamondPlate)
	box(Vector3.new(26, 12, 2), Vector3.new(sx, Arena.STAND.Y + 5, 31), Color3.fromRGB(40, 40, 46), Enum.Material.DiamondPlate)
	box(Vector3.new(2, 12, 60), Vector3.new(sx + 13, Arena.STAND.Y + 5, 0), Color3.fromRGB(40, 40, 46), Enum.Material.DiamondPlate)
	box(Vector3.new(1, 3, 60), Vector3.new(sx - 13, Arena.STAND.Y + 0.5, 0), Color3.fromRGB(200, 40, 40), Enum.Material.Neon)
	box(Vector3.new(1, 40, 60), Vector3.new(sx - 13.5, Arena.STAND.Y + 20, 0), Color3.new(), nil, { Transparency = 1 })

	-- drifting embers over the square
	local emitterPart = box(Vector3.new(W, 1, D), Vector3.new(0, 45, 0), Color3.new(), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 40
	pe.Lifetime = NumberRange.new(8, 12)
	pe.Speed = NumberRange.new(2, 4)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.Size = NumberSequence.new(0.25)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 120, 60), Color3.fromRGB(255, 200, 160))
	pe.Parent = emitterPart

	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = d.Size.Magnitude > 6 and d.Material ~= Enum.Material.Neon
		end
	end
end

-- random point on open ground (avoids the fountain and the bandstand area)
function Arena.randomSpawn(): CFrame
	-- retry until the spot is on the ground or a hill, not on a roof, a tree top or a car
	for _ = 1, 20 do
		local x = (math.random() - 0.5) * (W - 30)
		local z = (math.random() - 0.5) * (D - 30)
		local ray = Workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -100, 0))
		if ray and ray.Position.Y < 4 and ray.Instance.Material ~= Enum.Material.Grass then
			return CFrame.new(x, ray.Position.Y + 4, z) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
		end
	end
	return CFrame.new(0, 4, 0)
end

-- a point near the boundary, far from every player (monster spawns)
function Arena.edgeSpawn(avoid: { Vector3 }): Vector3
	local best, bestD = Vector3.new(0, 3, D / 2 - 8), -1
	for _ = 1, 12 do
		local side = math.random(4)
		local x, z
		if side <= 2 then
			x, z = (math.random() - 0.5) * (W - 16), (side == 1 and -1 or 1) * (D / 2 - 8)
		else
			x, z = (side == 3 and -1 or 1) * (W / 2 - 8), (math.random() - 0.5) * (D - 16)
		end
		local p = Vector3.new(x, 4, z)
		local m = math.huge
		for _, a in avoid do
			m = math.min(m, (a - p).Magnitude)
		end
		if m > bestD then
			best, bestD = p, m
		end
	end
	return best
end

-- lightning: the whole sky flashes twice every few seconds
function Arena.lightningLoop(onStrike: () -> ())
	task.spawn(function()
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		while true do
			task.wait(4 + math.random() * 8)
			onStrike()
			for _ = 1, 2 do
				Lighting.Brightness = 4
				Lighting.OutdoorAmbient = Color3.fromRGB(255, 170, 170)
				if atm then
					atm.Color = Color3.fromRGB(255, 140, 130)
				end
				task.wait(0.06)
				Lighting.Brightness = 1.6
				Lighting.OutdoorAmbient = Color3.fromRGB(110, 46, 46)
				if atm then
					atm.Color = Color3.fromRGB(190, 60, 52)
				end
				task.wait(0.09)
			end
		end
	end)
end

return Arena
