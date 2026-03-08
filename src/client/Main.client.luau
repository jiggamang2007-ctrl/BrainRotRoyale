-- BrainRot Royale - Main Client Script
-- Handles UI, input, and client-side game display

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TroopData = require(ReplicatedStorage:WaitForChild("TroopData"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera

-- Wait for server to create remotes folder, then get all remotes
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes", 30)

local function getRemote(name)
	if remotesFolder then
		return remotesFolder:WaitForChild(name, 5)
	end
	return nil
end

-- Game state
local gameState = {
	inMatch = false,
	playerNum = nil,
	elixir = 5,
	hand = {},
	nextCard = nil,
	selectedCard = nil,
	selectedIndex = nil,
	crowns = {0, 0},
	timeRemaining = 180,
	overtime = false,
}

-- ===================== UI CREATION =====================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "BrainRotRoyaleUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Main Menu
local menuFrame = Instance.new("Frame")
menuFrame.Name = "Menu"
menuFrame.Size = UDim2.new(1, 0, 1, 0)
menuFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
menuFrame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0.8, 0, 0.15, 0)
title.Position = UDim2.new(0.1, 0, 0.1, 0)
title.BackgroundTransparency = 1
title.Text = "BRAINROT ROYALE"
title.TextColor3 = Color3.fromRGB(255, 215, 0)
title.TextScaled = true
title.Font = Enum.Font.GothamBlack
title.Parent = menuFrame

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0.6, 0, 0.06, 0)
subtitle.Position = UDim2.new(0.2, 0, 0.26, 0)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Deploy your brainrot army and destroy enemy towers!"
subtitle.TextColor3 = Color3.fromRGB(200, 200, 200)
subtitle.TextScaled = true
subtitle.Font = Enum.Font.Gotham
subtitle.Parent = menuFrame

local playButton = Instance.new("TextButton")
playButton.Name = "PlayButton"
playButton.Size = UDim2.new(0.3, 0, 0.08, 0)
playButton.Position = UDim2.new(0.35, 0, 0.4, 0)
playButton.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
playButton.Text = "FIND MATCH"
playButton.TextColor3 = Color3.new(1, 1, 1)
playButton.TextScaled = true
playButton.Font = Enum.Font.GothamBold
playButton.Parent = menuFrame

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = playButton

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.Size = UDim2.new(0.6, 0, 0.05, 0)
statusLabel.Position = UDim2.new(0.2, 0, 0.5, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = ""
statusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
statusLabel.TextScaled = true
statusLabel.Font = Enum.Font.Gotham
statusLabel.Parent = menuFrame

-- Show connection status
if not remotesFolder then
	statusLabel.Text = "ERROR: Server not responding. Restart the test."
	statusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
end

-- Troop info panel on menu
local troopInfoFrame = Instance.new("ScrollingFrame")
troopInfoFrame.Name = "TroopInfo"
troopInfoFrame.Size = UDim2.new(0.8, 0, 0.35, 0)
troopInfoFrame.Position = UDim2.new(0.1, 0, 0.58, 0)
troopInfoFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
troopInfoFrame.ScrollBarThickness = 6
troopInfoFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
troopInfoFrame.Parent = menuFrame

local infoCorner = Instance.new("UICorner")
infoCorner.CornerRadius = UDim.new(0, 8)
infoCorner.Parent = troopInfoFrame

local infoLayout = Instance.new("UIGridLayout")
infoLayout.CellSize = UDim2.new(0, 150, 0, 100)
infoLayout.CellPadding = UDim2.new(0, 8, 0, 8)
infoLayout.SortOrder = Enum.SortOrder.Name
infoLayout.Parent = troopInfoFrame

local infoPadding = Instance.new("UIPadding")
infoPadding.PaddingTop = UDim.new(0, 8)
infoPadding.PaddingBottom = UDim.new(0, 8)
infoPadding.PaddingLeft = UDim.new(0, 8)
infoPadding.PaddingRight = UDim.new(0, 8)
infoPadding.Parent = troopInfoFrame

-- Populate troop cards in menu
for troopId, data in pairs(TroopData) do
	if type(data) ~= "table" or not data.name then continue end

	local card = Instance.new("Frame")
	card.Name = troopId
	card.BackgroundColor3 = data.color:Lerp(Color3.new(0, 0, 0), 0.5)
	card.Parent = troopInfoFrame

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 6)
	cardCorner.Parent = card

	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(1, 0, 0.3, 0)
	nameL.BackgroundTransparency = 1
	nameL.Text = data.name
	nameL.TextColor3 = Color3.new(1, 1, 1)
	nameL.TextScaled = true
	nameL.Font = Enum.Font.GothamBold
	nameL.Parent = card

	local statsL = Instance.new("TextLabel")
	statsL.Size = UDim2.new(1, 0, 0.5, 0)
	statsL.Position = UDim2.new(0, 0, 0.3, 0)
	statsL.BackgroundTransparency = 1
	statsL.Text = string.format("Cost: %d | HP: %d\nDMG: %d | SPD: %d", data.cost, data.hp, data.damage, data.moveSpeed)
	statsL.TextColor3 = Color3.fromRGB(200, 200, 200)
	statsL.TextScaled = true
	statsL.Font = Enum.Font.Gotham
	statsL.Parent = card

	local costBadge = Instance.new("TextLabel")
	costBadge.Size = UDim2.new(0.25, 0, 0.2, 0)
	costBadge.Position = UDim2.new(0.73, 0, 0.78, 0)
	costBadge.BackgroundColor3 = Color3.fromRGB(180, 50, 220)
	costBadge.Text = tostring(data.cost)
	costBadge.TextColor3 = Color3.new(1, 1, 1)
	costBadge.TextScaled = true
	costBadge.Font = Enum.Font.GothamBold
	costBadge.Parent = card

	local costCorner2 = Instance.new("UICorner")
	costCorner2.CornerRadius = UDim.new(0.5, 0)
	costCorner2.Parent = costBadge
end

-- Update canvas size for scroll
task.defer(function()
	local contentSize = infoLayout.AbsoluteContentSize
	troopInfoFrame.CanvasSize = UDim2.new(0, 0, 0, contentSize.Y + 20)
end)

-- ===================== HUD (in-match) =====================

local hudFrame = Instance.new("Frame")
hudFrame.Name = "HUD"
hudFrame.Size = UDim2.new(1, 0, 1, 0)
hudFrame.BackgroundTransparency = 1
hudFrame.Visible = false
hudFrame.Parent = screenGui

-- Timer display
local timerLabel = Instance.new("TextLabel")
timerLabel.Name = "Timer"
timerLabel.Size = UDim2.new(0.15, 0, 0.06, 0)
timerLabel.Position = UDim2.new(0.425, 0, 0.01, 0)
timerLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
timerLabel.BackgroundTransparency = 0.5
timerLabel.Text = "3:00"
timerLabel.TextColor3 = Color3.new(1, 1, 1)
timerLabel.TextScaled = true
timerLabel.Font = Enum.Font.GothamBold
timerLabel.Parent = hudFrame

local timerCorner = Instance.new("UICorner")
timerCorner.CornerRadius = UDim.new(0, 8)
timerCorner.Parent = timerLabel

-- Crown display
local crownFrame = Instance.new("Frame")
crownFrame.Name = "Crowns"
crownFrame.Size = UDim2.new(0.3, 0, 0.05, 0)
crownFrame.Position = UDim2.new(0.35, 0, 0.075, 0)
crownFrame.BackgroundTransparency = 1
crownFrame.Parent = hudFrame

local p1Crowns = Instance.new("TextLabel")
p1Crowns.Name = "P1Crowns"
p1Crowns.Size = UDim2.new(0.4, 0, 1, 0)
p1Crowns.BackgroundTransparency = 1
p1Crowns.Text = "[BLUE] 0"
p1Crowns.TextColor3 = Color3.fromRGB(80, 150, 255)
p1Crowns.TextScaled = true
p1Crowns.Font = Enum.Font.GothamBold
p1Crowns.Parent = crownFrame

local vsLabel = Instance.new("TextLabel")
vsLabel.Size = UDim2.new(0.2, 0, 1, 0)
vsLabel.Position = UDim2.new(0.4, 0, 0, 0)
vsLabel.BackgroundTransparency = 1
vsLabel.Text = "VS"
vsLabel.TextColor3 = Color3.new(1, 1, 1)
vsLabel.TextScaled = true
vsLabel.Font = Enum.Font.GothamBlack
vsLabel.Parent = crownFrame

local p2Crowns = Instance.new("TextLabel")
p2Crowns.Name = "P2Crowns"
p2Crowns.Size = UDim2.new(0.4, 0, 1, 0)
p2Crowns.Position = UDim2.new(0.6, 0, 0, 0)
p2Crowns.BackgroundTransparency = 1
p2Crowns.Text = "0 [RED]"
p2Crowns.TextColor3 = Color3.fromRGB(255, 80, 80)
p2Crowns.TextScaled = true
p2Crowns.Font = Enum.Font.GothamBold
p2Crowns.Parent = crownFrame

-- Elixir bar
local elixirFrame = Instance.new("Frame")
elixirFrame.Name = "ElixirBar"
elixirFrame.Size = UDim2.new(0.5, 0, 0.04, 0)
elixirFrame.Position = UDim2.new(0.25, 0, 0.88, 0)
elixirFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
elixirFrame.Parent = hudFrame

local elixirCorner = Instance.new("UICorner")
elixirCorner.CornerRadius = UDim.new(0, 6)
elixirCorner.Parent = elixirFrame

local elixirFill = Instance.new("Frame")
elixirFill.Name = "Fill"
elixirFill.Size = UDim2.new(0.5, 0, 1, 0)
elixirFill.BackgroundColor3 = Color3.fromRGB(180, 50, 220)
elixirFill.Parent = elixirFrame

local elixirFillCorner = Instance.new("UICorner")
elixirFillCorner.CornerRadius = UDim.new(0, 6)
elixirFillCorner.Parent = elixirFill

local elixirText = Instance.new("TextLabel")
elixirText.Name = "ElixirText"
elixirText.Size = UDim2.new(1, 0, 1, 0)
elixirText.BackgroundTransparency = 1
elixirText.Text = "5 / 10"
elixirText.TextColor3 = Color3.new(1, 1, 1)
elixirText.TextScaled = true
elixirText.Font = Enum.Font.GothamBold
elixirText.ZIndex = 3
elixirText.Parent = elixirFrame

-- Card hand (bottom of screen)
local cardFrame = Instance.new("Frame")
cardFrame.Name = "CardHand"
cardFrame.Size = UDim2.new(0.5, 0, 0.12, 0)
cardFrame.Position = UDim2.new(0.19, 0, 0.92, 0)
cardFrame.BackgroundTransparency = 1
cardFrame.Parent = hudFrame

local cardLayout = Instance.new("UIListLayout")
cardLayout.FillDirection = Enum.FillDirection.Horizontal
cardLayout.Padding = UDim.new(0, 8)
cardLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
cardLayout.Parent = cardFrame

-- Next card indicator
local nextCardFrame = Instance.new("Frame")
nextCardFrame.Name = "NextCard"
nextCardFrame.Size = UDim2.new(0.07, 0, 0.1, 0)
nextCardFrame.Position = UDim2.new(0.72, 0, 0.93, 0)
nextCardFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
nextCardFrame.Parent = hudFrame

local nextCorner2 = Instance.new("UICorner")
nextCorner2.CornerRadius = UDim.new(0, 6)
nextCorner2.Parent = nextCardFrame

local nextLabel = Instance.new("TextLabel")
nextLabel.Name = "NextLabel"
nextLabel.Size = UDim2.new(1, 0, 0.3, 0)
nextLabel.BackgroundTransparency = 1
nextLabel.Text = "NEXT"
nextLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
nextLabel.TextScaled = true
nextLabel.Font = Enum.Font.GothamBold
nextLabel.Parent = nextCardFrame

local nextCardName = Instance.new("TextLabel")
nextCardName.Name = "CardName"
nextCardName.Size = UDim2.new(1, 0, 0.7, 0)
nextCardName.Position = UDim2.new(0, 0, 0.3, 0)
nextCardName.BackgroundTransparency = 1
nextCardName.Text = "?"
nextCardName.TextColor3 = Color3.new(1, 1, 1)
nextCardName.TextScaled = true
nextCardName.Font = Enum.Font.GothamBold
nextCardName.Parent = nextCardFrame

-- Deploy preview (shown when card is selected)
local deployPreview = Instance.new("Part")
deployPreview.Name = "DeployPreview"
deployPreview.Size = Vector3.new(5, 0.2, 5)
deployPreview.Color = Color3.fromRGB(0, 255, 0)
deployPreview.Material = Enum.Material.Neon
deployPreview.Transparency = 0.5
deployPreview.Anchored = true
deployPreview.CanCollide = false
deployPreview.Parent = nil -- hidden initially

-- ===================== UI FUNCTIONS =====================

local function createCardButton(troopId, index)
	local data = TroopData[troopId]
	if not data then return end

	local btn = Instance.new("TextButton")
	btn.Name = "Card_" .. index
	btn.Size = UDim2.new(0, 100, 1, 0)
	btn.BackgroundColor3 = data.color:Lerp(Color3.new(0, 0, 0), 0.3)
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = cardFrame

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(1, -4, 0.45, 0)
	nameL.Position = UDim2.new(0, 2, 0.05, 0)
	nameL.BackgroundTransparency = 1
	nameL.Text = data.name
	nameL.TextColor3 = Color3.new(1, 1, 1)
	nameL.TextScaled = true
	nameL.Font = Enum.Font.GothamBold
	nameL.TextWrapped = true
	nameL.Parent = btn

	local costL = Instance.new("TextLabel")
	costL.Name = "Cost"
	costL.Size = UDim2.new(0.35, 0, 0.3, 0)
	costL.Position = UDim2.new(0.325, 0, 0.55, 0)
	costL.BackgroundColor3 = Color3.fromRGB(180, 50, 220)
	costL.Text = tostring(data.cost)
	costL.TextColor3 = Color3.new(1, 1, 1)
	costL.TextScaled = true
	costL.Font = Enum.Font.GothamBold
	costL.Parent = btn

	local costCornerBtn = Instance.new("UICorner")
	costCornerBtn.CornerRadius = UDim.new(0.5, 0)
	costCornerBtn.Parent = costL

	-- Selection highlight
	local highlight = Instance.new("UIStroke")
	highlight.Name = "SelectHighlight"
	highlight.Color = Color3.fromRGB(255, 255, 0)
	highlight.Thickness = 3
	highlight.Transparency = 1
	highlight.Parent = btn

	btn.MouseButton1Click:Connect(function()
		if gameState.selectedIndex == index then
			gameState.selectedCard = nil
			gameState.selectedIndex = nil
			highlight.Transparency = 1
			deployPreview.Parent = nil
		else
			for _, child in ipairs(cardFrame:GetChildren()) do
				if child:IsA("TextButton") then
					local hl = child:FindFirstChild("SelectHighlight")
					if hl then hl.Transparency = 1 end
				end
			end

			if gameState.elixir >= data.cost then
				gameState.selectedCard = troopId
				gameState.selectedIndex = index
				highlight.Transparency = 0
				deployPreview.Color = gameState.playerNum == 1 and Color3.fromRGB(80, 150, 255) or Color3.fromRGB(255, 80, 80)
				deployPreview.Parent = workspace
			end
		end
	end)

	return btn
end

local function updateHand()
	for _, child in ipairs(cardFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	gameState.selectedCard = nil
	gameState.selectedIndex = nil
	deployPreview.Parent = nil

	for i, troopId in ipairs(gameState.hand) do
		createCardButton(troopId, i)
	end

	if gameState.nextCard then
		local data = TroopData[gameState.nextCard]
		if data then
			nextCardName.Text = data.name
			nextCardFrame.BackgroundColor3 = data.color:Lerp(Color3.new(0, 0, 0), 0.5)
		end
	end
end

local function showMenu()
	menuFrame.Visible = true
	hudFrame.Visible = false
	gameState.inMatch = false
	deployPreview.Parent = nil
end

local function showHUD()
	menuFrame.Visible = false
	hudFrame.Visible = true
	gameState.inMatch = true
end

-- ===================== CAMERA SETUP =====================

local function setupCamera()
	camera.CameraType = Enum.CameraType.Scriptable

	local zOffset = gameState.playerNum == 1 and -30 or 30
	local lookDir = gameState.playerNum == 1 and 1 or -1

	camera.CFrame = CFrame.new(
		Vector3.new(0, 80, zOffset - lookDir * 40),
		Vector3.new(0, 0, zOffset + lookDir * 20)
	)
end

local function resetCamera()
	camera.CameraType = Enum.CameraType.Custom
end

-- ===================== INPUT HANDLING =====================

local function getWorldPosition()
	local mousePos = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
	local result = workspace:Raycast(ray.Origin, ray.Direction * 500)

	if result then
		return Vector3.new(result.Position.X, 0, result.Position.Z)
	end

	if ray.Direction.Y ~= 0 then
		local t = -ray.Origin.Y / ray.Direction.Y
		if t > 0 then
			local point = ray.Origin + ray.Direction * t
			return Vector3.new(point.X, 0, point.Z)
		end
	end

	return nil
end

-- Deploy preview follows mouse
RunService.RenderStepped:Connect(function()
	if gameState.selectedCard and deployPreview.Parent then
		local worldPos = getWorldPosition()
		if worldPos then
			deployPreview.Position = worldPos + Vector3.new(0, 0.5, 0)

			local zone
			if gameState.playerNum == 1 then
				zone = { min = Vector3.new(-40, 0, -80), max = Vector3.new(40, 0, -4) }
			else
				zone = { min = Vector3.new(-40, 0, 4), max = Vector3.new(40, 0, 80) }
			end

			local valid = worldPos.X >= zone.min.X and worldPos.X <= zone.max.X
				and worldPos.Z >= zone.min.Z and worldPos.Z <= zone.max.Z

			deployPreview.Color = valid
				and (gameState.playerNum == 1 and Color3.fromRGB(80, 150, 255) or Color3.fromRGB(255, 80, 80))
				or Color3.fromRGB(255, 0, 0)
			deployPreview.Transparency = valid and 0.4 or 0.7
		end
	end
end)

-- Click to deploy
mouse.Button1Down:Connect(function()
	if not gameState.inMatch then return end
	if not gameState.selectedCard then return end

	local worldPos = getWorldPosition()
	if not worldPos then return end

	local deployRemote = getRemote("DeployTroop")
	if deployRemote then
		deployRemote:FireServer(gameState.selectedCard, worldPos)
	end

	gameState.selectedCard = nil
	gameState.selectedIndex = nil
	deployPreview.Parent = nil

	for _, child in ipairs(cardFrame:GetChildren()) do
		if child:IsA("TextButton") then
			local hl = child:FindFirstChild("SelectHighlight")
			if hl then hl.Transparency = 1 end
		end
	end
end)

mouse.Button2Down:Connect(function()
	gameState.selectedCard = nil
	gameState.selectedIndex = nil
	deployPreview.Parent = nil
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.Escape then
		gameState.selectedCard = nil
		gameState.selectedIndex = nil
		deployPreview.Parent = nil
	end

	if gameState.inMatch then
		local keyMap = {
			[Enum.KeyCode.One] = 1,
			[Enum.KeyCode.Two] = 2,
			[Enum.KeyCode.Three] = 3,
			[Enum.KeyCode.Four] = 4,
		}
		local cardIndex = keyMap[input.KeyCode]
		if cardIndex and gameState.hand[cardIndex] then
			local troopId = gameState.hand[cardIndex]
			local data = TroopData[troopId]
			if data and gameState.elixir >= data.cost then
				for _, child in ipairs(cardFrame:GetChildren()) do
					if child:IsA("TextButton") then
						local hl = child:FindFirstChild("SelectHighlight")
						if hl then hl.Transparency = 1 end
					end
				end

				gameState.selectedCard = troopId
				gameState.selectedIndex = cardIndex

				local btn = cardFrame:FindFirstChild("Card_" .. cardIndex)
				if btn then
					local hl = btn:FindFirstChild("SelectHighlight")
					if hl then hl.Transparency = 0 end
				end

				deployPreview.Color = gameState.playerNum == 1 and Color3.fromRGB(80, 150, 255) or Color3.fromRGB(255, 80, 80)
				deployPreview.Parent = workspace
			end
		end
	end
end)

-- ===================== REMOTE EVENT HANDLERS =====================

-- Only set up handlers if remotes exist
if remotesFolder then
	-- Play button
	playButton.MouseButton1Click:Connect(function()
		statusLabel.Text = "Searching for opponent..."
		statusLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
		playButton.Text = "SEARCHING..."
		playButton.BackgroundColor3 = Color3.fromRGB(200, 200, 50)

		local requestRemote = getRemote("RequestMatch")
		if requestRemote then
			requestRemote:FireServer()
		else
			statusLabel.Text = "ERROR: Could not connect to server"
			statusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
		end
	end)

	-- Match found
	local matchRemote = getRemote("MatchFound")
	if matchRemote then
		matchRemote.OnClientEvent:Connect(function(data)
			gameState.playerNum = data.playerNum
			gameState.hand = data.deck
			gameState.nextCard = data.nextCard
			gameState.elixir = 5
			gameState.crowns = {0, 0}

			showHUD()
			setupCamera()
			updateHand()

			playButton.Text = "FIND MATCH"
			playButton.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
			statusLabel.Text = ""
		end)
	end

	-- Elixir update
	local elixirRemote = getRemote("ElixirUpdate")
	if elixirRemote then
		elixirRemote.OnClientEvent:Connect(function(amount)
			gameState.elixir = amount
			elixirFill.Size = UDim2.new(amount / TroopData.MAX_ELIXIR, 0, 1, 0)
			elixirText.Text = math.floor(amount) .. " / " .. TroopData.MAX_ELIXIR

			for _, child in ipairs(cardFrame:GetChildren()) do
				if child:IsA("TextButton") then
					local costLabel = child:FindFirstChild("Cost")
					if costLabel then
						local cost = tonumber(costLabel.Text) or 0
						child.BackgroundTransparency = cost > amount and 0.6 or 0
					end
				end
			end
		end)
	end

	-- Hand update
	local handRemote = getRemote("HandUpdate")
	if handRemote then
		handRemote.OnClientEvent:Connect(function(hand, nextCard)
			gameState.hand = hand
			gameState.nextCard = nextCard
			updateHand()
		end)
	end

	-- Timer update
	local timerRemote = getRemote("TimerUpdate")
	if timerRemote then
		timerRemote.OnClientEvent:Connect(function(remaining, overtime)
			gameState.timeRemaining = remaining
			gameState.overtime = overtime

			local minutes = math.floor(remaining / 60)
			local seconds = remaining % 60
			timerLabel.Text = string.format("%d:%02d", minutes, seconds)

			if overtime then
				timerLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
				timerLabel.Text = "OT " .. timerLabel.Text
			else
				timerLabel.TextColor3 = Color3.new(1, 1, 1)
			end
		end)
	end

	-- Tower destroyed
	local towerDestroyedRemote = getRemote("TowerDestroyed")
	if towerDestroyedRemote then
		towerDestroyedRemote.OnClientEvent:Connect(function(data)
			gameState.crowns = data.crowns
			p1Crowns.Text = "[BLUE] " .. data.crowns[1]
			p2Crowns.Text = data.crowns[2] .. " [RED]"
		end)
	end

	-- Game over
	local gameOverRemote = getRemote("GameOver")
	if gameOverRemote then
		gameOverRemote.OnClientEvent:Connect(function(data)
			gameState.inMatch = false
			deployPreview.Parent = nil

			local resultFrame = Instance.new("Frame")
			resultFrame.Size = UDim2.new(0.5, 0, 0.3, 0)
			resultFrame.Position = UDim2.new(0.25, 0, 0.35, 0)
			resultFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
			resultFrame.Parent = hudFrame

			local resultCorner = Instance.new("UICorner")
			resultCorner.CornerRadius = UDim.new(0, 12)
			resultCorner.Parent = resultFrame

			local isWinner
			if data.winner == 0 then
				isWinner = nil
			elseif data.isPlayer1 then
				isWinner = data.winner == 1
			else
				isWinner = data.winner == 2
			end

			local resultText = Instance.new("TextLabel")
			resultText.Size = UDim2.new(0.9, 0, 0.4, 0)
			resultText.Position = UDim2.new(0.05, 0, 0.1, 0)
			resultText.BackgroundTransparency = 1
			resultText.TextScaled = true
			resultText.Font = Enum.Font.GothamBlack
			resultText.Parent = resultFrame

			if isWinner == nil then
				resultText.Text = "DRAW!"
				resultText.TextColor3 = Color3.fromRGB(255, 255, 100)
			elseif isWinner then
				resultText.Text = "VICTORY!"
				resultText.TextColor3 = Color3.fromRGB(50, 255, 50)
			else
				resultText.Text = "DEFEAT!"
				resultText.TextColor3 = Color3.fromRGB(255, 50, 50)
			end

			local crownText = Instance.new("TextLabel")
			crownText.Size = UDim2.new(0.9, 0, 0.25, 0)
			crownText.Position = UDim2.new(0.05, 0, 0.5, 0)
			crownText.BackgroundTransparency = 1
			crownText.Text = "Crowns: " .. data.crowns[1] .. " - " .. data.crowns[2]
			crownText.TextColor3 = Color3.new(1, 1, 1)
			crownText.TextScaled = true
			crownText.Font = Enum.Font.Gotham
			crownText.Parent = resultFrame

			local backBtn = Instance.new("TextButton")
			backBtn.Size = UDim2.new(0.4, 0, 0.2, 0)
			backBtn.Position = UDim2.new(0.3, 0, 0.78, 0)
			backBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
			backBtn.Text = "BACK TO MENU"
			backBtn.TextColor3 = Color3.new(1, 1, 1)
			backBtn.TextScaled = true
			backBtn.Font = Enum.Font.GothamBold
			backBtn.Parent = resultFrame

			local backCorner = Instance.new("UICorner")
			backCorner.CornerRadius = UDim.new(0, 8)
			backCorner.Parent = backBtn

			backBtn.MouseButton1Click:Connect(function()
				resultFrame:Destroy()
				showMenu()
				resetCamera()
			end)
		end)
	end
else
	-- No remotes - show error and still let button give feedback
	playButton.MouseButton1Click:Connect(function()
		statusLabel.Text = "ERROR: Server not loaded. Stop and restart the test."
		statusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
	end)
end

-- Start on menu
showMenu()
print("[BrainRot Royale] Client loaded!")
