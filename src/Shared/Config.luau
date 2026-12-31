-- HELIX FACILITY // core tuning. Edit numbers here, not in the scripts.
local Config = {}

Config.Game = {
	Title = "HELIX FACILITY",
	ShiftSeconds = 420,
	StartCountdown = 3,
	EndScreenSeconds = 28,
	StateInterval = 0.2,
	BossWarmupSeconds = 2.5,
}

Config.Players = {
	MaxPlayers = 4,
	MaxHealth = 100,
	WalkSpeed = 18,
	JumpPower = 44,
	RespawnDelay = 5,
	RegenDelay = 6,
	RegenRate = 4,
	-- Spawn spots in the entrance room. One is used per player.
	SpawnPoints = {
		{0, 3.2, 39},
		{-4, 3.2, 38},
		{4, 3.2, 38},
		{0, 3.2, 36.5},
	},
	-- Safe redeploy spots in the control room (hub).
	RespawnPoints = {
		{-6, 3.2, 17},
		{6, 3.2, 17},
		{-6, 3.2, 15},
		{6, 3.2, 15},
	},
}

Config.Tools = {
	baton = {
		cooldown = 0.55,
		range = 8.5,
		coneDot = 0.1,
		damage = 25,
		frozenBonus = 1.2,
	},
	coolant = {
		cooldown = 1.15,
		range = 20,
		coneDot = 0.45,
		damage = 24,
		maxCharges = 4,
		rechargeSeconds = 7,
		slowDuration = 2.4,
	},
	vent = {
		cooldown = 5,
		range = 10,
		lureDuration = 8,
		triggerRadius = 4.2,
		scoutLureRange = 55,
		adultLureRange = 24,
		adultDamage = 45,
		adultSlow = 3,
	},
	interact = {
		cooldown = 0.3,
		range = 8.5,
		lockerRange = 6.5,
		sealDuration = 3.5,
		saveDuration = 2.5,
		coreDuration = 3.0,
		channelMoveLimit = 5,
	},
}

-- What the strain needs to see before it learns a new copy form.
Config.Mutations = {
	Order = { "armored", "splitter", "chiller", "familiar" },
	batonHitsRequired = 2,
	hidesRequired = 1,
	coolantUsesRequired = 2,
	workerEventsRequired = 1,
}

Config.Spawns = {
	InitialBase = 3,
	InitialPerExtraPlayer = 1,
	IntervalBase = 8.5,
	IntervalReductionPerPlayer = 1.0,
	MinInterval = 5.5,
	CapBase = 5,
	CapPerPlayer = 2,
	MinSpawnDistance = 20,
	ScoutCap = 14,
}

Config.Workers = {
	SaveDuration = 2.5,
	HealOnSave = 35,
}

return Config
