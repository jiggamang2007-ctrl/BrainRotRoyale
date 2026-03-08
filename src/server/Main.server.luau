-- BrainRot Royale - Main Server Script
-- Handles matchmaking, game loop, and player connections

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("RemoteEvents"))
local TroopData = require(ReplicatedStorage:WaitForChild("TroopData"))
local MapGenerator = require(script.Parent:WaitForChild("MapGenerator"))
local GameManager = require(script.Parent:WaitForChild("GameManager"))

-- Initialize remotes
Remotes:Init()

-- Build the arena
MapGenerator:BuildArena()

-- Matchmaking queue
local matchQueue = {}
local matchIdCounter = 0

-- Handle matchmaking
local function tryMatchmake()
	if #matchQueue >= 2 then
		local p1 = table.remove(matchQueue, 1)
		local p2 = table.remove(matchQueue, 1)

		-- Verify both players still exist
		if not p1.Parent or not p2.Parent then
			if p1.Parent then table.insert(matchQueue, p1) end
			if p2.Parent then table.insert(matchQueue, p2) end
			return
		end

		matchIdCounter = matchIdCounter + 1
		local match = GameManager.new(matchIdCounter, p1, p2)

		-- Notify players
		local matchFoundRemote = Remotes:Get("MatchFound")
		if matchFoundRemote then
			matchFoundRemote:FireClient(p1, {
				playerNum = 1,
				opponent = p2.Name,
				deck = match.hands[1],
				nextCard = match.nextCard[1],
			})
			matchFoundRemote:FireClient(p2, {
				playerNum = 2,
				opponent = p1.Name,
				deck = match.hands[2],
				nextCard = match.nextCard[2],
			})
		end

		print("[BrainRot Royale] Match started: " .. p1.Name .. " vs " .. p2.Name)
	end
end

-- Remote event handlers
local deployRemote = Remotes:Get("DeployTroop")
if deployRemote then
	deployRemote.OnServerEvent:Connect(function(player, troopName, position)
		local match = GameManager.GetMatchForPlayer(player)
		if not match then return end

		local success, err = match:DeployTroop(player, troopName, position)
		if not success then
			warn("[Deploy] " .. player.Name .. ": " .. (err or "unknown error"))
		end
	end)
end

local requestMatchRemote = Remotes:Get("RequestMatch")
if requestMatchRemote then
	requestMatchRemote.OnServerEvent:Connect(function(player)
		-- Check if already in queue or match
		if GameManager.GetMatchForPlayer(player) then return end
		for _, p in ipairs(matchQueue) do
			if p == player then return end
		end

		table.insert(matchQueue, player)
		print("[Matchmaking] " .. player.Name .. " joined queue (" .. #matchQueue .. " waiting)")
		tryMatchmake()
	end)
end

local cancelMatchRemote = Remotes:Get("CancelMatch")
if cancelMatchRemote then
	cancelMatchRemote.OnServerEvent:Connect(function(player)
		for i, p in ipairs(matchQueue) do
			if p == player then
				table.remove(matchQueue, i)
				print("[Matchmaking] " .. player.Name .. " left queue")
				break
			end
		end
	end)
end

-- Handle player leaving
Players.PlayerRemoving:Connect(function(player)
	-- Remove from queue
	for i, p in ipairs(matchQueue) do
		if p == player then
			table.remove(matchQueue, i)
			break
		end
	end

	-- End their active match (opponent wins)
	local match = GameManager.GetMatchForPlayer(player)
	if match then
		local playerNum = match:GetPlayerNum(player)
		if playerNum then
			local winner = match:GetOpponent(playerNum)
			match:EndMatch(winner)
		end
	end
end)

-- Main game loop
RunService.Heartbeat:Connect(function(dt)
	for _, match in pairs(GameManager.GetActiveMatches()) do
		match:Update(dt)
	end
end)

print("[BrainRot Royale] Server loaded!")
