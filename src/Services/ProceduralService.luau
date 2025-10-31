local ProceduralService = {}
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
--785

local maplistValue = ReplicatedStorage.MapList
local expansionHitbox = nil
local currentEndCFrame = nil
local isExpanding = false -- Debounce flag
local expandCooldown = 1 -- Reduced cooldown
local stagePositions = {} -- Track stage positions for optimal hitbox placement

-- Optimization variables
local BATCH_SIZE = 2 -- Number of stages to load simultaneously
local MAX_STAGES_BEHIND = 10 -- Maximum stages to keep behind player
local PRELOAD_DISTANCE = 5 -- How many stages ahead to preload assets
local loadedStages = {} -- Track loaded stages for cleanup
local preloadedAssets = {} -- Cache for preloaded assets

-- Function to create expansion hitbox 3 stages before the end for seamless generation
local function createExpansionHitbox()
	-- Remove existing hitbox if it exists
	if expansionHitbox then
		expansionHitbox:Destroy()
	end

	-- Calculate position 3 stages before the end
	local hitboxPosition
	if #stagePositions >= 3 then
		hitboxPosition = stagePositions[#stagePositions - 2] -- 3 stages before end
	else
		hitboxPosition = currentEndCFrame -- Fallback to end if not enough stages
	end

	-- Create new hitbox
	expansionHitbox = Instance.new("Part")
	expansionHitbox.Name = "ExpansionHitbox"
	expansionHitbox.Size = Vector3.new(650, 650, 650) -- Optimized size
	expansionHitbox.Transparency = 0.95 -- Almost invisible for seamless feel
	expansionHitbox.CanCollide = false
	expansionHitbox.BrickColor = BrickColor.new("Bright green")
	expansionHitbox.Material = Enum.Material.ForceField
	expansionHitbox.CFrame = hitboxPosition
	expansionHitbox.Anchored = true
	expansionHitbox.Parent = workspace.CurrentMap

	-- Add connection for touch detection with debounce
	local connection
	connection = expansionHitbox.Touched:Connect(function(hit)
		local humanoid = hit.Parent:FindFirstChild("Humanoid")
		if humanoid and not isExpanding then
			-- Set debounce flag
			isExpanding = true

			-- Player touched the hitbox, generate new stages
			print("Player touched expansion hitbox, generating new stages...")

			-- Destroy hitbox immediately to prevent multiple triggers
			if expansionHitbox then
				expansionHitbox:Destroy()
				expansionHitbox = nil
			end

			-- Use spawn to prevent blocking
			spawn(function()
				ProceduralService.ExtendMap()

				-- Reset debounce after cooldown
				wait(expandCooldown)
				isExpanding = false
			end)
		end
	end)
end

-- Helper function to preload stage assets asynchronously
local function preloadStageAssets(stageNumbers)
	spawn(function()
		local stages = ReplicatedStorage.Assets.Stages
		local assetsToPreload = {}

		for _, stageNumber in pairs(stageNumbers) do
			local stageModel = stages:FindFirstChild(tostring(stageNumber))
			if stageModel and not preloadedAssets[stageNumber] then
				-- Collect all descendants for preloading
				for _, descendant in pairs(stageModel:GetDescendants()) do
					if
						descendant:IsA("MeshPart")
						or descendant:IsA("Texture")
						or descendant:IsA("Decal")
						or descendant:IsA("Sound")
					then
						table.insert(assetsToPreload, descendant)
					end
				end
				preloadedAssets[stageNumber] = true
			end
		end

		if #assetsToPreload > 0 then
			local success, err = pcall(function()
				ContentProvider:PreloadAsync(assetsToPreload)
			end)
			if not success then
				warn("Failed to preload assets:", err)
			end
		end
	end)
end

-- Helper function to cleanup distant stages
local function cleanupDistantStages(playerPosition)
	spawn(function()
		local currentMap = workspace.CurrentMap
		local stagesToRemove = {}

		for i, stageData in pairs(loadedStages) do
			if stageData.stage and stageData.stage.Parent then
				local distance = (playerPosition - stageData.position.Position).Magnitude
				if distance > MAX_STAGES_BEHIND * 100 then -- Rough distance calculation
					table.insert(stagesToRemove, i)
					stageData.stage:Destroy()
				end
			end
		end

		-- Remove from tracking
		for _, index in pairs(stagesToRemove) do
			loadedStages[index] = nil
		end
	end)
end

-- Function to extend the map with new stages (optimized with batching and preloading)
function ProceduralService.ExtendMap()
	-- Generate smaller batch for smoother performance
	local randomNumbers = {}
	local stringLength = 4 -- Smaller batches for better performance

	for i = 1, stringLength do
		table.insert(randomNumbers, math.random(1, 3))
	end

	-- Preload assets for upcoming stages
	local futureStages = {}
	for i = 1, PRELOAD_DISTANCE do
		table.insert(futureStages, math.random(1, 3))
	end
	preloadStageAssets(futureStages)

	-- Append to existing maplist
	local currentSequence = maplistValue.Value
	local newSequence = table.concat(randomNumbers, ",")
	maplistValue.Value = currentSequence .. "," .. newSequence

	-- Build new stages starting from current end position
	local stages = ReplicatedStorage.Assets.Stages
	local currentMap = workspace.CurrentMap
	local stageCFrame = currentEndCFrame

	-- Get current stage count to continue numbering
	local stageCount = #currentMap:GetChildren() - 1 -- Subtract 1 for Start piece

	-- Build stages in batches for better performance
	local batchTasks = {}
	for i = 1, #randomNumbers, BATCH_SIZE do
		local batch = {}
		for j = i, math.min(i + BATCH_SIZE - 1, #randomNumbers) do
			table.insert(batch, { index = j, stageNumber = randomNumbers[j] })
		end
		table.insert(batchTasks, batch)
	end

	-- Process each batch
	local currentStageCFrame = stageCFrame
	for batchIndex, batch in pairs(batchTasks) do
		-- Process batch stages
		for _, stageData in pairs(batch) do
			local stageNumber = stageData.stageNumber
			local i = stageData.index

			-- Get the stage model
			local stageModel = stages:FindFirstChild(tostring(stageNumber))
			if not stageModel then
				warn("Stage model not found:", stageNumber)
				continue
			end

			-- Clone the stage
			local stageClone = stageModel:Clone()
			stageClone.Name = "Stage_" .. (stageCount + i)
			stageClone.Parent = currentMap

			-- Position the stage at the current CFrame
			if stageClone.PrimaryPart then
				stageClone:SetPrimaryPartCFrame(currentStageCFrame)

				-- Store position for hitbox calculation and cleanup tracking
				table.insert(stagePositions, currentStageCFrame)
				table.insert(loadedStages, {
					stage = stageClone,
					position = currentStageCFrame,
					stageNumber = stageCount + i,
				})

				-- Get the attachment for the next piece
				local nextAttachment = stageClone.PrimaryPart:FindFirstChild("Attachment")
				if nextAttachment then
					currentStageCFrame = nextAttachment.WorldCFrame
				else
					warn("No attachment found in stage:", stageNumber)
				end
			else
				warn("No PrimaryPart found in stage:", stageNumber)
			end
		end

		-- Yield after each batch instead of each stage
		if batchIndex < #batchTasks then
			RunService.Heartbeat:Wait()
		end
	end

	-- Update the end position and create new hitbox 3 stages before end
	currentEndCFrame = currentStageCFrame
	createExpansionHitbox()

	-- Cleanup distant stages if we have too many
	if #loadedStages > MAX_STAGES_BEHIND * 2 then
		local playerPosition = currentEndCFrame -- Use end position as reference
		cleanupDistantStages(playerPosition)
	end

	print("Extended map with new sequence:", newSequence)
end

function ProceduralService.Handler()
	-- Clear existing map pieces (except Start) and reset tracking
	local currentMap = workspace.CurrentMap
	for _, child in pairs(currentMap:GetChildren()) do
		if child.Name ~= "Start" then
			child:Destroy()
		end
	end

	-- Reset tracking variables
	stagePositions = {}
	loadedStages = {}
	preloadedAssets = {}

	-- Generate a random sequence of map pieces
	local randomNumbers = {}
	local stringLength = 4 -- You can adjust this range as needed

	for i = 1, stringLength do
		table.insert(randomNumbers, math.random(1, 3))
	end

	-- Preload assets for initial stages and upcoming ones
	preloadStageAssets(randomNumbers)
	local futureStages = {}
	for i = 1, PRELOAD_DISTANCE do
		table.insert(futureStages, math.random(1, 3))
	end
	preloadStageAssets(futureStages)

	-- Store the sequence in maplistValue as comma-separated string
	local randomString = table.concat(randomNumbers, ",")
	maplistValue.Value = randomString

	-- Build the actual map with position tracking using batching
	local stages = ReplicatedStorage.Assets.Stages
	local currentCFrame = currentMap.Start.Attachment.WorldCFrame

	-- Build stages in batches for better performance
	local batchTasks = {}
	for i = 1, #randomNumbers, BATCH_SIZE do
		local batch = {}
		for j = i, math.min(i + BATCH_SIZE - 1, #randomNumbers) do
			table.insert(batch, { index = j, stageNumber = randomNumbers[j] })
		end
		table.insert(batchTasks, batch)
	end

	-- Process each batch
	local currentStageCFrame = currentCFrame
	for batchIndex, batch in pairs(batchTasks) do
		-- Process batch stages
		for _, stageData in pairs(batch) do
			local stageNumber = stageData.stageNumber
			local i = stageData.index

			-- Get the stage model
			local stageModel = stages:FindFirstChild(tostring(stageNumber))
			if not stageModel then
				warn("Stage model not found:", stageNumber)
				continue
			end

			-- Clone the stage
			local stageClone = stageModel:Clone()
			stageClone.Name = "Stage_" .. i
			stageClone.Parent = currentMap

			-- Position the stage at the current CFrame
			if stageClone.PrimaryPart then
				stageClone:SetPrimaryPartCFrame(currentStageCFrame)

				-- Store position for hitbox calculation and cleanup tracking
				table.insert(stagePositions, currentStageCFrame)
				table.insert(loadedStages, {
					stage = stageClone,
					position = currentStageCFrame,
					stageNumber = i,
				})

				-- Get the attachment for the next piece
				local nextAttachment = stageClone.PrimaryPart:FindFirstChild("Attachment")
				if nextAttachment then
					currentStageCFrame = nextAttachment.WorldCFrame
				else
					warn("No attachment found in stage:", stageNumber)
				end
			else
				warn("No PrimaryPart found in stage:", stageNumber)
			end
		end

		-- Yield after each batch instead of each stage
		if batchIndex < #batchTasks then
			RunService.Heartbeat:Wait()
		end
	end

	-- Store the end position and create expansion hitbox 3 stages before end
	currentEndCFrame = currentStageCFrame
	createExpansionHitbox()

	print("Generated map with sequence:", randomString)
end

return ProceduralService
