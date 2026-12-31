-- Pure logic tests. Run from the project root:
--   luau tests/logic.spec.luau
local Config = require("../src/Shared/Config")
local Text = require("../src/Shared/Text")
local StrainTypes = require("../src/Shared/StrainTypes")
local Sectors = require("../src/Shared/Sectors")
local BossData = require("../src/Shared/BossData")
local MapData = require("../src/Shared/MapData")
local RunModel = require("../src/Shared/RunModel")
local StrainCard = require("../src/Shared/StrainCard")

local passed, failed = 0, 0
local function check(name, condition, detail)
	if condition then
		passed += 1
	else
		failed += 1
		print("FAIL: " .. name .. (detail and (" -- " .. tostring(detail)) or ""))
	end
end

-- 1. Data tables -------------------------------------------------------------
check("three sectors", #Sectors.Order == 3)
check("four copy types", #StrainTypes.Order == 4)
local copyCount = 0
for _, id in ipairs(StrainTypes.Order) do
	local def = StrainTypes.Types[id]
	copyCount += 1
	check("type " .. id .. " has tell", type(def.tell) == "string" and #def.tell > 5)
	check("type " .. id .. " has counter", type(def.counter) == "string" and #def.counter > 3)
	check("type " .. id .. " has trigger", def.trigger and def.trigger.action ~= nil)
	check("mutation order includes " .. id, table.find(Config.Mutations.Order, id) ~= nil)
end
check("five forms including base", copyCount + 1 == 5)
-- Each copy form must have a readable tell, a counter, and math that matches its counter.
local armored, splitter, chiller, familiar, scout = StrainTypes.Types.armored, StrainTypes.Types.splitter, StrainTypes.Types.chiller, StrainTypes.Types.familiar, StrainTypes.Minions.scout
check("armored resists baton and melts to coolant", armored.batonMult < 0.5 and armored.coolantMult > 2 and armored.freezeDuration >= 3)
check("splitter splits into scouts", splitter.splitCount >= 2 and splitter.trigger.action == "hides")
check("scouts die to one baton hit", scout.maxHealth <= Config.Tools.baton.damage)
check("chiller resists coolant and melts to baton", chiller.coolantMult < 0.5 and chiller.batonMult > 1.5 and chiller.freezeDuration < 1)
check("familiar is a worker choice", familiar.trigger.action == "worker_events" and familiar.copyOfWorker == nil)
check("every copy form has a card prefix", armored.cardPrefix and splitter.cardPrefix and chiller.cardPrefix and familiar.cardPrefix)
check("every type has a model builder name", StrainTypes.get("darter").model == "darter" and StrainTypes.get("scout").model == "scout")
check("every sector has a console and worker", Sectors.List.A.console ~= nil and Sectors.List.B.worker ~= nil and Sectors.List.C.spawnPoints[1] ~= nil)

-- 2. Map geometry ------------------------------------------------------------
local roomById = {}
for _, room in ipairs(MapData.Rooms) do
	roomById[room.id] = room
	check("room " .. room.id .. " has positive size", room.bounds.x2 > room.bounds.x1 and room.bounds.z2 > room.bounds.z1)
	check("room " .. room.id .. " has floor and wall colors", room.floorColor and room.wallColor)
end

local opposite = { north = "south", south = "north", east = "west", west = "east" }
local function sideOf(room, door)
	local b = room.bounds
	if door.axis == "x" then
		if door.position[2] == b.z1 then return "north" end
		if door.position[2] == b.z2 then return "south" end
	else
		if door.position[1] == b.x1 then return "west" end
		if door.position[1] == b.x2 then return "east" end
	end
	return nil
end
local function hasGap(room, side, center, width)
	local gaps = room.gaps and room.gaps[side]
	if not gaps then return false end
	for _, gap in ipairs(gaps) do
		if gap.center == center and gap.width >= width then return true end
	end
	return false
end
local adj = {}
for _, door in ipairs(MapData.Doors) do
	local a, b = roomById[door.connects[1]], roomById[door.connects[2]]
	check("door " .. door.id .. " connects real rooms", a ~= nil and b ~= nil)
	if a and b then
		local sa, sb = sideOf(a, door), sideOf(b, door)
		check("door " .. door.id .. " lies on room A boundary", sa ~= nil)
		check("door " .. door.id .. " lies on room B boundary", sb ~= nil)
		check("door " .. door.id .. " sides face each other", sa and sb and opposite[sa] == sb)
		local center = door.axis == "x" and door.position[1] or door.position[2]
		check("door " .. door.id .. " has gap in room A", sa and hasGap(a, sa, center, door.width))
		check("door " .. door.id .. " has gap in room B", sb and hasGap(b, sb, center, door.width))
		adj[a.id] = adj[a.id] or {}
		adj[b.id] = adj[b.id] or {}
		table.insert(adj[a.id], b.id)
		table.insert(adj[b.id], a.id)
	end
end
-- all rooms reachable from entrance
local seen, queue = { entrance = true }, { "entrance" }
while #queue > 0 do
	local cur = table.remove(queue, 1)
	for _, nxt in ipairs(adj[cur] or {}) do
		if not seen[nxt] then seen[nxt] = true; table.insert(queue, nxt) end
	end
end
for _, room in ipairs(MapData.Rooms) do
	check("room " .. room.id .. " is reachable", seen[room.id] == true)
end
local function insideRoom(room, x, z, margin)
	local m = margin or 1.5
	local b = room.bounds
	return x >= b.x1 + m and x <= b.x2 - m and z >= b.z1 + m and z <= b.z2 - m
end
for _, vent in ipairs(MapData.Vents) do
	check("vent " .. vent.id .. " is in a room", roomById[vent.room] and insideRoom(roomById[vent.room], vent.position[1], vent.position[2], 2))
end
for _, locker in ipairs(MapData.Lockers) do
	check("locker " .. locker.id .. " is in a room", roomById[locker.room] ~= nil)
end

-- 3. RunModel unlocks and counters -------------------------------------------
local run = RunModel.new(Config, StrainTypes, BossData, 7)
check("no unlocked types at start", #run:getUnlocked() == 0)
local new = run:record("baton_hits", 1, 1)
check("first baton hit unlocks nothing", #new == 0)
new = run:record("baton_hits", 1, 1)
check("second baton hit unlocks armored", #new == 1 and new[1] == "armored")
new = run:record("hides", 1, 1)
check("first hide unlocks splitter", #new == 1 and new[1] == "splitter")
new = run:record("coolant_uses", 1, 1)
check("first coolant use unlocks nothing", #new == 0)
new = run:record("coolant_uses", 1, 1)
check("second coolant use unlocks chiller", #new == 1 and new[1] == "chiller")
new = run:record("worker_saves", 1, 1)
check("worker save unlocks familiar", #new == 1 and new[1] == "familiar")
check("worker save counts as worker event", run.records.worker_events == 1)
check("second worker choice unlocks nothing", #run:record("worker_burns", 1, 1) == 0)
check("per-player record is kept", run.byPlayer["1"].baton_hits == 2)

-- 4. Boss profiles ------------------------------------------------------------
local batonRun = RunModel.new(Config, StrainTypes, BossData, 11)
batonRun:record("baton_hits", 1, 8)
batonRun:record("hides", 1, 1)
batonRun:record("splits", 1, 2)
batonRun:record("vent_lures", 1, 3)
local profile = batonRun:getBossProfile(2)
check("baton-heavy boss is warden", profile.archetype == "warden", profile.archetype)
check("boss has plates from baton hits", profile.plates == 4)
check("boss has sacs from splits", profile.sacs == 2)
check("boss team 2 hp", profile.bossHp == BossData.BaseHp + BossData.HpPerPlayer * 2)
check("boss scout wave from splits", profile.scoutWave == 2)
check("boss is vent wary after 3 lures", profile.ventWary == true)
check("boss teammate plate reduction is capped", profile.plateDamageReduction <= 0.48)

local hideRun = RunModel.new(Config, StrainTypes, BossData, 12)
hideRun:record("hides", 1, 3)
hideRun:record("splits", 1, 3)
local hideProfile = hideRun:getBossProfile(1)
check("hide-heavy boss is hive", hideProfile.archetype == "hive", hideProfile.archetype)

local coolRun = RunModel.new(Config, StrainTypes, BossData, 13)
coolRun:record("coolant_uses", 1, 5)
local coolProfile = coolRun:getBossProfile(1)
check("coolant-heavy boss is frost", coolProfile.archetype == "frost", coolProfile.archetype)
check("frost boss resists coolant", coolProfile.frostResist > 0 and coolProfile.frostResist <= 0.45)

local workerRun = RunModel.new(Config, StrainTypes, BossData, 14)
workerRun:record("worker_burns", 1, 2)
local workerProfile = workerRun:getBossProfile(1)
check("worker-heavy boss is mimic", workerProfile.archetype == "mimic", workerProfile.archetype)
check("mimic boss sends familiar copies", workerProfile.familiarSpawns >= 1)

local emptyRun = RunModel.new(Config, StrainTypes, BossData, 15)
local emptyProfile = emptyRun:getBossProfile(1)
check("no habits gives base darter boss", emptyProfile.archetype == "darter", emptyProfile.archetype)
check("empty boss has no extras", emptyProfile.plates == 0 and emptyProfile.scoutWave == 0 and emptyProfile.corePower == 0)

-- 5. Strain card --------------------------------------------------------------
local cardRun = RunModel.new(Config, StrainTypes, BossData, 482)
cardRun:record("baton_hits", 1, 6)
cardRun:record("hides", 1, 1)
cardRun:record("splits", 1, 3)
local card = StrainCard.build(cardRun, Text, { win = true, teamSize = 2, duration = 312, profile = cardRun:getBossProfile(2) })
check("card name is Armored Darter", card.name == "Armored Darter", card.name)
check("card title has serial format", string.match(card.title, "^Strain %d%d%d: Armored Darter$") ~= nil, card.title)
check("card headline includes 3 splits", string.find(card.headline, ", 3 splits", 1, true) ~= nil, card.headline)
check("card summary starts with splits", string.find(card.summary, "3 splits, 6 baton hits", 1, true) == 1, card.summary)
check("card share text has boss line", string.find(card.shareText, "Boss: ARMORED WARDEN", 1, true) ~= nil)
check("card share text has result", string.find(card.shareText, "CONTAINMENT SEALED", 1, true) ~= nil)
check("card serial in 100..999", card.serial >= 100 and card.serial <= 999)
check("card deterministic", card.serial == StrainCard.build(cardRun, Text, { win = true, teamSize = 2, duration = 312, profile = cardRun:getBossProfile(2) }).serial)
local loseCard = StrainCard.build(emptyRun, Text, { win = false, teamSize = 1, duration = 420 })
check("base card is Darter", loseCard.name == "Darter", loseCard.name)
check("losing card shows breach", string.find(loseCard.shareText, "SURFACE BREACH", 1, true) ~= nil)

-- Strong splitter habit + strong baton habit gives a two-prefix name.
local comboRun = RunModel.new(Config, StrainTypes, BossData, 99)
comboRun:record("baton_hits", 1, 3)
comboRun:record("hides", 1, 2)
comboRun:record("splits", 1, 3)
local comboCard = StrainCard.build(comboRun, Text, { win = false, teamSize = 3, duration = 100 })
check("combo card keeps two strong prefixes", comboCard.name == "Splitter Armored Darter", comboCard.name)
check("combo card reports boss from run", comboCard.bossLine == "Boss: SPLITTER HIVE", comboCard.bossLine)

-- More players raises boss health.
local soloProfile = batonRun:getBossProfile(1)
local fourProfile = batonRun:getBossProfile(4)
check("boss hp scales with team size", fourProfile.bossHp > soloProfile.bossHp)

-- Map furniture sits inside rooms.
for id, sector in pairs(Sectors.List) do
	local room = roomById[sector.room]
	check("sector " .. id .. " console is inside its room", room ~= nil and insideRoom(room, sector.console.position[1], sector.console.position[3], 2.0))
	check("sector " .. id .. " worker is inside its room", room ~= nil and insideRoom(room, sector.worker.position[1], sector.worker.position[3], 2.0))
	for _, p in ipairs(sector.spawnPoints) do
		check("sector " .. id .. " spawn is inside its room", room ~= nil and insideRoom(room, p[1], p[3], 2.0))
	end
end
local orbRoom = roomById.orb
for _, locker in ipairs(MapData.Lockers) do
	local room = roomById[locker.room]
	check("locker " .. locker.id .. " is inside its room", room ~= nil and insideRoom(room, locker.position[1], locker.position[2], 1.5))
end
check("boss arena is in the orb room", orbRoom ~= nil and insideRoom(orbRoom, MapData.BossSpawn[1], MapData.BossSpawn[3], 4.0))

print(string.format("logic tests: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("logic tests failed")
end
