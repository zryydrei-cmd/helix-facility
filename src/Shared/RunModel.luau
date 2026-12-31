-- HELIX FACILITY // pure run record, adaptation unlocks and boss profile.
-- No Roblox APIs. Server and tests both use this module.
local RunModel = {}
RunModel.__index = RunModel

local REQUIREMENT_KEYS = {
	armored = "batonHitsRequired",
	splitter = "hidesRequired",
	chiller = "coolantUsesRequired",
	familiar = "workerEventsRequired",
}

local RECORD_KEYS = {
	"baton_hits",
	"hides",
	"coolant_uses",
	"vent_lures",
	"worker_saves",
	"worker_burns",
	"worker_events",
	"seals",
	"splits",
	"vent_kills",
	"scout_kills",
	"creature_kills",
	"player_deaths",
	"boss_hits",
}

local function clamp(n, lo, hi)
	if n < lo then
		return lo
	end
	if n > hi then
		return hi
	end
	return n
end

function RunModel.new(config, strainTypes, bossData, seed)
	local self = setmetatable({}, RunModel)
	self.config = config
	self.types = strainTypes
	self.bossData = bossData
	self.seed = seed or 1000
	self.records = {}
	for _, key in ipairs(RECORD_KEYS) do
		self.records[key] = 0
	end
	self.byPlayer = {}
	self.unlocked = {}
	self.unlockOrder = {}
	return self
end

function RunModel:_required(id, typeDef)
	local key = REQUIREMENT_KEYS[id]
	local required = key and self.config.Mutations[key]
	if not required and typeDef.trigger then
		required = typeDef.trigger.count
	end
	return required or 1
end

function RunModel:_checkUnlocks()
	local newly = {}
	for _, id in ipairs(self.config.Mutations.Order) do
		local typeDef = self.types.Types[id]
		if typeDef and typeDef.trigger and not self.unlocked[id] then
			local count = self.records[typeDef.trigger.action] or 0
			if count >= self:_required(id, typeDef) then
				self.unlocked[id] = true
				table.insert(self.unlockOrder, id)
				table.insert(newly, id)
			end
		end
	end
	return newly
end

-- Record a copy-able action. Returns a list of newly unlocked type ids.
function RunModel:record(action, playerOrUserId, amount)
	amount = amount or 1
	if amount <= 0 then
		return {}
	end
	self.records[action] = (self.records[action] or 0) + amount
	local uid = tostring(playerOrUserId or "team")
	local personal = self.byPlayer[uid]
	if not personal then
		personal = {}
		self.byPlayer[uid] = personal
	end
	personal[action] = (personal[action] or 0) + amount

	-- Worker choices are always counted as worker events too.
	if action == "worker_saves" or action == "worker_burns" then
		self.records.worker_events = (self.records.worker_events or 0) + amount
		personal.worker_events = (personal.worker_events or 0) + amount
	end
	return self:_checkUnlocks()
end

function RunModel:isUnlocked(id)
	return self.unlocked[id] == true
end

function RunModel:getUnlocked()
	local list = {}
	for _, id in ipairs(self.unlockOrder) do
		table.insert(list, id)
	end
	return list
end

function RunModel:getBossProfile(teamSize)
	local bossData = self.bossData
	local records = self.records
	local team = clamp(teamSize or 1, 1, 4)

	local bestId = "darter"
	local bestScore = 0
	local scores = {}
	for _, archId in ipairs(bossData.ArchetypeOrder) do
		local entry = bossData.Weights[archId]
		local score = (records[entry.key] or 0) * entry.weight
		scores[archId] = score
		if score > bestScore then
			bestScore = score
			bestId = archId
		end
	end
	local arch = bossData.Archetypes[bestId]

	local plates = clamp(math.floor((records.baton_hits or 0) / 2), 0, bossData.MaxPlates)
	local sacs = clamp(records.splits or 0, 0, bossData.MaxSacs)
	local corePower = clamp(records.coolant_uses or 0, 0, 8)
	local masks = clamp(records.worker_events or 0, 0, bossData.MaxMasks)
	local scoutWave = 0
	if (records.hides or 0) > 0 then
		scoutWave = clamp(math.max(1, math.ceil(records.splits or 0)), 1, 4)
	end
	local familiarSpawns = 0
	if (records.worker_events or 0) > 0 then
		familiarSpawns = clamp(1 + math.floor((records.worker_events or 0) / 2), 1, 2)
	end

	return {
		archetype = bestId,
		name = arch.name,
		tell = arch.tell,
		counter = arch.counter,
		extra = arch.extra,
		teamSize = team,
		bossHp = bossData.BaseHp + bossData.HpPerPlayer * team,
		plates = plates,
		sacs = sacs,
		corePower = corePower,
		masks = masks,
		splits = records.splits or 0,
		scoutWave = scoutWave,
		familiarSpawns = familiarSpawns,
		ventWary = (records.vent_lures or 0) >= bossData.VentWaryThreshold,
		ventLures = records.vent_lures or 0,
		frostResist = math.min(0.45, corePower * 0.055),
		plateDamageReduction = math.min(0.48, plates * bossData.PlateReductionPer),
		scores = scores,
		habits = {
			baton_hits = records.baton_hits or 0,
			hides = records.hides or 0,
			coolant_uses = records.coolant_uses or 0,
			vent_lures = records.vent_lures or 0,
			worker_events = records.worker_events or 0,
		},
	}
end

return RunModel
