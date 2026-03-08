-- GameManager: Core server-side game loop
-- Handles matches, troops, towers, combat, elixir, win conditions

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TroopData = require(ReplicatedStorage:WaitForChild("TroopData"))
local Remotes = require(ReplicatedStorage:WaitForChild("RemoteEvents"))

local GameManager = {}
GameManager.__index = GameManager

-- Active matches: matchId -> matchData
local activeMatches = {}
local playerToMatch = {} -- player -> matchId

function GameManager.new(matchId, player1, player2)
	local self = setmetatable({}, GameManager)

	self.matchId = matchId
	self.players = { player1, player2 }
	self.startTime = tick()
	self.overtime = false
	self.ended = false

	-- Elixir per player
	self.elixir = { [1] = 5, [2] = 5 }

	-- Decks and hands
	self.decks = {
		[1] = table.clone(TroopData.DEFAULT_DECK),
		[2] = table.clone(TroopData.DEFAULT_DECK),
	}
	self.hands = { [1] = {}, [2] = {} }
	self.nextCard = { [1] = nil, [2] = nil }

	-- Active troops on the field
	self.troops = {} -- list of troop objects

	-- Tower state
	self.towers = {
		[1] = {
			Princess1 = { hp = TroopData.TOWER.Princess.hp, alive = true },
			Princess2 = { hp = TroopData.TOWER.Princess.hp, alive = true },
			King = { hp = TroopData.TOWER.King.hp, alive = true },
		},
		[2] = {
			Princess1 = { hp = TroopData.TOWER.Princess.hp, alive = true },
			Princess2 = { hp = TroopData.TOWER.Princess.hp, alive = true },
			King = { hp = TroopData.TOWER.King.hp, alive = true },
		},
	}

	-- Crowns (tower kills)
	self.crowns = { [1] = 0, [2] = 0 }

	-- Initialize hands (draw 4 cards each)
	for pNum = 1, 2 do
		self:ShuffleDeck(pNum)
		for i = 1, 4 do
			table.insert(self.hands[pNum], table.remove(self.decks[pNum], 1))
		end
		self.nextCard[pNum] = table.remove(self.decks[pNum], 1)
	end

	activeMatches[matchId] = self
	playerToMatch[player1] = matchId
	playerToMatch[player2] = matchId

	return self
end

function GameManager:ShuffleDeck(playerNum)
	local deck = self.decks[playerNum]
	for i = #deck, 2, -1 do
		local j = math.random(1, i)
		deck[i], deck[j] = deck[j], deck[i]
	end
end

function GameManager:GetPlayerNum(player)
	if player == self.players[1] then return 1 end
	if player == self.players[2] then return 2 end
	return nil
end

function GameManager:GetOpponent(playerNum)
	return playerNum == 1 and 2 or 1
end

function GameManager:GetElixirRate()
	if self.overtime then
		return TroopData.ELIXIR_RATE_OVERTIME
	end
	return TroopData.ELIXIR_RATE
end

function GameManager:UpdateElixir(dt)
	local rate = self:GetElixirRate()
	for pNum = 1, 2 do
		self.elixir[pNum] = math.min(TroopData.MAX_ELIXIR, self.elixir[pNum] + rate * dt)

		-- Send update to player
		local player = self.players[pNum]
		if player and player.Parent then
			local remote = Remotes:Get("ElixirUpdate")
			if remote then
				remote:FireClient(player, math.floor(self.elixir[pNum] * 10) / 10)
			end
		end
	end
end

function GameManager:DeployTroop(player, troopName, position)
	local playerNum = self:GetPlayerNum(player)
	if not playerNum then return false, "Not in this match" end

	local data = TroopData[troopName]
	if not data then return false, "Invalid troop" end

	-- Check if troop is in hand
	local handIndex = nil
	for i, card in ipairs(self.hands[playerNum]) do
		if card == troopName then
			handIndex = i
			break
		end
	end
	if not handIndex then return false, "Card not in hand" end

	-- Check elixir
	if self.elixir[playerNum] < data.cost then
		return false, "Not enough elixir"
	end

	-- Validate position is in deploy zone
	local MapGenerator = require(script.Parent:WaitForChild("MapGenerator"))
	local zone = MapGenerator:GetDeployZone(playerNum)
	if position.X < zone.min.X or position.X > zone.max.X or position.Z < zone.min.Z or position.Z > zone.max.Z then
		return false, "Invalid deploy position"
	end

	-- Spend elixir
	self.elixir[playerNum] = self.elixir[playerNum] - data.cost

	-- Remove from hand, add next card
	table.remove(self.hands[playerNum], handIndex)
	if self.nextCard[playerNum] then
		table.insert(self.hands[playerNum], self.nextCard[playerNum])
	end

	-- Draw next card (cycle deck)
	if #self.decks[playerNum] == 0 then
		self.decks[playerNum] = table.clone(TroopData.DEFAULT_DECK)
		self:ShuffleDeck(playerNum)
	end
	self.nextCard[playerNum] = table.remove(self.decks[playerNum], 1)

	-- Spawn the troop(s)
	local spawnCount = (data.special == "spawn" and data.spawnCount) or 1
	for i = 1, spawnCount do
		local offset = Vector3.new((i - 1) * 3 - (spawnCount - 1) * 1.5, 0, 0)
		local spawnPos = position + offset

		local troop = self:CreateTroopInstance(troopName, data, spawnPos, playerNum)
		table.insert(self.troops, troop)

		-- Notify all players
		for _, p in ipairs(self.players) do
			if p and p.Parent then
				local remote = Remotes:Get("TroopSpawned")
				if remote then
					remote:FireClient(p, {
						id = troop.id,
						name = troopName,
						position = spawnPos,
						playerNum = playerNum,
						hp = data.hp,
						maxHp = data.hp,
					})
				end
			end
		end
	end

	-- Send updated hand
	local handRemote = Remotes:Get("HandUpdate")
	if handRemote then
		handRemote:FireClient(player, self.hands[playerNum], self.nextCard[playerNum])
	end

	return true
end

local troopIdCounter = 0
function GameManager:CreateTroopInstance(troopName, data, position, playerNum)
	troopIdCounter = troopIdCounter + 1

	-- Create visual model
	local model = Instance.new("Model")
	model.Name = troopName .. "_" .. troopIdCounter

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = data.size
	body.Position = position + Vector3.new(0, data.size.Y / 2, 0)
	body.Color = data.color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true -- we move via script
	body.CanCollide = false
	body.Parent = model

	-- Name billboard
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(4, 0, 1.5, 0)
	billboard.StudsOffset = Vector3.new(0, data.size.Y / 2 + 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = body

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0.4, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.5
	nameLabel.TextScaled = true
	nameLabel.Text = data.name
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Parent = billboard

	-- HP bar
	local hpBg = Instance.new("Frame")
	hpBg.Name = "HPBackground"
	hpBg.Size = UDim2.new(0.8, 0, 0.2, 0)
	hpBg.Position = UDim2.new(0.1, 0, 0.5, 0)
	hpBg.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	hpBg.Parent = billboard

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HPFill"
	hpFill.Size = UDim2.new(1, 0, 1, 0)
	hpFill.BackgroundColor3 = playerNum == 1 and Color3.fromRGB(80, 150, 255) or Color3.fromRGB(255, 80, 80)
	hpFill.Parent = hpBg

	-- Player indicator ring at feet
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, data.size.X + 1, data.size.Z + 1)
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = playerNum == 1 and Color3.fromRGB(50, 100, 255) or Color3.fromRGB(255, 50, 50)
	ring.Material = Enum.Material.Neon
	ring.Anchored = true
	ring.CanCollide = false
	ring.Parent = model

	model.PrimaryPart = body

	local troopsFolder = workspace:FindFirstChild("Troops")
	if not troopsFolder then
		troopsFolder = Instance.new("Folder")
		troopsFolder.Name = "Troops"
		troopsFolder.Parent = workspace
	end
	model.Parent = troopsFolder

	-- Direction: P1 troops move +Z, P2 troops move -Z
	local direction = playerNum == 1 and 1 or -1

	return {
		id = troopIdCounter,
		name = troopName,
		data = data,
		model = model,
		body = body,
		ring = ring,
		playerNum = playerNum,
		hp = data.hp,
		maxHp = data.hp,
		position = position,
		direction = direction,
		lastAttackTime = 0,
		target = nil, -- current target (troop or tower)
		alive = true,
	}
end

function GameManager:UpdateTroops(dt)
	local now = tick()

	for i = #self.troops, 1, -1 do
		local troop = self.troops[i]
		if not troop.alive then continue end

		-- Find nearest target
		local target, targetPos, targetDist = self:FindTarget(troop)

		if target and targetDist <= troop.data.range then
			-- In range: attack
			if now - troop.lastAttackTime >= (1 / troop.data.attackSpeed) then
				troop.lastAttackTime = now
				self:AttackTarget(troop, target)
			end
		elseif target and targetPos then
			-- Move toward target
			local dir = (targetPos - troop.position).Unit
			local speed = troop.data.moveSpeed

			-- Apply buff from nearby Kai Cenat
			-- (buff only affects attack speed, not move speed, keep it balanced)

			local newPos = troop.position + dir * speed * dt
			troop.position = newPos

			-- Update visual position
			if troop.body and troop.body.Parent then
				troop.body.Position = newPos + Vector3.new(0, troop.data.size.Y / 2, 0)
				troop.ring.CFrame = CFrame.new(newPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			end
		else
			-- No target: march forward
			local newPos = troop.position + Vector3.new(0, 0, troop.direction) * troop.data.moveSpeed * dt
			troop.position = newPos

			if troop.body and troop.body.Parent then
				troop.body.Position = newPos + Vector3.new(0, troop.data.size.Y / 2, 0)
				troop.ring.CFrame = CFrame.new(newPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end

	-- Clean up dead troops
	for i = #self.troops, 1, -1 do
		if not self.troops[i].alive then
			local troop = self.troops[i]
			if troop.model and troop.model.Parent then
				troop.model:Destroy()
			end

			-- Notify clients
			for _, p in ipairs(self.players) do
				if p and p.Parent then
					local remote = Remotes:Get("TroopDied")
					if remote then
						remote:FireClient(p, troop.id)
					end
				end
			end

			table.remove(self.troops, i)
		end
	end
end

function GameManager:FindTarget(troop)
	local enemyNum = self:GetOpponent(troop.playerNum)
	local closestDist = math.huge
	local closestTarget = nil
	local closestPos = nil

	-- Check enemy troops first
	for _, other in ipairs(self.troops) do
		if other.alive and other.playerNum == enemyNum then
			local dist = (other.position - troop.position).Magnitude
			if dist < closestDist then
				closestDist = dist
				closestTarget = { type = "troop", troop = other }
				closestPos = other.position
			end
		end
	end

	-- Check enemy towers
	local towersFolder = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("Towers")
	if towersFolder then
		local towerPrefix = "P" .. enemyNum .. "_"
		for _, towerModel in ipairs(towersFolder:GetChildren()) do
			if towerModel.Name:sub(1, #towerPrefix) == towerPrefix then
				local towerBody = towerModel:FindFirstChild("Body")
				if towerBody and towerBody:GetAttribute("HP") and towerBody:GetAttribute("HP") > 0 then
					local towerPos = towerBody.Position
					local dist = (Vector3.new(towerPos.X, 0, towerPos.Z) - troop.position).Magnitude
					if dist < closestDist then
						closestDist = dist
						closestTarget = { type = "tower", model = towerModel, body = towerBody }
						closestPos = Vector3.new(towerPos.X, 0, towerPos.Z)
					end
				end
			end
		end
	end

	return closestTarget, closestPos, closestDist
end

function GameManager:AttackTarget(troop, target)
	local damage = troop.data.damage

	-- Check for Kai Cenat buff (nearby ally buff)
	for _, other in ipairs(self.troops) do
		if other.alive and other.playerNum == troop.playerNum and other.data.special == "buff" then
			local dist = (other.position - troop.position).Magnitude
			if dist <= other.data.buffRadius then
				damage = damage * (1 + other.data.buffAmount)
				break
			end
		end
	end

	if target.type == "troop" then
		local enemyTroop = target.troop

		-- Splash damage
		if troop.data.special == "splash" then
			for _, other in ipairs(self.troops) do
				if other.alive and other.playerNum ~= troop.playerNum then
					local dist = (other.position - enemyTroop.position).Magnitude
					if dist <= troop.data.splashRadius then
						self:DamageTroop(other, damage)
					end
				end
			end
		else
			self:DamageTroop(enemyTroop, damage)
		end

		-- Lifesteal
		if troop.data.special == "lifesteal" then
			local heal = damage * troop.data.lifestealPercent
			troop.hp = math.min(troop.maxHp, troop.hp + heal)
			self:UpdateTroopHP(troop)
		end

	elseif target.type == "tower" then
		self:DamageTower(target.body, damage, troop.playerNum)
	end
end

function GameManager:DamageTroop(troop, damage)
	troop.hp = troop.hp - damage
	if troop.hp <= 0 then
		troop.hp = 0
		troop.alive = false
	end
	self:UpdateTroopHP(troop)
end

function GameManager:UpdateTroopHP(troop)
	if troop.body and troop.body.Parent then
		local billboard = troop.body:FindFirstChild("BillboardGui")
		if billboard then
			local bg = billboard:FindFirstChild("HPBackground")
			if bg then
				local fill = bg:FindFirstChild("HPFill")
				if fill then
					fill.Size = UDim2.new(math.max(0, troop.hp / troop.maxHp), 0, 1, 0)
				end
			end
		end
	end
end

function GameManager:DamageTower(towerBody, damage, attackerPlayerNum)
	local currentHP = towerBody:GetAttribute("HP")
	if not currentHP or currentHP <= 0 then return end

	currentHP = currentHP - damage
	local maxHP = towerBody:GetAttribute("MaxHP")
	local towerType = towerBody:GetAttribute("TowerType")
	local ownerNum = towerBody:GetAttribute("PlayerNum")

	if currentHP <= 0 then
		currentHP = 0
		towerBody:SetAttribute("HP", 0)

		-- Award crown
		self.crowns[attackerPlayerNum] = self.crowns[attackerPlayerNum] + 1

		-- Notify tower destroyed
		for _, p in ipairs(self.players) do
			if p and p.Parent then
				local remote = Remotes:Get("TowerDestroyed")
				if remote then
					remote:FireClient(p, {
						playerNum = ownerNum,
						towerType = towerType,
						destroyedBy = attackerPlayerNum,
						crowns = self.crowns,
					})
				end
			end
		end

		-- King tower destroyed = instant win
		if towerType == "King" then
			self:EndMatch(attackerPlayerNum)
		end

		-- 3 crown = instant win
		if self.crowns[attackerPlayerNum] >= 3 then
			self:EndMatch(attackerPlayerNum)
		end
	else
		towerBody:SetAttribute("HP", currentHP)
	end

	-- Update health bar visual
	local model = towerBody.Parent
	if model then
		local billboard = towerBody:FindFirstChild("HealthDisplay")
		if billboard then
			local bg = billboard:FindFirstChild("Background")
			if bg then
				local fill = bg:FindFirstChild("Fill")
				if fill then
					local ratio = math.max(0, currentHP / maxHP)
					fill.Size = UDim2.new(ratio, 0, 1, 0)
					-- Color: green -> yellow -> red
					if ratio > 0.5 then
						fill.BackgroundColor3 = Color3.fromRGB(0, 255, 0):Lerp(Color3.fromRGB(255, 255, 0), (1 - ratio) * 2)
					else
						fill.BackgroundColor3 = Color3.fromRGB(255, 255, 0):Lerp(Color3.fromRGB(255, 0, 0), (0.5 - ratio) * 2)
					end
				end
			end
		end
	end

	-- Notify tower damaged
	for _, p in ipairs(self.players) do
		if p and p.Parent then
			local remote = Remotes:Get("TowerDamaged")
			if remote then
				remote:FireClient(p, {
					playerNum = ownerNum,
					towerType = towerType,
					hp = currentHP,
					maxHp = maxHP,
				})
			end
		end
	end
end

function GameManager:UpdateTowerAttacks(dt)
	local now = tick()
	local towersFolder = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("Towers")
	if not towersFolder then return end

	for _, towerModel in ipairs(towersFolder:GetChildren()) do
		local towerBody = towerModel:FindFirstChild("Body")
		if not towerBody then continue end

		local hp = towerBody:GetAttribute("HP")
		if not hp or hp <= 0 then continue end

		local towerPlayerNum = towerBody:GetAttribute("PlayerNum")
		local damage = towerBody:GetAttribute("Damage")
		local attackSpeed = towerBody:GetAttribute("AttackSpeed")
		local range = towerBody:GetAttribute("Range")

		local lastAttack = towerBody:GetAttribute("LastAttack") or 0
		if now - lastAttack < (1 / attackSpeed) then continue end

		-- Find nearest enemy troop in range
		local towerPos = Vector3.new(towerBody.Position.X, 0, towerBody.Position.Z)
		local closestTroop = nil
		local closestDist = math.huge

		for _, troop in ipairs(self.troops) do
			if troop.alive and troop.playerNum ~= towerPlayerNum then
				local dist = (troop.position - towerPos).Magnitude
				if dist <= range and dist < closestDist then
					closestDist = dist
					closestTroop = troop
				end
			end
		end

		if closestTroop then
			towerBody:SetAttribute("LastAttack", now)
			self:DamageTroop(closestTroop, damage)
		end
	end
end

function GameManager:CheckTimer()
	local elapsed = tick() - self.startTime
	local remaining

	if elapsed < TroopData.MATCH_DURATION then
		remaining = TroopData.MATCH_DURATION - elapsed
	elseif not self.overtime then
		-- Check if we need overtime (tied crowns)
		if self.crowns[1] == self.crowns[2] then
			self.overtime = true
			remaining = TroopData.OVERTIME_DURATION
			self.overtimeStart = tick()
		else
			-- Someone has more crowns, they win
			local winner = self.crowns[1] > self.crowns[2] and 1 or 2
			self:EndMatch(winner)
			return
		end
	elseif self.overtime then
		remaining = TroopData.OVERTIME_DURATION - (tick() - self.overtimeStart)
		if remaining <= 0 then
			-- Overtime ended: most crowns wins, or compare tower HP
			if self.crowns[1] ~= self.crowns[2] then
				local winner = self.crowns[1] > self.crowns[2] and 1 or 2
				self:EndMatch(winner)
			else
				-- Compare total tower HP percentage
				local hp1, hp2 = self:GetTotalTowerHP(1), self:GetTotalTowerHP(2)
				if hp1 ~= hp2 then
					self:EndMatch(hp1 > hp2 and 1 or 2)
				else
					self:EndMatch(0) -- draw
				end
			end
			return
		end
	end

	-- Send timer to clients
	for _, p in ipairs(self.players) do
		if p and p.Parent then
			local remote = Remotes:Get("TimerUpdate")
			if remote then
				remote:FireClient(p, math.ceil(remaining or 0), self.overtime)
			end
		end
	end
end

function GameManager:GetTotalTowerHP(playerNum)
	local total = 0
	local towers = self.towers[playerNum]
	for _, t in pairs(towers) do
		if t.alive then
			total = total + t.hp
		end
	end
	return total
end

function GameManager:EndMatch(winnerNum)
	if self.ended then return end
	self.ended = true

	for _, p in ipairs(self.players) do
		if p and p.Parent then
			local remote = Remotes:Get("GameOver")
			if remote then
				remote:FireClient(p, {
					winner = winnerNum,
					crowns = self.crowns,
					isPlayer1 = (p == self.players[1]),
				})
			end
		end
	end

	-- Cleanup after delay
	task.delay(5, function()
		-- Destroy all troops
		local troopsFolder = workspace:FindFirstChild("Troops")
		if troopsFolder then
			troopsFolder:ClearAllChildren()
		end

		-- Remove match
		activeMatches[self.matchId] = nil
		for _, p in ipairs(self.players) do
			playerToMatch[p] = nil
		end
	end)
end

function GameManager:Update(dt)
	if self.ended then return end

	self:UpdateElixir(dt)
	self:UpdateTroops(dt)
	self:UpdateTowerAttacks(dt)
	self:CheckTimer()
end

-- Static methods
function GameManager.GetMatchForPlayer(player)
	local matchId = playerToMatch[player]
	if matchId then
		return activeMatches[matchId]
	end
	return nil
end

function GameManager.GetActiveMatches()
	return activeMatches
end

return GameManager
