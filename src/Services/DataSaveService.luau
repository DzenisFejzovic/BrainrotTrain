local DataSaveService = {}

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local DATA_STORE_NAME = "PlayerDataV1"

-- Rate limiting configuration
local SAVE_COOLDOWN = 6 -- Minimum seconds between saves per player
local AUTO_SAVE_INTERVAL = 300 -- 5 minutes
local MAX_RETRIES = 3 -- Maximum retries for failed saves
local RETRY_DELAY = 2 -- Seconds between retries

local DEFAULT_DATA = {
	Coins = 0,
}

local dataStore = DataStoreService:GetDataStore(DATA_STORE_NAME)
local isSavingData = false
local autoSaveThreads = {}
local lastSaveTime = {} -- Track last save time per player
local pendingSaves = {} -- Track pending saves per player

local function createLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local Coins = Instance.new("IntValue")
	Coins.Name = "Coins"
	Coins.Value = DEFAULT_DATA.Coins
	Coins.Parent = leaderstats
end

local function loadPlayerData(player)
	local success, data = pcall(function()
		return dataStore:GetAsync(player.UserId)
	end)

	if success and data then
		return data
	else
		warn("Failed to load data for player " .. player.Name .. ". Using default data.")
		return table.clone(DEFAULT_DATA)
	end
end

local function savePlayerDataWithRetry(player, retries)
	retries = retries or 0

	local leaderstats = player:FindFirstChild("leaderstats")

	if not leaderstats then
		return false
	end

	local dataToSave = {}

	-- Save basic stats
	dataToSave.Coins = leaderstats:FindFirstChild("Coins") and leaderstats:FindFirstChild("Coins").Value
		or DEFAULT_DATA.Coins

	local success, err = pcall(function()
		dataStore:SetAsync(player.UserId, dataToSave)
	end)

	if not success then
		warn("Failed to save data for player " .. player.Name .. ": " .. tostring(err))

		-- Retry if we haven't exceeded max retries
		if retries < MAX_RETRIES then
			task.wait(RETRY_DELAY)
			return savePlayerDataWithRetry(player, retries + 1)
		else
			warn("Failed to save data after " .. MAX_RETRIES .. " retries for player " .. player.Name)
			return false
		end
	else
		print("Successfully saved data for player " .. player.Name .. " (Attempt " .. (retries + 1) .. ")")
		lastSaveTime[player.UserId] = tick()
		return true
	end
end

local function savePlayerData(player, force)
	-- Check if we're on cooldown (unless forced)
	if not force then
		local lastSave = lastSaveTime[player.UserId]
		if lastSave and (tick() - lastSave) < SAVE_COOLDOWN then
			-- Mark as pending to save later
			pendingSaves[player.UserId] = true
			return false
		end
	end

	-- Clear pending save flag
	pendingSaves[player.UserId] = nil

	return savePlayerDataWithRetry(player, 0)
end

local function setupAutoSave(player)
	autoSaveThreads[player.UserId] = true

	task.spawn(function()
		while autoSaveThreads[player.UserId] and Players:FindFirstChild(player.Name) do
			task.wait(AUTO_SAVE_INTERVAL)

			if Players:FindFirstChild(player.Name) then
				-- Check if there's a pending save
				if pendingSaves[player.UserId] then
					savePlayerData(player, false)
					print("Auto-saved pending data for player " .. player.Name)
				else
					-- Regular auto-save
					savePlayerData(player, false)
					print("Auto-saved data for player " .. player.Name)
				end
			end
		end
	end)
end

function DataSaveService.Handler()
	Players.PlayerAdded:Connect(function(player)
		createLeaderstats(player)

		local data = loadPlayerData(player)

		setupAutoSave(player)

		-- Load player data into leaderstats
		local leaderstats = player:WaitForChild("leaderstats")
		for statName, value in pairs(data) do
			local stat = leaderstats:FindFirstChild(statName)
			if stat then
				stat.Value = value
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		autoSaveThreads[player.UserId] = false

		-- Save with force flag to bypass cooldown
		DataSaveService:SavePlayerDataManually(player, true)

		-- Cleanup
		lastSaveTime[player.UserId] = nil
		pendingSaves[player.UserId] = nil
	end)

	game:BindToClose(function()
		isSavingData = true

		-- Save all players with a small delay between each to avoid overwhelming DataStore
		local players = Players:GetPlayers()
		for i, player in ipairs(players) do
			autoSaveThreads[player.UserId] = false
			DataSaveService:SavePlayerDataManually(player, true)

			-- Small delay between saves (except for last player)
			if i < #players then
				task.wait(0.5)
			end
		end

		isSavingData = false

		-- Cleanup
		lastSaveTime = {}
		pendingSaves = {}
	end)
end

function DataSaveService:SavePlayerDataManually(player, force)
	print("Manually saving data for " .. player.Name)
	return savePlayerData(player, force or false)
end

function DataSaveService:SaveAllPlayersData()
	local playersData = {}
	local players = Players:GetPlayers()

	for i, player in ipairs(players) do
		if DataSaveService:SavePlayerDataManually(player, false) then
			table.insert(playersData, player.Name)
		end

		-- Small delay between saves to avoid rate limiting
		if i < #players then
			task.wait(0.5)
		end
	end

	print("Successfully saved data for " .. #playersData .. " player(s)")
	return playersData
end

function DataSaveService:IsServerShuttingDown()
	return isSavingData
end

function DataSaveService:GetValue(player, statName)
	local leaderstats = player:FindFirstChild("leaderstats")

	if leaderstats then
		local stat = leaderstats:FindFirstChild(statName)
		if stat then
			return stat.Value
		end
	end

	return DEFAULT_DATA[statName]
end

function DataSaveService:SetValue(player, statName, value)
	local leaderstats = player:FindFirstChild("leaderstats")

	if leaderstats then
		local stat = leaderstats:FindFirstChild(statName)
		if stat then
			stat.Value = value
			return
		end
	end
end

return DataSaveService
