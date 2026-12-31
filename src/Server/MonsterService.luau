-- HELIX FACILITY // strain creatures, workers and the copy mechanics.
local RunService = game:GetService("RunService")

local MonsterService = {}
MonsterService.__index = MonsterService

local FREEZE_SIZES = {
	scout = { Vector3.new(2.2, 3.2, 2.2), 1.5 },
	darter = { Vector3.new(3.2, 6.4, 3.0), 3.1 },
	armored = { Vector3.new(5.4, 7.0, 3.6), 3.4 },
	splitter = { Vector3.new(5.2, 6.2, 4.2), 3.0 },
	chiller = { Vector3.new(4.2, 6.8, 3.4), 3.3 },
	familiar = { Vector3.new(3.8, 6.9, 2.8), 3.4 },
}

local function flatDist(a, b)
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function flatDir(from, to)
	local dx = to.X - from.X
	local dz = to.Z - from.Z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 0.001 then
		return Vector3.new(0, 0, 1)
	end
	return Vector3.new(dx / d, 0, dz / d)
end

local function clamp(n, lo, hi)
	if n < lo then return lo end
	if n > hi then return hi end
	return n
end

function MonsterService.new(deps)
	local self = setmetatable({}, MonsterService)
	self.config = deps.config
	self.types = deps.types
	self.text = deps.text
	self.mapData = deps.mapData
	self.sectors = deps.sectors
	self.nav = deps.nav
	self.map = deps.map
	self.visuals = deps.visuals
	self.fxFolder = deps.fxFolder
	self.entitiesFolder = deps.entitiesFolder
	self.hooks = deps.hooks
	self.creatures = {}
	self.workers = {}
	self.workersById = {}
	self.active = false
	self.regularSpawning = true
	self.runModel = nil
	self.teamSize = 1
	self.nextSpawnAt = 0
	self.uid = 0
	self.rng = Random.new(1000)

	RunService.Heartbeat:Connect(function(dt)
		self:step(dt)
	end)
	return self
end

function MonsterService:beginRound(runModel, teamSize)
	self:clearAll()
	self.runModel = runModel
	self.teamSize = teamSize or 1
	self.rng = Random.new((runModel.seed or 1000) + 977)
	self.active = true
	self.regularSpawning = true
	local now = os.clock()

	self:_buildWorkers()
	self:_spawnInitial(teamSize)

	local interval = math.max(self.config.Spawns.MinInterval,
		self.config.Spawns.IntervalBase - (self.teamSize - 1) * self.config.Spawns.IntervalReductionPerPlayer)
	self.nextSpawnAt = now + interval
end

function MonsterService:setRegularSpawning(enabled)
	self.regularSpawning = enabled == true
end

function MonsterService:clearCreatures()
	for _, c in ipairs(self.creatures) do
		c.dead = true
		if c.model then
			c.model:Destroy()
		end
	end
	self.creatures = {}
end

function MonsterService:clearAll()
	self.active = false
	self:clearCreatures()
	for _, w in ipairs(self.workers) do
		if w.model then
			w.model:Destroy()
		end
	end
	self.workers = {}
	self.workersById = {}
	self.runModel = nil
end

function MonsterService:getCreatures()
	return self.creatures
end

function MonsterService:getWorkers()
	return self.workers
end

function MonsterService:countCreatures(typeId, includeScouts)
	local count = 0
	for _, c in ipairs(self.creatures) do
		if not c.dead then
			if typeId == nil then
				if includeScouts or not c.isScout then
					count += 1
				end
			elseif c.typeId == typeId then
				count += 1
			end
		end
	end
	return count
end

-- Model helpers ---------------------------------------------------------------

function MonsterService:_newModel(name, cframe)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = self.entitiesFolder
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.new(1, 1, 1)
	root.CFrame = cframe
	root.Parent = model
	local body = Instance.new("Folder")
	body.Name = "Body"
	body.Parent = model
	model.PrimaryPart = root
	model.WorldPivot = cframe
	return model, root, body
end

function MonsterService:_clampPoint(roomId, point, margin)
	local room = self.nav.rooms[roomId]
	if not room then
		return point
	end
	local b = room.bounds
	margin = margin or 2.2
	return Vector3.new(clamp(point.X, b.x1 + margin, b.x2 - margin), 0, clamp(point.Z, b.z1 + margin, b.z2 - margin))
end

-- Workers (familiar faces) ----------------------------------------------------

function MonsterService:_buildWorkers()
	local deck = {}
	for i, truth in ipairs(self.sectors.WorkerDeck) do
		deck[i] = truth
	end
	for i = #deck, 2, -1 do
		local j = self.rng:NextInteger(1, i)
		deck[i], deck[j] = deck[j], deck[i]
	end
	local index = 0
	for _, sectorId in ipairs(self.sectors.Order) do
		local sector = self.sectors.List[sectorId]
		local def = sector.worker
		index += 1
		local truth = deck[index] or "human"
		local pos = Vector3.new(def.position[1], 0, def.position[3])
		local cf = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, math.rad(def.yaw or 0), 0)
		local model, root, body = self:_newModel("Worker_" .. def.id, cf)
		local built = self.visuals.buildWorkerBody(body, cf, { mimic = truth == "mimic", revealed = false })

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "NameTag"
		billboard.Adornee = root
		billboard.Size = UDim2.fromOffset(220, 34)
		billboard.StudsOffset = Vector3.new(0, 8.6, 0)
		billboard.MaxDistance = 42
		billboard.AlwaysOnTop = false
		billboard.LightInfluence = 0
		billboard.Parent = model
		local label = Instance.new("TextLabel")
		label.BackgroundColor3 = Color3.fromRGB(10, 12, 16)
		label.BackgroundTransparency = 0.35
		label.BorderSizePixel = 0
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.Code
		label.Text = def.name .. "  //  " .. def.role
		label.TextColor3 = Color3.fromRGB(240, 240, 235)
		label.TextScaled = true
		label.Parent = billboard

		local worker = {
			id = def.id,
			name = def.name,
			role = def.role,
			room = def.room,
			pos = pos,
			cframe = cf,
			truth = truth,
			model = model,
			body = body,
			root = root,
			flickerEyes = built.flickerEyes,
			nextFlicker = os.clock() + 1.5 + self.rng:NextNumber() * 2.5,
			flickerUntil = 0,
			resolved = false,
		}
		table.insert(self.workers, worker)
		self.workersById[worker.id] = worker
	end
end

function MonsterService:_flickerWorkers(now)
	for _, w in ipairs(self.workers) do
		if not w.resolved and w.truth == "mimic" and #w.flickerEyes > 0 then
			if now >= w.nextFlicker then
				w.flickerUntil = now + 0.38
				w.nextFlicker = now + 2.3 + self.rng:NextNumber() * 2.2
			end
			local visible = now < w.flickerUntil
			for _, eye in ipairs(w.flickerEyes) do
				eye.Transparency = visible and 0 or 1
			end
		end
	end
end

function MonsterService:getWorker(id)
	return self.workersById[id]
end

function MonsterService:findNearestUnresolvedWorker(pos, range)
	local best, bestD = nil, range or 8.5
	for _, w in ipairs(self.workers) do
		if not w.resolved then
			local d = flatDist(pos, w.pos)
			if d <= bestD then
				bestD = d
				best = w
			end
		end
	end
	return best
end

function MonsterService:resolveWorker(workerId, action, player)
	local w = self.workersById[workerId]
	if not w or w.resolved then
		return nil
	end
	w.resolved = true
	local pos = Vector3.new(w.pos.X, 2.5, w.pos.Z)
	if w.model then
		w.model:Destroy()
		w.model = nil
	end

	if action == "burn" then
		self.visuals.burst(self.fxFolder, pos, { Color3.fromRGB(210, 40, 40), Color3.fromRGB(240, 240, 235), Color3.fromRGB(255, 140, 40) }, 12, 5, 7)
		local newly = self.hooks.record("worker_burns", player, 1)
		if w.truth == "mimic" then
			self.hooks.notify(self.text.fmt(self.text.toasts.workerBurnedCopy, { name = w.name }), "good", 4)
		else
			self.hooks.notify(self.text.fmt(self.text.toasts.workerBurnedHuman, { name = w.name }), "bad", 5)
		end
		return { action = "burn", truth = w.truth, newly = newly, spawned = false }
	elseif action == "save" then
		if w.truth == "human" then
			self.visuals.burst(self.fxFolder, pos, { Color3.fromRGB(120, 235, 255), Color3.fromRGB(240, 240, 235) }, 8, 4, 6)
			local heal = self.config.Workers.HealOnSave
			self.hooks.healPlayer(player, heal)
			local newly = self.hooks.record("worker_saves", player, 1)
			self.hooks.notify(self.text.fmt(self.text.toasts.workerSavedHuman, { name = w.name, heal = heal }), "good", 4)
			return { action = "save", truth = w.truth, newly = newly, spawned = false }
		else
			local newly = self.hooks.record("worker_saves", player, 1)
			local playerPos = self.hooks.getPlayerPosition(player) or (w.pos + Vector3.new(0, 0, -4))
			local dir = flatDir(w.pos, playerPos)
			local spawnPos = self:_clampPoint(w.room, w.pos + dir * 2.4, 2.2)
			local fam = self:spawnCreature("familiar", w.room, spawnPos)
			if fam then
				fam.aggro = true
				fam.targetPlayer = player
				fam.nextAttack = os.clock() + 0.7
			end
			self.hooks.notify(self.text.fmt(self.text.toasts.workerSavedCopy, { name = w.name }), "bad", 5)
			return { action = "save", truth = w.truth, newly = newly, spawned = true, familiar = fam }
		end
	end
	return nil
end

-- Creature spawning -----------------------------------------------------------

function MonsterService:spawnCreature(typeId, room, pos, opts)
	opts = opts or {}
	local def = self.types.get(typeId)
	if not def then
		return nil
	end
	local floorPos = Vector3.new(pos.X, 0, pos.Z)
	local cf = CFrame.new(floorPos) * CFrame.Angles(0, self.rng:NextNumber() * math.pi * 2, 0)
	local model, root, body = self:_newModel(def.name or typeId, cf)
	self.visuals.buildCreatureBody(body, typeId, cf)

	self.uid += 1
	local sizes = FREEZE_SIZES[typeId] or FREEZE_SIZES.darter
	local now = os.clock()
	local creature = {
		uid = self.uid,
		typeId = typeId,
		def = def,
		model = model,
		root = root,
		body = body,
		pos = floorPos,
		room = room,
		home = floorPos,
		homeRoom = room,
		health = def.maxHealth,
		maxHealth = def.maxHealth,
		batonHits = 0,
		isScout = def.isScout == true,
		bossOwned = opts.bossOwned == true,
		lureResist = opts.lureResist == true,
		faceDir = cf.LookVector,
		nextAttack = now + 0.6,
		nextSplitAt = now + 1.0,
		slowUntil = 0,
		frozenUntil = 0,
		frozenShown = false,
		freezeSize = sizes[1],
		freezeCenterY = sizes[2],
		targetPlayer = nil,
		ventHitLureId = -1,
		aggro = false,
		dead = false,
	}
	creature.pos = self:_clampPoint(room, floorPos, 1.4)
	creature.home = creature.pos
	table.insert(self.creatures, creature)
	return creature
end

function MonsterService:spawnScout(pos, room, bossOwned, lureResist)
	return self:spawnCreature("scout", room, pos, { bossOwned = bossOwned == true, lureResist = lureResist == true })
end

function MonsterService:countBossOwned(typeId)
	local count = 0
	for _, c in ipairs(self.creatures) do
		if not c.dead and c.bossOwned and c.typeId == typeId then
			count += 1
		end
	end
	return count
end

function MonsterService:getBossOwned(typeId)
	local list = {}
	for _, c in ipairs(self.creatures) do
		if not c.dead and c.bossOwned and c.typeId == typeId then
			table.insert(list, c)
		end
	end
	return list
end

function MonsterService:_spawnInitial(teamSize)
	local now = os.clock()
	-- One Darter guard in each sector.
	for _, sectorId in ipairs(self.sectors.Order) do
		local sector = self.sectors.List[sectorId]
		local p = sector.spawnPoints[1]
		local c = self:spawnCreature("darter", sector.room, Vector3.new(p[1], 0, p[3]))
		if c then
			c.nextAttack = now + 1.0
		end
	end
	-- Extra players add extra guards.
	for _ = 1, math.max(0, (teamSize or 1) - 1) do
		local sectorId = self.sectors.Order[self.rng:NextInteger(1, #self.sectors.Order)]
		local sector = self.sectors.List[sectorId]
		local p = sector.spawnPoints[self.rng:NextInteger(1, #sector.spawnPoints)]
		self:spawnCreature("darter", sector.room, Vector3.new(p[1], 0, p[3]))
	end
end

function MonsterService:_nearestSpawnPoint(origin, minDist, maxDist, excludeSealed)
	local best, bestScore = nil, math.huge
	for _, sectorId in ipairs(self.sectors.Order) do
		local con = self.map:getConsole(sectorId)
		if not (excludeSealed and con and con.sealed) then
			local sector = self.sectors.List[sectorId]
			for _, p in ipairs(sector.spawnPoints) do
				local pos = Vector3.new(p[1], 0, p[3])
				local d = flatDist(origin, pos)
				if d >= minDist and d <= maxDist then
					local score = math.abs(d - (minDist + maxDist) / 2)
					if score < bestScore then
						bestScore = score
						best = { room = sector.room, pos = pos }
					end
				end
			end
		end
	end
	return best
end

function MonsterService:spawnAdaptation(typeId, player)
	if not self.active or not self.runModel then
		return nil
	end
	if not self.runModel:isUnlocked(typeId) then
		return nil
	end
	if self:countCreatures(typeId) > 0 then
		return nil
	end
	local origin = (player and self.hooks.getPlayerPosition(player)) or Vector3.new(0, 0, 6)
	local spot = self:_nearestSpawnPoint(origin, 15, 75, true)
	if not spot then
		spot = self:_nearestSpawnPoint(origin, 0, 200, false)
	end
	if not spot then
		return nil
	end
	local c = self:spawnCreature(typeId, spot.room, spot.pos)
	if c then
		c.nextAttack = os.clock() + 1.0
		self.visuals.burst(self.fxFolder, Vector3.new(spot.pos.X, 3, spot.pos.Z),
			{ Color3.fromRGB(220, 40, 40), Color3.fromRGB(240, 240, 235) }, 8, 4, 6)
	end
	return c
end

-- Copy mechanics --------------------------------------------------------------

function MonsterService:_transform(c, typeId, bonusHealth)
	if c.dead then
		return
	end
	local def = self.types.get(typeId)
	if not def then
		return
	end
	local cf = c.model:GetPivot()
	local oldBody = c.body
	local body = Instance.new("Folder")
	body.Name = "Body"
	body.Parent = c.model
	if oldBody then
		oldBody:Destroy()
	end
	self.visuals.buildCreatureBody(body, typeId, cf)

	c.typeId = typeId
	c.def = def
	c.body = body
	c.batonHits = 0
	c.maxHealth = def.maxHealth
	c.health = clamp(c.health + (bonusHealth or 0), 1, def.maxHealth)
	c.isScout = def.isScout == true
	c.frozenUntil = 0
	c.frozenShown = false
	c.slowUntil = 0
	c.nextAttack = os.clock() + 0.6
	local sizes = FREEZE_SIZES[typeId] or FREEZE_SIZES.darter
	c.freezeSize = sizes[1]
	c.freezeCenterY = sizes[2]
end

function MonsterService:applyBaton(c, baseDamage, player)
	if not c or c.dead then
		return false
	end
	local now = os.clock()
	local dmg = baseDamage * (c.def.batonMult or 1)
	if now < c.frozenUntil then
		dmg *= self.config.Tools.baton.frozenBonus
	end
	c.health -= dmg
	c.batonHits = (c.batonHits or 0) + 1

	if c.health > 0 and c.typeId == "darter" and c.batonHits >= self.config.Mutations.batonHitsRequired then
		self:_transform(c, "armored", 45)
		local p = Vector3.new(c.pos.X, 3.2, c.pos.Z)
		self.visuals.burst(self.fxFolder, p, { Color3.fromRGB(160, 170, 178), Color3.fromRGB(255, 150, 30), Color3.fromRGB(212, 36, 40) }, 12, 5, 8)
		self.hooks.notify(self.text.toasts.batonGrown, "warn", 4)
	end

	if c.health <= 0 then
		self:killCreature(c, "baton", player)
	end
	return true
end

function MonsterService:applyCoolant(c, baseDamage, player)
	if not c or c.dead then
		return false
	end
	local now = os.clock()
	local mult = c.def.coolantMult or 1
	c.health -= baseDamage * mult

	local slow = self.config.Tools.coolant.slowDuration
	if mult < 0.5 then
		slow *= 0.35
	end
	c.slowUntil = math.max(c.slowUntil, now + slow)

	local freeze = c.def.freezeDuration or 0
	if freeze >= 1.0 and c.health > 0 then
		c.frozenUntil = math.max(c.frozenUntil, now + freeze)
	end

	if c.health <= 0 then
		self:killCreature(c, "coolant", player)
	end
	return true
end

function MonsterService:killCreature(c, cause, player)
	if not c or c.dead then
		return
	end
	c.dead = true
	for i, other in ipairs(self.creatures) do
		if other == c then
			table.remove(self.creatures, i)
			break
		end
	end
	local p = Vector3.new(c.pos.X, 2.8, c.pos.Z)
	if c.model then
		c.model:Destroy()
		c.model = nil
	end
	local colors = { Color3.fromRGB(212, 36, 40), Color3.fromRGB(242, 242, 236) }
	if c.typeId == "armored" then
		table.insert(colors, Color3.fromRGB(158, 168, 176))
	elseif c.typeId == "chiller" then
		table.insert(colors, Color3.fromRGB(120, 225, 255))
	end
	self.visuals.burst(self.fxFolder, p, colors, c.isScout and 6 or 12, c.isScout and 3 or 5, c.isScout and 5 or 8)

	if cause == "vent" then
		self.hooks.record("vent_kills", nil, 1)
	end
	if c.isScout then
		self.hooks.record("scout_kills", player, 1)
	elseif cause == "baton" or cause == "coolant" then
		self.hooks.record("creature_kills", player, 1)
	end
end

function MonsterService:_splitCreature(c, player, now)
	if not c or c.dead or c.typeId ~= "splitter" then
		return false
	end
	local scouts = self:countCreatures("scout", true)
	local room = self.config.Spawns.ScoutCap - scouts
	if room <= 0 then
		return false
	end
	local count = math.min(c.def.splitCount or 3, room)
	local spawned = 0
	for i = 1, count do
		local angle = (i / count) * math.pi * 2
		local raw = c.pos + Vector3.new(math.cos(angle) * 2.7, 0, math.sin(angle) * 2.7)
		local pos = self:_clampPoint(c.room, raw, 2.0)
		local scout = self:spawnScout(pos, c.room, c.bossOwned == true, false)
		if scout then
			scout.home = c.pos
			scout.homeRoom = c.room
			scout.aggro = true
			scout.targetPlayer = player
			spawned += 1
		end
	end
	c.nextSplitAt = now + (c.def.splitCooldown or 5)
	if spawned > 0 then
		self.visuals.burst(self.fxFolder, Vector3.new(c.pos.X, 3.2, c.pos.Z), { Color3.fromRGB(242, 242, 236), Color3.fromRGB(212, 36, 40) }, 10, 5, 7)
		self.hooks.record("splits", player, 1)
		self.hooks.notify(self.text.toasts.split, "warn", 4)
		return true
	end
	return false
end

-- A player just hid in a locker.
function MonsterService:onPlayerHid(player)
	if not self.active then
		return
	end
	local now = os.clock()
	local playerPos = self.hooks.getPlayerPosition(player) or Vector3.new(0, 0, 0)
	local snapshot = {}
	for i, c in ipairs(self.creatures) do
		snapshot[i] = c
	end

	local anySplitterInRange = false
	local didSplit = false
	for _, c in ipairs(snapshot) do
		if not c.dead and c.typeId == "splitter" and not c.bossOwned then
			local range = c.def.splitRange or 60
			if flatDist(c.pos, playerPos) <= range then
				anySplitterInRange = true
				if now >= c.nextSplitAt then
					if self:_splitCreature(c, player, now) then
						didSplit = true
					end
				end
			end
		end
	end

	if not anySplitterInRange and not didSplit then
		-- The nearest Darter becomes a Splitter and splits right away.
		local best, bestD = nil, 120
		for _, c in ipairs(snapshot) do
			if not c.dead and c.typeId == "darter" and not c.bossOwned then
				local d = flatDist(c.pos, playerPos)
				if d <= bestD then
					bestD = d
					best = c
				end
			end
		end
		if best then
			self:_transform(best, "splitter", 15)
			self.visuals.burst(self.fxFolder, Vector3.new(best.pos.X, 3.2, best.pos.Z),
				{ Color3.fromRGB(242, 242, 236), Color3.fromRGB(212, 36, 40), Color3.fromRGB(118, 22, 28) }, 12, 5, 8)
			self:_splitCreature(best, player, now)
		else
			local spot = self:_nearestSpawnPoint(playerPos, 12, 70, false)
			if spot then
				local c = self:spawnCreature("splitter", spot.room, spot.pos)
				if c then
					c.nextSplitAt = 0
					self:_splitCreature(c, player, now)
				end
			end
		end
	end
end

-- Per-frame AI -----------------------------------------------------------------

function MonsterService:_updateFreeze(c, now)
	if now < c.frozenUntil then
		if not c.frozenShown then
			self.visuals.addFreezeOverlay(c.body, c.model:GetPivot(), c.freezeSize, c.freezeCenterY)
			c.frozenShown = true
		end
	elseif c.frozenShown then
		self.visuals.removeFreeze(c.body)
		c.frozenShown = false
	end
end

function MonsterService:_pose(c)
	local dir = c.faceDir
	if dir.Magnitude < 0.01 then
		dir = Vector3.new(0, 0, 1)
	end
	local pos = Vector3.new(c.pos.X, 0, c.pos.Z)
	c.model:PivotTo(CFrame.lookAt(pos, pos + dir))
end

function MonsterService:_moveCreature(c, point, speed, dt, now)
	local dx = point.X - c.pos.X
	local dz = point.Z - c.pos.Z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 0.12 then
		return
	end
	local nx, nz = dx / dist, dz / dist
	local stepDist = math.min(dist, speed * dt)
	c.pos = Vector3.new(c.pos.X + nx * stepDist, 0, c.pos.Z + nz * stepDist)
	c.faceDir = Vector3.new(nx, 0, nz)
	self:_pose(c)
end

function MonsterService:_routePoint(c, targetPos, targetRoom)
	if not targetRoom or targetRoom == c.room then
		return targetPos
	end
	local nextRoom = self.nav:nextRoom(c.room, targetRoom)
	if not nextRoom then
		return targetPos
	end
	local door = self.nav:doorPosition(c.room, nextRoom)
	if not door then
		return targetPos
	end
	if flatDist(c.pos, door) <= 3.4 then
		c.room = nextRoom
	end
	return door
end

function MonsterService:_findTarget(c, targets, def)
	local current = nil
	if c.targetPlayer then
		for _, e in ipairs(targets) do
			if e.player == c.targetPlayer then
				current = e
				break
			end
		end
		if current and flatDist(c.pos, c.home) > (def.leash or 50) then
			current = nil
		end
		if current and flatDist(c.pos, current.pos) > (def.aggroRange or 32) + 22 then
			current = nil
		end
	end
	if not current then
		local bestD = def.aggroRange or 32
		for _, e in ipairs(targets) do
			local d = flatDist(c.pos, e.pos)
			if d <= bestD then
				bestD = d
				current = e
			end
		end
	end
	c.targetPlayer = current and current.player or nil
	c.aggro = current ~= nil
	return current
end

function MonsterService:_bestActiveVent(pos, maxRange, now)
	local best, bestD, bestLure = nil, maxRange or 55, nil
	for _, vent in pairs(self.map:getAllVents()) do
		if vent.activeUntil > now then
			local d = flatDist(pos, vent.position)
			if d <= bestD then
				bestD = d
				best = vent
				bestLure = vent.lureId
			end
		end
	end
	return best, bestLure
end

function MonsterService:_updateCreature(c, dt, now, targets)
	local def = c.def
	self:_updateFreeze(c, now)
	local frozen = now < c.frozenUntil

	-- Scouts rush an active steam vent and die in it.
	if c.isScout and not c.lureResist and not frozen then
		local vent = self:_bestActiveVent(c.pos, self.config.Tools.vent.scoutLureRange, now)
		if vent then
			if c.room == vent.room and flatDist(c.pos, vent.position) <= self.config.Tools.vent.triggerRadius then
				self:killCreature(c, "vent", nil)
				return
			end
			local point = self:_routePoint(c, vent.position, vent.room)
			if c.room == vent.room and flatDist(c.pos, point) <= self.config.Tools.vent.triggerRadius then
				self:killCreature(c, "vent", nil)
				return
			end
			self:_moveCreature(c, point, def.speed * 1.08, dt, now)
			return
		end
	end

	-- Splitter adults are drawn to a vent once per lure and take heavy damage.
	if c.typeId == "splitter" and not c.bossOwned and not frozen then
		local vent, lureId = self:_bestActiveVent(c.pos, self.config.Tools.vent.adultLureRange, now)
		if vent and c.ventHitLureId ~= lureId then
			if c.room == vent.room and flatDist(c.pos, vent.position) <= self.config.Tools.vent.triggerRadius then
				c.ventHitLureId = lureId
				c.health -= self.config.Tools.vent.adultDamage
				c.slowUntil = math.max(c.slowUntil, now + self.config.Tools.vent.adultSlow)
				self.visuals.burst(self.fxFolder, Vector3.new(c.pos.X, 3, c.pos.Z),
					{ Color3.fromRGB(235, 240, 245), Color3.fromRGB(242, 242, 236) }, 8, 4, 7)
				if c.health <= 0 then
					self:killCreature(c, "vent", nil)
					return
				end
			else
				local point = self:_routePoint(c, vent.position, vent.room)
				self:_moveCreature(c, point, def.speed * 0.9, dt, now)
				return
			end
		end
	end

	local target = self:_findTarget(c, targets, def)
	if not target then
		if flatDist(c.pos, c.home) > 0.9 and not frozen then
			local point = self:_routePoint(c, c.home, c.homeRoom)
			self:_moveCreature(c, point, def.speed * 0.65, dt, now)
		end
		return
	end

	local targetFloor = Vector3.new(target.pos.X, 0, target.pos.Z)
	local targetRoom = self.nav:roomAt(target.pos) or c.room
	if c.room == targetRoom and flatDist(c.pos, targetFloor) <= (def.attackRange or 4.5) then
		if not frozen then
			c.faceDir = flatDir(c.pos, targetFloor)
			self:_pose(c)
			if now >= c.nextAttack then
				c.nextAttack = now + (def.attackCooldown or 1.3)
				self.hooks.damagePlayer(target.player, def.damage, c.pos)
			end
		end
		return
	end

	if frozen then
		return
	end
	local point = self:_routePoint(c, targetFloor, targetRoom)
	local speed = def.speed
	if now < c.slowUntil then
		speed *= 0.45
	end
	self:_moveCreature(c, point, speed, dt, now)
end

function MonsterService:_spawnStep(now, targets)
	if now < self.nextSpawnAt then
		return
	end
	local adults = self:countCreatures(nil, false)
	local cap = self.config.Spawns.CapBase + self.config.Spawns.CapPerPlayer * self.teamSize
	if adults >= cap then
		self.nextSpawnAt = now + 1.5
		return
	end

	local pool, total = {}, 0
	for _, id in ipairs({ "darter", "armored", "splitter", "chiller", "familiar" }) do
		local def = self.types.Types[id]
		local allowed = id == "darter" or (self.runModel and self.runModel:isUnlocked(id))
		if def and allowed and (def.spawnWeight or 0) > 0 then
			total += def.spawnWeight
			table.insert(pool, { id = id, weight = def.spawnWeight })
		end
	end
	local chosen = "darter"
	if total > 0 then
		local roll = self.rng:NextNumber() * total
		for _, entry in ipairs(pool) do
			roll -= entry.weight
			if roll <= 0 then
				chosen = entry.id
				break
			end
		end
	end

	local candidates = {}
	for _, sectorId in ipairs(self.sectors.Order) do
		local con = self.map:getConsole(sectorId)
		if not (con and con.sealed) then
			local sector = self.sectors.List[sectorId]
			for _, p in ipairs(sector.spawnPoints) do
				local pos = Vector3.new(p[1], 0, p[3])
				local ok = true
				for _, e in ipairs(targets) do
					if flatDist(pos, e.pos) < self.config.Spawns.MinSpawnDistance then
						ok = false
						break
					end
				end
				if ok then
					table.insert(candidates, { room = sector.room, pos = pos })
				end
			end
		end
	end

	if #candidates == 0 then
		self.nextSpawnAt = now + 2
		return
	end
	local spot = candidates[self.rng:NextInteger(1, #candidates)]
	self:spawnCreature(chosen, spot.room, spot.pos)
	self.visuals.burst(self.fxFolder, Vector3.new(spot.pos.X, 2.6, spot.pos.Z),
		{ Color3.fromRGB(212, 36, 40), Color3.fromRGB(242, 242, 236) }, 6, 3, 5)

	local interval = math.max(self.config.Spawns.MinInterval,
		self.config.Spawns.IntervalBase - (self.teamSize - 1) * self.config.Spawns.IntervalReductionPerPlayer)
	self.nextSpawnAt = now + interval
end

function MonsterService:step(dt)
	if not self.active then
		return
	end
	dt = math.min(dt, 0.05)
	local now = os.clock()
	self:_flickerWorkers(now)
	local targets = self.hooks.getTargets()

	if self.regularSpawning and self.runModel then
		self:_spawnStep(now, targets)
	end

	local snapshot = {}
	for i, c in ipairs(self.creatures) do
		snapshot[i] = c
	end
	for _, c in ipairs(snapshot) do
		if not c.dead and c.model then
			self:_updateCreature(c, dt, now, targets)
		end
	end
end

return MonsterService
