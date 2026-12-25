local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.CullinansChatBypassCleanup) == "function" then
	pcall(env.CullinansChatBypassCleanup)
end

local IMAGES_BASE = "https://raw.githubusercontent.com/yoaredev/updflt/main/"
local CHAR_IMAGE_FILE = "file_00000000b770820eb7a5ef6b9b578103.png"
local BANNER_IMAGE_FILE = "file_000000002418820e88887ce9c27623a8.png"
local TYPE_SOUND_ID = "rbxassetid://9120386436"

local FONT_MAIN = Enum.Font.Cartoon
local Palette = {
	Bg = Color3.fromRGB(0, 0, 0),
	Surface = Color3.fromRGB(8, 8, 10),
	SurfaceAlt = Color3.fromRGB(16, 16, 20),
	Track = Color3.fromRGB(24, 24, 28),
	White = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(155, 158, 170),
	VerifiedBlue = Color3.fromRGB(29, 155, 240),
	OnColor = Color3.fromRGB(46, 204, 113),
	DangerColor = Color3.fromRGB(235, 77, 75),
	WarnColor = Color3.fromRGB(255, 214, 10),
}

local function getSafeGuiParent()
	if type(gethui) == "function" then
		local ok, res = pcall(gethui)
		if ok and res then return res end
	end
	local okCore = pcall(function()
		local _ = CoreGui.Name
	end)
	if okCore then
		return CoreGui
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function loadRemoteFile(remoteName, localName)
	if not (type(writefile) == "function" and type(getcustomasset) == "function" and type(isfile) == "function") then
		return nil, nil
	end
	local folder = "CullinansChatBypass"
	local path = folder .. "/" .. localName
	local bytes
	local ok, asset = pcall(function()
		if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(folder) then
			makefolder(folder)
		end
		local okGet, data = pcall(function()
			return game:HttpGet(IMAGES_BASE .. remoteName)
		end)
		if okGet and type(data) == "string" and #data > 100 then
			writefile(path, data)
			bytes = data
		end
		if not isfile(path) then return nil end
		if not bytes and type(readfile) == "function" then
			bytes = readfile(path)
		end
		return getcustomasset(path)
	end)
	if ok and asset then return asset, bytes end
	return nil, nil
end

local function pngSize(data)
	if type(data) ~= "string" or #data < 24 or data:sub(2, 4) ~= "PNG" then return nil end
	local function u32(i)
		local b1, b2, b3, b4 = data:byte(i, i + 3)
		return b1 * 16777216 + b2 * 65536 + b3 * 256 + b4
	end
	return u32(17), u32(21)
end

local function tw(obj, t, props, style)
	local tweenObj = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tweenObj:Play()
	return tweenObj
end

local LucideLib = nil
local pendingIcons = {}

local function setLucideIcon(imgLabel, iconName, sizePx, customColor)
	imgLabel.BackgroundTransparency = 1
	imgLabel.ImageColor3 = customColor or Palette.White
	if LucideLib and type(LucideLib.GetAsset) == "function" then
		local ok, asset = pcall(LucideLib.GetAsset, iconName, sizePx or 48)
		if ok and asset then
			imgLabel.Image = asset.Url
			imgLabel.ImageRectSize = asset.ImageRectSize
			imgLabel.ImageRectOffset = asset.ImageRectOffset
			return
		end
	end
	table.insert(pendingIcons, { img = imgLabel, name = iconName, size = sizePx or 48 })
end

task.spawn(function()
	local url = "https://github.com/latte-soft/lucide-roblox/releases/latest/download/lucide-roblox.luau"
	local ok, res = pcall(function()
		local loader = loadstring or load
		if type(loader) == "function" then
			return loader(game:HttpGet(url))()
		end
		return nil
	end)
	if ok and type(res) == "table" and type(res.GetAsset) == "function" then
		LucideLib = res
		for _, item in ipairs(pendingIcons) do
			if item.img and item.img.Parent then
				local okIcon, asset = pcall(LucideLib.GetAsset, item.name, item.size)
				if okIcon and asset then
					item.img.Image = asset.Url
					item.img.ImageRectSize = asset.ImageRectSize
					item.img.ImageRectOffset = asset.ImageRectOffset
				end
			end
		end
		table.clear(pendingIcons)
	end
end)

local charAsset, charBytes
local bannerAsset, bannerBytes
local assetsReady = false

task.spawn(function()
	local done = 0
	task.spawn(function()
		charAsset, charBytes = loadRemoteFile(CHAR_IMAGE_FILE, "cb_char.png")
		done += 1
	end)
	task.spawn(function()
		bannerAsset, bannerBytes = loadRemoteFile(BANNER_IMAGE_FILE, "cb_banner.png")
		done += 1
	end)
	local t0 = tick()
	while done < 2 and tick() - t0 < 10 do
		task.wait(0.05)
	end
	assetsReady = true
end)

local introGui

local function playIntro(onFinished)
	local parent = getSafeGuiParent()
	local old = parent:FindFirstChild("CullinansChatBypassIntro")
	if old then old:Destroy() end

	local gui = Instance.new("ScreenGui")
	gui.Name = "CullinansChatBypassIntro"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 999999
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	introGui = gui

	local skipped = false

	local typeSound = Instance.new("Sound")
	typeSound.SoundId = TYPE_SOUND_ID
	typeSound.Volume = 0.25
	typeSound.Parent = gui

	local function playKeyClick()
		pcall(function()
			typeSound.PlaybackSpeed = math.random(96, 106) / 100
			typeSound:Play()
		end)
	end

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BackgroundTransparency = 1
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local skipText = Instance.new("TextButton")
	skipText.AnchorPoint = Vector2.new(1, 1)
	skipText.Position = UDim2.new(1, -24, 1, -20)
	skipText.Size = UDim2.new(0, 70, 0, 28)
	skipText.BackgroundTransparency = 1
	skipText.BorderSizePixel = 0
	skipText.Font = FONT_MAIN
	skipText.Text = "Pular"
	skipText.TextSize = 18
	skipText.TextColor3 = Palette.White
	skipText.TextTransparency = 1
	skipText.TextXAlignment = Enum.TextXAlignment.Right
	skipText.AutoButtonColor = false
	skipText.ZIndex = 10
	skipText.Parent = bg

	skipText.Activated:Connect(function()
		skipped = true
	end)

	local function holdFor(t)
		local t0 = tick()
		while not skipped and tick() - t0 < t do
			task.wait(0.02)
		end
	end

	tw(bg, 0.4, {BackgroundTransparency = 0})
	tw(skipText, 0.4, {TextTransparency = 0})

	local tWait = tick()
	while not assetsReady and tick() - tWait < 8 and not skipped do
		task.wait(0.05)
	end

	local charRatio, bannerRatio = 1, 1.4
	if charBytes then
		local w, h = pngSize(charBytes)
		if w and h and h > 0 then charRatio = w / h end
	end
	if bannerBytes then
		local w, h = pngSize(bannerBytes)
		if w and h and h > 0 then bannerRatio = w / h end
	end

	local function aspect(parentObj, ratio)
		local ar = Instance.new("UIAspectRatioConstraint")
		ar.AspectRatio = ratio
		ar.AspectType = Enum.AspectType.FitWithinMaxSize
		ar.Parent = parentObj
	end

	local part1 = Instance.new("CanvasGroup")
	part1.Size = UDim2.new(1, 0, 1, 0)
	part1.BackgroundTransparency = 1
	part1.GroupTransparency = 0
	part1.Parent = bg

	local hasLeft = false
	local charVisual, charScale
	if charAsset then
		hasLeft = true
		local img = Instance.new("ImageLabel")
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0.18, 0, 0.5, 0)
		img.Size = UDim2.new(0.36, 0, 0.76, 0)
		img.BackgroundTransparency = 1
		img.Image = charAsset
		img.ImageTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = part1
		aspect(img, charRatio)

		charScale = Instance.new("UIScale")
		charScale.Scale = 0.85
		charScale.Parent = img
		charVisual = img
	end

	local textBox = Instance.new("Frame")
	textBox.AnchorPoint = Vector2.new(0.5, 0.5)
	textBox.Position = hasLeft and UDim2.new(0.66, 0, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0)
	textBox.Size = hasLeft and UDim2.new(0.48, 0, 0, 0) or UDim2.new(0.75, 0, 0, 0)
	textBox.AutomaticSize = Enum.AutomaticSize.Y
	textBox.BackgroundTransparency = 1
	textBox.Parent = part1

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 14)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = textBox

	local messages = {
		{ text = "OLA!", size = 40 },
		{ text = "Universal Chat Bypass carregado.", size = 20 },
		{ text = "by cullinans • Escreva livremente!", size = 20 },
	}

	local textLabels = {}
	for i, msg in ipairs(messages) do
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.BackgroundTransparency = 1
		l.Text = msg.text
		l.MaxVisibleGraphemes = 0
		l.TextSize = msg.size
		l.TextColor3 = Palette.White
		l.Font = FONT_MAIN
		l.TextWrapped = true
		l.TextTransparency = 0
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.LayoutOrder = i
		l.Parent = textBox
		textLabels[i] = { label = l, fullText = msg.text }
	end

	local finalBanner, finalBannerScale
	if bannerAsset then
		finalBanner = Instance.new("ImageLabel")
		finalBanner.AnchorPoint = Vector2.new(0.5, 0.5)
		finalBanner.Position = UDim2.new(0.5, 0, 0.5, 0)
		finalBanner.Size = UDim2.new(0.66, 0, 0.7, 0)
		finalBanner.BackgroundTransparency = 1
		finalBanner.Image = bannerAsset
		finalBanner.ScaleType = Enum.ScaleType.Fit
		finalBanner.ImageTransparency = 1
		finalBanner.Parent = bg
		aspect(finalBanner, bannerRatio)

		finalBannerScale = Instance.new("UIScale")
		finalBannerScale.Scale = 0.72
		finalBannerScale.Parent = finalBanner
	end

	holdFor(0.2)
	if not skipped and charVisual then
		tw(charVisual, 0.6, {
			ImageTransparency = 0,
			Position = UDim2.new(0.24, 0, 0.5, 0),
		})
		if charScale then
			tw(charScale, 0.6, {Scale = 1}, Enum.EasingStyle.Back)
		end
		holdFor(0.45)
	end

	for i, item in ipairs(textLabels) do
		if skipped then break end
		local count = 0
		for first, last in utf8.graphemes(item.fullText) do
			if skipped then break end
			count += 1
			item.label.MaxVisibleGraphemes = count
			local ch = item.fullText:sub(first, last)
			if ch ~= " " then
				playKeyClick()
			end
			local extra = (ch == "." or ch == "!" or ch == ",") and 0.12 or 0
			holdFor(0.03 + extra)
		end
		if i < #textLabels and not skipped then
			holdFor(0.55)
		end
	end

	holdFor(1.2)

	if not skipped and finalBanner then
		tw(part1, 0.4, {GroupTransparency = 1})
		holdFor(0.42)
		tw(finalBanner, 0.45, {ImageTransparency = 0})
		tw(finalBannerScale, 0.6, {Scale = 1}, Enum.EasingStyle.Back)
		holdFor(2.2)
	end

	tw(part1, 0.3, {GroupTransparency = 1})
	if finalBanner then tw(finalBanner, 0.3, {ImageTransparency = 1}) end
	tw(skipText, 0.3, {TextTransparency = 1})
	task.wait(0.32)

	tw(bg, 0.4, {BackgroundTransparency = 1})
	task.wait(0.42)

	gui:Destroy()
	if introGui == gui then introGui = nil end
	if onFinished then onFinished() end
end

local alive = true
local parentGui = getSafeGuiParent()
local oldMain = parentGui:FindFirstChild("CullinansChatBypass_UI")
if oldMain then oldMain:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "CullinansChatBypass_UI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

local NotifHolder = Instance.new("Frame")
NotifHolder.Size = UDim2.new(0, 276, 1, -24)
NotifHolder.Position = UDim2.new(1, -290, 0, 12)
NotifHolder.BackgroundTransparency = 1
NotifHolder.ZIndex = 80
NotifHolder.Parent = ScreenGui

local NotifLayout = Instance.new("UIListLayout")
NotifLayout.SortOrder = Enum.SortOrder.LayoutOrder
NotifLayout.VerticalAlignment = Enum.VerticalAlignment.Top
NotifLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
NotifLayout.Padding = UDim.new(0, 8)
NotifLayout.Parent = NotifHolder

local function Notify(title, message, duration, iconName, barColor)
	if not alive then return end
	duration = duration or 2.8
	iconName = iconName or "bell"
	barColor = barColor or Palette.White

	local Toast = Instance.new("Frame")
	Toast.Size = UDim2.new(0, 272, 0, 58)
	Toast.BackgroundColor3 = Palette.Bg
	Toast.BackgroundTransparency = 0.02
	Toast.BorderSizePixel = 0
	Toast.ClipsDescendants = true
	Toast.ZIndex = 81
	Toast.Parent = NotifHolder
	Instance.new("UICorner", Toast).CornerRadius = UDim.new(0, 11)

	local IconBox = Instance.new("Frame")
	IconBox.Size = UDim2.new(0, 32, 0, 32)
	IconBox.Position = UDim2.new(0, 11, 0.5, -16)
	IconBox.BackgroundColor3 = Palette.SurfaceAlt
	IconBox.BorderSizePixel = 0
	IconBox.ZIndex = 82
	IconBox.Parent = Toast
	Instance.new("UICorner", IconBox).CornerRadius = UDim.new(0, 8)

	local Ic = Instance.new("ImageLabel")
	Ic.Size = UDim2.new(0, 17, 0, 17)
	Ic.Position = UDim2.new(0.5, -8.5, 0.5, -8.5)
	Ic.ZIndex = 83
	Ic.Parent = IconBox
	setLucideIcon(Ic, iconName, 48, barColor)

	local TitleLbl = Instance.new("TextLabel")
	TitleLbl.Size = UDim2.new(1, -56, 0, 19)
	TitleLbl.Position = UDim2.new(0, 51, 0, 8)
	TitleLbl.BackgroundTransparency = 1
	TitleLbl.Font = FONT_MAIN
	TitleLbl.Text = title
	TitleLbl.TextColor3 = Palette.White
	TitleLbl.TextSize = 14
	TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	TitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	TitleLbl.ZIndex = 82
	TitleLbl.Parent = Toast

	local MsgLbl = Instance.new("TextLabel")
	MsgLbl.Size = UDim2.new(1, -56, 0, 18)
	MsgLbl.Position = UDim2.new(0, 51, 0, 28)
	MsgLbl.BackgroundTransparency = 1
	MsgLbl.Font = FONT_MAIN
	MsgLbl.Text = message
	MsgLbl.TextColor3 = Palette.Muted
	MsgLbl.TextSize = 12
	MsgLbl.TextXAlignment = Enum.TextXAlignment.Left
	MsgLbl.TextTruncate = Enum.TextTruncate.AtEnd
	MsgLbl.ZIndex = 82
	MsgLbl.Parent = Toast

	local Progress = Instance.new("Frame")
	Progress.Size = UDim2.new(1, 0, 0, 2)
	Progress.Position = UDim2.new(0, 0, 1, -2)
	Progress.BackgroundColor3 = barColor
	Progress.BorderSizePixel = 0
	Progress.ZIndex = 83
	Progress.Parent = Toast

	local tScale = Instance.new("UIScale")
	tScale.Scale = 0.88
	tScale.Parent = Toast
	tw(tScale, 0.24, {Scale = 1}, Enum.EasingStyle.Back)

	TweenService:Create(Progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Size = UDim2.new(0, 0, 0, 2)
	}):Play()

	task.delay(duration, function()
		if Toast and Toast.Parent then
			local out = TweenService:Create(Toast, TweenInfo.new(0.22), {
				BackgroundTransparency = 1,
				Size = UDim2.new(0, 272, 0, 0)
			})
			out:Play()
			out.Completed:Wait()
			Toast:Destroy()
		end
	end)
end

local State = {
	Mode = "Hybrid",
	AutoHookChat = false,
	AntiSpam = true,
	History = {},
}

local HomoglyphMap = {
	["a"] = "а", ["A"] = "А",
	["c"] = "с", ["C"] = "С",
	["e"] = "е", ["E"] = "Е",
	["i"] = "і", ["I"] = "І",
	["j"] = "ј", ["J"] = "Ј",
	["o"] = "о", ["O"] = "О",
	["p"] = "р", ["P"] = "Р",
	["s"] = "ѕ", ["S"] = "Ѕ",
	["x"] = "х", ["X"] = "Х",
	["y"] = "у", ["Y"] = "Ү",
	["B"] = "В", ["H"] = "Н",
	["K"] = "К", ["M"] = "М",
	["T"] = "Т",
	["á"] = "а́", ["à"] = "а̀", ["â"] = "а̂", ["ã"] = "а̃",
	["é"] = "е́", ["ê"] = "е̂",
	["í"] = "і́",
	["ó"] = "о́", ["ô"] = "о̂", ["õ"] = "о̃",
	["ç"] = "с̧", ["Ç"] = "С̧",
}

local StylishMap = {
	["a"] = "𝐚", ["b"] = "𝐛", ["c"] = "𝐜", ["d"] = "𝐝", ["e"] = "𝐞",
	["f"] = "𝐟", ["g"] = "𝐠", ["h"] = "𝐡", ["i"] = "𝐢", ["j"] = "𝐣",
	["k"] = "𝐤", ["l"] = "𝐥", ["m"] = "𝐦", ["n"] = "𝐧", ["o"] = "𝐨",
	["p"] = "𝐩", ["q"] = "𝐪", ["r"] = "𝐫", ["s"] = "𝐬", ["t"] = "𝐭",
	["u"] = "𝐮", ["v"] = "𝐯", ["w"] = "𝐰", ["x"] = "𝐱", ["y"] = "𝐲",
	["z"] = "𝐳",
	["A"] = "𝐀", ["B"] = "𝐁", ["C"] = "𝐂", ["D"] = "𝐃", ["E"] = "𝐄",
	["F"] = "𝐅", ["G"] = "𝐆", ["H"] = "𝐇", ["I"] = "𝐈", ["J"] = "𝐉",
	["K"] = "𝐊", ["L"] = "𝐋", ["M"] = "𝐌", ["N"] = "𝐍", ["O"] = "𝐎",
	["P"] = "𝐏", ["Q"] = "𝐐", ["R"] = "𝐑", ["S"] = "𝐒", ["T"] = "𝐓",
	["U"] = "𝐔", ["V"] = "𝐕", ["W"] = "𝐖", ["X"] = "𝐗", ["Y"] = "𝐘",
	["Z"] = "𝐙",
}

local InvisibleTokens = {
	"\u{200B}",
	"\u{200C}",
	"\u{2060}",
	"\u{FEFF}",
}

local lastSaltIndex = 0
local function getAntiSpamSuffix()
	if not State.AntiSpam then return "" end
	lastSaltIndex = (lastSaltIndex % #InvisibleTokens) + 1
	local nextIdx = (lastSaltIndex % #InvisibleTokens) + 1
	return InvisibleTokens[lastSaltIndex] .. InvisibleTokens[nextIdx]
end

local function TransformMessage(rawText, mode)
	if type(rawText) ~= "string" then return "" end
	local trimmed = rawText:gsub("^%s+", ""):gsub("%s+$", "")
	if trimmed == "" then return "" end

	mode = mode or State.Mode
	local out = {}
	local charIndex = 0

	for first, last in utf8.graphemes(trimmed) do
		local ch = trimmed:sub(first, last)
		charIndex += 1

		if ch == " " then
			if mode == "Accent" then
				table.insert(out, "  ")
			else
				table.insert(out, " ")
			end
		else
			if mode == "Hybrid" then
				local mapped = HomoglyphMap[ch] or ch
				table.insert(out, mapped)
				if charIndex % 2 == 1 then
					table.insert(out, "\u{200B}")
				end
			elseif mode == "Homoglyph" then
				table.insert(out, HomoglyphMap[ch] or ch)
			elseif mode == "Invisible" then
				table.insert(out, ch)
				table.insert(out, "\u{200B}")
			elseif mode == "Accent" then
				local mapped = HomoglyphMap[ch] or ch
				table.insert(out, mapped)
				if ch:match("%a") then
					table.insert(out, "\u{034F}")
				end
			elseif mode == "Bold" then
				table.insert(out, StylishMap[ch] or ch)
			else
				table.insert(out, HomoglyphMap[ch] or ch)
			end
		end
	end

	return table.concat(out) .. getAntiSpamSuffix()
end

local isSendingProgrammatic = false

local function SendToRobloxChat(finalText)
	if not finalText or finalText == "" then return false end
	isSendingProgrammatic = true
	local sent = false

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local textChannels = TextChatService:FindFirstChild("TextChannels")
			local general = textChannels and (textChannels:FindFirstChild("RBXGeneral") or textChannels:FindFirstChildWhichIsA("TextChannel"))
			if general then
				general:SendAsync(finalText)
				sent = true
			end
		end
	end)

	if not sent then
		pcall(function()
			local chatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
			local sayMsg = chatEvents and chatEvents:FindFirstChild("SayMessageRequest")
			if sayMsg then
				sayMsg:FireServer(finalText, "All")
				sent = true
			end
		end)
	end

	task.delay(0.15, function()
		isSendingProgrammatic = false
	end)

	return sent
end

pcall(function()
	if hookmetamethod and newcclosure and getnamecallmethod then
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
			local method = getnamecallmethod()
			local args = {...}
			if State.AutoHookChat and not isSendingProgrammatic then
				if method == "SendAsync" and self:IsA("TextChannel") and type(args[1]) == "string" then
					args[1] = TransformMessage(args[1], State.Mode)
					return oldNamecall(self, unpack(args))
				elseif method == "FireServer" and tostring(self) == "SayMessageRequest" and type(args[1]) == "string" then
					args[1] = TransformMessage(args[1], State.Mode)
					return oldNamecall(self, unpack(args))
				end
			end
			return oldNamecall(self, ...)
		end))
	end
end)

local RootWindow = Instance.new("Frame")
RootWindow.Name = "RootWindow"
RootWindow.Size = UDim2.new(0, 496, 0, 344)
RootWindow.Position = UDim2.new(0.5, -248, 0.5, -172)
RootWindow.BackgroundTransparency = 1
RootWindow.BorderSizePixel = 0
RootWindow.Visible = false
RootWindow.Parent = ScreenGui

local MainScale = Instance.new("UIScale")
MainScale.Scale = 0.9
MainScale.Parent = RootWindow

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(1, 0, 1, 0)
MainFrame.Position = UDim2.new(0, 0, 0, 0)
MainFrame.BackgroundColor3 = Palette.Bg
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = RootWindow
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 14)

local ResizeCurveBtn = Instance.new("TextButton")
ResizeCurveBtn.Name = "ResizeCornerArc"
ResizeCurveBtn.AnchorPoint = Vector2.new(1, 1)
ResizeCurveBtn.Position = UDim2.new(1, 9, 1, 9)
ResizeCurveBtn.Size = UDim2.new(0, 38, 0, 38)
ResizeCurveBtn.BackgroundTransparency = 1
ResizeCurveBtn.Text = ""
ResizeCurveBtn.AutoButtonColor = false
ResizeCurveBtn.ZIndex = 30
ResizeCurveBtn.Parent = RootWindow

local CurveArcClip = Instance.new("Frame")
CurveArcClip.Size = UDim2.new(1, 0, 1, 0)
CurveArcClip.BackgroundTransparency = 1
CurveArcClip.ClipsDescendants = true
CurveArcClip.Parent = ResizeCurveBtn

local CurveArcShape = Instance.new("Frame")
CurveArcShape.AnchorPoint = Vector2.new(1, 1)
CurveArcShape.Position = UDim2.new(1, -4, 1, -4)
CurveArcShape.Size = UDim2.new(0, 44, 0, 44)
CurveArcShape.BackgroundTransparency = 1
CurveArcShape.Parent = CurveArcClip
Instance.new("UICorner", CurveArcShape).CornerRadius = UDim.new(1, 0)

local CurveStroke = Instance.new("UIStroke")
CurveStroke.Color = Palette.White
CurveStroke.Thickness = 3.2
CurveStroke.Transparency = 0.3
CurveStroke.Parent = CurveArcShape

local SizeBadge = Instance.new("TextLabel")
SizeBadge.AnchorPoint = Vector2.new(1, 1)
SizeBadge.Position = UDim2.new(1, -14, 1, -14)
SizeBadge.Size = UDim2.new(0, 76, 0, 24)
SizeBadge.BackgroundColor3 = Palette.SurfaceAlt
SizeBadge.BackgroundTransparency = 0.08
SizeBadge.BorderSizePixel = 0
SizeBadge.Font = FONT_MAIN
SizeBadge.Text = "496 × 344"
SizeBadge.TextColor3 = Palette.White
SizeBadge.TextSize = 11
SizeBadge.Visible = false
SizeBadge.ZIndex = 35
SizeBadge.Parent = ResizeCurveBtn
Instance.new("UICorner", SizeBadge).CornerRadius = UDim.new(0, 7)

local SizeBadgeStroke = Instance.new("UIStroke")
SizeBadgeStroke.Color = Palette.White
SizeBadgeStroke.Thickness = 1
SizeBadgeStroke.Transparency = 0.65
SizeBadgeStroke.Parent = SizeBadge

do
	local resizing = false
	local resizeInput = nil
	local startMousePos = Vector2.zero
	local startSize = Vector2.new(496, 344)

	ResizeCurveBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			resizeInput = input
			startMousePos = Vector2.new(input.Position.X, input.Position.Y)
			startSize = Vector2.new(RootWindow.AbsoluteSize.X, RootWindow.AbsoluteSize.Y)

			SizeBadge.Text = math.floor(startSize.X) .. " × " .. math.floor(startSize.Y)
			SizeBadge.Visible = true
			tw(CurveStroke, 0.16, { Transparency = 0, Thickness = 4, Color = Palette.VerifiedBlue })
			tw(CurveArcShape, 0.16, { Size = UDim2.new(0, 48, 0, 48) })

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					resizing = false
					resizeInput = nil
					SizeBadge.Visible = false
					tw(CurveStroke, 0.2, { Transparency = 0.3, Thickness = 3.2, Color = Palette.White })
					tw(CurveArcShape, 0.2, { Size = UDim2.new(0, 44, 0, 44) })
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if resizing and (input == resizeInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local deltaX = input.Position.X - startMousePos.X
			local deltaY = input.Position.Y - startMousePos.Y

			local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			local maxW = math.max(410, math.min(760, vp.X - 48))
			local maxH = math.max(270, math.min(540, vp.Y - 40))

			local newW = math.floor(math.clamp(startSize.X + deltaX, 400, maxW) + 0.5)
			local newH = math.floor(math.clamp(startSize.Y + deltaY, 265, maxH) + 0.5)

			RootWindow.Size = UDim2.new(0, newW, 0, newH)
			SizeBadge.Text = newW .. " × " .. newH
		end
	end)
end

local MiniBtn = Instance.new("ImageButton")
MiniBtn.Name = "MiniImageBtn"
MiniBtn.Size = UDim2.new(0, 56, 0, 56)
MiniBtn.Position = RootWindow.Position
MiniBtn.BackgroundColor3 = Palette.Bg
MiniBtn.BorderSizePixel = 0
MiniBtn.ScaleType = Enum.ScaleType.Fit
MiniBtn.AutoButtonColor = false
MiniBtn.Visible = false
MiniBtn.Parent = ScreenGui
Instance.new("UICorner", MiniBtn).CornerRadius = UDim.new(1, 0)

local MiniStroke = Instance.new("UIStroke")
MiniStroke.Color = Palette.White
MiniStroke.Thickness = 1.4
MiniStroke.Transparency = 0.35
MiniStroke.Parent = MiniBtn

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 58)
Header.BackgroundColor3 = Palette.Surface
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderPhoto = Instance.new("ImageLabel")
HeaderPhoto.Name = "HeaderPhoto"
HeaderPhoto.Size = UDim2.new(0, 68, 0, 46)
HeaderPhoto.Position = UDim2.new(0, 10, 0.5, -23)
HeaderPhoto.BackgroundTransparency = 1
HeaderPhoto.BorderSizePixel = 0
HeaderPhoto.ScaleType = Enum.ScaleType.Fit
HeaderPhoto.Parent = Header

task.spawn(function()
	while not assetsReady and alive do
		task.wait(0.05)
	end
	local chosen = bannerAsset or charAsset
	if chosen then
		if HeaderPhoto and HeaderPhoto.Parent then
			HeaderPhoto.Image = chosen
		end
		if MiniBtn and MiniBtn.Parent then
			MiniBtn.Image = chosen
		end
	end
end)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -170, 0, 22)
TitleLabel.Position = UDim2.new(0, 84, 0, 8)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = FONT_MAIN
TitleLabel.Text = "Chat Bypass V1!"
TitleLabel.TextSize = 16
TitleLabel.TextColor3 = Palette.White
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
TitleLabel.Parent = Header

local AuthorRow = Instance.new("Frame")
AuthorRow.Size = UDim2.new(1, -170, 0, 18)
AuthorRow.Position = UDim2.new(0, 84, 0, 31)
AuthorRow.BackgroundTransparency = 1
AuthorRow.Parent = Header

local AuthorLayout = Instance.new("UIListLayout")
AuthorLayout.FillDirection = Enum.FillDirection.Horizontal
AuthorLayout.VerticalAlignment = Enum.VerticalAlignment.Center
AuthorLayout.Padding = UDim.new(0, 5)
AuthorLayout.SortOrder = Enum.SortOrder.LayoutOrder
AuthorLayout.Parent = AuthorRow

local SubTitleLabel = Instance.new("TextLabel")
SubTitleLabel.Size = UDim2.new(0, 0, 1, 0)
SubTitleLabel.AutomaticSize = Enum.AutomaticSize.X
SubTitleLabel.BackgroundTransparency = 1
SubTitleLabel.Font = FONT_MAIN
SubTitleLabel.Text = "by cullinans"
SubTitleLabel.TextSize = 13
SubTitleLabel.TextColor3 = Palette.White
SubTitleLabel.TextTransparency = 0.15
SubTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
SubTitleLabel.LayoutOrder = 1
SubTitleLabel.Parent = AuthorRow

local VerifiedBadge = Instance.new("ImageLabel")
VerifiedBadge.Size = UDim2.new(0, 15, 0, 15)
VerifiedBadge.LayoutOrder = 2
VerifiedBadge.Parent = AuthorRow
setLucideIcon(VerifiedBadge, "badge-check", 48, Palette.VerifiedBlue)

local function createHeaderIconButton(iconName, offsetX)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 28, 0, 28)
	btn.Position = UDim2.new(1, offsetX, 0.5, -14)
	btn.BackgroundColor3 = Palette.Bg
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = Header
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local ic = Instance.new("ImageLabel")
	ic.Size = UDim2.new(0, 16, 0, 16)
	ic.Position = UDim2.new(0.5, -8, 0.5, -8)
	ic.Parent = btn
	setLucideIcon(ic, iconName, 48)

	return btn
end

local MinBtn = createHeaderIconButton("minus", -70)
local CloseBtn = createHeaderIconButton("x", -36)

local SideBar = Instance.new("ScrollingFrame")
SideBar.Name = "SideBar"
SideBar.Size = UDim2.new(0, 132, 1, -58)
SideBar.Position = UDim2.new(0, 0, 0, 58)
SideBar.BackgroundColor3 = Palette.Surface
SideBar.BorderSizePixel = 0
SideBar.ScrollBarThickness = 0
SideBar.CanvasSize = UDim2.new(0, 0, 0, 200)
SideBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
SideBar.Parent = MainFrame

local SingleDivider = Instance.new("Frame")
SingleDivider.Name = "TabDivider"
SingleDivider.Size = UDim2.new(0, 1, 1, -58)
SingleDivider.Position = UDim2.new(0, 131, 0, 58)
SingleDivider.BackgroundColor3 = Palette.White
SingleDivider.BackgroundTransparency = 0.65
SingleDivider.BorderSizePixel = 0
SingleDivider.ZIndex = 4
SingleDivider.Parent = MainFrame

local TabIndicator = Instance.new("Frame")
TabIndicator.Size = UDim2.new(0, 3, 0, 24)
TabIndicator.Position = UDim2.new(0, 6, 0, 19)
TabIndicator.BackgroundColor3 = Palette.White
TabIndicator.BorderSizePixel = 0
TabIndicator.ZIndex = 3
TabIndicator.Parent = SideBar
Instance.new("UICorner", TabIndicator).CornerRadius = UDim.new(1, 0)

local Tabs = {}
local Pages = {}

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -132, 1, -58)
ContentArea.Position = UDim2.new(0, 132, 0, 58)
ContentArea.BackgroundTransparency = 1
ContentArea.ClipsDescendants = true
ContentArea.Parent = MainFrame

local function selectTab(tabIndex)
	local targetY = 19 + (tabIndex - 1) * 44
	tw(TabIndicator, 0.22, {Position = UDim2.new(0, 6, 0, targetY)})

	for i, item in ipairs(Tabs) do
		local active = (i == tabIndex)
		item.btn.BackgroundTransparency = active and 0 or 1
		item.lbl.TextTransparency = active and 0 or 0.45
		item.ic.ImageTransparency = active and 0 or 0.45
		Pages[i].Visible = active
	end
end

local function createTab(text, iconName, tabIndex)
	local posY = 12 + (tabIndex - 1) * 44
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -14, 0, 36)
	btn.Position = UDim2.new(0, 7, 0, posY)
	btn.BackgroundColor3 = Palette.SurfaceAlt
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = SideBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local ic = Instance.new("ImageLabel")
	ic.Size = UDim2.new(0, 17, 0, 17)
	ic.Position = UDim2.new(0, 11, 0.5, -8.5)
	ic.Parent = btn
	setLucideIcon(ic, iconName, 48)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -36, 1, 0)
	lbl.Position = UDim2.new(0, 34, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = FONT_MAIN
	lbl.Text = text
	lbl.TextSize = 14
	lbl.TextColor3 = Palette.White
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = btn

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 2
	page.ScrollBarImageColor3 = Palette.Muted
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = ContentArea

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = page

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = page

	Tabs[tabIndex] = { btn = btn, ic = ic, lbl = lbl }
	Pages[tabIndex] = page

	btn.Activated:Connect(function()
		selectTab(tabIndex)
	end)

	return page
end

local ChatPage = createTab("Chat", "message-square", 1)
local ModesPage = createTab("Modos", "sparkles", 2)
local ConfigPage = createTab("Config", "sliders-horizontal", 3)

local function addOnOffCard(page, title, desc, iconName, stateKey, callback)
	local Card = Instance.new("Frame")
	Card.Size = UDim2.new(1, 0, 0, 56)
	Card.BackgroundColor3 = Palette.Surface
	Card.BorderSizePixel = 0
	Card.Parent = page
	Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 10)

	local IcBox = Instance.new("Frame")
	IcBox.Size = UDim2.new(0, 32, 0, 32)
	IcBox.Position = UDim2.new(0, 12, 0.5, -16)
	IcBox.BackgroundColor3 = Palette.SurfaceAlt
	IcBox.BorderSizePixel = 0
	IcBox.Parent = Card
	Instance.new("UICorner", IcBox).CornerRadius = UDim.new(0, 8)

	local Ic = Instance.new("ImageLabel")
	Ic.Size = UDim2.new(0, 18, 0, 18)
	Ic.Position = UDim2.new(0.5, -9, 0.5, -9)
	Ic.Parent = IcBox
	setLucideIcon(Ic, iconName, 48)

	local TitleLbl = Instance.new("TextLabel")
	TitleLbl.Size = UDim2.new(1, -130, 0, 20)
	TitleLbl.Position = UDim2.new(0, 52, 0, 8)
	TitleLbl.BackgroundTransparency = 1
	TitleLbl.Font = FONT_MAIN
	TitleLbl.Text = title
	TitleLbl.TextColor3 = Palette.White
	TitleLbl.TextSize = 15
	TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	TitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	TitleLbl.Parent = Card

	local DescLbl = Instance.new("TextLabel")
	DescLbl.Size = UDim2.new(1, -130, 0, 16)
	DescLbl.Position = UDim2.new(0, 52, 0, 30)
	DescLbl.BackgroundTransparency = 1
	DescLbl.Font = FONT_MAIN
	DescLbl.Text = desc
	DescLbl.TextColor3 = Palette.Muted
	DescLbl.TextSize = 12
	DescLbl.TextXAlignment = Enum.TextXAlignment.Left
	DescLbl.TextTruncate = Enum.TextTruncate.AtEnd
	DescLbl.Parent = Card

	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(0, 64, 0, 30)
	Btn.Position = UDim2.new(1, -76, 0.5, -15)
	Btn.BackgroundColor3 = State[stateKey] and Palette.OnColor or Palette.Track
	Btn.BorderSizePixel = 0
	Btn.Font = FONT_MAIN
	Btn.Text = State[stateKey] and "ON" or "OFF"
	Btn.TextColor3 = Palette.White
	Btn.TextSize = 13
	Btn.AutoButtonColor = false
	Btn.Parent = Card
	Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 8)

	Btn.Activated:Connect(function()
		State[stateKey] = not State[stateKey]
		local isOn = State[stateKey]
		Btn.Text = isOn and "ON" or "OFF"
		tw(Btn, 0.18, { BackgroundColor3 = isOn and Palette.OnColor or Palette.Track })
		Notify(title, isOn and "Ativado." or "Desativado.", 2.2, iconName, isOn and Palette.OnColor or Palette.Muted)
		if callback then callback(isOn) end
	end)

	return Card
end

local function addActionCard(page, title, desc, btnText, iconName, accentColor, callback)
	local Card = Instance.new("Frame")
	Card.Size = UDim2.new(1, 0, 0, 56)
	Card.BackgroundColor3 = Palette.Surface
	Card.BorderSizePixel = 0
	Card.Parent = page
	Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 10)

	local IcBox = Instance.new("Frame")
	IcBox.Size = UDim2.new(0, 32, 0, 32)
	IcBox.Position = UDim2.new(0, 12, 0.5, -16)
	IcBox.BackgroundColor3 = Palette.SurfaceAlt
	IcBox.BorderSizePixel = 0
	IcBox.Parent = Card
	Instance.new("UICorner", IcBox).CornerRadius = UDim.new(0, 8)

	local Ic = Instance.new("ImageLabel")
	Ic.Size = UDim2.new(0, 18, 0, 18)
	Ic.Position = UDim2.new(0.5, -9, 0.5, -9)
	Ic.Parent = IcBox
	setLucideIcon(Ic, iconName, 48, accentColor)

	local TitleLbl = Instance.new("TextLabel")
	TitleLbl.Size = UDim2.new(1, -138, 0, 20)
	TitleLbl.Position = UDim2.new(0, 52, 0, 8)
	TitleLbl.BackgroundTransparency = 1
	TitleLbl.Font = FONT_MAIN
	TitleLbl.Text = title
	TitleLbl.TextColor3 = Palette.White
	TitleLbl.TextSize = 15
	TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	TitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	TitleLbl.Parent = Card

	local DescLbl = Instance.new("TextLabel")
	DescLbl.Size = UDim2.new(1, -138, 0, 16)
	DescLbl.Position = UDim2.new(0, 52, 0, 30)
	DescLbl.BackgroundTransparency = 1
	DescLbl.Font = FONT_MAIN
	DescLbl.Text = desc
	DescLbl.TextColor3 = Palette.Muted
	DescLbl.TextSize = 12
	DescLbl.TextXAlignment = Enum.TextXAlignment.Left
	DescLbl.TextTruncate = Enum.TextTruncate.AtEnd
	DescLbl.Parent = Card

	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(0, 74, 0, 30)
	Btn.Position = UDim2.new(1, -86, 0.5, -15)
	Btn.BackgroundColor3 = accentColor
	Btn.BorderSizePixel = 0
	Btn.Font = FONT_MAIN
	Btn.Text = btnText
	Btn.TextColor3 = Palette.White
	Btn.TextSize = 12
	Btn.AutoButtonColor = false
	Btn.Parent = Card
	Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 8)

	Btn.Activated:Connect(function()
		if callback then callback() end
	end)

	return Card
end

local ComposerCard = Instance.new("Frame")
ComposerCard.Size = UDim2.new(1, 0, 0, 134)
ComposerCard.BackgroundColor3 = Palette.Surface
ComposerCard.BorderSizePixel = 0
ComposerCard.Parent = ChatPage
Instance.new("UICorner", ComposerCard).CornerRadius = UDim.new(0, 10)

local ModeBadgeLbl = Instance.new("TextLabel")
ModeBadgeLbl.Size = UDim2.new(1, -24, 0, 18)
ModeBadgeLbl.Position = UDim2.new(0, 12, 0, 8)
ModeBadgeLbl.BackgroundTransparency = 1
ModeBadgeLbl.Font = FONT_MAIN
ModeBadgeLbl.Text = "Modo Ativo: Híbrido (Cirílico + Invisível)"
ModeBadgeLbl.TextColor3 = Palette.VerifiedBlue
ModeBadgeLbl.TextSize = 12
ModeBadgeLbl.TextXAlignment = Enum.TextXAlignment.Left
ModeBadgeLbl.Parent = ComposerCard

local InputHolder = Instance.new("Frame")
InputHolder.Size = UDim2.new(1, -24, 0, 56)
InputHolder.Position = UDim2.new(0, 12, 0, 30)
InputHolder.BackgroundColor3 = Palette.Bg
InputHolder.BorderSizePixel = 0
InputHolder.Parent = ComposerCard
Instance.new("UICorner", InputHolder).CornerRadius = UDim.new(0, 8)

local InputStroke = Instance.new("UIStroke")
InputStroke.Color = Palette.White
InputStroke.Thickness = 1
InputStroke.Transparency = 0.75
InputStroke.Parent = InputHolder

local MsgBox = Instance.new("TextBox")
MsgBox.Size = UDim2.new(1, -16, 1, -10)
MsgBox.Position = UDim2.new(0, 8, 0, 5)
MsgBox.BackgroundTransparency = 1
MsgBox.Font = FONT_MAIN
MsgBox.PlaceholderText = "Digite sua mensagem aqui..."
MsgBox.PlaceholderColor3 = Palette.Muted
MsgBox.Text = ""
MsgBox.TextColor3 = Palette.White
MsgBox.TextSize = 14
MsgBox.TextWrapped = true
MsgBox.MultiLine = false
MsgBox.ClearTextOnFocus = false
MsgBox.TextXAlignment = Enum.TextXAlignment.Left
MsgBox.TextYAlignment = Enum.TextYAlignment.Top
MsgBox.Parent = InputHolder

MsgBox.Focused:Connect(function()
	tw(InputStroke, 0.16, { Transparency = 0.25, Color = Palette.VerifiedBlue })
end)
MsgBox.FocusLost:Connect(function(enterPressed)
	tw(InputStroke, 0.16, { Transparency = 0.75, Color = Palette.White })
	if enterPressed and MsgBox.Text:gsub("%s+", "") ~= "" then
		local converted = TransformMessage(MsgBox.Text, State.Mode)
		if SendToRobloxChat(converted) then
			table.insert(State.History, 1, { raw = MsgBox.Text, converted = converted })
			if #State.History > 12 then table.remove(State.History) end
			MsgBox.Text = ""
			Notify("Enviado", "Mensagem enviada no chat!", 2, "send", Palette.OnColor)
		else
			Notify("Erro", "Canal de chat não encontrado.", 2.4, "alert-circle", Palette.DangerColor)
		end
	end
end)

local SendBtn = Instance.new("TextButton")
SendBtn.Size = UDim2.new(0.56, -15, 0, 32)
SendBtn.Position = UDim2.new(0, 12, 0, 94)
SendBtn.BackgroundColor3 = Palette.OnColor
SendBtn.BorderSizePixel = 0
SendBtn.Font = FONT_MAIN
SendBtn.Text = "ENVIAR NO CHAT"
SendBtn.TextColor3 = Palette.White
SendBtn.TextSize = 13
SendBtn.AutoButtonColor = false
SendBtn.Parent = ComposerCard
Instance.new("UICorner", SendBtn).CornerRadius = UDim.new(0, 8)

local CopyBtn = Instance.new("TextButton")
CopyBtn.Size = UDim2.new(0.26, -6, 0, 32)
CopyBtn.Position = UDim2.new(0.56, 3, 0, 94)
CopyBtn.BackgroundColor3 = Palette.SurfaceAlt
CopyBtn.BorderSizePixel = 0
CopyBtn.Font = FONT_MAIN
CopyBtn.Text = "COPIAR"
CopyBtn.TextColor3 = Palette.White
CopyBtn.TextSize = 12
CopyBtn.AutoButtonColor = false
CopyBtn.Parent = ComposerCard
Instance.new("UICorner", CopyBtn).CornerRadius = UDim.new(0, 8)

local ClearBtn = Instance.new("TextButton")
ClearBtn.Size = UDim2.new(0.18, -9, 0, 32)
ClearBtn.Position = UDim2.new(0.82, 3, 0, 94)
ClearBtn.BackgroundColor3 = Palette.Track
ClearBtn.BorderSizePixel = 0
ClearBtn.Font = FONT_MAIN
ClearBtn.Text = "LIMPAR"
ClearBtn.TextColor3 = Palette.Muted
ClearBtn.TextSize = 11
ClearBtn.AutoButtonColor = false
ClearBtn.Parent = ComposerCard
Instance.new("UICorner", ClearBtn).CornerRadius = UDim.new(0, 8)

local HistoryCard = Instance.new("Frame")
HistoryCard.Size = UDim2.new(1, 0, 0, 130)
HistoryCard.BackgroundColor3 = Palette.Surface
HistoryCard.BorderSizePixel = 0
HistoryCard.Parent = ChatPage
Instance.new("UICorner", HistoryCard).CornerRadius = UDim.new(0, 10)

local HistTitle = Instance.new("TextLabel")
HistTitle.Size = UDim2.new(1, -24, 0, 20)
HistTitle.Position = UDim2.new(0, 12, 0, 8)
HistTitle.BackgroundTransparency = 1
HistTitle.Font = FONT_MAIN
HistTitle.Text = "Últimas Mensagens (Toque para reenviar)"
HistTitle.TextColor3 = Palette.Muted
HistTitle.TextSize = 12
HistTitle.TextXAlignment = Enum.TextXAlignment.Left
HistTitle.Parent = HistoryCard

local HistScroll = Instance.new("ScrollingFrame")
HistScroll.Size = UDim2.new(1, -24, 0, 90)
HistScroll.Position = UDim2.new(0, 12, 0, 30)
HistScroll.BackgroundColor3 = Palette.Bg
HistScroll.BorderSizePixel = 0
HistScroll.ScrollBarThickness = 2
HistScroll.ScrollBarImageColor3 = Palette.Muted
HistScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
HistScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
HistScroll.Parent = HistoryCard
Instance.new("UICorner", HistScroll).CornerRadius = UDim.new(0, 8)

local HistPad = Instance.new("UIPadding")
HistPad.PaddingTop = UDim.new(0, 6)
HistPad.PaddingBottom = UDim.new(0, 6)
HistPad.PaddingLeft = UDim.new(0, 6)
HistPad.PaddingRight = UDim.new(0, 6)
HistPad.Parent = HistScroll

local HistList = Instance.new("UIListLayout")
HistList.SortOrder = Enum.SortOrder.LayoutOrder
HistList.Padding = UDim.new(0, 5)
HistList.Parent = HistScroll

local function refreshHistoryUI()
	for _, child in ipairs(HistScroll:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	if #State.History == 0 then
		local empty = Instance.new("TextButton")
		empty.Size = UDim2.new(1, 0, 0, 26)
		empty.BackgroundColor3 = Palette.SurfaceAlt
		empty.BorderSizePixel = 0
		empty.Font = FONT_MAIN
		empty.Text = "Nenhuma mensagem enviada ainda"
		empty.TextColor3 = Palette.Muted
		empty.TextSize = 12
		empty.AutoButtonColor = false
		empty.Parent = HistScroll
		Instance.new("UICorner", empty).CornerRadius = UDim.new(0, 6)
		return
	end

	for _, entry in ipairs(State.History) do
		local item = Instance.new("TextButton")
		item.Size = UDim2.new(1, 0, 0, 28)
		item.BackgroundColor3 = Palette.SurfaceAlt
		item.BorderSizePixel = 0
		item.Font = FONT_MAIN
		item.Text = entry.raw
		item.TextColor3 = Palette.White
		item.TextSize = 12
		item.TextXAlignment = Enum.TextXAlignment.Left
		item.TextTruncate = Enum.TextTruncate.AtEnd
		item.AutoButtonColor = false
		item.Parent = HistScroll
		Instance.new("UICorner", item).CornerRadius = UDim.new(0, 6)

		local p = Instance.new("UIPadding")
		p.PaddingLeft = UDim.new(0, 8)
		p.PaddingRight = UDim.new(0, 8)
		p.Parent = item

		item.Activated:Connect(function()
			local fresh = TransformMessage(entry.raw, State.Mode)
			if SendToRobloxChat(fresh) then
				Notify("Reenviado", "Mensagem disparada novamente!", 2, "repeat", Palette.OnColor)
			end
		end)
	end
end

refreshHistoryUI()

SendBtn.Activated:Connect(function()
	local raw = MsgBox.Text
	if raw:gsub("%s+", "") == "" then
		Notify("Aviso", "Digite algo antes de enviar.", 2.2, "alert-circle", Palette.WarnColor)
		return
	end
	local converted = TransformMessage(raw, State.Mode)
	if SendToRobloxChat(converted) then
		table.insert(State.History, 1, { raw = raw, converted = converted })
		if #State.History > 12 then table.remove(State.History) end
		refreshHistoryUI()
		MsgBox.Text = ""
		Notify("Enviado", "Mensagem enviada com bypass!", 2, "send", Palette.OnColor)
	else
		Notify("Erro", "Não foi possível acessar o chat.", 2.4, "alert-circle", Palette.DangerColor)
	end
end)

CopyBtn.Activated:Connect(function()
	local raw = MsgBox.Text
	if raw:gsub("%s+", "") == "" then
		Notify("Aviso", "Digite algo para copiar.", 2.2, "alert-circle", Palette.WarnColor)
		return
	end
	local converted = TransformMessage(raw, State.Mode)
	if type(setclipboard) == "function" then
		pcall(setclipboard, converted)
		Notify("Copiado", "Texto convertido copiado!", 2.2, "copy", Palette.VerifiedBlue)
	else
		Notify("Aviso", "Executor sem suporte a clipboard.", 2.2, "alert-circle", Palette.DangerColor)
	end
end)

ClearBtn.Activated:Connect(function()
	MsgBox.Text = ""
end)

local ModeButtons = {}
local ModesList = {
	{ id = "Hybrid", label = "Híbrido (Recomendado)", desc = "Troca letras por cirílico + caracteres invisíveis", icon = "shield-check" },
	{ id = "Homoglyph", label = "Cirílico / Homoglyph", desc = "Aparência idêntica às letras normais sem espaços ocultos", icon = "type" },
	{ id = "Invisible", label = "Invisível (Zero-Width)", desc = "Injeta separadores invisíveis entre cada letra", icon = "eye-off" },
	{ id = "Accent", label = "Combiner Grapheme", desc = "Adiciona marcadores invisíveis de junção Unicode", icon = "sparkles" },
	{ id = "Bold", label = "Unicode Bold", desc = "Converte o alfabeto para caracteres matemáticos em negrito", icon = "bold" },
}

local function updateModeSelectionUI()
	for _, m in ipairs(ModesList) do
		local btn = ModeButtons[m.id]
		if btn then
			local active = (State.Mode == m.id)
			btn.Text = active and "ATIVO" or "USAR"
			tw(btn, 0.18, { BackgroundColor3 = active and Palette.OnColor or Palette.Track })
		end
		if State.Mode == m.id then
			ModeBadgeLbl.Text = "Modo Ativo: " .. m.label
		end
	end
end

for _, m in ipairs(ModesList) do
	local Card = Instance.new("Frame")
	Card.Size = UDim2.new(1, 0, 0, 56)
	Card.BackgroundColor3 = Palette.Surface
	Card.BorderSizePixel = 0
	Card.Parent = ModesPage
	Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 10)

	local IcBox = Instance.new("Frame")
	IcBox.Size = UDim2.new(0, 32, 0, 32)
	IcBox.Position = UDim2.new(0, 12, 0.5, -16)
	IcBox.BackgroundColor3 = Palette.SurfaceAlt
	IcBox.BorderSizePixel = 0
	IcBox.Parent = Card
	Instance.new("UICorner", IcBox).CornerRadius = UDim.new(0, 8)

	local Ic = Instance.new("ImageLabel")
	Ic.Size = UDim2.new(0, 18, 0, 18)
	Ic.Position = UDim2.new(0.5, -9, 0.5, -9)
	Ic.Parent = IcBox
	setLucideIcon(Ic, m.icon, 48)

	local TitleLbl = Instance.new("TextLabel")
	TitleLbl.Size = UDim2.new(1, -130, 0, 20)
	TitleLbl.Position = UDim2.new(0, 52, 0, 8)
	TitleLbl.BackgroundTransparency = 1
	TitleLbl.Font = FONT_MAIN
	TitleLbl.Text = m.label
	TitleLbl.TextColor3 = Palette.White
	TitleLbl.TextSize = 14
	TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	TitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	TitleLbl.Parent = Card

	local DescLbl = Instance.new("TextLabel")
	DescLbl.Size = UDim2.new(1, -130, 0, 16)
	DescLbl.Position = UDim2.new(0, 52, 0, 30)
	DescLbl.BackgroundTransparency = 1
	DescLbl.Font = FONT_MAIN
	DescLbl.Text = m.desc
	DescLbl.TextColor3 = Palette.Muted
	DescLbl.TextSize = 11
	DescLbl.TextXAlignment = Enum.TextXAlignment.Left
	DescLbl.TextTruncate = Enum.TextTruncate.AtEnd
	DescLbl.Parent = Card

	local Btn = Instance.new("TextButton")
	Btn.Size = UDim2.new(0, 64, 0, 30)
	Btn.Position = UDim2.new(1, -76, 0.5, -15)
	Btn.BackgroundColor3 = (State.Mode == m.id) and Palette.OnColor or Palette.Track
	Btn.BorderSizePixel = 0
	Btn.Font = FONT_MAIN
	Btn.Text = (State.Mode == m.id) and "ATIVO" or "USAR"
	Btn.TextColor3 = Palette.White
	Btn.TextSize = 12
	Btn.AutoButtonColor = false
	Btn.Parent = Card
	Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 8)

	ModeButtons[m.id] = Btn

	Btn.Activated:Connect(function()
		State.Mode = m.id
		updateModeSelectionUI()
		Notify("Modo Alterado", m.label, 2.2, m.icon, Palette.VerifiedBlue)
	end)
end

addOnOffCard(ConfigPage, "Auto-Bypass Chat Padrão", "Converte mensagens enviadas pelo chat normal do Roblox", "message-circle", "AutoHookChat")
addOnOffCard(ConfigPage, "Anti-Spam Token", "Adiciona sufixo invisível único para evitar bloqueio repetido", "shield", "AntiSpam")
addActionCard(ConfigPage, "Limpar Histórico", "Apaga todas as mensagens salvas na aba Chat", "LIMPAR", "trash-2", Palette.DangerColor, function()
	table.clear(State.History)
	refreshHistoryUI()
	Notify("Histórico", "Lista de mensagens limpa.", 2, "trash-2", Palette.Muted)
end)
addActionCard(ConfigPage, "YouTube • @cullinansscripts", "Copiar link do canal", "COPIAR", "youtube", Palette.DangerColor, function()
	local link = "https://youtube.com/@cullinansscripts?si=ykGEP0qgr-sPwiGZ"
	if type(setclipboard) == "function" then
		pcall(setclipboard, link)
	end
	Notify("YouTube Copiado", "Link de @cullinansscripts copiado!", 2.8, "youtube", Palette.DangerColor)
end)

selectTab(1)

local ConfirmOverlay = Instance.new("Frame")
ConfirmOverlay.Name = "ConfirmOverlay"
ConfirmOverlay.Size = UDim2.new(1, 0, 1, 0)
ConfirmOverlay.BackgroundColor3 = Palette.Bg
ConfirmOverlay.BackgroundTransparency = 0.28
ConfirmOverlay.BorderSizePixel = 0
ConfirmOverlay.Visible = false
ConfirmOverlay.ZIndex = 50
ConfirmOverlay.Parent = MainFrame

local ConfirmCard = Instance.new("Frame")
ConfirmCard.AnchorPoint = Vector2.new(0.5, 0.5)
ConfirmCard.Position = UDim2.new(0.5, 0, 0.5, 0)
ConfirmCard.Size = UDim2.new(0, 290, 0, 152)
ConfirmCard.BackgroundColor3 = Palette.Surface
ConfirmCard.BorderSizePixel = 0
ConfirmCard.ZIndex = 51
ConfirmCard.Parent = ConfirmOverlay
Instance.new("UICorner", ConfirmCard).CornerRadius = UDim.new(0, 12)

local ConfirmStroke = Instance.new("UIStroke")
ConfirmStroke.Color = Palette.White
ConfirmStroke.Thickness = 1.2
ConfirmStroke.Transparency = 0.55
ConfirmStroke.Parent = ConfirmCard

local ConfirmScale = Instance.new("UIScale")
ConfirmScale.Scale = 0.9
ConfirmScale.Parent = ConfirmCard

local ConfirmIcon = Instance.new("ImageLabel")
ConfirmIcon.Size = UDim2.new(0, 26, 0, 26)
ConfirmIcon.AnchorPoint = Vector2.new(0.5, 0)
ConfirmIcon.Position = UDim2.new(0.5, 0, 0, 14)
ConfirmIcon.ZIndex = 52
ConfirmIcon.Parent = ConfirmCard
setLucideIcon(ConfirmIcon, "power", 48, Palette.DangerColor)

local ConfirmTitle = Instance.new("TextLabel")
ConfirmTitle.Size = UDim2.new(1, -24, 0, 22)
ConfirmTitle.Position = UDim2.new(0, 12, 0, 44)
ConfirmTitle.BackgroundTransparency = 1
ConfirmTitle.Font = FONT_MAIN
ConfirmTitle.Text = "Fechar Script?"
ConfirmTitle.TextColor3 = Palette.White
ConfirmTitle.TextSize = 17
ConfirmTitle.ZIndex = 52
ConfirmTitle.Parent = ConfirmCard

local ConfirmDesc = Instance.new("TextLabel")
ConfirmDesc.Size = UDim2.new(1, -24, 0, 18)
ConfirmDesc.Position = UDim2.new(0, 12, 0, 68)
ConfirmDesc.BackgroundTransparency = 1
ConfirmDesc.Font = FONT_MAIN
ConfirmDesc.Text = "Deseja encerrar o Chat Bypass agora?"
ConfirmDesc.TextColor3 = Palette.Muted
ConfirmDesc.TextSize = 13
ConfirmDesc.ZIndex = 52
ConfirmDesc.Parent = ConfirmCard

local YesBtn = Instance.new("TextButton")
YesBtn.Size = UDim2.new(0.5, -18, 0, 34)
YesBtn.Position = UDim2.new(0, 12, 1, -46)
YesBtn.BackgroundColor3 = Palette.DangerColor
YesBtn.BorderSizePixel = 0
YesBtn.Font = FONT_MAIN
YesBtn.Text = "Sim"
YesBtn.TextColor3 = Palette.White
YesBtn.TextSize = 14
YesBtn.AutoButtonColor = false
YesBtn.ZIndex = 52
YesBtn.Parent = ConfirmCard
Instance.new("UICorner", YesBtn).CornerRadius = UDim.new(0, 8)

local NoBtn = Instance.new("TextButton")
NoBtn.Size = UDim2.new(0.5, -18, 0, 34)
NoBtn.Position = UDim2.new(0.5, 6, 1, -46)
NoBtn.BackgroundColor3 = Palette.Track
NoBtn.BorderSizePixel = 0
NoBtn.Font = FONT_MAIN
NoBtn.Text = "Não"
NoBtn.TextColor3 = Palette.White
NoBtn.TextSize = 14
NoBtn.AutoButtonColor = false
NoBtn.ZIndex = 52
NoBtn.Parent = ConfirmCard
Instance.new("UICorner", NoBtn).CornerRadius = UDim.new(0, 8)

local function makeDraggable(dragHandle, targetFrame, onClickWithoutDrag)
	local dragging, moved, dragInput, dragStart, startPos
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onClickWithoutDrag then
						onClickWithoutDrag()
					end
				end
			end)
		end
	end)
	dragHandle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			if delta.Magnitude > 6 then
				moved = true
			end
			local newPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			RootWindow.Position = newPos
			MiniBtn.Position = newPos
		end
	end)
end

makeDraggable(Header, RootWindow)
makeDraggable(MiniBtn, MiniBtn, function()
	RootWindow.Position = MiniBtn.Position
	MiniBtn.Visible = false
	RootWindow.Visible = true
	MainScale.Scale = 0.85
	tw(MainScale, 0.24, {Scale = 1}, Enum.EasingStyle.Back)
end)

MinBtn.Activated:Connect(function()
	MiniBtn.Position = RootWindow.Position
	tw(MainScale, 0.16, {Scale = 0.85})
	task.delay(0.14, function()
		RootWindow.Visible = false
		MiniBtn.Visible = true
	end)
end)

local cleanup = function()
	alive = false
	State.AutoHookChat = false
	if ScreenGui then
		pcall(function() ScreenGui:Destroy() end)
	end
	if introGui then
		pcall(function() introGui:Destroy() end)
		introGui = nil
	end
	if env.CullinansChatBypassCleanup == cleanup then
		env.CullinansChatBypassCleanup = nil
	end
end
env.CullinansChatBypassCleanup = cleanup

CloseBtn.Activated:Connect(function()
	ConfirmOverlay.Visible = true
	ConfirmScale.Scale = 0.88
	tw(ConfirmScale, 0.22, {Scale = 1}, Enum.EasingStyle.Back)
end)

NoBtn.Activated:Connect(function()
	tw(ConfirmScale, 0.14, {Scale = 0.88})
	task.delay(0.14, function()
		ConfirmOverlay.Visible = false
	end)
end)

YesBtn.Activated:Connect(function()
	cleanup()
end)

task.spawn(function()
	local ok = pcall(playIntro, function()
		if alive and RootWindow then
			RootWindow.Visible = true
			tw(MainScale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
			Notify("Chat Bypass", "Pronto para enviar qualquer mensagem!", 3, "message-square", Palette.OnColor)
		end
	end)
	if not ok then
		if introGui then
			pcall(function() introGui:Destroy() end)
			introGui = nil
		end
		if alive and RootWindow then
			RootWindow.Visible = true
			tw(MainScale, 0.35, {Scale = 1}, Enum.EasingStyle.Back)
		end
	end
end)
