-- MapGenerator: Builds the arena programmatically
-- Creates a Clash Royale-style arena with two lanes, a river, and towers

local MapGenerator = {}

local ARENA_WIDTH = 80
local ARENA_LENGTH = 160
local WALL_HEIGHT = 12
local LANE_WIDTH = 30
local RIVER_WIDTH = 8

local function createPart(name, size, position, color, parent, anchored, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color or Color3.fromRGB(128, 128, 128)
	part.Anchored = anchored ~= false
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = parent
	return part
end

function MapGenerator:BuildArena()
	-- Clean up old arena if exists
	local existing = workspace:FindFirstChild("Arena")
	if existing then
		existing:Destroy()
	end

	local arena = Instance.new("Folder")
	arena.Name = "Arena"
	arena.Parent = workspace

	-- Ground / Floor
	local floor = createPart(
		"Floor",
		Vector3.new(ARENA_WIDTH, 1, ARENA_LENGTH),
		Vector3.new(0, -0.5, 0),
		Color3.fromRGB(80, 160, 80), -- green grass
		arena,
		true,
		Enum.Material.Grass
	)

	-- Player 1 side (blue) - negative Z
	local p1Floor = createPart(
		"P1Floor",
		Vector3.new(ARENA_WIDTH, 1.1, ARENA_LENGTH / 2 - RIVER_WIDTH / 2),
		Vector3.new(0, -0.45, -(ARENA_LENGTH / 4 + RIVER_WIDTH / 4)),
		Color3.fromRGB(70, 100, 170),
		arena,
		true,
		Enum.Material.SmoothPlastic
	)

	-- Player 2 side (red) - positive Z
	local p2Floor = createPart(
		"P2Floor",
		Vector3.new(ARENA_WIDTH, 1.1, ARENA_LENGTH / 2 - RIVER_WIDTH / 2),
		Vector3.new(0, -0.45, ARENA_LENGTH / 4 + RIVER_WIDTH / 4),
		Color3.fromRGB(170, 70, 70),
		arena,
		true,
		Enum.Material.SmoothPlastic
	)

	-- River (center divider)
	local river = createPart(
		"River",
		Vector3.new(ARENA_WIDTH, 0.5, RIVER_WIDTH),
		Vector3.new(0, -0.25, 0),
		Color3.fromRGB(50, 120, 220),
		arena,
		true,
		Enum.Material.Water
	)

	-- Bridges (two bridges over the river for two lanes)
	local bridgeOffset = LANE_WIDTH / 2 + 2
	for i, xOff in ipairs({-bridgeOffset, bridgeOffset}) do
		local bridge = createPart(
			"Bridge" .. i,
			Vector3.new(LANE_WIDTH - 4, 1.2, RIVER_WIDTH + 2),
			Vector3.new(xOff, 0.1, 0),
			Color3.fromRGB(160, 130, 80),
			arena,
			true,
			Enum.Material.Wood
		)
	end

	-- Walls (arena boundaries)
	-- Left wall
	createPart("WallLeft", Vector3.new(2, WALL_HEIGHT, ARENA_LENGTH), Vector3.new(-ARENA_WIDTH / 2 - 1, WALL_HEIGHT / 2, 0), Color3.fromRGB(100, 100, 100), arena, true, Enum.Material.Concrete)
	-- Right wall
	createPart("WallRight", Vector3.new(2, WALL_HEIGHT, ARENA_LENGTH), Vector3.new(ARENA_WIDTH / 2 + 1, WALL_HEIGHT / 2, 0), Color3.fromRGB(100, 100, 100), arena, true, Enum.Material.Concrete)
	-- Back wall P1
	createPart("WallBackP1", Vector3.new(ARENA_WIDTH + 4, WALL_HEIGHT, 2), Vector3.new(0, WALL_HEIGHT / 2, -ARENA_LENGTH / 2 - 1), Color3.fromRGB(60, 60, 160), arena, true, Enum.Material.Concrete)
	-- Back wall P2
	createPart("WallBackP2", Vector3.new(ARENA_WIDTH + 4, WALL_HEIGHT, 2), Vector3.new(0, WALL_HEIGHT / 2, ARENA_LENGTH / 2 + 1), Color3.fromRGB(160, 60, 60), arena, true, Enum.Material.Concrete)

	-- Center divider (between lanes, with gap for troops to cross)
	createPart("CenterDivider1", Vector3.new(4, 3, ARENA_LENGTH / 2 - RIVER_WIDTH / 2 - 10), Vector3.new(0, 1.5, -(ARENA_LENGTH / 4 + 5)), Color3.fromRGB(90, 90, 90), arena, true, Enum.Material.Concrete)
	createPart("CenterDivider2", Vector3.new(4, 3, ARENA_LENGTH / 2 - RIVER_WIDTH / 2 - 10), Vector3.new(0, 1.5, ARENA_LENGTH / 4 + 5), Color3.fromRGB(90, 90, 90), arena, true, Enum.Material.Concrete)

	-- Build towers
	self:BuildTowers(arena)

	-- Spawn locations
	self:CreateSpawns(arena)

	return arena
end

function MapGenerator:BuildTowers(arena)
	local towersFolder = Instance.new("Folder")
	towersFolder.Name = "Towers"
	towersFolder.Parent = arena

	-- Tower positions: [player][towerType] = {positions}
	local towerConfigs = {
		-- Player 1 (blue side, negative Z)
		{
			player = 1,
			color = Color3.fromRGB(50, 80, 200),
			princess = {
				Vector3.new(-20, 0, -55),
				Vector3.new(20, 0, -55),
			},
			king = Vector3.new(0, 0, -70),
		},
		-- Player 2 (red side, positive Z)
		{
			player = 2,
			color = Color3.fromRGB(200, 50, 50),
			princess = {
				Vector3.new(-20, 0, 55),
				Vector3.new(20, 0, 55),
			},
			king = Vector3.new(0, 0, 70),
		},
	}

	for _, config in ipairs(towerConfigs) do
		-- Princess towers
		for i, pos in ipairs(config.princess) do
			local tower = self:CreateTower(
				"P" .. config.player .. "_Princess" .. i,
				pos,
				config.color,
				"Princess",
				config.player,
				towersFolder
			)
		end

		-- King tower
		self:CreateTower(
			"P" .. config.player .. "_King",
			config.king,
			config.color,
			"King",
			config.player,
			towersFolder
		)
	end
end

function MapGenerator:CreateTower(name, position, color, towerType, playerNum, parent)
	local TroopData = require(game:GetService("ReplicatedStorage"):WaitForChild("TroopData"))
	local stats = TroopData.TOWER[towerType]

	local size = towerType == "King" and Vector3.new(10, 14, 10) or Vector3.new(8, 10, 8)
	local towerPos = position + Vector3.new(0, size.Y / 2, 0)

	local tower = Instance.new("Model")
	tower.Name = name

	-- Base
	local base = createPart("Base", Vector3.new(size.X + 2, 2, size.Z + 2), position + Vector3.new(0, 1, 0), color, tower, true, Enum.Material.Concrete)

	-- Body
	local body = createPart("Body", size, towerPos, color, tower, true, Enum.Material.SmoothPlastic)

	-- Top (slightly smaller)
	local top = createPart("Top", Vector3.new(size.X + 1, 2, size.Z + 1), position + Vector3.new(0, size.Y + 1, 0), color:Lerp(Color3.new(1, 1, 1), 0.3), tower, true, Enum.Material.SmoothPlastic)

	-- Crown for king tower
	if towerType == "King" then
		local crown = createPart("Crown", Vector3.new(4, 3, 4), position + Vector3.new(0, size.Y + 3.5, 0), Color3.fromRGB(255, 215, 0), tower, true, Enum.Material.Neon)
	end

	-- Health billboard
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HealthDisplay"
	billboard.Size = UDim2.new(4, 0, 1, 0)
	billboard.StudsOffset = Vector3.new(0, size.Y / 2 + 4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = body

	local healthBar = Instance.new("Frame")
	healthBar.Name = "Background"
	healthBar.Size = UDim2.new(1, 0, 0.4, 0)
	healthBar.Position = UDim2.new(0, 0, 0.3, 0)
	healthBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	healthBar.Parent = billboard

	local healthFill = Instance.new("Frame")
	healthFill.Name = "Fill"
	healthFill.Size = UDim2.new(1, 0, 1, 0)
	healthFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
	healthFill.Parent = healthBar

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "TowerName"
	nameLabel.Size = UDim2.new(1, 0, 0.3, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextScaled = true
	nameLabel.Text = (towerType == "King" and "KING TOWER" or "TOWER")
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Parent = billboard

	-- Store tower data as attributes
	body:SetAttribute("TowerType", towerType)
	body:SetAttribute("PlayerNum", playerNum)
	body:SetAttribute("MaxHP", stats.hp)
	body:SetAttribute("HP", stats.hp)
	body:SetAttribute("Damage", stats.damage)
	body:SetAttribute("AttackSpeed", stats.attackSpeed)
	body:SetAttribute("Range", stats.range)

	tower.PrimaryPart = body
	tower.Parent = parent
	return tower
end

function MapGenerator:CreateSpawns(arena)
	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = arena

	-- Player 1 spawn (behind king tower)
	local s1 = Instance.new("SpawnLocation")
	s1.Name = "P1Spawn"
	s1.Position = Vector3.new(0, 1, -75)
	s1.Size = Vector3.new(8, 1, 8)
	s1.Anchored = true
	s1.Transparency = 1
	s1.CanCollide = false
	s1.Parent = spawns

	-- Player 2 spawn
	local s2 = Instance.new("SpawnLocation")
	s2.Name = "P2Spawn"
	s2.Position = Vector3.new(0, 1, 75)
	s2.Size = Vector3.new(8, 1, 8)
	s2.Anchored = true
	s2.Transparency = 1
	s2.CanCollide = false
	s2.Parent = spawns
end

-- Get valid deploy zones for a player
function MapGenerator:GetDeployZone(playerNum: number)
	if playerNum == 1 then
		-- P1 can deploy on their half (negative Z, behind the river)
		return {
			min = Vector3.new(-ARENA_WIDTH / 2, 0, -ARENA_LENGTH / 2),
			max = Vector3.new(ARENA_WIDTH / 2, 0, -RIVER_WIDTH / 2),
		}
	else
		return {
			min = Vector3.new(-ARENA_WIDTH / 2, 0, RIVER_WIDTH / 2),
			max = Vector3.new(ARENA_WIDTH / 2, 0, ARENA_LENGTH / 2),
		}
	end
end

return MapGenerator
