-- HELIX FACILITY // final boss built from the run record.
local RunService = game:GetService("RunService")

local BossService = {}
BossService.__index = BossService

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

function BossService.new(deps)
	local self = setmetatable({}, BossService)
	self.config = deps.config
	self.bossData = deps.bossData
	self.text = deps.text
	self.mapData = deps.mapData
	self.nav = deps.nav
	self.visuals = deps.visuals
	self.fxFolder = deps.fxFolder
	self.entitiesFolder = deps.entitiesFolder
	self.monster = deps.monster
	self.hooks = deps.hooks
	self.rng = Random.new(4242)
	self.active = false
	self.dead = true
	self.profile = nil
	self.state = "idle"
	self.action = nil
	self.telegraphParts = nil
	self.frozenShown = false
	self.model = nil

	RunService.Heartbeat:Connect(function(dt)
		self:step(dt)
	end)
	return self
end

function BossService:spawn(profile, teamSize)
	self:clear()
	self.profile = profile
	self.maxHp = profile.bossHp
	self.hp = self.maxHp
	self.active = true
	self.dead = false
	self.state = "idle"
	self.action = nil
	self.telegraphParts = nil
	self.frozenShown = false
	self.frozenUntil = 0
	self.slowUntil = 0
	self.rng = Random.new((profile.bossHp or 600) + 31337)

	local room = self.mapData.BossRoom
	local spawn = self.mapData.BossSpawn
	local floorPos = Vector3.new(spawn[1], 0, spawn[3])
	self.room = room
	self.homeRoom = room
	self.pos = floorPos
	self.home = floorPos
	self.faceDir = Vector3.new(0, 0, 1)

	local cf = CFrame.lookAt(floorPos, floorPos + self.faceDir)
	local model = Instance.new("Model")
	model.Name = "FinalStrain"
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
	root.CFrame = cf
	root.Parent = model
	local body = Instance.new("Folder")
	body.Name = "Body"
	body.Parent = model
	model.PrimaryPart = root
	model.WorldPivot = cf
	self.visuals.buildBossBody(body, cf, profile)
	self.model = model
	self.body = body

	local now = os.clock()
	self.nextAttackAt = now + 3.0
	self.nextMeleeAt = now + 1.5
	self.nextScoutAt = now + 4.0
	self.nextFrostAt = now + 5.0
	self.nextFamiliarAt = now + 6.0

	self.visuals.burst(self.fxFolder, Vector3.new(floorPos.X, 4.5, floorPos.Z),
		{ Color3.fromRGB(212, 36, 40), Color3.fromRGB(242, 242, 236), Color3.fromRGB(255, 150, 30) }, 22, 8, 11)
end

function BossService:isActive()
	return self.active and not self.dead
end

function BossService:getPosition()
	return self.pos
end

function BossService:getState()
	if not self.active or not self.profile then
		return { active = false }
	end
	local now = os.clock()
	return {
		active = true,
		hp = math.floor(self.hp + 0.5),
		maxHp = math.floor(self.maxHp + 0.5),
		name = self.profile.name,
		tell = self.profile.tell,
		counter = self.profile.counter,
		archetype = self.profile.archetype,
		plates = self.profile.plates or 0,
		frozen = now < self.frozenUntil,
	}
end

function BossService:clear()
	self:_clearTelegraph()
	if self.model then
		self.model:Destroy()
		self.model = nil
	end
	self.active = false
	self.dead = true
	self.state = "idle"
	self.action = nil
	self.frozenShown = false
end

-- Damage ----------------------------------------------------------------------

function BossService:hit(tool, baseDamage, player)
	if not self.active or self.dead or not self.profile then
		return 0
	end
	local now = os.clock()
	local damage = 0
	if tool == "baton" then
		if now < self.frozenUntil then
			damage = baseDamage * 1.25
		else
			damage = baseDamage * (1 - (self.profile.plateDamageReduction or 0))
		end
	elseif tool == "coolant" then
		local resist = self.profile.frostResist or 0
		damage = baseDamage * (1 - resist)
		local freeze = self.bossData.CoolantFreeze * (1 - math.min(0.55, resist * 1.1))
		self.frozenUntil = math.max(self.frozenUntil, now + math.max(1.6, freeze))
		self.slowUntil = math.max(self.slowUntil, self.frozenUntil + 0.4)
		if self.state ~= "idle" then
			self:_cancelWindup()
		end
		self.visuals.burst(self.fxFolder, Vector3.new(self.pos.X, 5.2, self.pos.Z),
			{ Color3.fromRGB(140, 225, 255), Color3.fromRGB(235, 245, 255) }, 8, 4, 7)
	else
		return 0
	end
	self.hp = math.max(0, self.hp - damage)
	if self.hp <= 0 then
		self:_die(player)
	end
	return damage
end

function BossService:_die(player)
	if self.dead then
		return
	end
	self.dead = true
	self.active = false
	self:_clearTelegraph()
	local p = Vector3.new(self.pos.X, 5.2, self.pos.Z)
	if self.model then
		self.model:Destroy()
		self.model = nil
	end
	self.visuals.burst(self.fxFolder, p,
		{ Color3.fromRGB(212, 36, 40), Color3.fromRGB(242, 242, 236), Color3.fromRGB(255, 150, 30), Color3.fromRGB(60, 225, 255) }, 34, 11, 13)
	self.state = "idle"
	self.action = nil
	self.frozenShown = false
	if self.hooks.onBossDefeated then
		self.hooks.onBossDefeated(self.profile)
	end
end

-- Movement and freeze visuals --------------------------------------------------

function BossService:_pose()
	local pos = Vector3.new(self.pos.X, 0, self.pos.Z)
	self.model:PivotTo(CFrame.lookAt(pos, pos + self.faceDir))
end

function BossService:_moveToward(point, speed, dt)
	local dx = point.X - self.pos.X
	local dz = point.Z - self.pos.Z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 0.12 then
		return
	end
	local nx, nz = dx / dist, dz / dist
	local stepDist = math.min(dist, speed * dt)
	self.pos = Vector3.new(self.pos.X + nx * stepDist, 0, self.pos.Z + nz * stepDist)
	self.faceDir = Vector3.new(nx, 0, nz)
	self:_pose()
end

function BossService:_routePoint(targetPos, targetRoom)
	if not targetRoom or targetRoom == self.room then
		return targetPos
	end
	local nextRoom = self.nav:nextRoom(self.room, targetRoom)
	if not nextRoom then
		return targetPos
	end
	local door = self.nav:doorPosition(self.room, nextRoom)
	if not door then
		return targetPos
	end
	if flatDist(self.pos, door) <= 3.8 then
		self.room = nextRoom
	end
	return door
end

function BossService:_updateFreezeVisual(now)
	if not self.model then
		return
	end
	if now < self.frozenUntil then
		if not self.frozenShown then
			self.visuals.addFreezeOverlay(self.body, self.model:GetPivot(), Vector3.new(9.2, 10.6, 7.6), 5.2)
			self.frozenShown = true
		end
	elseif self.frozenShown then
		self.visuals.removeFreeze(self.body)
		self.frozenShown = false
	end
end

-- Attacks ---------------------------------------------------------------------

function BossService:_clearTelegraph()
	if self.telegraphParts then
		self.visuals.destroyParts(self.telegraphParts)
		self.telegraphParts = nil
	end
end

function BossService:_cancelWindup()
	self.state = "idle"
	self.action = nil
	self:_clearTelegraph()
end

function BossService:_nearestTarget()
	local targets = self.hooks.getTargets()
	local best, bestD = nil, math.huge
	for _, t in ipairs(targets) do
		local d = flatDist(self.pos, t.pos)
		if d < bestD then
			bestD = d
			best = t
		end
	end
	return best
end

function BossService:_sameRoom(pos)
	local r = self.nav:roomAt(pos)
	return r == nil or r == self.room
end

function BossService:_spawnScouts(now, target)
	local p = self.profile
	local existing = self.monster:countBossOwned("scout")
	local count = math.min(p.scoutWave or 0, self.bossData.MaxBossScouts - existing)
	if count <= 0 then
		return
	end
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + now
		local raw = self.pos + Vector3.new(math.cos(angle) * 4.2, 0, math.sin(angle) * 4.2)
		local pos = self.monster:_clampPoint(self.room, raw, 2.4)
		local lureResist = (p.ventWary == true) and (i % 2 == 1)
		local scout = self.monster:spawnScout(pos, self.room, true, lureResist)
		if scout then
			scout.home = self.pos
			scout.homeRoom = self.room
			scout.aggro = true
			scout.targetPlayer = target and target.player or nil
			scout.nextAttack = now + 0.5
		end
	end
	self.nextScoutAt = now + self.bossData.ScoutInterval
	self.nextAttackAt = now + self.bossData.AttackInterval
	self.visuals.burst(self.fxFolder, Vector3.new(self.pos.X, 5.0, self.pos.Z),
		{ Color3.fromRGB(242, 242, 236), Color3.fromRGB(212, 36, 40) }, 14, 6, 8)
	self.hooks.notify(self.text.toasts.scoutsIncoming, "warn", 3)
end

function BossService:_spawnFamiliars(now, target)
	local p = self.profile
	local existing = self.monster:countBossOwned("familiar")
	local count = math.min(p.familiarSpawns or 0, self.bossData.MaxBossFamiliars - existing)
	if count <= 0 then
		return
	end
	for i = 1, count do
		local sign = (i % 2 == 0) and 1 or -1
		local raw = self.pos + Vector3.new(sign * (3.5 + i * 0.6), 0, 2.4)
		local pos = self.monster:_clampPoint(self.room, raw, 2.4)
		local fam = self.monster:spawnCreature("familiar", self.room, pos, { bossOwned = true })
		if fam then
			fam.home = self.pos
			fam.homeRoom = self.room
			fam.aggro = true
			fam.targetPlayer = target and target.player or nil
			fam.nextAttack = now + 0.8
		end
	end
	self.nextFamiliarAt = now + self.bossData.FamiliarInterval
	self.nextAttackAt = now + self.bossData.AttackInterval
	self.visuals.burst(self.fxFolder, Vector3.new(self.pos.X, 5.0, self.pos.Z),
		{ Color3.fromRGB(214, 168, 132), Color3.fromRGB(212, 36, 40), Color3.fromRGB(242, 242, 236) }, 14, 6, 8)
	self.hooks.notify(self.text.toasts.familiarsIncoming, "warn", 3)
end

function BossService:_beginSlam(now)
	self.state = "windup"
	self.action = { kind = "slam", endsAt = now + self.bossData.SlamWindup, radius = self.bossData.SlamRadius }
	self.telegraphParts = self.visuals.ringTelegraph(self.fxFolder, Vector3.new(self.pos.X, 0, self.pos.Z), self.bossData.SlamRadius,
		Color3.fromRGB(255, 70, 55), self.bossData.SlamWindup)
	self.nextAttackAt = now + self.bossData.AttackInterval
	self.hooks.notify(self.text.toasts.slamIncoming, "warn", 2)
end

function BossService:_beginCharge(now, targetFloor, dist)
	local dir = flatDir(self.pos, targetFloor)
	local distance = clamp(dist + 4, 10, self.bossData.ChargeDistance)
	self.state = "windup"
	self.action = {
		kind = "charge",
		endsAt = now + self.bossData.ChargeWindup,
		dir = dir,
		distance = distance,
		traveled = 0,
		hitPlayers = {},
		chargeEndsAt = 0,
	}
	self.telegraphParts = self.visuals.lineTelegraph(self.fxFolder, self.pos, dir, distance, Color3.fromRGB(255, 150, 30), self.bossData.ChargeWindup)
	self.nextAttackAt = now + self.bossData.AttackInterval
	self.hooks.notify(self.text.toasts.chargeIncoming, "warn", 2)
end

function BossService:_beginFrost(now)
	self.state = "windup"
	self.action = { kind = "frost", endsAt = now + self.bossData.FrostWindup, radius = self.bossData.FrostRadius }
	self.telegraphParts = self.visuals.ringTelegraph(self.fxFolder, Vector3.new(self.pos.X, 0, self.pos.Z), self.bossData.FrostRadius,
		Color3.fromRGB(70, 225, 255), self.bossData.FrostWindup)
	self.nextAttackAt = now + self.bossData.AttackInterval
	self.nextFrostAt = now + self.bossData.FrostInterval
	self.hooks.notify(self.text.toasts.frostPulse, "warn", 2)
end

function BossService:_chooseAction(now, target)
	local p = self.profile
	local targetFloor = Vector3.new(target.pos.X, 0, target.pos.Z)
	local targetRoom = self.nav:roomAt(target.pos) or self.room
	local dist = flatDist(self.pos, targetFloor)
	local archetype = p.archetype
	local options, total = {}, 0

	local function add(kind, weight, fn)
		if weight and weight > 0 then
			total += weight
			table.insert(options, { kind = kind, weight = weight, fn = fn })
		end
	end

	if dist <= 20 then
		add("slam", archetype == "warden" and 3.2 or 1.4, function()
			self:_beginSlam(now)
		end)
	end
	if (p.scoutWave or 0) > 0 and self.monster:countBossOwned("scout") < self.bossData.MaxBossScouts and now >= self.nextScoutAt then
		add("scouts", archetype == "hive" and 3.6 or 2.0, function()
			self:_spawnScouts(now, target)
		end)
	end
	if (p.corePower or 0) > 0 and now >= self.nextFrostAt and dist <= 26 then
		add("frost", archetype == "frost" and 3.6 or 1.8, function()
			self:_beginFrost(now)
		end)
	end
	if (p.familiarSpawns or 0) > 0 and self.monster:countBossOwned("familiar") < self.bossData.MaxBossFamiliars and now >= self.nextFamiliarAt then
		add("familiars", archetype == "mimic" and 3.6 or 2.0, function()
			self:_spawnFamiliars(now, target)
		end)
	end
	if targetRoom == self.room and dist >= 6 and dist <= 28 then
		local chargeWeight = (archetype == "darter") and 2.4 or ((p.hides or 0) > 0 and 1.5 or 0)
		add("charge", chargeWeight, function()
			self:_beginCharge(now, targetFloor, dist)
		end)
	end

	if #options == 0 or total <= 0 then
		return false
	end
	local roll = self.rng:NextNumber() * total
	for _, option in ipairs(options) do
		roll -= option.weight
		if roll <= 0 then
			option.fn()
			return true
		end
	end
	options[#options].fn()
	return true
end

function BossService:_releaseAction(now)
	local action = self.action
	if not action then
		self.state = "idle"
		return
	end
	local kind = action.kind
	if kind == "charge" then
		self.state = "charge"
		action.chargeEndsAt = now + 0.62
		return
	end
	self:_clearTelegraph()
	if kind == "slam" then
		local targets = self.hooks.getTargets()
		for _, t in ipairs(targets) do
			if flatDist(self.pos, t.pos) <= action.radius and self:_sameRoom(t.pos) then
				self.hooks.damagePlayer(t.player, self.bossData.SlamDamage, self.pos)
			end
		end
		self.visuals.burst(self.fxFolder, Vector3.new(self.pos.X, 0.8, self.pos.Z),
			{ Color3.fromRGB(255, 70, 55), Color3.fromRGB(158, 168, 176), Color3.fromRGB(255, 150, 30) }, 22, 12, 3)
	elseif kind == "frost" then
		local targets = self.hooks.getTargets()
		for _, t in ipairs(targets) do
			if flatDist(self.pos, t.pos) <= action.radius and self:_sameRoom(t.pos) then
				self.hooks.damagePlayer(t.player, self.bossData.FrostDamage, self.pos)
				if self.hooks.slowPlayer then
					self.hooks.slowPlayer(t.player, self.bossData.FrostSlowFactor, self.bossData.FrostSlowSeconds)
				end
			end
		end
		self.visuals.burst(self.fxFolder, Vector3.new(self.pos.X, 0.8, self.pos.Z),
			{ Color3.fromRGB(70, 225, 255), Color3.fromRGB(235, 245, 255) }, 24, 13, 3)
	end
	self.state = "idle"
	self.action = nil
end

function BossService:_stepCharge(now, dt)
	local action = self.action
	if not action then
		self.state = "idle"
		return
	end
	local move = math.min(self.bossData.ChargeSpeed * dt, action.distance - action.traveled)
	local nextX = self.pos.X + action.dir.X * move
	local nextZ = self.pos.Z + action.dir.Z * move
	local room = self.nav.rooms[self.room]
	local inside = true
	if room then
		local b = room.bounds
		inside = nextX >= b.x1 + 3.0 and nextX <= b.x2 - 3.0 and nextZ >= b.z1 + 3.0 and nextZ <= b.z2 - 3.0
	end
	if inside and move > 0 then
		self.pos = Vector3.new(nextX, 0, nextZ)
		action.traveled += move
	else
		action.traveled = action.distance
	end
	self.faceDir = action.dir
	self:_pose()

	local targets = self.hooks.getTargets()
	for _, t in ipairs(targets) do
		if not action.hitPlayers[t.player] and flatDist(self.pos, t.pos) <= self.bossData.ChargeHitRadius and self:_sameRoom(t.pos) then
			action.hitPlayers[t.player] = true
			self.hooks.damagePlayer(t.player, self.bossData.ChargeDamage, self.pos)
		end
	end

	if action.traveled >= action.distance - 0.01 or now >= action.chargeEndsAt or now >= self.frozenUntil then
		self:_clearTelegraph()
		self.state = "idle"
		self.action = nil
		self.visuals.burst(self.fxFolder, Vector3.new(self.pos.X, 1.0, self.pos.Z),
			{ Color3.fromRGB(255, 150, 30), Color3.fromRGB(158, 168, 176) }, 10, 6, 2)
	end
end

function BossService:step(dt)
	if not self.active or self.dead or not self.model then
		return
	end
	dt = math.min(dt, 0.05)
	local now = os.clock()
	self:_updateFreezeVisual(now)

	if now < self.frozenUntil then
		if self.state ~= "idle" then
			self:_cancelWindup()
		end
		return
	end

	if self.state == "windup" then
		if now >= self.action.endsAt then
			self:_releaseAction(now)
		end
		return
	elseif self.state == "charge" then
		self:_stepCharge(now, dt)
		return
	end

	local target = self:_nearestTarget()
	if not target then
		return
	end
	local targetFloor = Vector3.new(target.pos.X, 0, target.pos.Z)
	local targetRoom = self.nav:roomAt(target.pos) or self.room
	local dist = flatDist(self.pos, targetFloor)

	if targetRoom == self.room and dist <= self.bossData.MeleeRange then
		self.faceDir = flatDir(self.pos, targetFloor)
		self:_pose()
		if now >= self.nextMeleeAt then
			self.nextMeleeAt = now + self.bossData.MeleeCooldown
			self.hooks.damagePlayer(target.player, self.bossData.MeleeDamage, self.pos)
		end
		return
	end

	if dist > self.bossData.MeleeRange * 0.85 then
		local speed = self.bossData.MoveSpeed
		if now < self.slowUntil then
			speed *= 0.55
		end
		local point = self:_routePoint(targetFloor, targetRoom)
		self:_moveToward(point, speed, dt)
	end

	if now >= self.nextAttackAt then
		self:_chooseAction(now, target)
	end
end

return BossService
