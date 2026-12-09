--[[
	skat/menu.luau - ImGui menu with tabs: ESP, AIM, AUTO, MOVEMENT, COMBAT, UNLOCK, KILLER, VISUAL, CONFIG
]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Menu = {}
Menu.__index = Menu

Menu.window = nil
Menu.tabs = {}
Menu.current_tab = 1
Menu.is_open = false
Menu.keybind = "RightShift"

-- Tab definitions
Menu.tab_definitions = {
	{name = "ESP", icon = "👁", id = "esp"},
	{name = "AIM", icon = "🎯", id = "aim"},
	{name = "AUTO", icon = "🤖", id = "auto"},
	{name = "MOVEMENT", icon = "🏃", id = "movement"},
	{name = "COMBAT", icon = "⚔️", id = "combat"},
	{name = "UNLOCK", icon = "🔓", id = "unlock"},
	{name = "KILLER", icon = "👹", id = "killer"},
	{name = "VISUAL", icon = "🎨", id = "visual"},
	{name = "CONFIG", icon = "⚙️", id = "config"},
}

function Menu:Initialize()
	self:CreateMenu()
	self:SetupKeybind()
	print("[skat/menu] Initialized")
end

function Menu:CreateMenu()
	-- Create ScreenGui
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "skat_menu"
	screenGui.DisplayOrder = 100
	screenGui.IgnoreGuiInset = true
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Main frame
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.new(0, 600, 0, 450)
	mainFrame.Position = UDim2.new(0.5, -300, 0.5, -225)
	mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	mainFrame.BorderSizePixel = 0
	mainFrame.Active = true
	mainFrame.Draggable = true
	mainFrame.Visible = false
	mainFrame.Parent = screenGui

	-- Rounded corners
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = mainFrame

	-- Border
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(60, 60, 70)
	stroke.Thickness = 1
	stroke.Parent = mainFrame

	-- Title bar
	local titleBar = Instance.new("Frame")
	titleBar.Name = "TitleBar"
	titleBar.Size = UDim2.new(1, 0, 0, 36)
	titleBar.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	titleBar.BorderSizePixel = 0
	titleBar.Parent = mainFrame

	local titleCorner = Instance.new("UICorner")
	titleCorner.CornerRadius = UDim.new(0, 8)
	titleCorner.Parent = titleBar

	-- Fix bottom corners of title bar
	local titleFix = Instance.new("Frame")
	titleFix.Size = UDim2.new(1, 0, 0, 8)
	titleFix.Position = UDim2.new(0, 0, 1, -8)
	titleFix.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	titleFix.BorderSizePixel = 0
	titleFix.Parent = titleBar

	-- Title text
	local titleText = Instance.new("TextLabel")
	titleText.Name = "Title"
	titleText.Size = UDim2.new(1, -20, 1, 0)
	titleText.Position = UDim2.new(0, 12, 0, 0)
	titleText.BackgroundTransparency = 1
	titleText.Text = "skat"
	titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleText.TextSize = 16
	titleText.Font = Enum.Font.GothamBold
	titleText.TextXAlignment = Enum.TextXAlignment.Left
	titleText.Parent = titleBar

	-- Version
	local versionText = Instance.new("TextLabel")
	versionText.Name = "Version"
	versionText.Size = UDim2.new(0, 60, 1, 0)
	versionText.Position = UDim2.new(1, -70, 0, 0)
	versionText.BackgroundTransparency = 1
	versionText.Text = "v1.0.0"
	versionText.TextColor3 = Color3.fromRGB(120, 120, 130)
	versionText.TextSize = 12
	versionText.Font = Enum.Font.Gotham
	versionText.TextXAlignment = Enum.TextXAlignment.Right
	versionText.Parent = titleBar

	-- Tab container
	local tabContainer = Instance.new("Frame")
	tabContainer.Name = "TabContainer"
	tabContainer.Size = UDim2.new(0, 140, 1, -36)
	tabContainer.Position = UDim2.new(0, 0, 0, 36)
	tabContainer.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	tabContainer.BorderSizePixel = 0
	tabContainer.Parent = mainFrame

	local tabList = Instance.new("UIListLayout")
	tabList.Padding = UDim.new(0, 2)
	tabList.Parent = tabContainer

	local tabPadding = Instance.new("UIPadding")
	tabPadding.PaddingLeft = UDim.new(0, 8)
	tabPadding.PaddingRight = UDim.new(0, 8)
	tabPadding.PaddingTop = UDim.new(0, 8)
	tabPadding.Parent = tabContainer

	-- Content container
	local contentContainer = Instance.new("Frame")
	contentContainer.Name = "ContentContainer"
	contentContainer.Size = UDim2.new(1, -140, 1, -36)
	contentContainer.Position = UDim2.new(0, 140, 0, 36)
	contentContainer.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	contentContainer.BorderSizePixel = 0
	contentContainer.Parent = mainFrame

	local contentCorner = Instance.new("UICorner")
	contentCorner.CornerRadius = UDim.new(0, 8)
	contentCorner.Parent = contentContainer

	-- Create tabs
	for i, tabDef in ipairs(self.tab_definitions) do
		self:CreateTabButton(tabContainer, tabDef, i)
		self:CreateTabContent(contentContainer, tabDef, i)
	end

	self.window = screenGui
	self.mainFrame = mainFrame
	self.tabContainer = tabContainer
	self.contentContainer = contentContainer

	-- Select first tab
	self:SelectTab(1)
end

function Menu:CreateTabButton(parent, tabDef, index)
	local button = Instance.new("TextButton")
	button.Name = "Tab_" .. tabDef.id
	button.Size = UDim2.new(1, 0, 0, 36)
	button.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	button.BorderSizePixel = 0
	button.Text = ""
	button.AutoButtonColor = false
	button.Parent = parent

	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 6)
	buttonCorner.Parent = button

	-- Icon
	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.Size = UDim2.new(0, 24, 1, 0)
	icon.Position = UDim2.new(0, 8, 0, 0)
	icon.BackgroundTransparency = 1
	icon.Text = tabDef.icon
	icon.TextSize = 18
	icon.Font = Enum.Font.Gotham
	icon.TextXAlignment = Enum.TextXAlignment.Center
	icon.Parent = button

	-- Label
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.new(1, -40, 1, 0)
	label.Position = UDim2.new(0, 36, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = tabDef.name
	label.TextColor3 = Color3.fromRGB(200, 200, 210)
	label.TextSize = 13
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = button

	-- Highlight (for active tab)
	local highlight = Instance.new("Frame")
	highlight.Name = "Highlight"
	highlight.Size = UDim2.new(0, 3, 1, -8)
	highlight.Position = UDim2.new(0, 0, 0, 4)
	highlight.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
	highlight.BorderSizePixel = 0
	highlight.Visible = false
	highlight.Parent = button

	local highlightCorner = Instance.new("UICorner")
	highlightCorner.CornerRadius = UDim.new(0, 2)
	highlightCorner.Parent = highlight

	button.MouseButton1Click:Connect(function()
		self:SelectTab(index)
	end)

	button.MouseEnter:Connect(function()
		if self.current_tab ~= index then
			button.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
		end
	end)

	button.MouseLeave:Connect(function()
		if self.current_tab ~= index then
			button.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
		end
	end)

	self.tabs[index] = {
		button = button,
		content = nil,
		def = tabDef,
		highlight = highlight,
	}
end

function Menu:CreateTabContent(parent, tabDef, index)
	local scrollFrame = Instance.new("ScrollingFrame")
	scrollFrame.Name = "Content_" .. tabDef.id
	scrollFrame.Size = UDim2.new(1, 0, 1, 0)
	scrollFrame.Position = UDim2.new(0, 0, 0, 0)
	scrollFrame.BackgroundTransparency = 1
	scrollFrame.BorderSizePixel = 0
	scrollFrame.ScrollBarThickness = 4
	scrollFrame.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 90)
	scrollFrame.Visible = false
	scrollFrame.Parent = parent

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 8)
	listLayout.Parent = scrollFrame

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 16)
	padding.PaddingRight = UDim.new(0, 16)
	padding.PaddingTop = UDim.new(0, 16)
	padding.PaddingBottom = UDim.new(0, 16)
	padding.Parent = scrollFrame

	-- Populate content based on tab
	self:PopulateTabContent(scrollFrame, tabDef.id)

	self.tabs[index].content = scrollFrame
end

function Menu:PopulateTabContent(scrollFrame, tabId)
	if tabId == "esp" then
		self:CreateESPTab(scrollFrame)
	elseif tabId == "aim" then
		self:CreateAimTab(scrollFrame)
	elseif tabId == "auto" then
		self:CreateAutoTab(scrollFrame)
	elseif tabId == "movement" then
		self:CreateMovementTab(scrollFrame)
	elseif tabId == "combat" then
		self:CreateCombatTab(scrollFrame)
	elseif tabId == "unlock" then
		self:CreateUnlockTab(scrollFrame)
	elseif tabId == "killer" then
		self:CreateKillerTab(scrollFrame)
	elseif tabId == "visual" then
		self:CreateVisualTab(scrollFrame)
	elseif tabId == "config" then
		self:CreateConfigTab(scrollFrame)
	end
end

function Menu:SelectTab(index)
	for i, tab in ipairs(self.tabs) do
		if i == index then
			tab.button.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
			tab.highlight.Visible = true
			tab.content.Visible = true
			tab.button.Label.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			tab.button.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
			tab.highlight.Visible = false
			tab.content.Visible = false
			tab.button.Label.TextColor3 = Color3.fromRGB(200, 200, 210)
		end
	end
	self.current_tab = index
end

function Menu:SetupKeybind()
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		local keyCode = Enum.KeyCode[self.keybind]
		if keyCode and input.KeyCode == keyCode then
			self:Toggle()
		elseif input.KeyCode == Enum.KeyCode.RightShift then
			self:Toggle()
		end
	end)
end

function Menu:Toggle()
	self.is_open = not self.is_open
	self.mainFrame.Visible = self.is_open

	if self.is_open then
		self.mainFrame.Position = UDim2.new(0.5, -300, 0.5, -225)
	end
end

-- UI Helper functions
function Menu:CreateSection(parent, title)
	local section = Instance.new("Frame")
	section.Name = "Section_" .. title:gsub("%s+", "_")
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
	section.BorderSizePixel = 0
	section.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = section

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(45, 45, 55)
	stroke.Thickness = 1
	stroke.Parent = section

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = section

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingTop = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 12)
	padding.Parent = section

	-- Title
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.Size = UDim2.new(1, 0, 0, 20)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = title
	titleLabel.TextColor3 = Color3.fromRGB(180, 180, 190)
	titleLabel.TextSize = 13
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = section

	return section
end

function Menu:CreateToggle(parent, text, configPath, callback)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 28)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -50, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(230, 230, 240)
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local toggle = Instance.new("TextButton")
	toggle.Size = UDim2.new(0, 40, 0, 22)
	toggle.Position = UDim2.new(1, -40, 0.5, -11)
	toggle.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
	toggle.BorderSizePixel = 0
	toggle.Text = ""
	toggle.AutoButtonColor = false
	toggle.Parent = frame

	local toggleCorner = Instance.new("UICorner")
	toggleCorner.CornerRadius = UDim.new(1, 0)
	toggleCorner.Parent = toggle

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = UDim2.new(0, 2, 0.5, -9)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.Parent = toggle

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob

	-- Initial state
	local enabled = self:GetConfig(configPath)
	if enabled then
		toggle.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
		knob.Position = UDim2.new(1, -20, 0.5, -9)
	end

	toggle.MouseButton1Click:Connect(function()
		enabled = not enabled
		self:SetConfig(configPath, enabled)

		if enabled then
			toggle.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
			knob:TweenPosition(UDim2.new(1, -20, 0.5, -9), "Out", "Quad", 0.15, true)
		else
			toggle.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
			knob:TweenPosition(UDim2.new(0, 2, 0.5, -9), "Out", "Quad", 0.15, true)
		end

		if callback then callback(enabled) end
	end)

	return frame
end

function Menu:CreateSlider(parent, text, configPath, min, max, default, suffix, callback)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 44)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 18)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(230, 230, 240)
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Size = UDim2.new(0, 50, 0, 18)
	valueLabel.Position = UDim2.new(1, -50, 0, 0)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = tostring(self:GetConfig(configPath) or default) .. (suffix or "")
	valueLabel.TextColor3 = Color3.fromRGB(180, 180, 190)
	valueLabel.TextSize = 12
	valueLabel.Font = Enum.Font.Gotham
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = frame

	local sliderBg = Instance.new("Frame")
	sliderBg.Size = UDim2.new(1, 0, 0, 6)
	sliderBg.Position = UDim2.new(0, 0, 0, 26)
	sliderBg.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	sliderBg.BorderSizePixel = 0
	sliderBg.Parent = frame

	local sliderBgCorner = Instance.new("UICorner")
	sliderBgCorner.CornerRadius = UDim.new(1, 0)
	sliderBgCorner.Parent = sliderBg

	local sliderFill = Instance.new("Frame")
	sliderFill.Size = UDim2.new(0, 0, 1, 0)
	sliderFill.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
	sliderFill.BorderSizePixel = 0
	sliderFill.Parent = sliderBg

	local sliderFillCorner = Instance.new("UICorner")
	sliderFillCorner.CornerRadius = UDim.new(1, 0)
	sliderFillCorner.Parent = sliderFill

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 14, 0, 14)
	knob.Position = UDim2.new(0, -7, 0.5, -7)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.Parent = sliderFill

	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob

	-- Initial value
	local currentValue = self:GetConfig(configPath) or default
	local percent = (currentValue - min) / (max - min)
	sliderFill.Size = UDim2.new(math.clamp(percent, 0, 1), 0, 1, 0)

	local dragging = false

	local function updateSlider(inputPos)
		local relativeX = inputPos.X - sliderBg.AbsolutePosition.X
		local percent = math.clamp(relativeX / sliderBg.AbsoluteSize.X, 0, 1)
		local value = min + (max - min) * percent
		value = math.floor(value * 100) / 100

		sliderFill.Size = UDim2.new(percent, 0, 1, 0)
		valueLabel.Text = tostring(value) .. (suffix or "")
		self:SetConfig(configPath, value)

		if callback then callback(value) end
	end

	sliderBg.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			updateSlider(input.Position)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			updateSlider(input.Position)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end)

	return frame
end

function Menu:CreateDropdown(parent, text, configPath, options, callback)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0, 150, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(230, 230, 240)
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local dropdown = Instance.new("TextButton")
	dropdown.Size = UDim2.new(0, 160, 0, 26)
	dropdown.Position = UDim2.new(1, -160, 0.5, -13)
	dropdown.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	dropdown.BorderSizePixel = 0
	dropdown.Text = ""
	dropdown.AutoButtonColor = false
	dropdown.Parent = frame

	local dropdownCorner = Instance.new("UICorner")
	dropdownCorner.CornerRadius = UDim.new(0, 6)
	dropdownCorner.Parent = dropdown

	local dropdownText = Instance.new("TextLabel")
	dropdownText.Size = UDim2.new(1, -30, 1, 0)
	dropdownText.Position = UDim2.new(0, 10, 0, 0)
	dropdownText.BackgroundTransparency = 1
	dropdownText.Text = self:GetConfig(configPath) or options[1]
	dropdownText.TextColor3 = Color3.fromRGB(230, 230, 240)
	dropdownText.TextSize = 12
	dropdownText.Font = Enum.Font.Gotham
	dropdownText.TextXAlignment = Enum.TextXAlignment.Left
	dropdownText.TextTruncate = Enum.TextTruncate.AtEnd
	dropdownText.Parent = dropdown

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -20, 0, 0)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▼"
	arrow.TextColor3 = Color3.fromRGB(180, 180, 190)
	arrow.TextSize = 10
	arrow.Font = Enum.Font.Gotham
	arrow.Parent = dropdown

	local isOpen = false
	local optionsFrame = nil

	dropdown.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		arrow.Text = isOpen and "▲" or "▼"

		if isOpen then
			optionsFrame = Instance.new("Frame")
			optionsFrame.Size = UDim2.new(0, 160, 0, #options * 26)
			optionsFrame.Position = UDim2.new(0, dropdown.AbsolutePosition.X - frame.AbsolutePosition.X, 0, dropdown.AbsolutePosition.Y - frame.AbsolutePosition.Y + 28)
			optionsFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
			optionsFrame.BorderSizePixel = 0
			optionsFrame.ZIndex = 10
			optionsFrame.Parent = frame

			local optionsCorner = Instance.new("UICorner")
			optionsCorner.CornerRadius = UDim.new(0, 6)
			optionsCorner.Parent = optionsFrame

			local optionsStroke = Instance.new("UIStroke")
			optionsStroke.Color = Color3.fromRGB(60, 60, 70)
			optionsStroke.Thickness = 1
			optionsStroke.Parent = optionsFrame

			local optionsLayout = Instance.new("UIListLayout")
			optionsLayout.Parent = optionsFrame

			for i, option in ipairs(options) do
				local optButton = Instance.new("TextButton")
				optButton.Size = UDim2.new(1, 0, 0, 26)
				optButton.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
				optButton.BorderSizePixel = 0
				optButton.Text = option
				optButton.TextColor3 = Color3.fromRGB(230, 230, 240)
				optButton.TextSize = 12
				optButton.Font = Enum.Font.Gotham
				optButton.AutoButtonColor = false
				optButton.ZIndex = 11
				optButton.Parent = optionsFrame

				if option == dropdownText.Text then
					optButton.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
				end

				optButton.MouseButton1Click:Connect(function()
					dropdownText.Text = option
					self:SetConfig(configPath, option)
					isOpen = false
					arrow.Text = "▼"
					optionsFrame:Destroy()
					if callback then callback(option) end
				end)
			end
		else
			if optionsFrame then optionsFrame:Destroy() end
		end
	end)

	-- Close on click outside
	UserInputService.InputBegan:Connect(function(input)
		if isOpen and input.UserInputType == Enum.UserInputType.MouseButton1 then
			if optionsFrame and not optionsFrame:IsAncestorOf(game.Players.LocalPlayer:GetMouse().Target) then
				isOpen = false
				arrow.Text = "▼"
				if optionsFrame then optionsFrame:Destroy() end
			end
		end
	end)

	return frame
end

function Menu:CreateKeybind(parent, text, configPath, callback)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -120, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(230, 230, 240)
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local keybindBtn = Instance.new("TextButton")
	keybindBtn.Size = UDim2.new(0, 100, 0, 26)
	keybindBtn.Position = UDim2.new(1, -100, 0.5, -13)
	keybindBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	keybindBtn.BorderSizePixel = 0
	keybindBtn.Text = self:GetConfig(configPath) or "None"
	keybindBtn.TextColor3 = Color3.fromRGB(230, 230, 240)
	keybindBtn.TextSize = 12
	keybindBtn.Font = Enum.Font.Gotham
	keybindBtn.AutoButtonColor = false
	keybindBtn.Parent = frame

	local keybindCorner = Instance.new("UICorner")
	keybindCorner.CornerRadius = UDim.new(0, 6)
	keybindCorner.Parent = keybindBtn

	local waiting = false

	keybindBtn.MouseButton1Click:Connect(function()
		waiting = true
		keybindBtn.Text = "Press key..."
		keybindBtn.TextColor3 = Color3.fromRGB(0, 170, 255)
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if waiting and not gameProcessed then
			local keyName = input.KeyCode.Name
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				keyName = "MouseButton1"
			elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
				keyName = "MouseButton2"
			end

			keybindBtn.Text = keyName
			keybindBtn.TextColor3 = Color3.fromRGB(230, 230, 240)
			self:SetConfig(configPath, keyName)
			waiting = false

			if callback then callback(keyName) end
		end
	end)

	return frame
end

function Menu:CreateColorPicker(parent, text, configPath, callback)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 32)
	frame.BackgroundTransparency = 1
	frame.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -50, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(230, 230, 240)
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local colorBtn = Instance.new("TextButton")
	colorBtn.Size = UDim2.new(0, 40, 0, 26)
	colorBtn.Position = UDim2.new(1, -40, 0.5, -13)
	colorBtn.BackgroundColor3 = Color3.new(unpack(self:GetConfig(configPath) or {1, 1, 1, 1}))
	colorBtn.BorderSizePixel = 0
	colorBtn.Text = ""
	colorBtn.AutoButtonColor = false
	colorBtn.Parent = frame

	local colorCorner = Instance.new("UICorner")
	colorCorner.CornerRadius = UDim.new(0, 6)
	colorCorner.Parent = colorBtn

	-- Simple color picker - cycle through presets
	local presets = {
		{1, 1, 1, 1}, -- White
		{1, 0, 0, 1}, -- Red
		{0, 1, 0, 1}, -- Green
		{0, 0, 1, 1}, -- Blue
		{1, 1, 0, 1}, -- Yellow
		{1, 0, 1, 1}, -- Magenta
		{0, 1, 1, 1}, -- Cyan
		{1, 0.5, 0, 1}, -- Orange
		{0.5, 0, 1, 1}, -- Purple
	}

	local currentIndex = 1
	for i, preset in ipairs(presets) do
		local current = self:GetConfig(configPath)
		if current and math.abs(current[1] - preset[1]) < 0.01 and math.abs(current[2] - preset[2]) < 0.01 then
			currentIndex = i
			break
		end
	end

	colorBtn.MouseButton1Click:Connect(function()
		currentIndex = currentIndex + 1
		if currentIndex > #presets then currentIndex = 1 end

		local color = presets[currentIndex]
		colorBtn.BackgroundColor3 = Color3.new(unpack(color))
		self:SetConfig(configPath, color)

		if callback then callback(color) end
	end)

	return frame
end

function Menu:GetConfig(path)
	if not _G.skat_config then return nil end
	local keys = string.split(path, ".")
	local value = _G.skat_config
	for _, key in ipairs(keys) do
		if type(value) == "table" and value[key] ~= nil then
			value = value[key]
		else
			return nil
		end
	end
	return value
end

function Menu:SetConfig(path, value)
	if not _G.skat_config then return end
	local keys = string.split(path, ".")
	local tbl = _G.skat_config
	for i = 1, #keys - 1 do
		local key = keys[i]
		if type(tbl[key]) ~= "table" then
			tbl[key] = {}
		end
		tbl = tbl[key]
	end
	tbl[keys[#keys]] = value
end

-- Tab content creators
function Menu:CreateESPTab(parent)
	-- Master toggle
	self:CreateToggle(parent, "Enable ESP", "esp.enabled")

	-- Players section
	local playersSection = self:CreateSection(parent, "Players")
	self:CreateToggle(playersSection, "Enabled", "esp.players.enabled")
	self:CreateToggle(playersSection, "Boxes", "esp.players.boxes")
	self:CreateToggle(playersSection, "Skeletons", "esp.players.skeletons")
	self:CreateToggle(playersSection, "Names", "esp.players.names")
	self:CreateToggle(playersSection, "Health", "esp.players.health")
	self:CreateToggle(playersSection, "Distance", "esp.players.distance")
	self:CreateToggle(playersSection, "Tracers", "esp.players.tracers")
	self:CreateToggle(playersSection, "Team Check", "esp.players.team_check")
	self:CreateSlider(playersSection, "Max Distance", "esp.players.max_distance", 100, 10000, 5000, "m")
	self:CreateColorPicker(playersSection, "Enemy Color", "esp.players.color_enemy")
	self:CreateColorPicker(playersSection, "Friendly Color", "esp.players.color_friendly")

	-- Killers section
	local killersSection = self:CreateSection(parent, "Killers")
	self:CreateToggle(killersSection, "Enabled", "esp.killers.enabled")
	self:CreateToggle(killersSection, "Boxes", "esp.killers.boxes")
	self:CreateToggle(killersSection, "Skeletons", "esp.killers.skeletons")
	self:CreateToggle(killersSection, "Names", "esp.killers.names")
	self:CreateToggle(killersSection, "Health", "esp.killers.health")
	self:CreateToggle(killersSection, "Distance", "esp.killers.distance")
	self:CreateSlider(killersSection, "Max Distance", "esp.killers.max_distance", 100, 10000, 5000, "m")
	self:CreateColorPicker(killersSection, "Color", "esp.killers.color")

	-- Items section
	local itemsSection = self:CreateSection(parent, "Items")
	self:CreateToggle(itemsSection, "Enabled", "esp.items.enabled")
	self:CreateToggle(itemsSection, "Weapons", "esp.items.weapons")
	self:CreateToggle(itemsSection, "Tools", "esp.items.tools")
	self:CreateToggle(itemsSection, "Collectibles", "esp.items.collectibles")
	self:CreateSlider(itemsSection, "Max Distance", "esp.items.max_distance", 100, 5000, 2000, "m")
	self:CreateColorPicker(itemsSection, "Color", "esp.items.color")

	-- Doors section
	local doorsSection = self:CreateSection(parent, "Doors")
	self:CreateToggle(doorsSection, "Enabled", "esp.doors.enabled")
	self:CreateToggle(doorsSection, "Show Cost", "esp.doors.show_cost")
	self:CreateSlider(doorsSection, "Max Distance", "esp.doors.max_distance", 100, 5000, 1000, "m")
	self:CreateColorPicker(doorsSection, "Locked Color", "esp.doors.color_locked")
	self:CreateColorPicker(doorsSection, "Unlocked Color", "esp.doors.color_unlocked")

	-- Perks section
	local perksSection = self:CreateSection(parent, "Perks")
	self:CreateToggle(perksSection, "Enabled", "esp.perks.enabled")
	self:CreateToggle(perksSection, "Show Cost", "esp.perks.show_cost")
	self:CreateSlider(perksSection, "Max Distance", "esp.perks.max_distance", 100, 5000, 1000, "m")
	self:CreateColorPicker(perksSection, "Available Color", "esp.perks.color_available")
	self:CreateColorPicker(perksSection, "Owned Color", "esp.perks.color_owned")
	self:CreateColorPicker(perksSection, "Locked Color", "esp.perks.color_locked")

	-- Mystery Boxes section
	local boxesSection = self:CreateSection(parent, "Mystery Boxes")
	self:CreateToggle(boxesSection, "Enabled", "esp.mystery_boxes.enabled")
	self:CreateToggle(boxesSection, "Show Cost", "esp.mystery_boxes.show_cost")
	self:CreateSlider(boxesSection, "Max Distance", "esp.mystery_boxes.max_distance", 100, 5000, 2000, "m")
	self:CreateColorPicker(boxesSection, "Color", "esp.mystery_boxes.color")

	-- Power section
	local powerSection = self:CreateSection(parent, "Power")
	self:CreateToggle(powerSection, "Enabled", "esp.power.enabled")
	self:CreateSlider(powerSection, "Max Distance", "esp.power.max_distance", 100, 10000, 5000, "m")
	self:CreateColorPicker(powerSection, "On Color", "esp.power.color_on")
	self:CreateColorPicker(powerSection, "Off Color", "esp.power.color_off")

	-- Teleporter section
	local teleporterSection = self:CreateSection(parent, "Teleporter")
	self:CreateToggle(teleporterSection, "Enabled", "esp.teleporter.enabled")
	self:CreateToggle(teleporterSection, "Show Cost", "esp.teleporter.show_cost")
	self:CreateSlider(teleporterSection, "Max Distance", "esp.teleporter.max_distance", 100, 10000, 5000, "m")
	self:CreateColorPicker(teleporterSection, "Color", "esp.teleporter.color")

	-- Traps section
	local trapsSection = self:CreateSection(parent, "Traps")
	self:CreateToggle(trapsSection, "Enabled", "esp.traps.enabled")
	self:CreateToggle(trapsSection, "Show Cost", "esp.traps.show_cost")
	self:CreateSlider(trapsSection, "Max Distance", "esp.traps.max_distance", 100, 5000, 1000, "m")
	self:CreateColorPicker(trapsSection, "Color", "esp.traps.color")
end

function Menu:CreateAimTab(parent)
	-- Aimbot section
	local aimbotSection = self:CreateSection(parent, "Aimbot")
	self:CreateToggle(aimbotSection, "Enabled", "aimbot.enabled")
	self:CreateKeybind(aimbotSection, "Key", "aimbot.key")
	self:CreateToggle(aimbotSection, "Hold Key", "aimbot.hold_key")
	self:CreateSlider(aimbotSection, "FOV", "aimbot.fov", 10, 500, 100, "px")
	self:CreateToggle(aimbotSection, "Show FOV Circle", "aimbot.fov_circle")
	self:CreateColorPicker(aimbotSection, "FOV Color", "aimbot.fov_color")
	self:CreateSlider(aimbotSection, "Smoothing", "aimbot.smoothing", 0.01, 1, 0.1, "")
	self:CreateDropdown(aimbotSection, "Smoothing Method", "aimbot.smoothing_method", {"linear", "exponential"})
	self:CreateDropdown(aimbotSection, "Target Part", "aimbot.target_part", {"Head", "HumanoidRootPart", "Closest"})
	self:CreateToggle(aimbotSection, "Target Players", "aimbot.target_players")
	self:CreateToggle(aimbotSection, "Target Killers", "aimbot.target_killers")
	self:CreateToggle(aimbotSection, "Team Check", "aimbot.team_check")
	self:CreateToggle(aimbotSection, "Wall Check", "aimbot.wall_check")
	self:CreateToggle(aimbotSection, "Visibility Check", "aimbot.visibility_check")
	self:CreateToggle(aimbotSection, "Prediction", "aimbot.prediction")
	self:CreateDropdown(aimbotSection, "Prediction Method", "aimbot.prediction_method", {"linear", "gravity"})
	self:CreateSlider(aimbotSection, "Bullet Speed", "aimbot.bullet_speed", 100, 5000, 1000, "")
	self:CreateSlider(aimbotSection, "Max Distance", "aimbot.max_distance", 100, 10000, 5000, "m")
	self:CreateToggle(aimbotSection, "Ignore Friends", "aimbot.ignore_friends")
	self:CreateToggle(aimbotSection, "Ignore ForceField", "aimbot.ignore_forcefield")
	self:CreateToggle(aimbotSection, "Ignore Dead", "aimbot.ignore_dead")
	self:CreateToggle(aimbotSection, "Humanize", "aimbot.humanize")
	self:CreateSlider(aimbotSection, "Humanize Factor", "aimbot.humanize_factor", 0, 1, 0.1, "")

	-- Triggerbot section
	local triggerSection = self:CreateSection(parent, "Triggerbot")
	self:CreateToggle(triggerSection, "Enabled", "triggerbot.enabled")
	self:CreateKeybind(triggerSection, "Key", "triggerbot.key")
	self:CreateToggle(triggerSection, "Hold Key", "triggerbot.hold_key")
	self:CreateSlider(triggerSection, "Delay", "triggerbot.delay", 0, 100, 0, "ms")
	self:CreateSlider(triggerSection, "Random Delay", "triggerbot.delay_random", 0, 100, 0, "ms")
	self:CreateToggle(triggerSection, "Target Players", "triggerbot.target_players")
	self:CreateToggle(triggerSection, "Target Killers", "triggerbot.target_killers")
	self:CreateToggle(triggerSection, "Team Check", "triggerbot.team_check")
	self:CreateToggle(triggerSection, "Wall Check", "triggerbot.wall_check")
	self:CreateToggle(triggerSection, "Ignore Friends", "triggerbot.ignore_friends")
	self:CreateToggle(triggerSection, "Ignore ForceField", "triggerbot.ignore_forcefield")
end

function Menu:CreateAutoTab(parent)
	-- Master toggle
	self:CreateToggle(parent, "Enable Auto", "auto.enabled")

	-- Doors
	local doorsSection = self:CreateSection(parent, "Doors")
	self:CreateToggle(doorsSection, "Enabled", "auto.doors.enabled")
	self:CreateToggle(doorsSection, "Auto Buy", "auto.doors.auto_buy")
	self:CreateSlider(doorsSection, "Max Cost", "auto.doors.max_cost", 100, 50000, 10000, "pts")
	self:CreateToggle(doorsSection, "Only When Power On", "auto.doors.only_when_power_on")

	-- Weapons
	local weaponsSection = self:CreateSection(parent, "Weapons")
	self:CreateToggle(weaponsSection, "Enabled", "auto.weapons.enabled")
	self:CreateToggle(weaponsSection, "Auto Buy", "auto.weapons.auto_buy")
	self:CreateToggle(weaponsSection, "Auto PAP", "auto.weapons.auto_pap")
	self:CreateSlider(weaponsSection, "Max Cost", "auto.weapons.max_cost", 100, 100000, 50000, "pts")

	-- Perks
	local perksSection = self:CreateSection(parent, "Perks")
	self:CreateToggle(perksSection, "Enabled", "auto.perks.enabled")
	self:CreateToggle(perksSection, "Auto Buy", "auto.perks.auto_buy")
	self:CreateSlider(perksSection, "Max Perks", "auto.perks.max_perks", 1, 8, 4, "")
	self:CreateToggle(perksSection, "Only When Power On", "auto.perks.only_when_power_on")

	-- Mystery Box
	local boxSection = self:CreateSection(parent, "Mystery Box")
	self:CreateToggle(boxSection, "Enabled", "auto.mystery_box.enabled")
	self:CreateToggle(boxSection, "Auto Roll", "auto.mystery_box.auto_roll")
	self:CreateSlider(boxSection, "Max Rolls", "auto.mystery_box.max_rolls", 1, 50, 10, "")
	self:CreateSlider(boxSection, "Max Cost/Roll", "auto.mystery_box.max_cost_per_roll", 100, 10000, 1000, "pts")

	-- Power
	local powerSection = self:CreateSection(parent, "Power")
	self:CreateToggle(powerSection, "Enabled", "auto.power.enabled")
	self:CreateToggle(powerSection, "Auto Turn On", "auto.power.auto_turn_on")

	-- Teleporter
	local teleporterSection = self:CreateSection(parent, "Teleporter")
	self:CreateToggle(teleporterSection, "Enabled", "auto.teleporter.enabled")
	self:CreateToggle(teleporterSection, "Auto Use", "auto.teleporter.auto_use")
	self:CreateSlider(teleporterSection, "Min Round", "auto.teleporter.min_round", 1, 100, 10, "")

	-- Traps
	local trapsSection = self:CreateSection(parent, "Traps")
	self:CreateToggle(trapsSection, "Enabled", "auto.traps.enabled")
	self:CreateToggle(trapsSection, "Auto Activate", "auto.traps.auto_activate")
	self:CreateSlider(trapsSection, "Max Cost", "auto.traps.max_cost", 100, 20000, 5000, "pts")
	self:CreateToggle(trapsSection, "Only When Power On", "auto.traps.only_when_power_on")

	-- Revive
	local reviveSection = self:CreateSection(parent, "Revive")
	self:CreateToggle(reviveSection, "Enabled", "auto.revive.enabled")
	self:CreateToggle(reviveSection, "Auto Revive", "auto.revive.auto_revive")
	self:CreateSlider(reviveSection, "Range", "auto.revive.range", 10, 200, 50, "m")
end

function Menu:CreateMovementTab(parent)
	self:CreateToggle(parent, "Enable Movement", "movement.enabled")

	-- Speed
	local speedSection = self:CreateSection(parent, "Speed")
	self:CreateToggle(speedSection, "Enabled", "movement.speed.enabled")
	self:CreateSlider(speedSection, "Speed", "movement.speed.speed", 16, 200, 50, "")
	self:CreateKeybind(speedSection, "Key", "movement.speed.key")
	self:CreateDropdown(speedSection, "Method", "movement.speed.method", {"WalkSpeed", "CFrame", "Velocity"})

	-- Fly
	local flySection = self:CreateSection(parent, "Fly")
	self:CreateToggle(flySection, "Enabled", "movement.fly.enabled")
	self:CreateSlider(flySection, "Speed", "movement.fly.speed", 50, 500, 100, "")
	self:CreateKeybind(flySection, "Key", "movement.fly.key")
	self:CreateDropdown(flySection, "Method", "movement.fly.method", {"BodyVelocity", "CFrame", "Velocity"})
	self:CreateSlider(flySection, "Vertical Speed", "movement.fly.vertical_speed", 10, 200, 50, "")

	-- Noclip
	local noclipSection = self:CreateSection(parent, "Noclip")
	self:CreateToggle(noclipSection, "Enabled", "movement.noclip.enabled")
	self:CreateKeybind(noclipSection, "Key", "movement.noclip.key")

	-- Infinite Jump
	local ijSection = self:CreateSection(parent, "Infinite Jump")
	self:CreateToggle(ijSection, "Enabled", "movement.infinite_jump.enabled")

	-- Godmode
	local gmSection = self:CreateSection(parent, "Godmode")
	self:CreateToggle(gmSection, "Enabled", "movement.godmode.enabled")
	self:CreateDropdown(gmSection, "Method", "movement.godmode.method", {"HealthChanged", "StateEnabled", "ForceField"})

	-- No Fall Damage
	local nfdSection = self:CreateSection(parent, "No Fall Damage")
	self:CreateToggle(nfdSection, "Enabled", "movement.no_fall_damage.enabled")
end

function Menu:CreateCombatTab(parent)
	self:CreateToggle(parent, "Enable Combat", "combat.enabled")

	-- Infinite Ammo
	local iaSection = self:CreateSection(parent, "Infinite Ammo")
	self:CreateToggle(iaSection, "Enabled", "combat.infinite_ammo.enabled")

	-- No Recoil
	local nrSection = self:CreateSection(parent, "No Recoil")
	self:CreateToggle(nrSection, "Enabled", "combat.no_recoil.enabled")
	self:CreateDropdown(nrSection, "Method", "combat.no_recoil.method", {"Camera", "Viewmodel", "Both"})

	-- No Spread
	local nsSection = self:CreateSection(parent, "No Spread")
	self:CreateToggle(nsSection, "Enabled", "combat.no_spread.enabled")

	-- Rapid Fire
	local rfSection = self:CreateSection(parent, "Rapid Fire")
	self:CreateToggle(rfSection, "Enabled", "combat.rapid_fire.enabled")
	self:CreateSlider(rfSection, "Rate Multiplier", "combat.rapid_fire.rate_multiplier", 1, 10, 3, "x")

	-- Instant Reload
	local irSection = self:CreateSection(parent, "Instant Reload")
	self:CreateToggle(irSection, "Enabled", "combat.instant_reload.enabled")

	-- Auto Reload
	local arSection = self:CreateSection(parent, "Auto Reload")
	self:CreateToggle(arSection, "Enabled", "combat.auto_reload.enabled")

	-- Always Headshot
	local ahSection = self:CreateSection(parent, "Always Headshot")
	self:CreateToggle(ahSection, "Enabled", "combat.always_headshot.enabled")
	self:CreateDropdown(ahSection, "Method", "combat.always_headshot.method", {"SilentAim", "HitboxExpansion"})

	-- Bullet Tracers
	local btSection = self:CreateSection(parent, "Bullet Tracers")
	self:CreateToggle(btSection, "Enabled", "combat.bullet_tracers.enabled")
	self:CreateColorPicker(btSection, "Color", "combat.bullet_tracers.color")
	self:CreateSlider(btSection, "Lifetime", "combat.bullet_tracers.lifetime", 0.5, 10, 2, "s")

	-- Hit Sound
	local hsSection = self:CreateSection(parent, "Hit Sound")
	self:CreateToggle(hsSection, "Enabled", "combat.hit_sound.enabled")
	self:CreateSlider(hsSection, "Volume", "combat.hit_sound.volume", 0, 1, 1, "")

	-- Hit Marker
	local hmSection = self:CreateSection(parent, "Hit Marker")
	self:CreateToggle(hmSection, "Enabled", "combat.hit_marker.enabled")
	self:CreateColorPicker(hmSection, "Color", "combat.hit_marker.color")
	self:CreateSlider(hmSection, "Size", "combat.hit_marker.size", 5, 30, 10, "")
	self:CreateSlider(hmSection, "Duration", "combat.hit_marker.duration", 0.1, 2, 0.3, "s")
end

function Menu:CreateUnlockTab(parent)
	self:CreateToggle(parent, "Enable Unlock", "unlock.enabled")

	local skinsSection = self:CreateSection(parent, "Skins")
	self:CreateToggle(skinsSection, "Enabled", "unlock.skins.enabled")
	self:CreateToggle(skinsSection, "Unlock All", "unlock.skins.all")

	local killersSection = self:CreateSection(parent, "Killers")
	self:CreateToggle(killersSection, "Enabled", "unlock.killers.enabled")
	self:CreateToggle(killersSection, "Unlock All", "unlock.killers.all")

	local weaponsSection = self:CreateSection(parent, "Weapons")
	self:CreateToggle(weaponsSection, "Enabled", "unlock.weapons.enabled")
	self:CreateToggle(weaponsSection, "Unlock All", "unlock.weapons.all")

	local gamepassesSection = self:CreateSection(parent, "Gamepasses")
	self:CreateToggle(gamepassesSection, "Enabled", "unlock.gamepasses.enabled")
	self:CreateToggle(gamepassesSection, "Unlock All", "unlock.gamepasses.all")
end

function Menu:CreateKillerTab(parent)
	self:CreateToggle(parent, "Enable Killer Features", "killer.enabled")

	-- ESP
	local espSection = self:CreateSection(parent, "ESP (Survivors)")
	self:CreateToggle(espSection, "Enabled", "killer.esp.enabled")
	self:CreateToggle(espSection, "Survivors Only", "killer.esp.survivors_only")
	self:CreateToggle(espSection, "Boxes", "killer.esp.boxes")
	self:CreateToggle(espSection, "Skeletons", "killer.esp.skeletons")
	self:CreateToggle(espSection, "Names", "killer.esp.names")
	self:CreateToggle(espSection, "Health", "killer.esp.health")
	self:CreateToggle(espSection, "Distance", "killer.esp.distance")
	self:CreateSlider(espSection, "Max Distance", "killer.esp.max_distance", 100, 10000, 5000, "m")
	self:CreateColorPicker(espSection, "Color", "killer.esp.color")

	-- Aimbot
	local aimSection = self:CreateSection(parent, "Aimbot")
	self:CreateToggle(aimSection, "Enabled", "killer.aimbot.enabled")
	self:CreateKeybind(aimSection, "Key", "killer.aimbot.key")
	self:CreateSlider(aimSection, "FOV", "killer.aimbot.fov", 10, 500, 150, "px")
	self:CreateSlider(aimSection, "Smoothing", "killer.aimbot.smoothing", 0.01, 1, 0.05, "")
	self:CreateDropdown(aimSection, "Target Part", "killer.aimbot.target_part", {"Head", "HumanoidRootPart", "Closest"})
	self:CreateToggle(aimSection, "Prediction", "killer.aimbot.prediction")
	self:CreateToggle(aimSection, "Wall Check", "killer.aimbot.wall_check")

	-- Instant Kill
	local ikSection = self:CreateSection(parent, "Instant Kill")
	self:CreateToggle(ikSection, "Enabled", "killer.instant_kill.enabled")
	self:CreateSlider(ikSection, "Range", "killer.instant_kill.range", 10, 500, 100, "m")

	-- Ability Spam
	local abilSection = self:CreateSection(parent, "Ability Spam (Juggernaut)")
	self:CreateToggle(abilSection, "Enabled", "killer.ability_spam.enabled")
	self:CreateToggle(abilSection, "LockDoor", "killer.ability_spam.lockdoor")
	self:CreateToggle(abilSection, "RageMode", "killer.ability_spam.ragemode")
	self:CreateToggle(abilSection, "Blackout", "killer.ability_spam.blackout")

	-- No Attack Cooldown
	local nacSection = self:CreateSection(parent, "No Attack Cooldown")
	self:CreateToggle(nacSection, "Enabled", "killer.no_attack_cooldown.enabled")

	-- Infinite Secondary
	local isSection = self:CreateSection(parent, "Infinite Secondary")
	self:CreateToggle(isSection, "Enabled", "killer.infinite_secondary.enabled")

	-- Teleport to Target
	local tttSection = self:CreateSection(parent, "Teleport to Target")
	self:CreateToggle(tttSection, "Enabled", "killer.teleport_to_target.enabled")
	self:CreateKeybind(tttSection, "Key", "killer.teleport_to_target.key")
end

function Menu:CreateVisualTab(parent)
	self:CreateToggle(parent, "Enable Visuals", "visual.enabled")

	-- Fullbright
	local fbSection = self:CreateSection(parent, "Fullbright")
	self:CreateToggle(fbSection, "Enabled", "visual.fullbright.enabled")
	self:CreateSlider(fbSection, "Brightness", "visual.fullbright.brightness", 0, 10, 2, "")
	self:CreateColorPicker(fbSection, "Ambient", "visual.fullbright.ambient")

	-- No Fog
	local nfSection = self:CreateSection(parent, "No Fog")
	self:CreateToggle(nfSection, "Enabled", "visual.no_fog.enabled")

	-- No Shadows
	local nsSection = self:CreateSection(parent, "No Shadows")
	self:CreateToggle(nsSection, "Enabled", "visual.no_shadows.enabled")

	-- FOV Changer
	local fovSection = self:CreateSection(parent, "FOV Changer")
	self:CreateToggle(fovSection, "Enabled", "visual.fov_changer.enabled")
	self:CreateSlider(fovSection, "FOV", "visual.fov_changer.fov", 50, 180, 120, "°")

	-- Third Person
	local tpSection = self:CreateSection(parent, "Third Person")
	self:CreateToggle(tpSection, "Enabled", "visual.third_person.enabled")
	self:CreateSlider(tpSection, "Distance", "visual.third_person.distance", 5, 50, 10, "m")
	self:CreateKeybind(tpSection, "Toggle Key", "visual.third_person.key")

	-- Freelook
	local flSection = self:CreateSection(parent, "Freelook")
	self:CreateToggle(flSection, "Enabled", "visual.freelook.enabled")
	self:CreateKeybind(flSection, "Key", "visual.freelook.key")

	-- Crosshair
	local chSection = self:CreateSection(parent, "Crosshair")
	self:CreateToggle(chSection, "Enabled", "visual.crosshair.enabled")
	self:CreateDropdown(chSection, "Type", "visual.crosshair.type", {"dot", "cross", "circle", "dynamic"})
	self:CreateColorPicker(chSection, "Color", "visual.crosshair.color")
	self:CreateSlider(chSection, "Size", "visual.crosshair.size", 2, 20, 5, "px")
	self:CreateSlider(chSection, "Gap", "visual.crosshair.gap", 0, 20, 3, "px")
	self:CreateSlider(chSection, "Thickness", "visual.crosshair.thickness", 1, 5, 2, "px")

	-- Hitbox Visualizer
	local hvSection = self:CreateSection(parent, "Hitbox Visualizer")
	self:CreateToggle(hvSection, "Enabled", "visual.hitbox_visualizer.enabled")
	self:CreateColorPicker(hvSection, "Color", "visual.hitbox_visualizer.color")
	self:CreateToggle(hvSection, "Show Head", "visual.hitbox_visualizer.show_head")
	self:CreateToggle(hvSection, "Show Torso", "visual.hitbox_visualizer.show_torso")
	self:CreateToggle(hvSection, "Show Limbs", "visual.hitbox_visualizer.show_limbs")
	self:CreateToggle(hvSection, "Wireframe", "visual.hitbox_visualizer.wireframe")

	-- Bullet Tracers
	local btSection = self:CreateSection(parent, "Bullet Tracers")
	self:CreateToggle(btSection, "Enabled", "visual.bullet_tracers.enabled")
	self:CreateColorPicker(btSection, "Color", "visual.bullet_tracers.color")
	self:CreateSlider(btSection, "Lifetime", "visual.bullet_tracers.lifetime", 0.5, 10, 3, "s")

	-- Impact Effects
	local ieSection = self:CreateSection(parent, "Impact Effects")
	self:CreateToggle(ieSection, "Enabled", "visual.impact_effects.enabled")
	self:CreateColorPicker(ieSection, "Color", "visual.impact_effects.color")
	self:CreateSlider(ieSection, "Size", "visual.impact_effects.size", 0.1, 2, 0.5, "")

	-- Remove Blur
	local rbSection = self:CreateSection(parent, "Remove Blur")
	self:CreateToggle(rbSection, "Enabled", "visual.remove_blur.enabled")

	-- Show Hidden UI
	local shuSection = self:CreateSection(parent, "Show Hidden UI")
	self:CreateToggle(shuSection, "Enabled", "visual.show_hidden_ui.enabled")

	-- Viewmodel Chams
	local vmcSection = self:CreateSection(parent, "Viewmodel Chams")
	self:CreateToggle(vmcSection, "Enabled", "visual.viewmodel_chams.enabled")
	self:CreateColorPicker(vmcSection, "Color", "visual.viewmodel_chams.color")
	self:CreateDropdown(vmcSection, "Material", "visual.viewmodel_chams.material", {"ForceField", "Neon", "Glass", "Plastic"})
end

function Menu:CreateConfigTab(parent)
	local generalSection = self:CreateSection(parent, "General")
	self:CreateKeybind(generalSection, "Menu Key", "menu_key")
	self:CreateToggle(generalSection, "Enabled", "enabled")

	local saveLoadSection = self:CreateSection(parent, "Config Management")

	local saveBtn = Instance.new("TextButton")
	saveBtn.Size = UDim2.new(0, 120, 0, 30)
	saveBtn.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
	saveBtn.BorderSizePixel = 0
	saveBtn.Text = "Save Config"
	saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	saveBtn.TextSize = 13
	saveBtn.Font = Enum.Font.GothamMedium
	saveBtn.Parent = saveLoadSection

	local saveCorner = Instance.new("UICorner")
	saveCorner.CornerRadius = UDim.new(0, 6)
	saveCorner.Parent = saveBtn

	saveBtn.MouseButton1Click:Connect(function()
		if _G.skat_config_obj then
			_G.skat_config_obj:Save()
		end
		saveBtn.Text = "Saved!"
		task.wait(1)
		saveBtn.Text = "Save Config"
	end)

	local loadBtn = Instance.new("TextButton")
	loadBtn.Size = UDim2.new(0, 120, 0, 30)
	loadBtn.Position = UDim2.new(0, 130, 0, 0)
	loadBtn.BackgroundColor3 = Color3.fromRGB(50, 150, 50)
	loadBtn.BorderSizePixel = 0
	loadBtn.Text = "Load Config"
	loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	loadBtn.TextSize = 13
	loadBtn.Font = Enum.Font.GothamMedium
	loadBtn.Parent = saveLoadSection

	local loadCorner = Instance.new("UICorner")
	loadCorner.CornerRadius = UDim.new(0, 6)
	loadCorner.Parent = loadBtn

	loadBtn.MouseButton1Click:Connect(function()
		if _G.skat_config_obj then
			_G.skat_config_obj:Load()
		end
		loadBtn.Text = "Loaded!"
		task.wait(1)
		loadBtn.Text = "Load Config"
	end)

	local resetBtn = Instance.new("TextButton")
	resetBtn.Size = UDim2.new(0, 120, 0, 30)
	resetBtn.Position = UDim2.new(0, 260, 0, 0)
	resetBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	resetBtn.BorderSizePixel = 0
	resetBtn.Text = "Reset Config"
	resetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	resetBtn.TextSize = 13
	resetBtn.Font = Enum.Font.GothamMedium
	resetBtn.Parent = saveLoadSection

	local resetCorner = Instance.new("UICorner")
	resetCorner.CornerRadius = UDim.new(0, 6)
	resetCorner.Parent = resetBtn

	resetBtn.MouseButton1Click:Connect(function()
		if _G.skat_config_obj then
			_G.skat_config_obj:Reset()
		end
		resetBtn.Text = "Reset!"
		task.wait(1)
		resetBtn.Text = "Reset Config"
	end)

	-- Info
	local infoSection = self:CreateSection(parent, "Info")
	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, 0, 0, 60)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text = "skat v1.0.0\nSurvive and Kill the Killers in Area 51 Toolkit\nInternal Lua Script Hub"
	infoLabel.TextColor3 = Color3.fromRGB(150, 150, 160)
	infoLabel.TextSize = 12
	infoLabel.Font = Enum.Font.Gotham
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.TextYAlignment = Enum.TextYAlignment.Top
	infoLabel.Parent = infoSection
end

function Menu:Cleanup()
	if self.window then
		self.window:Destroy()
	end
	self.tabs = {}
	print("[skat/menu] Cleaned up")
end

return Menu