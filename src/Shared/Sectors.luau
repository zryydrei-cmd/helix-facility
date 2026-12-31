-- HELIX FACILITY // sector data, consoles, workers and sector spawn points.
-- Colors are plain {r, g, b} tables so this module stays data-only.
local Sectors = {}

Sectors.Order = { "A", "B", "C" }

Sectors.List = {
	A = {
		id = "A",
		name = "COLD STORAGE",
		short = "SECTOR A",
		room = "sectorA",
		color = { 70, 190, 255 },
		signText = "SECTOR A // COLD STORAGE",
		console = { position = { -44.2, 0, 15.5 }, yaw = -90 },
		spawnPoints = {
			{ -41, 0, -6 },
			{ -29, 0, -6 },
			{ -29, 0, 8 },
		},
		worker = {
			id = "voss",
			name = "Dr. Elian Voss",
			role = "Containment Lead",
			room = "sectorA",
			position = { -31, 0, 15 },
			yaw = 0,
		},
	},
	B = {
		id = "B",
		name = "BIO-PROCESSING",
		short = "SECTOR B",
		room = "sectorB",
		color = { 255, 180, 50 },
		signText = "SECTOR B // BIO-PROCESSING",
		console = { position = { 44.2, 0, 15.5 }, yaw = 90 },
		spawnPoints = {
			{ 41, 0, -6 },
			{ 29, 0, -6 },
			{ 29, 0, 8 },
		},
		worker = {
			id = "sato",
			name = "Dr. Mira Sato",
			role = "Virologist",
			room = "sectorB",
			position = { 31, 0, 15 },
			yaw = 0,
		},
	},
	C = {
		id = "C",
		name = "SPECIMEN BAY",
		short = "SECTOR C",
		room = "sectorC",
		color = { 255, 80, 110 },
		signText = "SECTOR C // SPECIMEN BAY",
		console = { position = { 17.5, 0, -39.2 }, yaw = 180 },
		spawnPoints = {
			{ -16, 0, -22 },
			{ 16, 0, -18 },
			{ 0, 0, -26 },
		},
		worker = {
			id = "reed",
			name = "Tomas Reed",
			role = "Security Officer",
			room = "sectorC",
			position = { -12, 0, -32 },
			yaw = 0,
		},
	},
}

-- One entry per worker. Shuffled at run start. At least one human and one copy.
Sectors.WorkerDeck = { "human", "mimic", "mimic" }

Sectors.Core = {
	name = "CONTAINMENT CORE",
	room = "orb",
	console = { position = { 7.2, 0, -61.0 }, yaw = 180 },
}

function Sectors.get(id)
	return Sectors.List[id]
end

return Sectors
