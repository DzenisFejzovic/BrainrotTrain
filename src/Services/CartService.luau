local CartService = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local PlotService = require(script.Parent.PlotService)

local CartServiceEvent = ReplicatedStorage.Remotes.Events.CartService

function CartService.Listener()
	CartServiceEvent.OnServerEvent:Connect(function(plr, argtable)
		if argtable["Action"] == "launch" then
			print("?")
			local plot = PlotService.GetPlot(plr)
			local cart = plot:FindFirstChild("Cart")

			local cartClone = cart:Clone()
			cartClone.Name = plr.Name .. "_Cart"
			cartClone.Parent = workspace

			for _, v in cart:GetDescendants() do
				if v:IsA("Part") then
					v.Transparency = 1
					v.CanCollide = false
				end

				if v:IsA("Texture") then
					v.Transparency = 1
				end
			end

			local pos = cartClone.spawnPos.Position

			plr.Character:MoveTo(pos)

			TweenService:Create(
				cartClone.cart:FindFirstChild("PrismaticConstraint"),
				TweenInfo.new(3, Enum.EasingStyle.Quint),
				{ Velocity = 100 }
			):Play()
		elseif argtable["Action"] == "return" then
			local cart = workspace:FindFirstChild(plr.Name .. "_Cart")
			local plot = PlotService.GetPlot(plr)
			local ogcart = plot:FindFirstChild("Cart")

			PlotService.PlotSpawn(plr)

			for _, v in ogcart:GetDescendants() do
				if v:IsA("Part") and v.Name ~= "slidePart" and v.Name ~= "spawnPos" then
					v.Transparency = 0
					v.CanCollide = true
				end

				if v:IsA("Texture") then
					if v.Parent.Name == "BuildPlate" then
						v.Transparency = 0.25
					else
						v.Transparency = 0.6
					end
				end
			end

			cart:Destroy()
		end
	end)
end

function CartService.Handler()
	CartService.Listener()
end

return CartService
