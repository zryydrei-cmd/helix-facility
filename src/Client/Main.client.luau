-- HELIX FACILITY // client.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateEvent = remotes:WaitForChild("State")
local ToastEvent = remotes:WaitForChild("Toast")
local PromptEvent = remotes:WaitForChild("Prompt")
local ChannelEvent = remotes:WaitForChild("Channel")
local CardEvent = remotes:WaitForChild("Card")
local PhaseEvent = remotes:WaitForChild("Phase")
local ToolUseEvent = remotes:WaitForChild("ToolUse")
local InteractEvent = remotes:WaitForChild("Interact")
local LockerEvent = remotes:WaitForChild("Locker")
local StartRoundEvent = remotes:WaitForChild("StartRound")
local ReadyCardEvent = remotes:WaitForChild("ReadyCard")

-- Shared
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Text = require(Shared:WaitForChild("Text"))

-- UI root
local gui = Instance.new("ScreenGui")
gui.Name = "HelixUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local function makeLabel(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Code
	l.TextColor3 = Color3.fromRGB(240,240,235)
	l.TextScaled = true
	for k,v in pairs(props or {}) do l[k] = v end
	l.Parent = parent
	return l
end

-- Toast container
local toastFrame = Instance.new("Frame")
toastFrame.Name = "Toasts"
toastFrame.BackgroundTransparency = 1
toastFrame.Size = UDim2.new(1,0,0.12,0)
toastFrame.Position = UDim2.new(0,0,0.02,0)
toastFrame.Parent = gui

local function showToast(text, kind, duration)
	local color = Color3.fromRGB(240,240,235)
	if kind == "good" then color = Color3.fromRGB(120,255,160)
	elseif kind == "warn" then color = Color3.fromRGB(255,200,80)
	elseif kind == "bad" then color = Color3.fromRGB(255,90,70) end
	local t = makeLabel(toastFrame, { Text = text, TextColor3 = color, Size = UDim2.new(0.9,0,1,0), Position = UDim2.new(0.05,0,0,0) })
	task.delay(duration or 3, function() if t.Parent then t:Destroy() end end)
end

-- HUD top: timer, objective, hp
local hudTop = Instance.new("Frame")
hudTop.Name = "HudTop"
hudTop.BackgroundTransparency = 1
hudTop.Size = UDim2.new(1,0,0.08,0)
hudTop.Position = UDim2.new(0,0,0.01,0)
hudTop.Parent = gui

local timerLabel = makeLabel(hudTop, { Text = "", Size = UDim2.new(0.3,0,1,0), Position = UDim2.new(0.35,0,0,0) })
local hpLabel = makeLabel(hudTop, { Text = "", Size = UDim2.new(0.2,0,1,0), Position = UDim2.new(0.02,0,0,0), TextXAlignment = Enum.TextXAlignment.Left })
local objectiveLabel = makeLabel(hudTop, { Text = "", Size = UDim2.new(0.4,0,1,0), Position = UDim2.new(0.6,0,0,0), TextXAlignment = Enum.TextXAlignment.Right })

-- Prompt (bottom center)
local promptLabel = makeLabel(gui, { Text = "", Size = UDim2.new(0.6,0,0.05,0), Position = UDim2.new(0.2,0,0.88,0), TextColor3 = Color3.fromRGB(255,230,120) })

-- Hidden banner
local hiddenBanner = makeLabel(gui, { Text = Text.ui.hiddenBanner, Size = UDim2.new(0.5,0,0.06,0), Position = UDim2.new(0.25,0,0.15,0), TextColor3 = Color3.fromRGB(120,255,160), Visible = false })

-- Channel bar
local channelFrame = Instance.new("Frame")
channelFrame.Name = "Channel"
channelFrame.BackgroundColor3 = Color3.fromRGB(20,24,30)
channelFrame.BorderSizePixel = 0
channelFrame.Size = UDim2.new(0.4,0,0.04,0)
channelFrame.Position = UDim2.new(0.3,0,0.82,0)
channelFrame.Visible = false
channelFrame.Parent = gui
local channelBar = Instance.new("Frame")
channelBar.BackgroundColor3 = Color3.fromRGB(90,255,140)
channelBar.BorderSizePixel = 0
channelBar.Size = UDim2.new(0,0,1,0)
channelBar.Parent = channelFrame
local channelText = makeLabel(channelFrame, { Text = "", Size = UDim2.new(1,0,1,0) })

-- Boss bar
local bossFrame = Instance.new("Frame")
bossFrame.Name = "Boss"
bossFrame.BackgroundTransparency = 0.3
bossFrame.BackgroundColor3 = Color3.fromRGB(10,12,16)
bossFrame.BorderSizePixel = 0
bossFrame.Size = UDim2.new(0.6,0,0.06,0)
bossFrame.Position = UDim2.new(0.2,0,0.94,0)
bossFrame.Visible = false
bossFrame.Parent = gui
local bossBar = Instance.new("Frame")
bossBar.BackgroundColor3 = Color3.fromRGB(212,36,40)
bossBar.BorderSizePixel = 0
bossBar.Size = UDim2.new(1,0,1,0)
bossBar.Parent = bossFrame
local bossLabel = makeLabel(bossFrame, { Text = "", Size = UDim2.new(1,0,1,0), TextColor3 = Color3.fromRGB(255,255,255) })

-- Tools (bottom)
local toolsFrame = Instance.new("Frame")
toolsFrame.Name = "Tools"
toolsFrame.BackgroundTransparency = 0.4
toolsFrame.BackgroundColor3 = Color3.fromRGB(10,12,16)
toolsFrame.BorderSizePixel = 0
toolsFrame.Size = UDim2.new(0.5,0,0.09,0)
toolsFrame.Position = UDim2.new(0.25,0,0.9,0)
toolsFrame.Parent = gui
local toolButtons = {}
local toolDefs = {
	{ key = "1", name = "baton", label = Text.ui.toolBaton, hint = Text.ui.toolBatonHint },
	{ key = "2", name = "coolant", label = Text.ui.toolCoolant, hint = Text.ui.toolCoolantHint },
	{ key = "3", name = "vent", label = Text.ui.toolVent, hint = Text.ui.toolVentHint },
	{ key = "4", name = "interact", label = Text.ui.toolInteract, hint = Text.ui.toolInteractHint },
}
for i, td in ipairs(toolDefs) do
	local btn = Instance.new("TextButton")
	btn.Name = td.name
	btn.BackgroundTransparency = 0.2
	btn.BackgroundColor3 = Color3.fromRGB(30,34,40)
	btn.BorderSizePixel = 0
	btn.Size = UDim2.new(0.24,0,0.9,0)
	btn.Position = UDim2.new((i-1)*0.25,0,0.05,0)
	btn.Font = Enum.Font.Code
	btn.Text = td.key .. " " .. td.label
	btn.TextColor3 = Color3.fromRGB(240,240,235)
	btn.TextScaled = true
	btn.Parent = toolsFrame
	btn.MouseButton1Click:Connect(function()
		useTool(td.name)
	end)
	toolButtons[td.name] = btn
end

-- Adaptations panel
local adaptFrame = Instance.new("Frame")
adaptFrame.Name = "Adaptations"
adaptFrame.BackgroundTransparency = 0.4
adaptFrame.BackgroundColor3 = Color3.fromRGB(10,12,16)
adaptFrame.BorderSizePixel = 0
adaptFrame.Size = UDim2.new(0.22,0,0.25,0)
adaptFrame.Position = UDim2.new(0.77,0,0.12,0)
adaptFrame.Parent = gui
local adaptTitle = makeLabel(adaptFrame, { Text = Text.ui.adaptationsTitle, Size = UDim2.new(1,0,0.18,0), Position = UDim2.new(0,0,0,0) })
local adaptBody = makeLabel(adaptFrame, { Text = Text.ui.noAdaptations, Size = UDim2.new(1,-8,0.82,0), Position = UDim2.new(0,4,0.18,0), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true })

-- Card screen
local cardFrame = Instance.new("Frame")
cardFrame.Name = "Card"
cardFrame.BackgroundColor3 = Color3.fromRGB(8,10,14)
cardFrame.BackgroundTransparency = 0.05
cardFrame.BorderSizePixel = 0
cardFrame.Size = UDim2.new(0.7,0,0.8,0)
cardFrame.Position = UDim2.new(0.15,0,0.1,0)
cardFrame.Visible = false
cardFrame.Parent = gui
local cardTitle = makeLabel(cardFrame, { Text = Text.ui.cardHeading, Size = UDim2.new(1,0,0.1,0), Position = UDim2.new(0,0,0,0) })
local cardBody = makeLabel(cardFrame, { Text = "", Size = UDim2.new(1,-20,0.75,0), Position = UDim2.new(0,10,0.1,0), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true })
local cardClose = Instance.new("TextButton")
cardClose.Name = "Close"
cardClose.BackgroundColor3 = Color3.fromRGB(30,34,40)
cardClose.BorderSizePixel = 0
cardClose.Size = UDim2.new(0.3,0,0.08,0)
cardClose.Position = UDim2.new(0.35,0,0.88,0)
cardClose.Font = Enum.Font.Code
cardClose.Text = Text.ui.cardClose
cardClose.TextColor3 = Color3.fromRGB(240,240,235)
cardClose.TextScaled = true
cardClose.Parent = cardFrame

-- Lobby screen
local lobbyFrame = Instance.new("Frame")
lobbyFrame.Name = "Lobby"
lobbyFrame.BackgroundColor3 = Color3.fromRGB(8,10,14)
lobbyFrame.Size = UDim2.new(1,0,1,0)
lobbyFrame.Position = UDim2.new(0,0,0,0)
lobbyFrame.Parent = gui
local lobbyTitle = makeLabel(lobbyFrame, { Text = Text.ui.lobbyTitle, Size = UDim2.new(1,0,0.12,0), Position = UDim2.new(0,0,0.1,0), TextColor3 = Color3.fromRGB(212,36,40) })
local lobbySub = makeLabel(lobbyFrame, { Text = Text.ui.lobbySubtitle, Size = UDim2.new(1,0,0.05,0), Position = UDim2.new(0,0,0.22,0) })
local lobbyPitch = makeLabel(lobbyFrame, { Text = Text.ui.lobbyPitch, Size = UDim2.new(0.8,0,0.06,0), Position = UDim2.new(0.1,0,0.3,0) })
local lobbyPlayers = makeLabel(lobbyFrame, { Text = "", Size = UDim2.new(0.8,0,0.05,0), Position = UDim2.new(0.1,0,0.4,0) })
local lobbyHint = makeLabel(lobbyFrame, { Text = Text.ui.lobbyControls, Size = UDim2.new(0.8,0,0.05,0), Position = UDim2.new(0.1,0,0.78,0) })
local startBtn = Instance.new("TextButton")
startBtn.Name = "Start"
startBtn.BackgroundColor3 = Color3.fromRGB(30,34,40)
startBtn.BorderSizePixel = 0
startBtn.Size = UDim2.new(0.3,0,0.08,0)
startBtn.Position = UDim2.new(0.35,0,0.62,0)
startBtn.Font = Enum.Font.Code
startBtn.Text = Text.ui.lobbyReady
startBtn.TextColor3 = Color3.fromRGB(240,240,235)
startBtn.TextScaled = true
startBtn.Parent = lobbyFrame

local teamSize = 2
local teamLabel = makeLabel(lobbyFrame, { Text = Text.fmt(Text.ui.lobbyTeamLabel, {}), Size = UDim2.new(0.6,0,0.05,0), Position = UDim2.new(0.2,0,0.5,0) })
-- team size picker (simple: buttons 1-4)
local teamPicker = Instance.new("Frame")
teamPicker.BackgroundTransparency = 1
teamPicker.Size = UDim2.new(0.6,0,0.08,0)
teamPicker.Position = UDim2.new(0.2,0,0.55,0)
teamPicker.Parent = lobbyFrame
for n = 1, 4 do
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Color3.fromRGB(30,34,40)
	b.BorderSizePixel = 0
	b.Size = UDim2.new(0.22,0,0.9,0)
	b.Position = UDim2.new((n-1)*0.25,0,0.05,0)
	b.Font = Enum.Font.Code
	b.Text = tostring(n)
	b.TextColor3 = Color3.fromRGB(240,240,235)
	b.TextScaled = true
	b.Parent = teamPicker
	b.MouseButton1Click:Connect(function()
		teamSize = n
		for _, c in ipairs(teamPicker:GetChildren()) do
			if c:IsA("TextButton") then c.BackgroundColor3 = Color3.fromRGB(30,34,40) end
		end
		b.BackgroundColor3 = Color3.fromRGB(90,255,140)
	end)
end

-- State
local state = {}
local phase = "lobby"
local channelActive = false

function useTool(name)
	if phase ~= "active" and phase ~= "boss" and phase ~= "core" then return end
	if name == "interact" then
		-- if hidden, leave locker
		if state.hidden then
			LockerEvent:FireServer({})
			return
		end
	end
	ToolUseEvent:FireServer({ tool = name })
end

-- Input
UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.One then useTool("baton")
	elseif input.KeyCode == Enum.KeyCode.Two then useTool("coolant")
	elseif input.KeyCode == Enum.KeyCode.Three then useTool("vent")
	elseif input.KeyCode == Enum.KeyCode.Four then useTool("interact")
	elseif input.KeyCode == Enum.KeyCode.E then
		-- interact prompt
		useTool("interact")
	end
end)

startBtn.MouseButton1Click:Connect(function()
	StartRoundEvent:FireServer({ teamSize = teamSize })
end)

cardClose.MouseButton1Click:Connect(function()
	cardFrame.Visible = false
	ReadyCardEvent:FireServer({})
end)

-- Remote handlers
StateEvent.OnClientEvent:Connect(function(s)
	state = s or {}
	-- hp
	hpLabel.Text = Text.fmt(Text.ui.hpLine, { hp = state.hp or 0 })
	-- timer
	if state.timer then
		timerLabel.Text = Text.fmt(Text.ui.timerLabel, { time = string.format("%d:%02d", math.floor(state.timer/60), math.floor(state.timer%60)) })
	end
	-- objective
	local done = state.sealed or 0
	if state.phase == "active" then
		objectiveLabel.Text = Text.fmt(Text.ui.objectiveSeal, { done = done })
	elseif state.phase == "boss" then
		objectiveLabel.Text = Text.ui.objectiveBoss
	elseif state.phase == "core" then
		objectiveLabel.Text = Text.ui.objectiveCore
	end
	-- adaptations
	local adapts = state.adaptations or {}
	if #adapts == 0 then
		adaptBody.Text = Text.ui.noAdaptations
	else
		local lines = {}
		for _, a in ipairs(adapts) do
			table.insert(lines, a.name .. " - " .. a.tell)
		end
		adaptBody.Text = table.concat(lines, "\n")
	end
	-- hidden
	hiddenBanner.Visible = state.hidden == true
	-- boss bar
	if state.boss and state.boss.active then
		bossFrame.Visible = true
		local pct = (state.boss.hp or 0) / (state.boss.maxHp or 1)
		bossBar.Size = UDim2.new(math.clamp(pct,0,1),0,1,0)
		bossLabel.Text = Text.fmt(Text.ui.bossHp, { hp = state.boss.hp, max = state.boss.maxHp }) .. "  " .. (state.boss.frozen and Text.ui.bossFrozen or "")
	else
		bossFrame.Visible = false
	end
	-- phase
	phase = state.phase or phase
	if phase == "lobby" then
		lobbyFrame.Visible = true
		hudTop.Visible = false
		toolsFrame.Visible = false
		adaptFrame.Visible = false
	else
		lobbyFrame.Visible = false
		hudTop.Visible = true
		toolsFrame.Visible = true
		adaptFrame.Visible = true
	end
	-- coolant charge display on button
	local cb = toolButtons.coolant
	if cb then
		if (state.coolantCharges or 0) <= 0 then
			cb.Text = "2 " .. Text.ui.toolCoolant .. " " .. Text.ui.coolantEmpty
		else
			cb.Text = "2 " .. Text.ui.toolCoolant .. " " .. Text.fmt(Text.ui.coolantCharges, { charges = state.coolantCharges })
		end
	end
end)

ToastEvent.OnClientEvent:Connect(function(data)
	if type(data) == "table" then
		showToast(data.text or "", data.kind, data.duration)
	elseif type(data) == "string" then
		showToast(data, "info", 3)
	end
end)

PromptEvent.OnClientEvent:Connect(function(text)
	promptLabel.Text = text or ""
end)

ChannelEvent.OnClientEvent:Connect(function(data)
	if not data then
		channelFrame.Visible = false
		channelActive = false
		return
	end
	channelFrame.Visible = true
	channelActive = true
	channelBar.Size = UDim2.new(math.clamp(data.progress or 0,0,1),0,1,0)
	channelText.Text = data.kind == "save" and Text.ui.channelSave:gsub("{name}", data.target or "") or
		data.kind == "seal" and Text.ui.channelSeal:gsub("{name}", data.target or "") or
		data.kind == "core" and Text.ui.channelCore or ""
end)

CardEvent.OnClientEvent:Connect(function(card)
	cardFrame.Visible = true
	local lines = {}
	table.insert(lines, card.title or "")
	table.insert(lines, card.summary or "")
	table.insert(lines, card.bossLine or "")
	table.insert(lines, card.resultLine or "")
	table.insert(lines, card.learnedLine or "")
	table.insert(lines, card.tellLine or "")
	table.insert(lines, card.counterLine or "")
	table.insert(lines, card.strainCounterLine or "")
	table.insert(lines, card.shareLine or "")
	cardBody.Text = table.concat(lines, "\n")
end)

PhaseEvent.OnClientEvent:Connect(function(p)
	phase = p
end)

-- Lobby player count update (state not sent in lobby; poll via text)
task.spawn(function()
	while true do
		task.wait(1)
		if phase == "lobby" then
			lobbyPlayers.Text = Text.fmt(Text.ui.lobbyPlayers, { n = #Players:GetPlayers() })
		end
	end
end)

print("HELIX FACILITY client ready")
