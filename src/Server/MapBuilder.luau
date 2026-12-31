-- HELIX FACILITY // builds the whole lab from MapData and Sectors.
-- No external assets. Every model is made from blocky Parts.
local TweenService = game:GetService("TweenService")
local Visuals = require(script.Parent.Visuals)

local MapBuilder = {}
MapBuilder.__index = MapBuilder

local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function part(parent, name, size, cframe, color, material, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = opts.canCollide ~= false
	p.CanTouch = false
	p.CanQuery = opts.canQuery ~= false
	p.CastShadow = opts.castShadow == true
	p.Transparency = opts.transparency or 0
	p.Parent = parent
	return p
end

local function newFolder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Add a readable screen to a Part. Front is the local -Z face.
function MapBuilder._addScreen(screenPart, text, textColor, bothFaces, pixelsPerStud)
	-- Wall signs can be thin along X or Z, so cover all four side faces.
	local faces = bothFaces and { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } or { Enum.NormalId.Front }
	local labels = {}
	for _, face in ipairs(faces) do
		local sg = Instance.new("SurfaceGui")
		sg.Name = "Screen"
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = pixelsPerStud or 48
		sg.LightInfluence = 0
		sg.Parent = screenPart

		local label = Instance.new("TextLabel")
		label.Name = "ScreenText"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Position = UDim2.fromScale(0, 0)
		label.Font = Enum.Font.Code
		label.Text = text
		label.TextColor3 = textColor
		label.TextScaled = true
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.Parent = sg
		table.insert(labels, label)
	end
	return labels
end

function MapBuilder.new(config, mapData, sectors)
	local self = setmetatable({}, MapBuilder)
	self.config = config
	self.mapData = mapData
	self.sectors = sectors
	self.doors = {}
	self.vents = {}
	self.lockers = {}
	self.consoles = {}
	return self
end

function MapBuilder:_wallSpan(parent, name, xOrZ, fixedCoord, startC, endC, y1, y2, thickness, color, horizontal)
	if endC - startC <= 0.08 or y2 - y1 <= 0.08 then
		return
	end
	local length = endC - startC
	local centerC = (startC + endC) / 2
	local centerY = (y1 + y2) / 2
	local size, cf
	if horizontal then
		size = Vector3.new(length, y2 - y1, thickness)
		cf = CFrame.new(centerC, centerY, fixedCoord)
	else
		size = Vector3.new(thickness, y2 - y1, length)
		cf = CFrame.new(fixedCoord, centerY, centerC)
	end
	part(parent, name, size, cf, color, Enum.Material.Concrete)
end

function MapBuilder:_buildRoom(room, world)
	local b = room.bounds
	local T = self.mapData.WallThickness
	local H = self.mapData.RoomHeight
	local w = b.x2 - b.x1
	local d = b.z2 - b.z1
	local folder = newFolder(world, "Room_" .. room.id)
	self.roomsFolder = self.roomsFolder or newFolder(world, "Rooms")
	folder.Parent = self.roomsFolder

	local floorColor = rgb(room.floorColor)
	local wallColor = rgb(room.wallColor)

	-- Floor (top at y = 0) and ceiling.
	part(folder, "Floor", Vector3.new(w, self.mapData.FloorThickness, d),
		CFrame.new((b.x1 + b.x2) / 2, -self.mapData.FloorThickness / 2, (b.z1 + b.z2) / 2), floorColor, Enum.Material.Metal)
	part(folder, "Ceiling", Vector3.new(w, 1, d), CFrame.new((b.x1 + b.x2) / 2, H + 0.5, (b.z1 + b.z2) / 2),
		Color3.fromRGB(28, 31, 38), Enum.Material.Concrete)

	-- North and south walls span the full room width.
	local function buildHorizontal(isNorth)
		local z = isNorth and (b.z1 + T / 2) or (b.z2 - T / 2)
		local gaps = {}
		if room.gaps then
			local source = isNorth and room.gaps.north or room.gaps.south
			if source then
				for _, g in ipairs(source) do
					table.insert(gaps, g)
				end
			end
		end
		table.sort(gaps, function(a, c) return a.center < c.center end)
		local cursor = b.x1
		for _, g in ipairs(gaps) do
			local gs, ge = g.center - g.width / 2, g.center + g.width / 2
			self:_wallSpan(folder, isNorth and "WallN" or "WallS", nil, z, cursor, math.max(cursor, gs), 0, H, T, wallColor, true)
			self:_wallSpan(folder, "Lintel", nil, z, gs, ge, self.mapData.Clearance, H, T, wallColor, true)
			cursor = math.max(cursor, ge)
		end
		self:_wallSpan(folder, isNorth and "WallN" or "WallS", nil, z, cursor, b.x2, 0, H, T, wallColor, true)
	end
	buildHorizontal(true)
	buildHorizontal(false)

	-- West and east walls sit between the north and south walls.
	local function buildVertical(isWest)
		local x = isWest and (b.x1 + T / 2) or (b.x2 - T / 2)
		local gaps = {}
		if room.gaps then
			local source = isWest and room.gaps.west or room.gaps.east
			if source then
				for _, g in ipairs(source) do
					table.insert(gaps, g)
				end
			end
		end
		table.sort(gaps, function(a, c) return a.center < c.center end)
		local cursor = b.z1 + T
		local finish = b.z2 - T
		for _, g in ipairs(gaps) do
			local gs, ge = g.center - g.width / 2, g.center + g.width / 2
			self:_wallSpan(folder, isWest and "WallW" or "WallE", nil, x, cursor, math.max(cursor, gs), 0, H, T, wallColor, false)
			self:_wallSpan(folder, "Lintel", nil, x, gs, ge, self.mapData.Clearance, H, T, wallColor, false)
			cursor = math.max(cursor, ge)
		end
		self:_wallSpan(folder, isWest and "WallW" or "WallE", nil, x, cursor, finish, 0, H, T, wallColor, false)
	end
	buildVertical(true)
	buildVertical(false)

	-- Wall signs.
	for _, sign in ipairs(room.signs or {}) do
		local signPart = part(folder, "Sign", Vector3.new(sign.size[1], sign.size[2], sign.size[3]),
			CFrame.new(sign.position[1], sign.position[2], sign.position[3]), Color3.fromRGB(14, 20, 26), Enum.Material.SmoothPlastic,
			{ canCollide = false, canQuery = false, castShadow = false })
		MapBuilder._addScreen(signPart, sign.text, rgb(room.accent), true, 40)
	end
end

function MapBuilder:_hazardStrip(parent, cx, cz, acrossX, width, depth)
	local tiles = 8
	local tileW = width / tiles
	for i = 1, tiles do
		local color = (i % 2 == 1) and Color3.fromRGB(238, 184, 36) or Color3.fromRGB(26, 26, 30)
		local size, cf
		if acrossX then
			size = Vector3.new(tileW, 0.08, depth)
			cf = CFrame.new(cx - width / 2 + (i - 0.5) * tileW, 0.05, cz)
		else
			size = Vector3.new(depth, 0.08, tileW)
			cf = CFrame.new(cx, 0.05, cz - width / 2 + (i - 0.5) * tileW)
		end
		part(parent, "HazardStripe", size, cf, color, Enum.Material.SmoothPlastic,
			{ canCollide = false, canQuery = false, castShadow = false })
	end
end

function MapBuilder:_buildDoor(doorDef, world)
	local doorsFolder = self.doorsFolder or newFolder(world, "Doors")
	local x, z = doorDef.position[1], doorDef.position[2]
	local clearance, width = doorDef.clearance, doorDef.width
	local alongX = doorDef.axis == "x"
	local folder = newFolder(doorsFolder, "Door_" .. doorDef.id)
	local T = self.mapData.WallThickness

	local panelSize = alongX and Vector3.new(width, clearance, 0.75) or Vector3.new(0.75, clearance, width)
	local baseCFrame = CFrame.new(x, clearance / 2, z)
	local panel = part(folder, "Panel", panelSize, baseCFrame, Color3.fromRGB(116, 124, 134), Enum.Material.Metal)

	-- Metal door face: hazard band and label on both large sides.
	local doorFaces = alongX and { Enum.NormalId.Front, Enum.NormalId.Back } or { Enum.NormalId.Left, Enum.NormalId.Right }
	for _, face in ipairs(doorFaces) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 36
		sg.LightInfluence = 0
		sg.Parent = panel

		local band = Instance.new("Frame")
		band.BackgroundColor3 = Color3.fromRGB(238, 184, 36)
		band.BorderSizePixel = 0
		band.Size = UDim2.new(1, 0, 0.2, 0)
		band.Position = UDim2.new(0, 0, 0.4, 0)
		band.Parent = sg

		local inner = Instance.new("Frame")
		inner.BackgroundColor3 = Color3.fromRGB(24, 26, 30)
		inner.BorderSizePixel = 0
		inner.Size = UDim2.new(1, 0, 0.56, 0)
		inner.Position = UDim2.new(0, 0, 0.22, 0)
		inner.Parent = band

		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.Code
		label.Text = "HELIX // " .. doorDef.id
		label.TextColor3 = Color3.fromRGB(245, 200, 60)
		label.TextScaled = true
		label.Parent = inner
	end

	-- Yellow frame posts and top beam around the opening.
	local frameColor = Color3.fromRGB(226, 176, 40)
	local depth = T * 2 + 0.5
	if alongX then
		part(folder, "FramePostL", Vector3.new(0.65, clearance + 0.5, depth), CFrame.new(x - width / 2 - 0.32, (clearance + 0.5) / 2, z), frameColor, Enum.Material.Metal)
		part(folder, "FramePostR", Vector3.new(0.65, clearance + 0.5, depth), CFrame.new(x + width / 2 + 0.32, (clearance + 0.5) / 2, z), frameColor, Enum.Material.Metal)
		part(folder, "FrameTop", Vector3.new(width + 1.3, 0.55, depth), CFrame.new(x, clearance + 0.28, z), frameColor, Enum.Material.Metal)
	else
		part(folder, "FramePostL", Vector3.new(depth, clearance + 0.5, 0.65), CFrame.new(x, (clearance + 0.5) / 2, z - width / 2 - 0.32), frameColor, Enum.Material.Metal)
		part(folder, "FramePostR", Vector3.new(depth, clearance + 0.5, 0.65), CFrame.new(x, (clearance + 0.5) / 2, z + width / 2 + 0.32), frameColor, Enum.Material.Metal)
		part(folder, "FrameTop", Vector3.new(depth, 0.55, width + 1.3), CFrame.new(x, clearance + 0.28, z), frameColor, Enum.Material.Metal)
	end

	-- Floor hazard stripes on both sides of the door.
	local offset = T + 1.15
	local stripWidth = width - 0.6
	if alongX then
		self:_hazardStrip(folder, x, z + offset, true, stripWidth, 2.2)
		self:_hazardStrip(folder, x, z - offset, true, stripWidth, 2.2)
	else
		self:_hazardStrip(folder, x + offset, z, false, stripWidth, 2.2)
		self:_hazardStrip(folder, x - offset, z, false, stripWidth, 2.2)
	end

	-- Status light in the doorway beam. Red = closed, green = open.
	local lightSize = alongX and Vector3.new(1.5, 0.28, depth + 0.2) or Vector3.new(depth + 0.2, 0.28, 1.5)
	local status = part(folder, "StatusLight", lightSize, CFrame.new(x, clearance + 0.75, z), Color3.fromRGB(255, 55, 45), Enum.Material.Neon,
		{ canCollide = false, canQuery = false })

	local height = clearance
	self.doors[doorDef.id] = {
		id = doorDef.id,
		panel = panel,
		baseCFrame = baseCFrame,
		openCFrame = baseCFrame * CFrame.new(0, height + 0.05, 0),
		open = false,
		center = Vector3.new(x, 0, z),
		status = status,
		connects = doorDef.connects,
	}
end

function MapBuilder:_buildVent(ventDef, world)
	local ventsFolder = self.ventsFolder or newFolder(world, "Vents")
	local x, z = ventDef.position[1], ventDef.position[3]
	local folder = newFolder(ventsFolder, "Vent_" .. ventDef.id)
	local frameColor = Color3.fromRGB(64, 70, 78)
	local base = CFrame.new(x, 0, z)
	local opts = { canCollide = false, canQuery = false, castShadow = false }

	-- Outer rim.
	part(folder, "RimN", Vector3.new(5.2, 0.14, 0.45), base * CFrame.new(0, 0.07, -2.38), frameColor, Enum.Material.Metal, opts)
	part(folder, "RimS", Vector3.new(5.2, 0.14, 0.45), base * CFrame.new(0, 0.07, 2.38), frameColor, Enum.Material.Metal, opts)
	part(folder, "RimW", Vector3.new(0.45, 0.14, 4.3), base * CFrame.new(-2.38, 0.07, 0), frameColor, Enum.Material.Metal, opts)
	part(folder, "RimE", Vector3.new(0.45, 0.14, 4.3), base * CFrame.new(2.38, 0.07, 0), frameColor, Enum.Material.Metal, opts)
	-- Grate slats.
	for i = -2, 2 do
		part(folder, "Grate", Vector3.new(4.2, 0.12, 0.28), base * CFrame.new(0, 0.08, i * 0.72), Color3.fromRGB(40, 44, 50), Enum.Material.Metal, opts)
	end
	-- Under-glow strip; turns bright when the vent is lured.
	local neon = part(folder, "Glow", Vector3.new(3.9, 0.06, 0.55), base * CFrame.new(0, 0.15, 0), Color3.fromRGB(170, 92, 22), Enum.Material.Neon,
		{ canCollide = false, canQuery = false, transparency = 0.45 })

	self.vents[ventDef.id] = {
		id = ventDef.id,
		room = ventDef.room,
		position = Vector3.new(x, 0, z),
		folder = folder,
		neon = neon,
		activeUntil = 0,
		lureId = 0,
		nextPuff = 0,
	}
end

function MapBuilder:_buildLocker(lockerDef, world)
	local lockersFolder = self.lockersFolder or newFolder(world, "Lockers")
	local x, z = lockerDef.position[1], lockerDef.position[2]
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(lockerDef.yaw), 0)
	local folder = newFolder(lockersFolder, "Locker_" .. lockerDef.id)
	local W, H, D = 3.4, 6.6, 2.2
	local bodyColor = Color3.fromRGB(48, 74, 84)
	local barColor = Color3.fromRGB(34, 52, 60)
	local insideColor = Color3.fromRGB(18, 22, 26)
	local opts = { canCollide = true }

	-- Hollow body so a hidden player can see out through the door bars.
	part(folder, "Back", Vector3.new(W, H, 0.2), base * CFrame.new(0, H / 2, D / 2 - 0.1), insideColor, Enum.Material.SmoothPlastic, opts)
	part(folder, "SideL", Vector3.new(0.2, H, D), base * CFrame.new(-W / 2 + 0.1, H / 2, 0), bodyColor, Enum.Material.Metal, opts)
	part(folder, "SideR", Vector3.new(0.2, H, D), base * CFrame.new(W / 2 - 0.1, H / 2, 0), bodyColor, Enum.Material.Metal, opts)
	part(folder, "Top", Vector3.new(W, 0.25, D), base * CFrame.new(0, H - 0.12, 0), bodyColor, Enum.Material.Metal, opts)
	part(folder, "Bottom", Vector3.new(W, 0.25, D), base * CFrame.new(0, 0.12, 0), bodyColor, Enum.Material.Metal, opts)
	-- Front door slats.
	for _, y in ipairs({ 1.35, 2.55, 3.75, 4.95, 6.1 }) do
		part(folder, "Slat", Vector3.new(W - 0.25, 0.32, 0.16), base * CFrame.new(0, y, -D / 2 + 0.08), barColor, Enum.Material.Metal, opts)
	end
	part(folder, "Handle", Vector3.new(0.22, 0.75, 0.22), base * CFrame.new(W / 2 - 0.45, 3.15, -D / 2 - 0.02), Color3.fromRGB(230, 180, 50), Enum.Material.Metal, opts)

	-- Locker number plate.
	local plate = part(folder, "Plate", Vector3.new(1.1, 0.45, 0.06), base * CFrame.new(0, 6.12, -D / 2 - 0.05), Color3.fromRGB(14, 18, 22), Enum.Material.SmoothPlastic,
		{ canCollide = false, canQuery = false })
	MapBuilder._addScreen(plate, lockerDef.id, Color3.fromRGB(140, 235, 190), false, 60)

	self.lockers[lockerDef.id] = {
		id = lockerDef.id,
		room = lockerDef.room,
		baseCFrame = base,
		entryCFrame = base * CFrame.new(0, 3.0, -0.1),
		exitCFrame = base * CFrame.new(0, 3.0, -3.7),
		position = Vector3.new(x, 0, z),
		occupant = nil,
		folder = folder,
	}
end

function MapBuilder:_buildDesk(prop, folderParent)
	local base = CFrame.new(prop.position[1], 0, prop.position[3]) * CFrame.Angles(0, math.rad(prop.yaw), 0)
	local folder = newFolder(folderParent, "Desk_" .. tostring(prop.label))
	part(folder, "Cabinet", Vector3.new(6.4, 2.6, 2.0), base * CFrame.new(0, 1.3, 0), Color3.fromRGB(58, 64, 74), Enum.Material.Metal)
	part(folder, "Top", Vector3.new(7.0, 0.25, 2.7), base * CFrame.new(0, 2.72, 0), Color3.fromRGB(86, 94, 104), Enum.Material.Metal)
	part(folder, "KeyboardBase", Vector3.new(4.4, 0.18, 0.95), base * CFrame.new(0, 2.93, -0.72), Color3.fromRGB(28, 32, 38), Enum.Material.SmoothPlastic)
	part(folder, "KeyboardGlow", Vector3.new(3.4, 0.08, 0.16), base * CFrame.new(0, 3.04, -0.95), Color3.fromRGB(70, 255, 140), Enum.Material.Neon,
		{ canCollide = false, canQuery = false })
	part(folder, "ScreenFrame", Vector3.new(5.6, 2.5, 0.3), base * CFrame.new(0, 4.2, 0.5), Color3.fromRGB(16, 18, 22), Enum.Material.SmoothPlastic)
	local screen = part(folder, "ScreenPanel", Vector3.new(5.2, 2.1, 0.12), base * CFrame.new(0, 4.2, 0.3), Color3.fromRGB(8, 42, 24), Enum.Material.Neon,
		{ canCollide = false, canQuery = false })
	MapBuilder._addScreen(screen, tostring(prop.label), Color3.fromRGB(90, 255, 140), false, 48)
end

function MapBuilder:_buildCrate(prop, folderParent)
	local base = CFrame.new(prop.position[1], 0, prop.position[3]) * CFrame.Angles(0, math.rad(prop.yaw or 0), 0)
	local folder = newFolder(folderParent, "Crate")
	part(folder, "Box", Vector3.new(3, 3, 3), base * CFrame.new(0, 1.5, 0), Color3.fromRGB(66, 72, 70), Enum.Material.Metal)
	part(folder, "Band", Vector3.new(3.08, 0.36, 3.08), base * CFrame.new(0, 1.5, 0), Color3.fromRGB(224, 172, 42), Enum.Material.SmoothPlastic,
		{ canCollide = false, canQuery = false })
	part(folder, "Top", Vector3.new(2.7, 0.16, 2.7), base * CFrame.new(0, 3.07, 0), Color3.fromRGB(82, 88, 86), Enum.Material.Metal,
		{ canCollide = false, canQuery = false })
end

function MapBuilder:_buildOrbTable(prop, folderParent)
	local base = CFrame.new(prop.position[1], 0, prop.position[3]) * CFrame.Angles(0, math.rad(prop.yaw or 0), 0)
	local folder = newFolder(folderParent, "OrbTable")
	part(folder, "Cabinet", Vector3.new(9.0, 2.8, 2.4), base * CFrame.new(0, 1.4, 0), Color3.fromRGB(52, 58, 68), Enum.Material.Metal)
	part(folder, "TableTop", Vector3.new(9.6, 0.3, 2.9), base * CFrame.new(0, 2.95, 0), Color3.fromRGB(94, 102, 112), Enum.Material.Metal)
	part(folder, "Pedestal", Vector3.new(2.8, 0.5, 2.8), base * CFrame.new(0, 3.35, 0), Color3.fromRGB(64, 72, 82), Enum.Material.Metal)
	local livePlate = part(folder, "LiveSign", Vector3.new(4.2, 0.9, 0.12), base * CFrame.new(0, 2.05, -1.24), Color3.fromRGB(8, 26, 16), Enum.Material.SmoothPlastic,
		{ canCollide = false, canQuery = false })
	local labels = MapBuilder._addScreen(livePlate, "LIVE", Color3.fromRGB(120, 255, 160), false, 56)
	self.liveLabel = labels[1]

	-- Glass cylinder around the orb: Part cylinders run along X, so turn it upright.
	local glass = part(folder, "Glass", Vector3.new(5.2, 5.0, 5.0), base * CFrame.new(0, 5.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(190, 220, 240), Enum.Material.Glass, { canCollide = false, canQuery = false, transparency = 0.86 })
	glass.Shape = Enum.PartType.Cylinder
	part(folder, "GlassRingTop", Vector3.new(5.5, 0.28, 5.5), base * CFrame.new(0, 7.8, 0), Color3.fromRGB(74, 84, 96), Enum.Material.Metal,
		{ canCollide = false, canQuery = false })
	part(folder, "GlassRingBottom", Vector3.new(5.5, 0.28, 5.5), base * CFrame.new(0, 3.7, 0), Color3.fromRGB(74, 84, 96), Enum.Material.Metal,
		{ canCollide = false, canQuery = false })

	local orb = part(folder, "SampleOrb", Vector3.new(3.2, 3.2, 3.2), base * CFrame.new(0, 5.15, 0), Color3.fromRGB(255, 255, 250), Enum.Material.Neon,
		{ canCollide = false, canQuery = false, transparency = 0.04 })
	orb.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Name = "OrbLight"
	light.Brightness = 3.2
	light.Range = 26
	light.Color = Color3.fromRGB(255, 255, 245)
	light.Shadows = false
	light.Parent = orb

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "LiveBillboard"
	billboard.Adornee = orb
	billboard.Size = UDim2.fromOffset(130, 46)
	billboard.StudsOffset = Vector3.new(0, 2.9, 0)
	billboard.MaxDistance = 60
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	billboard.Parent = orb
	local bg = Instance.new("Frame")
	bg.BackgroundColor3 = Color3.fromRGB(8, 14, 12)
	bg.BackgroundTransparency = 0.2
	bg.BorderSizePixel = 0
	bg.Size = UDim2.fromScale(1, 1)
	bg.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = bg
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(90, 255, 140)
	stroke.Thickness = 2
	stroke.Parent = bg
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Code
	label.Text = "LIVE"
	label.TextColor3 = Color3.fromRGB(130, 255, 170)
	label.TextScaled = true
	label.Parent = bg

	self.orb = orb
	self.orbLight = light
	self.orbBillboardLabel = label
	self.orbBillboardStroke = stroke
end

function MapBuilder:_buildConsole(id, def, title, accent, setName, initialText)
	local folder = newFolder(self.consolesFolder or newFolder(self.world, "Consoles"), "Console_" .. id)
	local base = CFrame.new(def.position[1], 0, def.position[3]) * CFrame.Angles(0, math.rad(def.yaw), 0)
	local dark = Color3.fromRGB(54, 62, 76)
	part(folder, "Body", Vector3.new(3.6, 3.0, 1.9), base * CFrame.new(0, 1.5, 0), dark, Enum.Material.Metal)
	part(folder, "Top", Vector3.new(4.1, 0.3, 2.5), base * CFrame.new(0, 3.15, 0), Color3.fromRGB(82, 92, 106), Enum.Material.Metal)
	part(folder, "KeyBase", Vector3.new(2.4, 0.18, 0.8), base * CFrame.new(0, 3.4, -0.55), Color3.fromRGB(26, 30, 36), Enum.Material.SmoothPlastic)
	part(folder, "KeyGlow", Vector3.new(2.0, 0.08, 0.2), base * CFrame.new(0, 3.5, -0.82), accent, Enum.Material.Neon,
		{ canCollide = false, canQuery = false })
	part(folder, "ScreenFrame", Vector3.new(3.6, 2.3, 0.3), base * CFrame.new(0, 4.65, 0.45), Color3.fromRGB(14, 16, 20), Enum.Material.SmoothPlastic)
	local screen = part(folder, "ScreenPanel", Vector3.new(3.25, 1.95, 0.12), base * CFrame.new(0, 4.65, 0.25), Color3.fromRGB(10, 34, 24), Enum.Material.Neon,
		{ canCollide = false, canQuery = false })
	local labels = MapBuilder._addScreen(screen, initialText, accent, false, 54)
	local beacon = part(folder, "Beacon", Vector3.new(0.5, 0.5, 0.5), base * CFrame.new(0, 5.95, 0.45), accent, Enum.Material.Neon,
		{ canCollide = false, canQuery = false })

	self.consoles[id] = {
		id = id,
		name = title,
		screen = screen,
		labels = labels,
		beacon = beacon,
		accent = accent,
		baseCFrame = base,
		position = Vector3.new(def.position[1], 0, def.position[3]),
		sealed = false,
		coreState = "locked",
	}
end

function MapBuilder:build()
	-- Clear old generated world, effects and entities.
	for _, name in ipairs({ "HelixWorld", "HelixFX", "HelixEntities" }) do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	self.doors, self.vents, self.lockers, self.consoles = {}, {}, {}, {}
	self.roomsFolder, self.doorsFolder, self.ventsFolder, self.lockersFolder, self.consolesFolder, self.propsFolder = nil, nil, nil, nil, nil, nil

	self.world = newFolder(workspace, "HelixWorld")
	self.fxFolder = newFolder(workspace, "HelixFX")
	self.entitiesFolder = newFolder(workspace, "HelixEntities")
	local world = self.world

	-- Dark ground below the lab.
	part(world, "Ground", Vector3.new(180, 2, 150), CFrame.new(0, -1.6, -9), Color3.fromRGB(16, 18, 22), Enum.Material.Concrete,
		{ castShadow = false, canQuery = false })

	for _, room in ipairs(self.mapData.Rooms) do
		self:_buildRoom(room, world)
	end

	self.propsFolder = newFolder(world, "Props")
	for _, prop in ipairs(self.mapData.Props) do
		if prop.kind == "desk" then
			self:_buildDesk(prop, self.propsFolder)
		elseif prop.kind == "crate" then
			self:_buildCrate(prop, self.propsFolder)
		elseif prop.kind == "orbTable" then
			self:_buildOrbTable(prop, self.propsFolder)
		end
	end

	self.consolesFolder = newFolder(world, "Consoles")
	for _, door in ipairs(self.mapData.Doors) do
		self:_buildDoor(door, world)
	end
	for _, vent in ipairs(self.mapData.Vents) do
		self:_buildVent(vent, world)
	end
	for _, locker in ipairs(self.mapData.Lockers) do
		self:_buildLocker(locker, world)
	end

	-- Sector consoles.
	for _, id in ipairs(self.sectors.Order) do
		local sector = self.sectors.List[id]
		local accent = rgb(sector.color)
		self:_buildConsole(id, sector.console, sector.name, accent, sector.id .. " // " .. sector.name, sector.short .. "\nOPEN")
	end
	local coreDef = self.sectors.Core
	self:_buildConsole("core", coreDef.console, coreDef.name, Color3.fromRGB(255, 110, 90), "CORE", "CORE\nLOCKED")
	self:setCoreState("locked")

	-- Ceiling lights.
	local lightsFolder = newFolder(world, "Lights")
	for _, entry in ipairs(self.mapData.Lights) do
		local panel = part(lightsFolder, "CeilingLight", Vector3.new(entry.size[1], entry.size[2], entry.size[3]),
			CFrame.new(entry.position[1], entry.position[2], entry.position[3]), Color3.fromRGB(210, 226, 240), Enum.Material.Neon,
			{ canCollide = false, canQuery = false, castShadow = false })
		local light = Instance.new("PointLight")
		light.Brightness = 1.1
		light.Range = 28
		light.Color = Color3.fromRGB(205, 220, 238)
		light.Shadows = false
		light.Parent = panel
	end

	-- Spawn pad.
	local slPos = self.mapData.SpawnLocation
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HelixSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 0.25, 6)
	spawn.CFrame = CFrame.new(slPos[1], slPos[2], slPos[3])
	spawn.Neutral = true
	spawn.Enabled = true
	spawn.Duration = 0
	spawn.Transparency = 0.35
	spawn.Color = Color3.fromRGB(52, 62, 76)
	spawn.Material = Enum.Material.Metal
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.CanCollide = false
	spawn.Parent = world

	-- Lobby-style lighting settings (also set in the project file).
	local lighting = game:GetService("Lighting")
	lighting.Ambient = Color3.fromRGB(82, 87, 94)
	lighting.OutdoorAmbient = Color3.fromRGB(20, 22, 26)
	lighting.Brightness = 2
	lighting.ClockTime = 0
	lighting.EnvironmentDiffuseScale = 0.6
	lighting.EnvironmentSpecularScale = 0.3
	lighting.FogColor = Color3.fromRGB(10, 12, 16)
	lighting.FogStart = 70
	lighting.FogEnd = 190
	lighting.GlobalShadows = true

	return self
end

-- Door controls ---------------------------------------------------------------

function MapBuilder:setDoorOpen(id, open)
	local door = self.doors[id]
	if not door or door.open == open then
		return
	end
	door.open = open
	door.status.Color = open and Color3.fromRGB(80, 255, 140) or Color3.fromRGB(255, 55, 45)
	door.status.Material = Enum.Material.Neon
	if open then
		door.panel.CanCollide = false
	else
		door.panel.CanCollide = false
		task.delay(0.45, function()
			if door.panel.Parent and not door.open then
				door.panel.CanCollide = true
			end
		end)
	end
	TweenService:Create(door.panel, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = open and door.openCFrame or door.baseCFrame,
	}):Play()
end

function MapBuilder:getDoor(id)
	return self.doors[id]
end

function MapBuilder:getAllDoors()
	return self.doors
end

-- Vent controls ---------------------------------------------------------------

function MapBuilder:activateVent(id, duration)
	local vent = self.vents[id]
	if not vent then
		return nil
	end
	local now = os.clock()
	vent.lureId += 1
	vent.activeUntil = now + duration
	vent.nextPuff = now
	vent.neon.Color = Color3.fromRGB(255, 214, 150)
	vent.neon.Transparency = 0
	return vent
end

function MapBuilder:isVentActive(id, now)
	local vent = self.vents[id]
	if not vent then
		return false, 0, nil
	end
	now = now or os.clock()
	if vent.activeUntil > now then
		return true, vent.lureId, vent
	end
	return false, vent.lureId, vent
end

function MapBuilder:getVent(id)
	return self.vents[id]
end

function MapBuilder:getAllVents()
	return self.vents
end

function MapBuilder:step(now)
	for _, vent in pairs(self.vents) do
		if vent.activeUntil > 0 then
			if now >= vent.activeUntil then
				vent.activeUntil = 0
				vent.neon.Color = Color3.fromRGB(170, 92, 22)
				vent.neon.Transparency = 0.45
			elseif now >= vent.nextPuff then
				vent.nextPuff = now + 0.28
				Visuals.steamPuff(self.fxFolder, Vector3.new(vent.position.X, 0.3, vent.position.Z))
			end
		end
	end
end

-- Console and orb state -------------------------------------------------------

function MapBuilder:setConsoleSealed(id, sealed)
	local con = self.consoles[id]
	if not con or con.id == "core" then
		return
	end
	con.sealed = sealed
	local sector = self.sectors.List[id]
	local accent = Color3.fromRGB(100, 255, 160)
	if sealed then
		con.screen.Color = Color3.fromRGB(22, 96, 54)
		con.beacon.Color = accent
		con.beacon.Transparency = 0
		for _, label in ipairs(con.labels) do
			label.Text = sector.short .. "\nSEALED"
			label.TextColor3 = Color3.fromRGB(220, 255, 232)
		end
	else
		con.screen.Color = Color3.fromRGB(10, 34, 24)
		con.beacon.Color = rgb(sector.color)
		for _, label in ipairs(con.labels) do
			label.Text = sector.short .. "\nOPEN"
			label.TextColor3 = rgb(sector.color)
		end
	end
end

function MapBuilder:setCoreState(state)
	local con = self.consoles.core
	if not con then
		return
	end
	con.coreState = state
	if state == "ready" then
		con.screen.Color = Color3.fromRGB(22, 96, 54)
		con.beacon.Color = Color3.fromRGB(110, 255, 160)
		for _, label in ipairs(con.labels) do
			label.Text = "CORE\nREADY"
			label.TextColor3 = Color3.fromRGB(220, 255, 232)
		end
	elseif state == "sealed" then
		con.screen.Color = Color3.fromRGB(120, 220, 255)
		con.beacon.Color = Color3.fromRGB(200, 245, 255)
		for _, label in ipairs(con.labels) do
			label.Text = "CORE\nSEALED"
			label.TextColor3 = Color3.fromRGB(10, 30, 40)
		end
	else
		con.screen.Color = Color3.fromRGB(46, 18, 18)
		con.beacon.Color = Color3.fromRGB(255, 90, 70)
		for _, label in ipairs(con.labels) do
			label.Text = "CORE\nLOCKED"
			label.TextColor3 = Color3.fromRGB(255, 130, 110)
		end
	end
end

function MapBuilder:setOrbMood(mood)
	if not self.orb then
		return
	end
	if mood == "boss" then
		self.orb.Color = Color3.fromRGB(255, 150, 120)
		self.orbLight.Color = Color3.fromRGB(255, 120, 90)
		self.orbBillboardLabel.TextColor3 = Color3.fromRGB(255, 130, 100)
		self.orbBillboardLabel.Text = "UNSTABLE"
		self.orbBillboardStroke.Color = Color3.fromRGB(255, 110, 90)
	elseif mood == "sealed" then
		self.orb.Color = Color3.fromRGB(170, 255, 235)
		self.orbLight.Color = Color3.fromRGB(150, 255, 230)
		self.orbBillboardLabel.TextColor3 = Color3.fromRGB(160, 255, 225)
		self.orbBillboardLabel.Text = "SEALED"
		self.orbBillboardStroke.Color = Color3.fromRGB(120, 255, 210)
	else
		self.orb.Color = Color3.fromRGB(255, 255, 250)
		self.orbLight.Color = Color3.fromRGB(255, 255, 245)
		self.orbBillboardLabel.TextColor3 = Color3.fromRGB(130, 255, 170)
		self.orbBillboardLabel.Text = "LIVE"
		self.orbBillboardStroke.Color = Color3.fromRGB(90, 255, 140)
	end
end

function MapBuilder:getLocker(id)
	return self.lockers[id]
end

function MapBuilder:getAllLockers()
	return self.lockers
end

function MapBuilder:getConsole(id)
	return self.consoles[id]
end

-- Reset visuals between runs.
function MapBuilder:resetState()
	for _, door in pairs(self.doors) do
		door.open = false
		door.panel.CanCollide = true
		door.panel.CFrame = door.baseCFrame
		door.status.Color = Color3.fromRGB(255, 55, 45)
	end
	for _, vent in pairs(self.vents) do
		vent.activeUntil = 0
		vent.lureId = vent.lureId + 1
		vent.neon.Color = Color3.fromRGB(170, 92, 22)
		vent.neon.Transparency = 0.45
	end
	for _, locker in pairs(self.lockers) do
		locker.occupant = nil
	end
	for _, id in ipairs(self.sectors.Order) do
		self:setConsoleSealed(id, false)
	end
	self:setCoreState("locked")
	self:setOrbMood("idle")
end

return MapBuilder
