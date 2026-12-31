-- HELIX FACILITY // final boss data. The boss is built from the run record.
local BossData = {}

BossData.BaseHp = 480
BossData.HpPerPlayer = 180
BossData.MoveSpeed = 7.2
BossData.AttackInterval = 4.2
BossData.MeleeRange = 5.5
BossData.MeleeDamage = 16
BossData.MeleeCooldown = 1.8
BossData.PlateReductionPer = 0.08
BossData.MaxPlates = 6
BossData.MaxSacs = 6
BossData.MaxMasks = 4
BossData.VentWaryThreshold = 3
BossData.ScoutInterval = 11
BossData.FrostInterval = 15
BossData.FamiliarInterval = 20
BossData.MaxBossScouts = 6
BossData.MaxBossFamiliars = 2
BossData.SlamRadius = 14
BossData.SlamDamage = 26
BossData.SlamWindup = 1.1
BossData.ChargeWindup = 0.8
BossData.ChargeSpeed = 46
BossData.ChargeDistance = 24
BossData.ChargeDamage = 22
BossData.ChargeHitRadius = 5
BossData.FrostRadius = 20
BossData.FrostDamage = 16
BossData.FrostWindup = 1.0
BossData.FrostSlowFactor = 0.5
BossData.FrostSlowSeconds = 3
BossData.CoolantFreeze = 3.4

-- Which habit picks the headline boss. Highest (count * weight) wins.
-- If no habit was recorded, the boss is the basic Darter.
BossData.ArchetypeOrder = { "warden", "hive", "frost", "mimic" }
BossData.Weights = {
	warden = { key = "baton_hits", weight = 2.0 },
	hive = { key = "hides", weight = 5.0 },
	frost = { key = "coolant_uses", weight = 3.0 },
	mimic = { key = "worker_events", weight = 3.2 },
}

BossData.Archetypes = {
	warden = {
		id = "warden",
		name = "ARMORED WARDEN",
		tell = "A tower of grey plates with orange seams. It slams the floor.",
		counter = "Coolant freezes it and opens the plates. Hit it with the baton while it is frozen.",
		extra = "slam",
	},
	hive = {
		id = "hive",
		name = "SPLITTER HIVE",
		tell = "White sacs pulse on its back before it releases scouts.",
		counter = "Lure its scouts into steam vents. If vent lures taught it caution, some scouts ignore vents.",
		extra = "scouts",
	},
	frost = {
		id = "frost",
		name = "FROST CORE",
		tell = "A huge cyan core. It resists coolant and pulses cold rings.",
		counter = "The shock baton hurts it most. Step out of the cyan ring, then strike.",
		extra = "frost",
	},
	mimic = {
		id = "mimic",
		name = "FACED HORROR",
		tell = "Worker faces are set into its body. It sends copies in familiar faces.",
		counter = "Burn the copies with the baton. A saved copy only makes it stronger.",
		extra = "familiars",
	},
	darter = {
		id = "darter",
		name = "DARTING STRAIN",
		tell = "A giant red runner with a white head. It copied no new habits.",
		counter = "Use the shock baton, stay behind it, and step out of its slam.",
		extra = "none",
	},
}

return BossData
