-- Shared module to create and access remote events/functions
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local remoteNames = {
	-- Client -> Server
	"DeployTroop",     -- Player wants to place a troop
	"RequestMatch",    -- Player wants to find a match
	"CancelMatch",     -- Player cancels matchmaking

	-- Server -> Client
	"MatchFound",      -- Notify players match is starting
	"GameStateUpdate", -- Sync game state (elixir, towers, etc.)
	"TroopSpawned",    -- A troop was spawned on the field
	"TroopDied",       -- A troop was destroyed
	"TowerDamaged",    -- A tower took damage
	"TowerDestroyed",  -- A tower was destroyed
	"GameOver",        -- Match ended
	"ElixirUpdate",    -- Update elixir count
	"HandUpdate",      -- Update card hand
	"TimerUpdate",     -- Update match timer
}

function Remotes:Init()
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end

	for _, name in ipairs(remoteNames) do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
end

function Remotes:Get(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild("Remotes", 10)
	if folder then
		return folder:WaitForChild(name, 10)
	end
	warn("[Remotes] Could not find Remotes folder")
	return nil
end

return Remotes
