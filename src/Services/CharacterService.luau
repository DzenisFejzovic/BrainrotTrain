local CharacterService = {}
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotService = require(script.Parent.PlotService)

local function awardBadge(player, id)
	local success, result = pcall(function()
		return BadgeService:AwardBadge(player.UserId, id)
	end)
	if not success then
		warn("Failed to award badge:", result)
	end
end

local function onCharacterAdded(plr, char)
	print("called char")
	task.delay(0.1, function()
		PlotService.PlotSpawn(plr)
	end)
	task.delay(1, function()
		PlotService.LoadPlot(plr)
	end)
end

function CharacterService.Handler()
	Players.PlayerAdded:Connect(function(plr)
		PlotService.AssignPlot(plr)
		-- awardBadge(plr, 649310342387475)
		print("?")

		-- Handle character that may already exist
		if plr.Character then
			onCharacterAdded(plr, plr.Character)
		end

		-- Listen for future character additions
		plr.CharacterAdded:Connect(function(char)
			onCharacterAdded(plr, char)
		end)
	end)
	-- Players.PlayerRemoving:Connect(function(plr)
	--  PlotService.UnAssignPlot(plr)
	-- end)
end

return CharacterService
