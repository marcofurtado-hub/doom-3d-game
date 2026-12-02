-- Server-authoritative hitscan. The client sends where it aimed; the server checks the weapon's fire
-- rate, that the shot starts at the shooter's head, re-casts every ray itself and decides the damage.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Combat = {}
-- set by Main: who may hurt whom right now
Combat.canDamagePlayers = function(_a: Player, _b: Player): boolean
	return false
end
Combat.canShoot = function(_p: Player): boolean
	return true
end

local lastShot: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(p)
	lastShot[p] = nil
end)

function Combat.start(remotes: Folder)
	local Fire = remotes:WaitForChild("Fire") :: RemoteEvent
	local Tracer = remotes:WaitForChild("Tracer") :: RemoteEvent
	local Hitmark = remotes:WaitForChild("Hitmark") :: RemoteEvent

	Fire.OnServerEvent:Connect(function(plr: Player, wid: any, origin: any, dirs: any)
		if type(wid) ~= "number" or typeof(origin) ~= "Vector3" or type(dirs) ~= "table" then
			return
		end
		local w = Config.WEAPONS[wid]
		if not w or not Combat.canShoot(plr) then
			return
		end
		local ch = plr.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local head = ch and ch:FindFirstChild("Head") :: BasePart?
		if not hum or hum.Health <= 0 or not head then
			return
		end
		local now = os.clock()
		if now - (lastShot[plr] or 0) < w.rate * 0.8 then
			return
		end
		lastShot[plr] = now
		if (origin - head.Position).Magnitude > 7 then
			origin = head.Position
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { ch, Workspace:FindFirstChild("Gibs") :: Instance, Workspace:FindFirstChild("MonsterShots") :: Instance }
		local ends = {}
		local dealt, head_ = 0, false
		for i = 1, math.min(#dirs, w.pellets) do
			local d = dirs[i]
			if typeof(d) ~= "Vector3" or d.Magnitude < 0.5 then
				continue
			end
			d = d.Unit
			local res = Workspace:Raycast(origin, d * w.range, params)
			table.insert(ends, res and res.Position or origin + d * w.range)
			if not res then
				continue
			end
			local model = res.Instance:FindFirstAncestorOfClass("Model")
			local h = model and model:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 or not model then
				continue
			end
			local victim = Players:GetPlayerFromCharacter(model)
			if victim then
				if not Combat.canDamagePlayers(plr, victim) or model:FindFirstChildOfClass("ForceField") then
					continue
				end
			elseif not model:GetAttribute("Monster") then
				continue
			end
			local isHead = res.Instance.Name == "Head"
			local dmg = w.damage * (isHead and Config.HEADSHOT_MULT or 1)
			h:SetAttribute("LastAttacker", plr.UserId)
			h:TakeDamage(dmg)
			dealt += dmg
			head_ = head_ or isHead
		end
		if dealt > 0 then
			Hitmark:FireClient(plr, dealt, head_)
		end
		-- everyone else draws this player's tracers
		for _, other in Players:GetPlayers() do
			if other ~= plr then
				Tracer:FireClient(other, plr, wid, origin, ends)
			end
		end
	end)
end

return Combat
