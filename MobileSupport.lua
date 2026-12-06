local MobileSupport = {}
do
	local UIS = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")

	local IS_MOBILE = UIS.TouchEnabled and not UIS.KeyboardEnabled
	do
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		if vp.X < 900 or vp.Y < 560 then IS_MOBILE = true end
	end

	local MIN_SCALE, MAX_SCALE = 0.34, 0.62
	local button, buttonGui, syncConn

	local function guiParent()
		if type(gethui) == "function" then
			local ok, hui = pcall(gethui)
			if ok and hui then return hui end
		end
		local ok, cg = pcall(function() return game:GetService("CoreGui") end)
		if ok and cg then return cg end
		return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end

	local function viewport()
		local cam = workspace.CurrentCamera
		return cam and cam.ViewportSize or Vector2.new(1280, 720)
	end

	local function fitScale(holder)
		local size = holder.AbsoluteSize
		local vp = viewport()
		if size.X <= 0 or size.Y <= 0 then return MAX_SCALE end
		local byWidth = (vp.X - 16) / size.X
		local byHeight = (vp.Y - 96) / size.Y
		return math.clamp(math.min(byWidth, byHeight, MAX_SCALE), MIN_SCALE, MAX_SCALE)
	end

	local function setOpen(holder, open)
		holder.Visible = open
		if button then
			button.BackgroundColor3 = open and Color3.fromRGB(122, 92, 255) or Color3.fromRGB(24, 24, 31)
		end
	end

	local function makeButton(Library, holder)
		if buttonGui then buttonGui:Destroy() end

		buttonGui = Instance.new("ScreenGui")
		buttonGui.Name = "HacksenseMenuButton"
		buttonGui.ResetOnSpawn = false
		buttonGui.IgnoreGuiInset = true
		buttonGui.DisplayOrder = 1000000
		buttonGui.Parent = guiParent()

		local size = IS_MOBILE and 54 or 40

		button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(size, size)
		button.Position = UDim2.new(1, -(size + 12), 0.5, -(size / 2))
		button.BackgroundColor3 = Color3.fromRGB(24, 24, 31)
		button.BackgroundTransparency = 0.15
		button.Text = "H"
		button.TextSize = IS_MOBILE and 20 or 16
		button.Font = Enum.Font.GothamBold
		button.TextColor3 = Color3.fromRGB(236, 236, 246)
		button.BorderSizePixel = 0
		button.AutoButtonColor = true
		button.Active = true
		button.ZIndex = 50
		button.Parent = buttonGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(70, 70, 88)
		stroke.Thickness = 1
		stroke.Parent = button

		local dragging, dragStart, startPos
		button.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			dragging = true
			dragStart = input.Position
			startPos = button.Position
		end)

		UIS.InputChanged:Connect(function(input)
			if not dragging then return end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then return end
			local delta = input.Position - dragStart
			button.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end)

		UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)

		button.Activated:Connect(function()
			local open = not holder.Visible
			local ok = pcall(function()
				Library:Toggle()
			end)
			if not ok or holder.Visible == not open then
				setOpen(holder, open)
			end
			setOpen(holder, holder.Visible)
		end)

		if syncConn then syncConn:Disconnect() end
		local last = holder.Visible
		local nextCheck = 0
		syncConn = RunService.Heartbeat:Connect(function()
			local now = os.clock()
			if now < nextCheck then return end
			nextCheck = now + 0.15
			if holder.Visible ~= last then
				last = holder.Visible
				setOpen(holder, last)
			end
		end)
	end

	function MobileSupport.Install(Library)
		if type(Library) ~= "table" or Library.__MobileSupport then return Library end
		Library.__MobileSupport = true

		local originalCreate = Library.CreateWindow
		if type(originalCreate) ~= "function" then return Library end

		Library.CreateWindow = function(self, config)
			local window = originalCreate(self, config)
			local holder = window and window.Holder
			if not holder then return window end

			local scale = Instance.new("UIScale")
			scale.Name = "MobileScale"
			scale.Scale = 1
			scale.Parent = holder

			if IS_MOBILE then
				holder.AnchorPoint = Vector2.new(0, 0)
				holder.Position = UDim2.fromOffset(8, 64)
				task.defer(function()
					scale.Scale = fitScale(holder)
				end)
			end

			makeButton(self, holder)

			local viewportConn = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
				task.defer(function()
					if IS_MOBILE then scale.Scale = fitScale(holder) end
				end)
			end)
			window._mobileViewportConn = viewportConn

			return window
		end

		return Library
	end
end

return MobileSupport
