-- HELIX FACILITY // server entry point.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Text = require(Shared:WaitForChild("Text"))
local StrainTypes = require(Shared:WaitForChild("StrainTypes"))
local Sectors = require(Shared:WaitForChild("Sectors"))
local BossData = require(Shared:WaitForChild("BossData"))
local MapData = require(Shared:WaitForChild("MapData"))
local RunModel = require(Shared:WaitForChild("RunModel"))
local StrainCard = require(Shared:WaitForChild("StrainCard"))

local ServerScriptService = game:GetService("ServerScriptService")
local HelixServer = ServerScriptService:WaitForChild("HelixServer")
local Navigation = require(HelixServer:WaitForChild("Navigation"))
local Visuals = require(HelixServer:WaitForChild("Visuals"))
local MapBuilder = require(HelixServer:WaitForChild("MapBuilder"))
local MonsterService = require(HelixServer:WaitForChild("MonsterService"))
local BossService = require(HelixServer:WaitForChild("BossService"))

-- Remotes
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end
local function makeRemote(name, kind)
	local r = remotesFolder:FindFirstChild(name)
	if r then return r end
	r = Instance.new(kind)
	r.Name = name
	r.Parent = remotesFolder
	return r
end
local StateEvent = makeRemote("State", "RemoteEvent")
local ToastEvent = makeRemote("Toast", "RemoteEvent")
local PromptEvent = makeRemote("Prompt", "RemoteEvent")
local ChannelEvent = makeRemote("Channel", "RemoteEvent")
local CardEvent = makeRemote("Card", "RemoteEvent")
local PhaseEvent = makeRemote("Phase", "RemoteEvent")
local ToolUseEvent = makeRemote("ToolUse", "RemoteEvent")
local InteractEvent = makeRemote("Interact", "RemoteEvent")
local LockerEvent = makeRemote("Locker", "RemoteEvent")
local StartRoundEvent = makeRemote("StartRound", "RemoteEvent")
local ReadyCardEvent = makeRemote("ReadyCard", "RemoteEvent")

-- State
local nav = Navigation.new(MapData)
local map = MapBuilder.new(Config, MapData, Sectors)
map:build()

local fxFolder = workspace:FindFirstChild("HelixFX")
local entitiesFolder = workspace:FindFirstChild("HelixEntities")

local runModel = nil
local monster = nil
local boss = nil
local phase = "lobby"
local teamSize = 1
local roundStartAt = 0
local roundEndAt = 0
local winner = false
local card = nil
local readyPlayers = {}
local playerHealth = {}
local playerDown = {}
local playerHidden = {}
local playerLocker = {}
local playerToolCooldown = {}
local playerCoolantCharges = {}
local playerSlowUntil = {}
local channelState = {}
local sealedCount = 0
local bossDefeated = false

local function notify(player, text, kind, duration)
	ToastEvent:FireClient(player, { text = text, kind = kind or "info", duration = duration or 3 })
end
local function notifyAll(text, kind, duration)
	for _, p in ipairs(Players:GetPlayers()) do
		notify(p, text, kind, duration)
	end
end
local function setPhase(p)
	phase = p
	PhaseEvent:FireAllClients(p)
end

local hooks = {}
hooks.notify = function(text, kind, duration)
	notifyAll(text, kind, duration)
end
hooks.record = function(action, player, amount)
	if not runModel then return {} end
	local uid = player and player.UserId or "team"
	return runModel:record(action, uid, amount)
end

local function getPlayerPosition(player)
	local char = player.Character
	if char then
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then return hrp.Position end
	end
	return nil
end
hooks.getPlayerPosition = getPlayerPosition

local function getTargets()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local pos = getPlayerPosition(p)
		if pos and not playerDown[p.UserId] then
			table.insert(list, { player = p, pos = pos })
		end
	end
	return list
end
hooks.getTargets = getTargets

hooks.damagePlayer = function(player, amount, pos)
	if not player or not player.Parent then return end
	local uid = player.UserId
	if playerDown[uid] then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	hum.Health = math.max(0, hum.Health - amount)
	if hum.Health <= 0 then
		playerDown[uid] = true
		notify(player, Text.toasts.allDown, "bad", 3)
		task.delay(Config.Players.RespawnDelay, function()
			playerDown[uid] = false
			if player.Character then
				local h = player.Character:FindFirstChildOfClass("Humanoid")
				if h then h.Health = Config.Players.MaxHealth end
				local hrp = player.Character:FindFirstChild("HumanoidRootPart")
				local sp = Config.Players.RespawnPoints[math.random(1, #Config.Players.RespawnPoints)]
				if hrp then hrp.CFrame = CFrame.new(sp[1], sp[2], sp[3]) end
			end
		end)
	end
end
hooks.healPlayer = function(player, amount)
	local char = player and player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.Health = math.min(Config.Players.MaxHealth, hum.Health + amount) end
end
hooks.slowPlayer = function(player, factor, seconds)
	if player then playerSlowUntil[player.UserId] = math.max(playerSlowUntil[player.UserId] or 0, os.clock() + seconds) end
end
hooks.onBossDefeated = function(profile)
	bossDefeated = true
	notifyAll(Text.toasts.bossDown, "good", 5)
	map:setOrbMood("idle")
	setPhase("core")
end

monster = MonsterService.new({
	config = Config,
	types = StrainTypes,
	text = Text,
	mapData = MapData,
	sectors = Sectors,
	nav = nav,
	map = map,
	visuals = Visuals,
	fxFolder = fxFolder,
	entitiesFolder = entitiesFolder,
	hooks = hooks,
})

boss = BossService.new({
	config = Config,
	bossData = BossData,
	text = Text,
	mapData = MapData,
	nav = nav,
	visuals = Visuals,
	fxFolder = fxFolder,
	entitiesFolder = entitiesFolder,
	monster = monster,
	hooks = hooks,
})

local function setupPlayer(player)
	playerHealth[player.UserId] = Config.Players.MaxHealth
	playerDown[player.UserId] = false
	playerHidden[player.UserId] = false
	playerCoolantCharges[player.UserId] = Config.Tools.coolant.maxCharges
	playerToolCooldown[player.UserId] = {}
	readyPlayers[player.UserId] = false
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid")
		hum.MaxHealth = Config.Players.MaxHealth
		hum.Health = Config.Players.MaxHealth
		hum.WalkSpeed = Config.Players.WalkSpeed
		hum.JumpPower = Config.Players.JumpPower
		hum.UseJumpPower = true
	end)
end
Players.PlayerAdded:Connect(setupPlayer)
for _, p in ipairs(Players:GetPlayers()) do setupPlayer(p) end
Players.PlayerRemoving:Connect(function(player)
	readyPlayers[player.UserId] = nil
end)

local function beginRound()
	runModel = RunModel.new(Config, StrainTypes, BossData, math.random(1, 100000))
	monster:beginRound(runModel, teamSize)
	map:resetState()
	sealedCount = 0
	bossDefeated = false
	card = nil
	readyPlayers = {}
	for _, p in ipairs(Players:GetPlayers()) do readyPlayers[p.UserId] = false end
	roundStartAt = os.clock()
	roundEndAt = roundStartAt + Config.Game.ShiftSeconds
	local spawns = Config.Players.SpawnPoints
	local i = 0
	for _, p in ipairs(Players:GetPlayers()) do
		i += 1
		local sp = spawns[((i - 1) % #spawns) + 1]
		if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
			p.Character.HumanoidRootPart.CFrame = CFrame.new(sp[1], sp[2], sp[3])
		end
	end
	setPhase("active")
	notifyAll(Text.toasts.roundStarted, "good", 5)
	notifyAll(Text.toasts.workersWarning, "warn", 5)
end

StartRoundEvent.OnServerEvent:Connect(function(player, data)
	if phase ~= "lobby" then return end
	teamSize = (data and data.teamSize) or #Players:GetPlayers()
	teamSize = math.clamp(teamSize, 1, math.min(Config.Players.MaxPlayers, #Players:GetPlayers()))
	if #Players:GetPlayers() < teamSize then
		notify(player, Text.fmt(Text.toasts.needTeam, { need = teamSize, have = #Players:GetPlayers() }), "warn", 4)
		return
	end
	setPhase("starting")
	for n = Config.Game.StartCountdown, 1, -1 do
		notifyAll(Text.fmt(Text.ui.shiftCountdown, { n = n }), "warn", 1)
		task.wait(1)
	end
	beginRound()
end)

local function handleBaton(player)
	local uid = player.UserId
	local now = os.clock()
	local cd = playerToolCooldown[uid].baton or 0
	if now < cd then notify(player, Text.toasts.toolCooldown, "warn", 2); return end
	playerToolCooldown[uid].baton = now + Config.Tools.baton.cooldown
	local pos = getPlayerPosition(player)
	if not pos then return end
	local look = player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character.HumanoidRootPart.CFrame.LookVector or Vector3.new(0,0,-1)
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude < 0.01 then look = Vector3.new(0,0,-1) else look = look.Unit end
	for _, c in ipairs(monster:getCreatures()) do
		if not c.dead then
			local toC = c.pos - pos
			local flat = Vector3.new(toC.X, 0, toC.Z)
			local d = flat.Magnitude
			if d <= Config.Tools.baton.range and d > 0.01 then
				local dot = flat.Unit:Dot(look)
				if dot >= Config.Tools.baton.coneDot then
					monster:applyBaton(c, Config.Tools.baton.damage, player)
				end
			end
		end
	end
	if boss:isActive() then
		local bp = boss:getPosition()
		local toB = bp - pos
		local flat = Vector3.new(toB.X,0,toB.Z)
		local d = flat.Magnitude
		if d <= Config.Tools.baton.range and d > 0.01 and flat.Unit:Dot(look) >= Config.Tools.baton.coneDot then
			boss:hit("baton", Config.Tools.baton.damage, player)
			runModel:record("boss_hits", player.UserId, 1)
		end
	end
	Visuals.swingEffect(fxFolder, player.Character.HumanoidRootPart.CFrame)
end

local function handleCoolant(player)
	local uid = player.UserId
	local now = os.clock()
	local cd = playerToolCooldown[uid].coolant or 0
	if now < cd then notify(player, Text.toasts.toolCooldown, "warn", 2); return end
	if (playerCoolantCharges[uid] or 0) <= 0 then notify(player, Text.toasts.coolantEmpty, "warn", 2); return end
	playerCoolantCharges[uid] -= 1
	playerToolCooldown[uid].coolant = now + Config.Tools.coolant.cooldown
	local pos = getPlayerPosition(player)
	if not pos then return end
	local look = player.Character.HumanoidRootPart.CFrame.LookVector
	look = Vector3.new(look.X,0,look.Z)
	if look.Magnitude < 0.01 then look = Vector3.new(0,0,-1) else look = look.Unit end
	runModel:record("coolant_uses", player.UserId, 1)
	Visuals.coolantEffect(fxFolder, player.Character.HumanoidRootPart.CFrame, Config.Tools.coolant.range)
	for _, c in ipairs(monster:getCreatures()) do
		if not c.dead then
			local toC = c.pos - pos
			local flat = Vector3.new(toC.X,0,toC.Z)
			local d = flat.Magnitude
			if d <= Config.Tools.coolant.range and d > 0.01 then
				local dot = flat.Unit:Dot(look)
				if dot >= Config.Tools.coolant.coneDot then
					monster:applyCoolant(c, Config.Tools.coolant.damage, player)
				end
			end
		end
	end
	if boss:isActive() then
		local bp = boss:getPosition()
		local toB = bp - pos
		local flat = Vector3.new(toB.X,0,toB.Z)
		local d = flat.Magnitude
		if d <= Config.Tools.coolant.range and d > 0.01 and flat.Unit:Dot(look) >= Config.Tools.coolant.coneDot then
			boss:hit("coolant", Config.Tools.coolant.damage, player)
		end
	end
	task.delay(Config.Tools.coolant.rechargeSeconds, function()
		if player.Parent then
			playerCoolantCharges[uid] = math.min(Config.Tools.coolant.maxCharges, (playerCoolantCharges[uid] or 0) + 1)
			notify(player, Text.toasts.coolantRecharged, "good", 2)
		end
	end)
end

local function handleVent(player)
	local uid = player.UserId
	local now = os.clock()
	local cd = playerToolCooldown[uid].vent or 0
	if now < cd then notify(player, Text.toasts.toolCooldown, "warn", 2); return end
	local pos = getPlayerPosition(player)
	if not pos then return end
	local best, bestD = nil, Config.Tools.vent.range
	for _, v in pairs(map:getAllVents()) do
		local d = (v.position - pos).Magnitude
		if d <= bestD then bestD = d; best = v end
	end
	if not best then notify(player, Text.toasts.ventNone, "warn", 3); return end
	playerToolCooldown[uid].vent = now + Config.Tools.vent.cooldown
	map:activateVent(best.id, Config.Tools.vent.lureDuration)
	notifyAll(Text.toasts.ventTriggered, "warn", 3)
	runModel:record("vent_lures", player.UserId, 1)
end

local function handleInteract(player)
	local uid = player.UserId
	local now = os.clock()
	local cd = playerToolCooldown[uid].interact or 0
	if now < cd then return end
	playerToolCooldown[uid].interact = now + Config.Tools.interact.cooldown
	local pos = getPlayerPosition(player)
	if not pos then return end
	if playerHidden[uid] then
		playerHidden[uid] = false
		local lid = playerLocker[uid]
		if lid then
			local locker = map:getLocker(lid)
			if locker then locker.occupant = nil end
			playerLocker[uid] = nil
		end
		notify(player, Text.toasts.notHidden, "info", 2)
		return
	end
	local worker = monster:findNearestUnresolvedWorker(pos, Config.Tools.interact.range)
	if worker then
		channelState[uid] = { kind = "save", target = worker.id, startedAt = now, duration = Config.Tools.interact.saveDuration, pos = pos }
		ChannelEvent:FireClient(player, { kind = "save", target = worker.id, progress = 0 })
		return
	end
	for _, sid in ipairs(Sectors.Order) do
		local con = map:getConsole(sid)
		if con and not con.sealed and (con.position - pos).Magnitude <= Config.Tools.interact.range then
			channelState[uid] = { kind = "seal", target = sid, startedAt = now, duration = Config.Tools.interact.sealDuration, pos = pos }
			ChannelEvent:FireClient(player, { kind = "seal", target = sid, progress = 0 })
			return
		end
	end
	local coreCon = map:getConsole("core")
	if coreCon and coreCon.coreState == "ready" and (coreCon.position - pos).Magnitude <= Config.Tools.interact.range then
		channelState[uid] = { kind = "core", target = "core", startedAt = now, duration = Config.Tools.interact.coreDuration, pos = pos }
		ChannelEvent:FireClient(player, { kind = "core", target = "core", progress = 0 })
		return
	end
	for id, locker in pairs(map:getAllLockers()) do
		if (locker.position - pos).Magnitude <= Config.Tools.interact.lockerRange then
			if not locker.occupant then
				locker.occupant = player
				playerHidden[uid] = true
				playerLocker[uid] = id
				if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
					player.Character.HumanoidRootPart.CFrame = locker.entryCFrame
				end
				notify(player, Text.toasts.hidden, "info", 3)
				monster:onPlayerHid(player)
				runModel:record("hides", player.UserId, 1)
				return
			end
		end
	end
	notify(player, Text.toasts.noTarget, "warn", 2)
end

ToolUseEvent.OnServerEvent:Connect(function(player, data)
	if phase ~= "active" and phase ~= "boss" and phase ~= "core" then return end
	if type(data) ~= "table" then return end
	local tool = data.tool
	if tool == "baton" then handleBaton(player)
	elseif tool == "coolant" then handleCoolant(player)
	elseif tool == "vent" then handleVent(player)
	elseif tool == "interact" then handleInteract(player)
	end
end)

LockerEvent.OnServerEvent:Connect(function(player, data)
	local uid = player.UserId
	if playerHidden[uid] then
		playerHidden[uid] = false
		local lid = playerLocker[uid]
		if lid then
			local locker = map:getLocker(lid)
			if locker then locker.occupant = nil end
			if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
				player.Character.HumanoidRootPart.CFrame = locker.exitCFrame
			end
			playerLocker[uid] = nil
		end
		notify(player, Text.toasts.notHidden, "info", 2)
	end
end)

InteractEvent.OnServerEvent:Connect(function(player, data)
	if type(data) == "table" and data.action == "burn" then
		local uid = player.UserId
		local pos = getPlayerPosition(player)
		local w = monster:getWorker(data.workerId)
		if w and not w.resolved and pos and (w.pos - pos).Magnitude <= Config.Tools.interact.range then
			local res = monster:resolveWorker(w.id, "burn", player)
			if res and res.truth ~= "mimic" then
				runModel:record("worker_burns", player.UserId, 1)
			end
		end
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if phase ~= "active" and phase ~= "boss" and phase ~= "core" then return end
	local now = os.clock()
	for uid, ch in pairs(channelState) do
		local player = Players:GetPlayerByUserId(uid)
		if not player then channelState[uid] = nil
		else
			local pos = getPlayerPosition(player)
			local moved = pos and (pos - ch.pos).Magnitude > Config.Tools.interact.channelMoveLimit
			if moved then
				channelState[uid] = nil
				ChannelEvent:FireClient(player, nil)
				notify(player, Text.toasts.channelMoved, "warn", 2)
			else
				local progress = (now - ch.startedAt) / ch.duration
				if progress >= 1 then
					channelState[uid] = nil
					ChannelEvent:FireClient(player, nil)
					if ch.kind == "save" then
						monster:resolveWorker(ch.target, "save", player)
					elseif ch.kind == "seal" then
						map:setConsoleSealed(ch.target, true)
						sealedCount += 1
						notifyAll(Text.fmt(Text.toasts.sectorSealed, { name = Sectors.List[ch.target].name, done = sealedCount }), "good", 4)
						runModel:record("seals", player.UserId, 1)
						if sealedCount >= 3 then
							notifyAll(Text.toasts.allSealed, "warn", 4)
							task.delay(Config.Game.BossWarmupSeconds, function()
								local profile = runModel:getBossProfile(teamSize)
								boss:spawn(profile, teamSize)
								map:setOrbMood("boss")
								setPhase("boss")
								notifyAll(Text.fmt(Text.toasts.bossSpawn, { name = profile.name, tell = profile.tell, counter = profile.counter }), "warn", 6)
							end)
						end
					elseif ch.kind == "core" then
						map:setCoreState("sealed")
						map:setOrbMood("sealed")
						winner = true
						endRound(true)
					end
				else
					ChannelEvent:FireClient(player, { kind = ch.kind, target = ch.target, progress = progress })
				end
			end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		local uid = p.UserId
		if not playerDown[uid] and not playerHidden[uid] then
			local char = p.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health < Config.Players.MaxHealth and hum.Health > 0 then
				hum.Health = math.min(Config.Players.MaxHealth, hum.Health + Config.Players.RegenRate * dt)
			end
		end
	end
	map:step(now)
	if phase == "active" or phase == "boss" or phase == "core" then
		if now >= roundEndAt then
			endRound(false)
		end
	end
end)

function endRound(win)
	if phase == "ended" then return end
	setPhase("ended")
	monster:setRegularSpawning(false)
	boss:clear()
	local duration = os.clock() - roundStartAt
	card = StrainCard.build(runModel, Text, { win = win, teamSize = teamSize, duration = duration, profile = runModel:getBossProfile(teamSize) })
	CardEvent:FireAllClients(card)
	task.delay(Config.Game.EndScreenSeconds, function()
		monster:clearAll()
		map:resetState()
		boss:clear()
		phase = "lobby"
		setPhase("lobby")
	end)
end

task.spawn(function()
	while true do
		task.wait(Config.Game.StateInterval)
		for _, p in ipairs(Players:GetPlayers()) do
			local uid = p.UserId
			local char = p.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hp = hum and math.floor(hum.Health) or Config.Players.MaxHealth
			local adaptations = {}
			if runModel then
				for _, id in ipairs(runModel:getUnlocked()) do
					local def = StrainTypes.Types[id]
					table.insert(adaptations, { id = id, name = def.name, tell = def.tell, counter = def.counter })
				end
			end
			local bossState = boss:getState()
			local state = {
				phase = phase,
				hp = hp,
				maxHp = Config.Players.MaxHealth,
				coolantCharges = playerCoolantCharges[uid] or 0,
				coolantMax = Config.Tools.coolant.maxCharges,
				hidden = playerHidden[uid] == true,
				down = playerDown[uid] == true,
				teamSize = teamSize,
				sealed = sealedCount,
				adaptations = adaptations,
				boss = bossState,
				timer = math.max(0, roundEndAt - os.clock()),
				runUnlocked = runModel and runModel:getUnlocked() or {},
			}
			StateEvent:FireClient(p, state)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.2)
		for _, p in ipairs(Players:GetPlayers()) do
			local uid = p.UserId
			if playerHidden[uid] then
				PromptEvent:FireClient(p, Text.prompts.leaveLocker)
			else
				local pos = getPlayerPosition(p)
				local prompt = Text.prompts.none
				if pos then
					local w = monster:findNearestUnresolvedWorker(pos, Config.Tools.interact.range)
					if w then
						prompt = Text.fmt(Text.prompts.saveWorker, { name = w.name })
					else
						for _, sid in ipairs(Sectors.Order) do
							local con = map:getConsole(sid)
							if con and not con.sealed and (con.position - pos).Magnitude <= Config.Tools.interact.range then
								prompt = Text.fmt(Text.prompts.sealSector, { name = Sectors.List[sid].name, done = sealedCount })
							end
						end
						local coreCon = map:getConsole("core")
						if coreCon then
							if coreCon.coreState == "ready" and (coreCon.position - pos).Magnitude <= Config.Tools.interact.range then
								prompt = Text.prompts.coreReady
							elseif coreCon.coreState == "locked" and (coreCon.position - pos).Magnitude <= Config.Tools.interact.range then
								if sealedCount < 3 then prompt = Text.prompts.coreLockedSectors
								elseif not bossDefeated then prompt = Text.prompts.coreLockedBoss
								end
							end
						end
						for id, locker in pairs(map:getAllLockers()) do
							if (locker.position - pos).Magnitude <= Config.Tools.interact.lockerRange then
								prompt = Text.fmt(Text.prompts.hideLocker, { id = id })
							end
						end
						for id, vent in pairs(map:getAllVents()) do
							if (vent.position - pos).Magnitude <= Config.Tools.vent.range then
								prompt = Text.prompts.ventNear
							end
						end
					end
				end
				PromptEvent:FireClient(p, prompt)
			end
		end
	end
end)

ReadyCardEvent.OnServerEvent:Connect(function(player)
	readyPlayers[player.UserId] = true
end)

setPhase("lobby")
print("HELIX FACILITY server ready")
