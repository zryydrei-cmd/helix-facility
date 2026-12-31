-- HELIX FACILITY // blocky model builders and effects. All art is made from Parts.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Visuals = {}

local WHITE = Color3.fromRGB(242, 242, 236)
local RED = Color3.fromRGB(212, 36, 40)
local DARK_RED = Color3.fromRGB(118, 22, 28)
local BLACK = Color3.fromRGB(20, 20, 24)
local GREY = Color3.fromRGB(158, 168, 176)
local DARK_GREY = Color3.fromRGB(78, 84, 92)
local ORANGE = Color3.fromRGB(255, 150, 30)
local ICE = Color3.fromRGB(170, 225, 245)
local CYAN = Color3.fromRGB(60, 225, 255)
local SKIN = Color3.fromRGB(214, 168, 132)
local NAVY = Color3.fromRGB(34, 42, 62)
local COAT = Color3.fromRGB(232, 236, 240)

local function C(x, y, z)
	return CFrame.new(x, y, z)
end

local function Rot(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function P(folder, base, offset, size, color, material, shape, transparency)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = base * offset
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.Shape = shape or Enum.PartType.Block
	p.Parent = folder
	return p
end

-- Public block helper for MapBuilder and BossService.
function Visuals.block(folder, baseCFrame, offsetCFrame, size, color, material, shape, transparency)
	return P(folder, baseCFrame, offsetCFrame, size, color, material, shape, transparency)
end

local function newFolder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Build only the body parts. The caller owns the model and root part.
function Visuals.buildCreatureBody(bodyFolder, typeId, cframe)
	local t = typeId
	if t == "scout" then
		P(bodyFolder, cframe, C(0, 1.35, 0), Vector3.new(1.25, 1.0, 1.25), RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 2.2, -0.1), Vector3.new(0.95, 0.75, 0.95), WHITE, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 2.25, -0.6), Vector3.new(0.7, 0.18, 0.12), BLACK, Enum.Material.Neon)
		P(bodyFolder, cframe, C(0, 1.55, 0.68), Vector3.new(0.3, 0.55, 0.2), Color3.fromRGB(255, 70, 60), Enum.Material.Neon)
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				P(bodyFolder, cframe, C(sx * 0.65, 0.5, sz * 0.45), Vector3.new(0.3, 1.0, 0.3), DARK_RED, Enum.Material.SmoothPlastic)
			end
		end
		return
	elseif t == "armored" then
		P(bodyFolder, cframe, C(-0.95, 1.15, 0), Vector3.new(1.15, 2.3, 1.25), DARK_RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0.95, 1.15, 0), Vector3.new(1.15, 2.3, 1.25), DARK_RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 3.4, 0), Vector3.new(3.0, 2.7, 1.8), RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 3.55, -1.05), Vector3.new(3.5, 2.25, 0.55), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(0, 3.45, 1.05), Vector3.new(3.3, 2.3, 0.45), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(-2.1, 4.9, 0), Vector3.new(1.35, 0.8, 2.2), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(2.1, 4.9, 0), Vector3.new(1.35, 0.8, 2.2), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(0, 4.3, -1.38), Vector3.new(2.9, 0.2, 0.14), ORANGE, Enum.Material.Neon)
		P(bodyFolder, cframe, C(0, 2.85, -1.38), Vector3.new(2.9, 0.2, 0.14), ORANGE, Enum.Material.Neon)
		P(bodyFolder, cframe, C(-1.2, 3.55, -1.38), Vector3.new(0.16, 1.5, 0.14), ORANGE, Enum.Material.Neon)
		P(bodyFolder, cframe, C(1.2, 3.55, -1.38), Vector3.new(0.16, 1.5, 0.14), ORANGE, Enum.Material.Neon)
		P(bodyFolder, cframe, C(-2.2, 3.5, 0), Vector3.new(1.05, 2.7, 1.05), RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(2.2, 3.5, 0), Vector3.new(1.05, 2.7, 1.05), RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(-2.2, 2.05, -0.15), Vector3.new(1.25, 0.9, 1.25), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(2.2, 2.05, -0.15), Vector3.new(1.25, 0.9, 1.25), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(0, 5.75, 0), Vector3.new(1.55, 1.45, 1.55), GREY, Enum.Material.Metal)
		P(bodyFolder, cframe, C(0, 5.8, -0.82), Vector3.new(1.15, 0.3, 0.14), Color3.fromRGB(255, 60, 40), Enum.Material.Neon)
		P(bodyFolder, cframe, C(0, 6.6, 0), Vector3.new(0.4, 0.35, 1.3), ORANGE, Enum.Material.Neon)
		return
	elseif t == "splitter" then
		P(bodyFolder, cframe, C(-0.95, 0.9, 0), Vector3.new(0.95, 1.8, 0.95), DARK_RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0.95, 0.9, 0), Vector3.new(0.95, 1.8, 0.95), DARK_RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 3.05, 0), Vector3.new(3.4, 2.8, 2.2), RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 2.8, -1.15), Vector3.new(2.2, 1.4, 0.28), WHITE, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(-2.0, 3.45, 0), Vector3.new(0.7, 2.2, 0.7), DARK_RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(2.0, 3.45, 0), Vector3.new(0.7, 2.2, 0.7), DARK_RED, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 5.0, -0.35), Vector3.new(1.15, 1.05, 1.15), WHITE, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(0, 5.05, -0.95), Vector3.new(0.85, 0.22, 0.14), BLACK, Enum.Material.Neon)
		P(bodyFolder, cframe, C(-1.25, 4.65, 1.15), Vector3.new(1.9, 1.9, 1.9), WHITE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		P(bodyFolder, cframe, C(0, 5.25, 1.35), Vector3.new(2.0, 2.0, 2.0), WHITE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		P(bodyFolder, cframe, C(1.25, 4.65, 1.15), Vector3.new(1.9, 1.9, 1.9), WHITE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		P(bodyFolder, cframe, C(0, 5.3, 2.25), Vector3.new(0.5, 0.5, 0.2), Color3.fromRGB(255, 235, 160), Enum.Material.Neon)
		return
	elseif t == "chiller" then
		P(bodyFolder, cframe, C(-0.72, 1.25, 0), Vector3.new(0.82, 2.5, 0.82), Color3.fromRGB(125, 170, 200), Enum.Material.Ice)
		P(bodyFolder, cframe, C(0.72, 1.25, 0), Vector3.new(0.82, 2.5, 0.82), Color3.fromRGB(125, 170, 200), Enum.Material.Ice)
		P(bodyFolder, cframe, C(0, 3.55, 0), Vector3.new(2.2, 2.4, 1.45), ICE, Enum.Material.Ice)
		P(bodyFolder, cframe, C(0, 3.7, -0.8), Vector3.new(0.9, 1.3, 0.28), CYAN, Enum.Material.Neon)
		P(bodyFolder, cframe, C(0, 5.3, 0), Vector3.new(1.25, 1.15, 1.25), ICE, Enum.Material.Ice)
		P(bodyFolder, cframe, C(0, 5.35, -0.68), Vector3.new(0.95, 0.3, 0.16), CYAN, Enum.Material.Neon)
		P(bodyFolder, cframe, C(-1.62, 3.4, 0), Vector3.new(0.7, 2.3, 0.7), Color3.fromRGB(140, 190, 215), Enum.Material.Ice)
		P(bodyFolder, cframe, C(1.62, 3.4, 0), Vector3.new(0.7, 2.3, 0.7), Color3.fromRGB(140, 190, 215), Enum.Material.Ice)
		P(bodyFolder, cframe, C(-1.45, 5.15, 0.45) * Rot(0, 0, 25), Vector3.new(0.6, 2.3, 0.6), Color3.fromRGB(160, 235, 255), Enum.Material.Neon)
		P(bodyFolder, cframe, C(1.45, 5.15, 0.45) * Rot(0, 0, -25), Vector3.new(0.6, 2.3, 0.6), Color3.fromRGB(160, 235, 255), Enum.Material.Neon)
		P(bodyFolder, cframe, C(0, 5.9, 0.8) * Rot(-18, 0, 0), Vector3.new(0.65, 2.5, 0.65), Color3.fromRGB(170, 225, 245), Enum.Material.Ice)
		P(bodyFolder, cframe, C(-0.8, 4.2, 1.1) * Rot(-20, 0, 18), Vector3.new(0.55, 1.8, 0.55), Color3.fromRGB(160, 235, 255), Enum.Material.Neon)
		P(bodyFolder, cframe, C(0.8, 4.2, 1.1) * Rot(-20, 0, -18), Vector3.new(0.55, 1.8, 0.55), Color3.fromRGB(160, 235, 255), Enum.Material.Neon)
		return
	elseif t == "familiar" then
		Visuals.buildWorkerBody(bodyFolder, cframe, { mimic = true, revealed = true })
		return
	end

	-- Default: Darter (lean red runner with a white head).
	P(bodyFolder, cframe, C(-0.62, 1.35, 0), Vector3.new(0.68, 2.7, 0.68), DARK_RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0.62, 1.35, 0), Vector3.new(0.68, 2.7, 0.68), DARK_RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 3.65, 0), Vector3.new(2.0, 2.15, 1.3), RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 3.65, -0.7), Vector3.new(1.25, 1.7, 0.25), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 3.7, 0.72), Vector3.new(0.32, 1.9, 0.2), Color3.fromRGB(255, 70, 60), Enum.Material.Neon)
	P(bodyFolder, cframe, C(-1.4, 3.45, -0.15) * Rot(-24, 0, 8), Vector3.new(0.6, 3.1, 0.6), RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(1.4, 3.45, -0.15) * Rot(-24, 0, -8), Vector3.new(0.6, 3.1, 0.6), RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(-1.4, 1.95, -0.75), Vector3.new(0.72, 0.55, 0.72), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(1.4, 1.95, -0.75), Vector3.new(0.72, 0.55, 0.72), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 5.35, 0), Vector3.new(1.3, 1.2, 1.3), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 5.4, -0.7), Vector3.new(1.0, 0.32, 0.16), BLACK, Enum.Material.Neon)
end

-- Worker body. Returns hidden "flicker" eyes for mimics.
function Visuals.buildWorkerBody(bodyFolder, cframe, opts)
	opts = opts or {}
	local revealed = opts.revealed == true
	local P2 = P
	P2(bodyFolder, cframe, C(-0.56, 1.3, 0), Vector3.new(0.9, 2.6, 0.9), NAVY, Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(0.56, 1.3, 0), Vector3.new(0.9, 2.6, 0.9), NAVY, Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(0, 3.7, 0), Vector3.new(2.25, 2.6, 1.25), COAT, Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(0, 2.25, 0), Vector3.new(2.1, 0.9, 1.3), COAT, Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(0, 3.85, -0.66), Vector3.new(0.3, 1.7, 0.14), Color3.fromRGB(58, 92, 120), Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(0.62, 4.15, -0.68), Vector3.new(0.34, 0.45, 0.12), Color3.fromRGB(70, 200, 255), Enum.Material.Neon)
	P2(bodyFolder, cframe, C(-1.48, 3.65, 0), Vector3.new(0.65, 2.35, 0.65), COAT, Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(1.48, 3.65, 0), Vector3.new(0.65, 2.35, 0.65), COAT, Enum.Material.SmoothPlastic)
	local handColor = revealed and Color3.fromRGB(255, 55, 45) or SKIN
	local handMat = revealed and Enum.Material.Neon or Enum.Material.SmoothPlastic
	P2(bodyFolder, cframe, C(-1.48, 2.35, -0.05), Vector3.new(0.78, 0.62, 0.78), handColor, handMat)
	P2(bodyFolder, cframe, C(1.48, 2.35, -0.05), Vector3.new(0.78, 0.62, 0.78), handColor, handMat)
	P2(bodyFolder, cframe, C(0, 5.6, 0), Vector3.new(1.28, 1.28, 1.2), SKIN, Enum.Material.SmoothPlastic)
	P2(bodyFolder, cframe, C(0, 6.3, 0.04), Vector3.new(1.34, 0.35, 1.28), Color3.fromRGB(38, 32, 34), Enum.Material.SmoothPlastic)

	local eyeColor = revealed and Color3.fromRGB(255, 50, 40) or BLACK
	local eyeMat = revealed and Enum.Material.Neon or Enum.Material.SmoothPlastic
	P2(bodyFolder, cframe, C(-0.32, 5.72, -0.63), Vector3.new(0.26, 0.26, 0.12), eyeColor, eyeMat)
	P2(bodyFolder, cframe, C(0.32, 5.72, -0.63), Vector3.new(0.26, 0.26, 0.12), eyeColor, eyeMat)

	local flickerEyes = {}
	if opts.mimic and not revealed then
		-- Hidden red glow eyes. Only the copy flickers them.
		local left = P2(bodyFolder, cframe, C(-0.32, 5.72, -0.69), Vector3.new(0.3, 0.3, 0.1), Color3.fromRGB(255, 45, 35), Enum.Material.Neon, nil, 1)
		local right = P2(bodyFolder, cframe, C(0.32, 5.72, -0.69), Vector3.new(0.3, 0.3, 0.1), Color3.fromRGB(255, 45, 35), Enum.Material.Neon, nil, 1)
		left.Name = "FlickerEyeL"
		right.Name = "FlickerEyeR"
		flickerEyes = { left, right }
	end
	if revealed then
		P2(bodyFolder, cframe, C(0, 5.18, -0.64), Vector3.new(0.6, 0.18, 0.12), Color3.fromRGB(190, 25, 30), Enum.Material.Neon)
	end
	return { flickerEyes = flickerEyes }
end

function Visuals.buildBossBody(bodyFolder, cframe, profile)
	-- Legs and base.
	P(bodyFolder, cframe, C(-1.5, 1.6, 0), Vector3.new(1.7, 3.2, 1.9), DARK_RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(1.5, 1.6, 0), Vector3.new(1.7, 3.2, 1.9), DARK_RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 5.3, 0), Vector3.new(5.0, 4.0, 3.0), RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 6.35, -1.58), Vector3.new(3.3, 1.2, 0.4), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 3.95, -1.58), Vector3.new(3.3, 0.75, 0.4), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 5.0, 1.6), Vector3.new(3.4, 2.8, 0.35), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(-3.35, 5.0, -0.1) * Rot(-15, 0, 6), Vector3.new(1.4, 4.4, 1.5), RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(3.35, 5.0, -0.1) * Rot(-15, 0, -6), Vector3.new(1.4, 4.4, 1.5), RED, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(-3.35, 2.55, -0.75), Vector3.new(1.75, 1.1, 1.75), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(3.35, 2.55, -0.75), Vector3.new(1.75, 1.1, 1.75), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 8.35, 0), Vector3.new(2.1, 1.85, 2.0), WHITE, Enum.Material.SmoothPlastic)
	P(bodyFolder, cframe, C(0, 8.45, -1.05), Vector3.new(1.65, 0.42, 0.18), BLACK, Enum.Material.Neon)
	P(bodyFolder, cframe, C(-0.5, 8.45, -1.16), Vector3.new(0.32, 0.32, 0.12), Color3.fromRGB(255, 55, 40), Enum.Material.Neon)
	P(bodyFolder, cframe, C(0.5, 8.45, -1.16), Vector3.new(0.32, 0.32, 0.12), Color3.fromRGB(255, 55, 40), Enum.Material.Neon)

	-- Armor plates copied from baton hits.
	local plateSpots = {
		{ -2.35, 7.15, -1.2, 0, 0, 8 },
		{ 2.35, 7.15, -1.2, 0, 0, -8 },
		{ 0, 5.15, -1.85, 0, 0, 0 },
		{ -2.8, 5.6, 1.35, 0, 0, 10 },
		{ 2.8, 5.6, 1.35, 0, 0, -10 },
		{ 0, 7.7, 1.5, 20, 0, 0 },
	}
	for i = 1, math.min(profile.plates or 0, #plateSpots) do
		local s = plateSpots[i]
		P(bodyFolder, cframe, C(s[1], s[2], s[3]) * Rot(s[4], s[5], s[6]), Vector3.new(2.25, 1.25, 0.55), GREY, Enum.Material.Metal)
		local seam = C(s[1], s[2], s[3]) * Rot(s[4], s[5], s[6]) * C(0, 0, -0.32)
		P(bodyFolder, cframe, seam, Vector3.new(1.8, 0.18, 0.12), ORANGE, Enum.Material.Neon)
	end

	-- White scout sacs copied from your hides.
	local sacSpots = {
		{ -1.6, 5.6, 2.2 }, { 0, 6.6, 2.25 }, { 1.6, 5.6, 2.2 },
		{ -2.6, 4.5, 2.0 }, { 2.6, 4.5, 2.0 }, { 0, 4.7, 2.3 },
	}
	for i = 1, math.min(profile.sacs or 0, #sacSpots) do
		local s = sacSpots[i]
		P(bodyFolder, cframe, C(s[1], s[2], s[3]), Vector3.new(1.55, 1.55, 1.55), WHITE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end

	-- Cyan core copied from coolant bursts.
	if (profile.corePower or 0) > 0 then
		local coreSize = 1.25 + math.min(profile.corePower, 8) * 0.09
		P(bodyFolder, cframe, C(0, 5.1, -1.92), Vector3.new(coreSize, coreSize, 0.35), CYAN, Enum.Material.Neon)
		P(bodyFolder, cframe, C(0, 5.1, -2.12), Vector3.new(coreSize * 0.5, coreSize * 0.5, 0.14), WHITE, Enum.Material.Neon)
	end

	-- Familiar faces copied from worker choices.
	local maskSpots = {
		{ -1.75, 4.75, -1.93 }, { 1.75, 4.75, -1.93 },
		{ -0.95, 6.85, -1.9 }, { 0.95, 6.85, -1.9 },
	}
	for i = 1, math.min(profile.masks or 0, #maskSpots) do
		local s = maskSpots[i]
		P(bodyFolder, cframe, C(s[1], s[2], s[3]), Vector3.new(1.0, 1.0, 0.25), SKIN, Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(s[1], s[2] + 0.42, s[3] - 0.02), Vector3.new(1.05, 0.24, 0.28), Color3.fromRGB(38, 32, 34), Enum.Material.SmoothPlastic)
		P(bodyFolder, cframe, C(s[1] - 0.24, s[2] + 0.1, s[3] - 0.15), Vector3.new(0.2, 0.2, 0.1), Color3.fromRGB(255, 50, 40), Enum.Material.Neon)
		P(bodyFolder, cframe, C(s[1] + 0.24, s[2] + 0.1, s[3] - 0.15), Vector3.new(0.2, 0.2, 0.1), Color3.fromRGB(255, 50, 40), Enum.Material.Neon)
	end

	-- Green vent tubes: a mark left by repeated vent lures.
	if profile.ventWary then
		P(bodyFolder, cframe, C(-2.2, 7.6, 1.35) * Rot(-15, 0, 20), Vector3.new(0.75, 1.9, 0.75), Color3.fromRGB(90, 255, 150), Enum.Material.Neon)
		P(bodyFolder, cframe, C(2.2, 7.6, 1.35) * Rot(-15, 0, -20), Vector3.new(0.75, 1.9, 0.75), Color3.fromRGB(90, 255, 150), Enum.Material.Neon)
	end
end

function Visuals.addFreezeOverlay(bodyFolder, cframe, size, centerY)
	local existing = bodyFolder:FindFirstChild("Freeze")
	if existing then
		existing:Destroy()
	end
	local folder = newFolder(bodyFolder, "Freeze")
	P(folder, cframe, C(0, centerY, 0), size, Color3.fromRGB(160, 230, 255), Enum.Material.Ice, nil, 0.48)
	P(folder, cframe, C(0, centerY + size.Y * 0.42, 0), Vector3.new(size.X * 0.8, 0.14, size.Z * 0.8), CYAN, Enum.Material.Neon, nil, 0.15)
	P(folder, cframe, C(0, centerY - size.Y * 0.42, 0), Vector3.new(size.X * 0.8, 0.14, size.Z * 0.8), CYAN, Enum.Material.Neon, nil, 0.15)
	return folder
end

function Visuals.removeFreeze(bodyFolder)
	local existing = bodyFolder:FindFirstChild("Freeze")
	if existing then
		existing:Destroy()
	end
end

function Visuals.burst(fxParent, position, colors, count, spread, rise)
	spread = spread or 5
	rise = rise or 8
	for i = 1, count do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = Vector3.new(math.random(6, 13) / 10, math.random(6, 13) / 10, math.random(6, 13) / 10)
		p.Color = colors[((i - 1) % #colors) + 1]
		p.Material = (i % 3 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(position + Vector3.new(math.random(-8, 8) / 10, math.random(2, 10) / 10, math.random(-8, 8) / 10)) * Rot(math.random(-90, 90), math.random(-90, 90), 0)
		p.Parent = fxParent
		local angle = (i / count) * math.pi * 2
		local dx = math.cos(angle) * spread * (0.5 + math.random() / 2)
		local dz = math.sin(angle) * spread * (0.5 + math.random() / 2)
		local target = p.CFrame + Vector3.new(dx, rise * (0.5 + math.random() / 2), dz)
		TweenService:Create(p, TweenInfo.new(0.45 + math.random() * 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = target * Rot(math.random(-180, 180), math.random(-180, 180), 0),
			Transparency = 1,
			Size = p.Size * 0.2,
		}):Play()
		Debris:AddItem(p, 0.85)
	end
end

function Visuals.steamPuff(fxParent, position)
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(235, 240, 245)
		p.Transparency = 0.45
		p.Size = Vector3.new(1.2 + math.random() * 0.8, 1.2 + math.random() * 0.8, 1.2 + math.random() * 0.8)
		p.CFrame = CFrame.new(position + Vector3.new(math.random(-14, 14) / 10, 0.5 + math.random(), math.random(-14, 14) / 10))
		p.Parent = fxParent
		TweenService:Create(p, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = p.CFrame + Vector3.new(math.random(-8, 8) / 10, 5 + math.random() * 2, math.random(-8, 8) / 10),
			Transparency = 1,
			Size = p.Size * 2.2,
		}):Play()
		Debris:AddItem(p, 1.1)
	end
end

function Visuals.swingEffect(fxParent, originCFrame)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(170, 225, 255)
	p.Size = Vector3.new(0.35, 0.35, 5)
	p.CFrame = originCFrame * C(0.9, -0.4, -3.0) * Rot(0, 22, 0)
	p.Transparency = 0.15
	p.Parent = fxParent
	TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = originCFrame * C(-0.9, -0.2, -3.0) * Rot(0, -30, 0),
		Transparency = 1,
	}):Play()
	Debris:AddItem(p, 0.25)
end

function Visuals.coolantEffect(fxParent, originCFrame, range)
	local look = originCFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude < 0.01 then
		look = Vector3.new(0, 0, -1)
	else
		look = look.Unit
	end
	local right = Vector3.new(-look.Z, 0, look.X)
	for i = 1, 7 do
		local dist = 3 + (i - 1) * ((range - 4) / 6)
		local lateral = math.random(-10, 10) / 10 * (dist * 0.28)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = Vector3.new(0.45, 0.45, 0.45) * (0.7 + math.random() * 0.6)
		p.Material = (i % 2 == 0) and Enum.Material.Neon or Enum.Material.Ice
		p.Color = Color3.fromRGB(140, 225, 255)
		p.Transparency = 0.12
		local startPos = originCFrame.Position + look * 1.5 + right * lateral + Vector3.new(0, -0.4, 0)
		p.CFrame = CFrame.new(startPos) * Rot(math.random(-90, 90), math.random(-90, 90), 0)
		p.Parent = fxParent
		local endPos = originCFrame.Position + look * dist + right * lateral + Vector3.new(0, 0.1, 0)
		TweenService:Create(p, TweenInfo.new(0.28 + i * 0.02, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(endPos) * Rot(math.random(-180, 180), math.random(-180, 180), 0),
			Transparency = 1,
			Size = p.Size * 0.35,
		}):Play()
		Debris:AddItem(p, 0.55)
	end
end

function Visuals.ringTelegraph(fxParent, center, radius, color, duration)
	local parts = {}
	local count = 28
	for i = 1, count do
		local a = (i / count) * math.pi * 2
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = 0.25
		p.Size = Vector3.new(math.max(1.4, radius * 0.16), 0.18, math.max(1.0, radius * 0.09))
		p.CFrame = CFrame.new(center.X + math.cos(a) * radius, 0.14, center.Z + math.sin(a) * radius) * CFrame.Angles(0, -a, 0)
		p.Parent = fxParent
		parts[#parts + 1] = p
	end
	-- Inner warning spokes.
	for i = 0, 3 do
		local a = (i / 4) * math.pi * 2
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = 0.55
		p.Size = Vector3.new(0.35, 0.12, radius * 1.6)
		p.CFrame = CFrame.new(center.X + math.cos(a) * radius * 0.5, 0.12, center.Z + math.sin(a) * radius * 0.5) * CFrame.Angles(0, -a + math.pi / 2, 0)
		p.Parent = fxParent
		parts[#parts + 1] = p
	end
	for _, p in ipairs(parts) do
		TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Transparency = 0.05 }):Play()
	end
	return parts
end

function Visuals.lineTelegraph(fxParent, startPos, direction, distance, color, duration)
	local parts = {}
	local count = 12
	for i = 1, count do
		local dist = (i / count) * distance
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = 0.28
		p.Size = Vector3.new(4.2, 0.16, distance / count * 0.8)
		p.CFrame = CFrame.lookAt(Vector3.new(startPos.X + direction.X * dist, 0.14, startPos.Z + direction.Z * dist), Vector3.new(startPos.X + direction.X * (dist + 1), 0.14, startPos.Z + direction.Z * (dist + 1)))
		p.Parent = fxParent
		parts[#parts + 1] = p
	end
	for _, p in ipairs(parts) do
		TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Transparency = 0.05 }):Play()
	end
	return parts
end

function Visuals.destroyParts(parts)
	if not parts then
		return
	end
	for _, p in ipairs(parts) do
		if p and p.Parent then
			p:Destroy()
		end
	end
end

return Visuals
