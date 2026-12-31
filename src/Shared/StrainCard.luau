-- HELIX FACILITY // pure strain card builder.
-- Call StrainCard.build(runModel, Text, opts) from the server or tests.
local StrainCard = {}

local HABIT_ORDER = { "baton_hits", "hides", "coolant_uses", "vent_lures", "worker_events" }

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds or 0))
	return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function plural(text, key, n)
	local template = text.card.parts[key .. (n == 1 and "One" or "Many")]
	return text.fmt(template, { n = n })
end

function StrainCard.build(runModel, text, opts)
	opts = opts or {}
	local records = runModel.records
	local teamSize = math.max(1, opts.teamSize or 1)
	local duration = opts.duration or 0
	local win = opts.win == true
	local profile = opts.profile or runModel:getBossProfile(teamSize)

	-- Card name: prefixes from the copy forms the strain learned, then "Darter".
	-- Highest habit count comes first. Examples: "Armored Darter", "Frost Splitter Darter".
	-- Use the same habit weights as the boss, so the card headline and boss agree.
	local weightsByAction = {}
	local bossData = runModel.bossData or {}
	for _, entry in pairs(bossData.Weights or {}) do
		weightsByAction[entry.key] = entry.weight
	end
	local candidates = {}
	for index, id in ipairs(runModel.types.Order) do
		local def = runModel.types.Types[id]
		if def and def.copyType and runModel.unlocked[id] then
			local action = def.trigger and def.trigger.action
			local count = action and (records[action] or 0) or 0
			table.insert(candidates, {
				prefix = def.cardPrefix,
				score = count * (weightsByAction[action] or 1),
				order = index,
			})
		end
	end
	table.sort(candidates, function(a, b)
		if a.score == b.score then
			return a.order < b.order
		end
		return a.score > b.score
	end)
	-- Keep the top prefix. Add a second only when that habit is also strong (60%+).
	local prefixes = {}
	if #candidates >= 1 then
		table.insert(prefixes, candidates[1].prefix)
	end
	if #candidates >= 2 and candidates[2].score >= candidates[1].score * 0.6 then
		table.insert(prefixes, candidates[2].prefix)
	end
	local name = #prefixes > 0 and (table.concat(prefixes, " ") .. " Darter") or "Darter"

	local splits = records.splits or 0
	local serial = 100 + ((runModel.seed * 31 + (records.baton_hits or 0) * 37 + splits * 53 + (records.coolant_uses or 0) * 29
		+ (records.worker_events or 0) * 71 + math.floor(duration * 3)) % 900)
	local title = text.fmt(text.card.title, { serial = string.format("%03d", serial), name = name })

	-- Summary parts. Splits always come first, as in the design example.
	local parts = { plural(text, "split", splits) }
	local otherParts = {}
	local function addPart(key, count)
		if count and count > 0 then
			table.insert(otherParts, plural(text, key, count))
		end
	end
	addPart("baton", records.baton_hits or 0)
	addPart("hide", records.hides or 0)
	addPart("coolant", records.coolant_uses or 0)
	addPart("vent", records.vent_lures or 0)
	addPart("saved", records.worker_saves or 0)
	addPart("burned", records.worker_burns or 0)
	for _, part in ipairs(otherParts) do
		table.insert(parts, part)
	end
	local summary = table.concat(parts, text.card.comma)
	local headline = text.fmt(text.card.headline, {
		serial = string.format("%03d", serial),
		name = name,
		splits = plural(text, "split", splits),
	})

	local habitParts = {}
	for _, key in ipairs(HABIT_ORDER) do
		local count = records[key] or 0
		if count > 0 then
			table.insert(habitParts, string.format("%d %s", count, text.card.habitLabels[key]))
		end
	end
	local habitList = #habitParts > 0 and table.concat(habitParts, text.card.comma) or text.card.habitNone

	local counterParts = {}
	for _, id in ipairs(runModel.unlockOrder) do
		local def = runModel.types.Types[id]
		if def then
			table.insert(counterParts, string.format("%s = %s", def.name, def.counterShort or def.counter))
		end
	end
	local strainCounters = #counterParts > 0 and table.concat(counterParts, text.card.comma) or text.card.habitNone

	local resultText = win and text.card.win or text.card.lose
	local saved = records.worker_saves or 0
	local burned = records.worker_burns or 0
	local resultLine = text.fmt(text.card.resultLine, {
		result = resultText,
		team = teamSize,
		time = formatTime(duration),
		saved = saved,
		burned = burned,
	})
	local bossLine = text.fmt(text.card.bossLine, { boss = profile.name })
	local learnedLine = text.fmt(text.card.learnedLine, { list = habitList })
	local tellLine = text.fmt(text.card.tellLine, { tell = profile.tell })
	local counterLine = text.fmt(text.card.counterLine, { counter = profile.counter })
	local strainCounterLine = text.fmt(text.card.strainCounterLine, { list = strainCounters })
	local shareLine = text.fmt(text.card.shareLine, { team = teamSize })

	local shareLines = {
		text.card.shareHeading,
		title,
		summary,
		bossLine,
		resultLine,
		learnedLine,
		tellLine,
		counterLine,
		strainCounterLine,
		shareLine,
	}
	local threat = (records.baton_hits or 0) + splits * 6 + (records.coolant_uses or 0) * 2
		+ (records.worker_events or 0) * 5 + (records.vent_lures or 0) + (win and 15 or 5)

	return {
		serial = serial,
		name = name,
		title = title,
		headline = headline,
		summary = summary,
		resultText = resultText,
		resultLine = resultLine,
		bossLine = bossLine,
		learnedLine = learnedLine,
		tellLine = tellLine,
		counterLine = counterLine,
		strainCounterLine = strainCounterLine,
		shareLine = shareLine,
		shareText = table.concat(shareLines, "\n"),
		win = win,
		teamSize = teamSize,
		duration = duration,
		threat = threat,
		profile = profile,
		stats = {
			baton_hits = records.baton_hits or 0,
			hides = records.hides or 0,
			coolant_uses = records.coolant_uses or 0,
			vent_lures = records.vent_lures or 0,
			worker_saves = saved,
			worker_burns = burned,
			splits = splits,
		},
	}
end

return StrainCard
