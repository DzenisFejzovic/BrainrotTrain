local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotService = {}

function PlotService.UnAssignPlot(plr)
	for _, v in pairs(workspace.plots:GetChildren()) do
		if v:GetAttribute("Owner") == plr.Name then
			v:SetAttribute("Owner", "")
			workspace:FindFirstChild(plr.Name .. "Plot"):Destroy()

			return
		end
	end
end

function PlotService.AssignPlot(plr)
	for _, v in pairs(workspace.plots:GetChildren()) do
		if v:GetAttribute("Owner") == "" then
			v:SetAttribute("Owner", plr.Name)
			local PlotFolder = Instance.new("Folder")
			PlotFolder.Name = plr.Name .. "Plot"
			PlotFolder.Parent = workspace
			return
		end
	end
end

function PlotService.GetPlot(plr)
	for _, v in pairs(workspace.plots:GetChildren()) do
		if v:GetAttribute("Owner") == plr.Name then
			return v
		end
	end
	return
end

function PlotService.GetPlotFolder(plr)
	local plotFolder = workspace:FindFirstChild(plr.Name .. "Plot")
	return plotFolder
end

function PlotService.LoadPlot(plr, plotData)
	-- local assignedPlot = nil
	-- for _, v in pairs(workspace.plots:GetChildren()) do
	-- 	if v:GetAttribute("Owner") == plr.Name then
	-- 		assignedPlot = v
	-- 		break
	-- 	end
	-- end

	-- if not assignedPlot then
	-- 	warn("No assigned plot found for", plr.Name)
	-- 	return
	-- end

	-- local plotFolder = workspace:FindFirstChild(plr.Name .. "Plot")

	-- if not plotFolder then
	-- 	plotFolder = Instance.new("Folder")
	-- 	plotFolder.Name = plr.Name .. "Plot"
	-- 	plotFolder.Parent = workspace
	-- end

	-- -- local center = getPlotCenter(assignedPlot)
	-- -- print("Plot center:", center.Position)
	-- -- print("Loading", #plotData, "items")

	-- for _, item in ipairs(plotData) do
	-- 	local attachment = Instance.new("Attachment")

	-- 	attachment.Name = item.Name
	-- 	attachment.Parent = assignedPlot
	-- 	attachment.Position = Vector3.new(item.Position.x, item.Position.y, item.Position.z)
	-- 	attachment.Orientation = Vector3.new(item.Rotation.x, item.Rotation.y, item.Rotation.z)

	-- 	local newPart = ReplicatedStorage.Assets.BuildingBlocks:FindFirstChild(item.Name):Clone()

	-- 	newPart:PivotTo(attachment.WorldCFrame)

	-- 	newPart.Parent = plotFolder

	-- 	if newPart.PrimaryPart then
	-- 		local attach = Instance.new("Attachment")
	-- 		attach.Name = newPart.Name
	-- 		attach.Parent = newPart.PrimaryPart
	-- 		attach.CFrame = newPart.PrimaryPart.CFrame:ToObjectSpace(newPart:GetPivot())
	-- 	end
	-- end
end

function PlotService.PlotSpawn(plr)
	for _, v in pairs(workspace.plots:GetChildren()) do
		if v:GetAttribute("Owner") == plr.Name then
			if plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
				plr.Character.HumanoidRootPart.CFrame = v.spawn.CFrame
			end
		end
	end
end

function PlotService.Handler() end

return PlotService
