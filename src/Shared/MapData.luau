-- HELIX FACILITY // map layout data. All coordinates are in studs.
-- Rooms are rectangles. Walls sit INSIDE room bounds (thickness = WallThickness).
-- Gaps are doorway holes in a room wall: { center, width } along that wall.
local MapData = {}

MapData.WallThickness = 1.2
MapData.RoomHeight = 12
MapData.FloorThickness = 1.0
MapData.Clearance = 8.5

MapData.Rooms = {
	{
		id = "entrance",
		name = "DECONTAMINATION",
		bounds = { x1 = -12, x2 = 12, z1 = 34, z2 = 46 },
		floorColor = { 52, 57, 66 },
		wallColor = { 46, 50, 58 },
		accent = { 90, 200, 255 },
		gaps = { north = { { center = 0, width = 8 } } },
		signs = { { position = { 0, 9.6, 44.68 }, size = { 15, 1.7, 0.18 }, text = "HELIX FACILITY // DECONTAMINATION" } },
	},
	{
		id = "entryCorridor",
		name = "ENTRY CORRIDOR",
		bounds = { x1 = -5, x2 = 5, z1 = 22, z2 = 34 },
		floorColor = { 46, 50, 56 },
		wallColor = { 42, 46, 54 },
		accent = { 255, 190, 50 },
		gaps = {
			north = { { center = 0, width = 8 } },
			south = { { center = 0, width = 8 } },
		},
		signs = {},
	},
	{
		id = "hub",
		name = "CONTROL ROOM",
		bounds = { x1 = -22, x2 = 22, z1 = -10, z2 = 22 },
		floorColor = { 48, 54, 60 },
		wallColor = { 44, 48, 56 },
		accent = { 80, 255, 140 },
		gaps = {
			north = { { center = 0, width = 8 } },
			south = { { center = 0, width = 8 } },
			west = { { center = 4, width = 8 } },
			east = { { center = 4, width = 8 } },
		},
		signs = { { position = { 0, 10.3, 20.68 }, size = { 18, 1.4, 0.18 }, text = "CONTROL ROOM // SECTOR GRID" } },
	},
	{
		id = "sectorA",
		name = "SECTOR A // COLD STORAGE",
		bounds = { x1 = -48, x2 = -22, z1 = -10, z2 = 22 },
		floorColor = { 44, 52, 62 },
		wallColor = { 44, 49, 58 },
		accent = { 70, 190, 255 },
		gaps = { east = { { center = 4, width = 8 } } },
		signs = { { position = { -46.68, 9.9, 6 }, size = { 0.18, 1.4, 14 }, text = "SECTOR A // COLD STORAGE" } },
	},
	{
		id = "sectorB",
		name = "SECTOR B // BIO-PROCESSING",
		bounds = { x1 = 22, x2 = 48, z1 = -10, z2 = 22 },
		floorColor = { 54, 52, 48 },
		wallColor = { 48, 48, 54 },
		accent = { 255, 180, 50 },
		gaps = { west = { { center = 4, width = 8 } } },
		signs = { { position = { 46.68, 9.9, 6 }, size = { 0.18, 1.4, 14 }, text = "SECTOR B // BIO-PROCESSING" } },
	},
	{
		id = "sectorC",
		name = "SECTOR C // SPECIMEN BAY",
		bounds = { x1 = -22, x2 = 22, z1 = -42, z2 = -10 },
		floorColor = { 54, 46, 52 },
		wallColor = { 48, 44, 54 },
		accent = { 255, 80, 110 },
		gaps = {
			north = { { center = 0, width = 8 } },
			south = { { center = 0, width = 8 } },
		},
		signs = { { position = { -20.68, 9.9, -27 }, size = { 0.18, 1.4, 14 }, text = "SECTOR C // SPECIMEN BAY" } },
	},
	{
		id = "orb",
		name = "SAMPLE ORB ROOM",
		bounds = { x1 = -14, x2 = 14, z1 = -64, z2 = -42 },
		floorColor = { 42, 46, 56 },
		wallColor = { 38, 42, 52 },
		accent = { 235, 245, 255 },
		gaps = { south = { { center = 0, width = 8 } } },
		signs = { { position = { 0, 9.7, -62.68 }, size = { 14, 1.6, 0.18 }, text = "SAMPLE ORB ROOM // LIVE" } },
	},
}

-- Axis "x": door lies across a Z boundary (it spans X). Axis "z": spans Z.
MapData.Doors = {
	{ id = "H-01", position = { 0, 34 }, axis = "x", width = 8, clearance = 8.5, connects = { "entrance", "entryCorridor" } },
	{ id = "H-02", position = { 0, 22 }, axis = "x", width = 8, clearance = 8.5, connects = { "entryCorridor", "hub" } },
	{ id = "H-03", position = { -22, 4 }, axis = "z", width = 8, clearance = 8.5, connects = { "hub", "sectorA" } },
	{ id = "H-04", position = { 22, 4 }, axis = "z", width = 8, clearance = 8.5, connects = { "hub", "sectorB" } },
	{ id = "H-05", position = { 0, -10 }, axis = "x", width = 8, clearance = 8.5, connects = { "hub", "sectorC" } },
	{ id = "H-06", position = { 0, -42 }, axis = "x", width = 8, clearance = 8.5, connects = { "sectorC", "orb" } },
}

MapData.Lights = {
	{ position = { 0, 11.9, 40 }, size = { 6, 0.14, 1.6 } },
	{ position = { 0, 11.9, 28 }, size = { 2.6, 0.14, 7 } },
	{ position = { 0, 11.9, 14 }, size = { 6, 0.14, 1.6 } },
	{ position = { 0, 11.9, 0 }, size = { 6, 0.14, 1.6 } },
	{ position = { -35, 11.9, 6 }, size = { 8, 0.14, 1.8 } },
	{ position = { 35, 11.9, 6 }, size = { 8, 0.14, 1.8 } },
	{ position = { 0, 11.9, -21 }, size = { 8, 0.14, 1.8 } },
	{ position = { 0, 11.9, -32 }, size = { 8, 0.14, 1.8 } },
	{ position = { 0, 11.9, -51 }, size = { 6, 0.14, 1.6 } },
}

MapData.Vents = {
	{ id = "V-A1", position = { -39, 0, 7 }, room = "sectorA" },
	{ id = "V-A2", position = { -39, 0, -5 }, room = "sectorA" },
	{ id = "V-B1", position = { 39, 0, 7 }, room = "sectorB" },
	{ id = "V-B2", position = { 39, 0, -5 }, room = "sectorB" },
	{ id = "V-C1", position = { -12, 0, -19 }, room = "sectorC" },
	{ id = "V-C2", position = { 12, 0, -31 }, room = "sectorC" },
	{ id = "V-H1", position = { 0, 0, 13.5 }, room = "hub" },
	{ id = "V-O1", position = { -8.5, 0, -47.5 }, room = "orb" },
	{ id = "V-O2", position = { 8.5, 0, -47.5 }, room = "orb" },
}

MapData.Lockers = {
	{ id = "L-01", position = { -9.6, 42.5 }, yaw = -90, room = "entrance" },
	{ id = "L-02", position = { -20.0, 19.0 }, yaw = -90, room = "hub" },
	{ id = "L-03", position = { 20.0, 19.0 }, yaw = 90, room = "hub" },
	{ id = "L-04", position = { -45.6, -5.0 }, yaw = -90, room = "sectorA" },
	{ id = "L-05", position = { -45.6, 2.2 }, yaw = -90, room = "sectorA" },
	{ id = "L-06", position = { 45.6, -5.0 }, yaw = 90, room = "sectorB" },
	{ id = "L-07", position = { 45.6, 2.2 }, yaw = 90, room = "sectorB" },
	{ id = "L-08", position = { -19.9, -30.0 }, yaw = -90, room = "sectorC" },
	{ id = "L-09", position = { 19.9, -30.0 }, yaw = 90, room = "sectorC" },
	{ id = "L-10", position = { -11.6, -47.5 }, yaw = -90, room = "orb" },
}

MapData.Props = {
	{ kind = "desk", position = { -15.3, 0, 13.5 }, yaw = -90, label = "CONTAINMENT" },
	{ kind = "desk", position = { 15.3, 0, 13.5 }, yaw = 90, label = "SECTOR GRID" },
	{ kind = "desk", position = { -15.3, 0, -2.0 }, yaw = -90, label = "STRAIN MONITOR" },
	{ kind = "desk", position = { 15.3, 0, -2.0 }, yaw = 90, label = "BREACH WATCH" },
	{ kind = "orbTable", position = { 0, 0, -60.4 }, yaw = 180 },
	{ kind = "crate", position = { -25.6, 0, 18.2 }, yaw = 0 },
	{ kind = "crate", position = { -25.6, 0, -6.4 }, yaw = 0 },
	{ kind = "crate", position = { 25.6, 0, 18.2 }, yaw = 0 },
	{ kind = "crate", position = { 25.6, 0, -6.4 }, yaw = 0 },
	{ kind = "crate", position = { -17.2, 0, -14.0 }, yaw = 12 },
	{ kind = "crate", position = { 17.2, 0, -14.0 }, yaw = -10 },
	{ kind = "crate", position = { 8.3, 0, 43.5 }, yaw = 8 },
	{ kind = "crate", position = { -10.8, 0, -44.8 }, yaw = 0 },
}

MapData.BossRoom = "orb"
MapData.BossSpawn = { 0, 0, -50.5 }
MapData.OrbPosition = { 0, -60.4 }
MapData.SpawnLocation = { 0, 0.25, 42 }

return MapData
