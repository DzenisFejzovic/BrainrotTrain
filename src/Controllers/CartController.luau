local CartController = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CartServiceEvent = ReplicatedStorage.Remotes.Events.CartService

local launched = false

function CartController.Launch()
	if launched then
		print("?")
		CartServiceEvent:FireServer({ ["Action"] = "return" })
		launched = false
	else
		CartServiceEvent:FireServer({ ["Action"] = "launch" })
		print("?")
		launched = true
	end
end

function CartController.Handler() end

return CartController
