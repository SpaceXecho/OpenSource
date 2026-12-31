local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

local Drip = { Version = "2.0", Flags = {} }

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function metal(a, b, c)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.3, b),
		ColorSequenceKeypoint.new(0.55, c), ColorSequenceKeypoint.new(0.8, b),
		ColorSequenceKeypoint.new(1, a),
	})
end
local base = {
	Bg = rgb(7,7,8), Panel = rgb(11,11,13), Card = rgb(17,17,20), Hover = rgb(25,25,29),
	Stroke = rgb(40,40,46), Text = rgb(244,245,247), Sub = rgb(142,145,154),
	Accent = rgb(226,229,235), OnAccent = rgb(10,10,12),
	Metal = metal(rgb(255,255,255), rgb(172,177,188), rgb(94,98,108)),
}
local function theme(t) return setmetatable(t, { __index = base }) end
local Themes = {
	Onyx = base,
	Grafite = theme({ Bg = rgb(16,17,20), Panel = rgb(21,22,26), Card = rgb(29,30,35), Hover = rgb(38,40,46), Stroke = rgb(55,57,65) }),
	Ouro = theme({ Accent = rgb(236,206,130), Metal = metal(rgb(255,240,190), rgb(212,170,85), rgb(120,90,35)) }),
	Ametista = theme({ Accent = rgb(178,140,255), Metal = metal(rgb(232,220,255), rgb(160,118,246), rgb(84,56,150)) }),
}
local T = Themes.Onyx
local bound = {}
local GREEN, RED = rgb(46,170,96), rgb(214,58,66)
local repaint, grads = {}, {}
local RunService = game:GetService("RunService")

local function make(class, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("GuiButton") then o.AutoButtonColor = false end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o.Font, o.TextSize, o.Text = Enum.Font.GothamMedium, 13, ""
	end
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v
		elseif type(v) == "string" and string.sub(v, 1, 1) == "$" and T[string.sub(v, 2)] ~= nil then
			local key = string.sub(v, 2)
			if not bound[o] then
				bound[o] = {}
				o.Destroying:Connect(function() bound[o] = nil end)
			end
			bound[o][k] = key
			o[k] = T[key]
		else o[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = o end
	o.Parent = parent
	return o
end
local function corner(r) return make("UICorner", { CornerRadius = UDim.new(0, r or 10) }) end
local function stroke(c, th, tr) return make("UIStroke", { Color = c or "$Stroke", Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function pad(x, y) return make("UIPadding", { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y or x), PaddingBottom = UDim.new(0, y or x) }) end
local function list(gap, horizontal)
	return make("UIListLayout", { Padding = UDim.new(0, gap or 8), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical })
end
local function tw(o, time, props, style, dir)
	local t = TweenService:Create(o, TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function shine(parent, speed)
	local g = make("UIGradient", { Color = "$Metal", Rotation = 25, Parent = parent })
	table.insert(grads, { g = g, speed = speed or 55 })
	return g
end
local function safe(fn, ...)
	if fn then
		local args = table.pack(...)
		task.spawn(function()
			local ok, err = pcall(fn, table.unpack(args, 1, args.n))
			if not ok then warn("[DripUI] " .. tostring(err)) end
		end)
	end
end
local function color(c, fallback)
	if typeof(c) == "Color3" then return c end
	if type(c) == "string" then
		local ok, r = pcall(Color3.fromHex, c)
		if ok then return r end
	end
	return fallback
end
local function contrast(c) return (c.R * 0.3 + c.G * 0.59 + c.B * 0.11) > 0.62 and rgb(10,10,12) or rgb(255,255,255) end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end

local Icons
pcall(function()
	Icons = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua"))()
	Icons.SetIconsType("lucide")
end)

local function asset(src)
	if type(src) == "number" then return "rbxassetid://" .. src end
	if type(src) ~= "string" then return "" end
	if string.match(src, "^https?://") then
		local out = ""
		pcall(function()
			local hash = 0
			for i = 1, #src do hash = (hash * 31 + string.byte(src, i)) % 2147483647 end
			local file = "DripUI_img_" .. hash .. ".png"
			if not isfile(file) then writefile(file, game:HttpGet(src)) end
			out = (getcustomasset or getsynasset)(file)
		end)
		return out
	end
	return src
end

local function icon(name, size, col, parent)
	local img = make("ImageLabel", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1,
		ImageColor3 = col or "$Text", ScaleType = Enum.ScaleType.Fit, Parent = parent })
	if type(name) == "number" or (type(name) == "string" and (string.match(name, "^rbx") or string.match(name, "^http"))) then
		img.Image, img.ImageColor3 = asset(name), Color3.new(1,1,1)
		if bound[img] then bound[img].ImageColor3 = nil end
	elseif Icons and name then
		pcall(function()
			local d = Icons.Icon(name)
			if type(d) == "string" then img.Image = d
			elseif d then
				img.Image = d[1]
				img.ImageRectSize, img.ImageRectOffset = d[2].ImageRectSize, d[2].ImageRectPosition
			end
		end)
	end
	return img
end

if env.DripUI_Gui then pcall(function() env.DripUI_Gui:Destroy() end) end
local Gui = make("ScreenGui", { Name = "DripUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
if not pcall(function() Gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
	Gui.Parent = LP:WaitForChild("PlayerGui")
end
env.DripUI_Gui = Gui

local conns = {}
local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(conns, c)
	return c
end
Gui.Destroying:Connect(function()
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(bound)
	table.clear(repaint)
	table.clear(grads)
end)
local clock, step, frames, fps, since = 0, 0, 0, 60, 0
connect(RunService.Heartbeat, function(dt)
	clock, step, frames, since = clock + dt, step + dt, frames + 1, since + dt
	if since >= 0.5 then
		fps, frames, since = math.floor(frames / since + 0.5), 0, 0
	end
	if step < 1 / 30 then return end
	step = 0
	for i = #grads, 1, -1 do
		local item = grads[i]
		if item.g.Parent then
			item.g.Rotation = (25 + clock * item.speed) % 360
		else
			table.remove(grads, i)
		end
	end
end)
local dragging = false
local function drag(handle, began, moved, ended)
	connect(handle.InputBegan, function(input)
		if dragging or not isPress(input) then return end
		local start = input.Position
		if began and began(input) == false then return end
		dragging = true
		local move, stop
		move = UIS.InputChanged:Connect(function(i)
			if i == input or i.UserInputType == Enum.UserInputType.MouseMovement then moved(i.Position - start, i.Position) end
		end)
		stop = UIS.InputEnded:Connect(function(i)
			if i == input or i.UserInputType == Enum.UserInputType.MouseButton1 then
				move:Disconnect()
				stop:Disconnect()
				dragging = false
				if ended then ended() end
			end
		end)
	end)
end

local function screen()
	local v = Gui.AbsoluteSize
	if v.X < 1 then v = workspace.CurrentCamera.ViewportSize end
	return v
end
local viewport = screen()
local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
local toasts = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.new(0, math.min(300, viewport.X - 24), 1, -24), ZIndex = 50, Parent = Gui }, { list(8) })
toasts.UIListLayout.VerticalAlignment = touch and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom

local KINDS = { info = { "info", rgb(120,170,255) }, success = { "circle-check", GREEN },
	warning = { "triangle-alert", rgb(240,180,60) }, error = { "circle-x", RED } }
local order = 0

function Drip:Notify(c)
	local kind = KINDS[c.Type or "info"] or KINDS.info
	local col = color(c.Color, kind[2])
	local duration = c.Duration or 5
	order = order + 1
	local wrap = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order, Parent = toasts })
	local card = make("Frame", { BackgroundColor3 = "$Panel", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(1.2, 0, 0, 0), ClipsDescendants = true, Parent = wrap }, { corner(12), stroke() })
	local ic = icon(c.Icon or kind[1], 20, col, card)
	ic.Position = UDim2.fromOffset(12, 12)
	local body = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -54, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Parent = card }, { list(4), pad(0, 11) })
	local function line(text, font, col2, i)
		make("TextLabel", { BackgroundTransparency = 1, Text = text, Font = font, TextColor3 = col2, TextWrapped = true, RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, Parent = body })
	end
	line(c.Title or "Aviso", Enum.Font.GothamBold, "$Text", 1)
	if c.Content then line(c.Content, Enum.Font.Gotham, "$Sub", 2) end
	local closed = false
	local function close()
		if closed then return end
		closed = true
		tw(card, 0.3, { Position = UDim2.new(1.2, 0, 0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.delay(0.28, function()
			tw(wrap, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
			task.delay(0.26, function() wrap:Destroy() end)
		end)
	end
	if c.Buttons then
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), LayoutOrder = 3, Parent = body }, { list(6, true) })
		for _, b in ipairs(c.Buttons) do
			local bc = color(b.Color, T.Hover)
			local btn = make("TextButton", { Text = b.Title, BackgroundColor3 = bc, TextColor3 = contrast(bc), Size = UDim2.new(1 / #c.Buttons, -6, 1, 0), Parent = row }, { corner(8) })
			btn.Activated:Connect(function() safe(b.Callback) close() end)
		end
	end
	local x = make("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -28, 0, 2), Text = "×", TextSize = 18, TextColor3 = "$Sub", Parent = card })
	x.Activated:Connect(close)
	local bar = make("Frame", { BackgroundColor3 = col, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), Parent = card })
	card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not closed then wrap.Size = UDim2.new(1, 0, 0, card.AbsoluteSize.Y) end
	end)
	task.defer(function()
		wrap.Size = UDim2.new(1, 0, 0, card.AbsoluteSize.Y)
		tw(card, 0.5, { Position = UDim2.new() }, Enum.EasingStyle.Back)
		tw(bar, duration, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
		task.delay(duration, close)
	end)
	return { Close = close }
end

local Elements = {}
Elements.__index = Elements

local function label(parent, text, font, size, col, i)
	return make("TextLabel", { BackgroundTransparency = 1, Text = text or "", Font = font, TextSize = size, TextColor3 = col, TextWrapped = true,
		RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i, Parent = parent })
end

local function card(section, c, rightWidth)
	section.count = section.count + 1
	local col = c.Color and color(c.Color)
	local root = make("TextButton", { BackgroundColor3 = col or "$Card", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = section.count, Parent = section:_holder() }, { corner(10), stroke(nil, 1, col and 0.7 or 0), list(8), pad(12, 10) })
	local scale = make("UIScale", { Parent = root })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = root },
		{ make("UISizeConstraint", { MinSize = Vector2.new(0, 26) }) })
	local left = 0
	local image
	if c.Image then
		image = make("ImageLabel", { Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = asset(c.Image), Parent = row }, { corner(8) })
		left = 44
	elseif c.Icon then
		image = icon(c.Icon, 18, col and contrast(col) or "$Text", row)
		image.Position = UDim2.fromOffset(0, 4)
		left = 28
	end
	local texts = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -(left + (rightWidth or 0)), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Parent = row }, { list(2), pad(0, 4) })
	local title = label(texts, c.Title, Enum.Font.GothamBold, 13, col and contrast(col) or "$Text", 1)
	local desc = label(texts, c.Desc, Enum.Font.Gotham, 12, col and contrast(col) or "$Sub", 2)
	desc.Visible = c.Desc ~= nil
	local api = { Root = root, Locked = c.Locked or false }
	function api:SetTitle(t) title.Text = t end
	function api:SetDesc(t) desc.Text = t or "" desc.Visible = t ~= nil end
	function api:SetColor(v)
		local n = color(v)
		if not n then return end
		if bound[root] then bound[root].BackgroundColor3 = nil end
		for _, o in ipairs({ title, desc }) do
			if bound[o] then bound[o].TextColor3 = nil end
			o.TextColor3 = contrast(n)
		end
		tw(root, 0.35, { BackgroundColor3 = n })
	end
	function api:Lock() api.Locked = true root.BackgroundTransparency = 0.6 title.TextTransparency = 0.5 end
	function api:Unlock() api.Locked = false root.BackgroundTransparency = 0 title.TextTransparency = 0 end
	function api:Destroy() root:Destroy() end
	if api.Locked then api:Lock() end
	local function hover(on)
		if api.Locked then return end
		if bound[root] and bound[root].BackgroundColor3 then
			tw(root, 0.25, { BackgroundColor3 = on and T.Hover or T.Card })
		else
			tw(root, 0.25, { BackgroundTransparency = on and 0.12 or 0 })
		end
	end
	root.MouseEnter:Connect(function() hover(true) end)
	root.MouseLeave:Connect(function() hover(false) tw(scale, 0.3, { Scale = 1 }) end)
	root.MouseButton1Down:Connect(function() tw(scale, 0.12, { Scale = 0.975 }) end)
	root.MouseButton1Up:Connect(function() tw(scale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back) end)
	table.insert(section.window.searchables, { root = root, title = title })
	return api, row, root
end

local function register(section, c, el)
	if c.Flag then
		Drip.Flags[c.Flag] = el
		el.Flag = c.Flag
	end
	return el
end
local function changed(section) section.window:_autosave() end

function Elements:Button(c)
	local api, row, root = card(self, c, 24)
	local arrow = icon("chevron-right", 16, c.Color and contrast(color(c.Color, T.Card)) or "$Sub", row)
	arrow.AnchorPoint, arrow.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 5)
	root.Activated:Connect(function() if not api.Locked then safe(c.Callback) end end)
	return api
end

function Elements:Toggle(c)
	local api, row, root = card(self, c, 50)
	local track = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(40, 22), BackgroundColor3 = "$Stroke", Parent = row }, { corner(11) })
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1,1,1), BackgroundTransparency = 1, Parent = track }, { corner(11) })
	shine(fill)
	local knob = make("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = "$Sub", ZIndex = 2, Parent = track }, { corner(8) })
	function api:Set(v, silent)
		api.Value = v and true or false
		tw(fill, 0.25, { BackgroundTransparency = api.Value and 0 or 1 })
		tw(knob, 0.35, { Position = UDim2.fromOffset(api.Value and 21 or 3, 3), BackgroundColor3 = api.Value and T.OnAccent or T.Sub }, Enum.EasingStyle.Back)
		if not silent then safe(c.Callback, api.Value) changed(self.section) end
	end
	api.section = self
	table.insert(repaint, function() knob.BackgroundColor3 = api.Value and T.OnAccent or T.Sub end)
	api:Set(c.Value or c.Default or false, true)
	root.Activated:Connect(function() if not api.Locked then api:Set(not api.Value) end end)
	return register(self, c, api)
end

function Elements:Slider(c)
	local v = c.Value or {}
	local min, max, step = v.Min or c.Min or 0, v.Max or c.Max or 100, c.Step or 1
	local api, row, root = card(self, c, 56)
	api.section = self
	local out = make("TextBox", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(50, 24), BackgroundColor3 = "$Bg",
		TextColor3 = "$Text", ClearTextOnFocus = false, Parent = row }, { corner(6), stroke() })
	local hit = make("TextButton", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 2, Parent = root })
	local track = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = "$Stroke", Parent = hit }, { corner(3) })
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1,1,1), Parent = track }, { corner(3) })
	shine(fill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = "$Accent", Parent = fill }, { corner(7) })
	function api:Set(n, silent)
		n = math.clamp(tonumber(n) or min, min, max)
		n = math.clamp(tonumber(string.format("%.4f", min + math.floor((n - min) / step + 0.5) * step)), min, max)
		local diff = n ~= api.Value
		api.Value = n
		out.Text = tostring(n) .. (c.Suffix or "")
		tw(fill, 0.12, { Size = UDim2.fromScale(max > min and (n - min) / (max - min) or 0, 1) })
		if diff and not silent then safe(c.Callback, n) changed(self.section) end
	end
	local function at(pos) api:Set(min + (max - min) * math.clamp((pos.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)) end
	local page = self.page
	drag(hit, function(i)
		if api.Locked then return end
		page.ScrollingEnabled = false
		tw(knob, 0.2, { Size = UDim2.fromOffset(19, 19) }, Enum.EasingStyle.Back)
		at(i.Position)
	end, function(_, pos) if not api.Locked then at(pos) end end, function()
		page.ScrollingEnabled = true
		tw(knob, 0.25, { Size = UDim2.fromOffset(14, 14) })
	end)
	out.FocusLost:Connect(function()
		if not api.Locked then api:Set(string.match(out.Text, "%-?[%d%.]+")) end
		out.Text = tostring(api.Value) .. (c.Suffix or "")
	end)
	api:Set(v.Default or c.Default or min, true)
	return register(self, c, api)
end

function Elements:Input(c)
	local api, _, root = card(self, c)
	api.section = self
	local box = make("TextBox", { Size = UDim2.new(1, 0, 0, c.Type == "Textarea" and 70 or 32), BackgroundColor3 = "$Bg", TextColor3 = "$Text", PlaceholderColor3 = "$Sub",
		PlaceholderText = c.Placeholder or "Digite aqui...", ClearTextOnFocus = false, MultiLine = c.Type == "Textarea", TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, Parent = root }, { corner(8), pad(10, 4) })
	local s = stroke()
	s.Parent = box
	box.Focused:Connect(function() tw(s, 0.25, { Color = T.Accent }) end)
	function api:Set(t, silent)
		api.Value = tostring(t or "")
		box.Text = api.Value
		if not silent then safe(c.Callback, api.Value) changed(self.section) end
	end
	box.FocusLost:Connect(function()
		tw(s, 0.25, { Color = T.Stroke })
		if api.Locked then box.Text = api.Value else api:Set(box.Text) end
	end)
	api:Set(c.Value or "", true)
	return register(self, c, api)
end
Elements.Textbox = Elements.Input

local function drawer(root, height)
	local d = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 0), Visible = false, LayoutOrder = 3, Parent = root })
	local open = false
	return d, function(force)
		if force ~= nil then open = force else open = not open end
		if open then d.Visible = true end
		tw(d, 0.35, { Size = UDim2.new(1, 0, 0, open and height() or 0) })
		if not open then task.delay(0.35, function() if not open then d.Visible = false end end) end
	end
end

function Elements:Dropdown(c)
	local api, row, root = card(self, c, 24)
	api.section = self
	local values = c.Values or {}
	local arrow = icon("chevron-down", 16, "$Sub", row)
	arrow.AnchorPoint, arrow.Position = Vector2.new(0.5, 0.5), UDim2.new(1, -8, 0, 13)
	local shown = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), TextColor3 = "$Accent", TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 2, Parent = root })
	local searching = #values > 6 or c.SearchBarEnabled
	local panel, toggle = drawer(root, function() return math.min(#values, 5) * 34 + (searching and 36 or 0) end)
	local search = make("TextBox", { Visible = searching or false, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = "$Bg", TextColor3 = "$Text",
		PlaceholderText = "Pesquisar...", ClearTextOnFocus = false, Parent = panel }, { corner(8) })
	local scroll = make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, searching and 36 or 0), Size = UDim2.new(1, 0, 1, searching and -36 or 0),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 2, Parent = panel }, { list(4) })
	local buttons = {}
	local function selected(x)
		if c.Multi then return table.find(api.Value, x) ~= nil end
		return api.Value == x
	end
	local function paint()
		for x, b in pairs(buttons) do
			tw(b, 0.2, { BackgroundTransparency = selected(x) and 0 or 1 })
			b.Text = (selected(x) and "●  " or "     ") .. tostring(x)
		end
		local text = c.Multi and table.concat(api.Value, ", ") or tostring(api.Value or "")
		shown.Text = text ~= "" and text or "Selecionar"
	end
	function api:Set(x, silent)
		if c.Multi then api.Value = type(x) == "table" and table.clone(x) or (x and { x } or {})
		else api.Value = x end
		paint()
		if not silent then safe(c.Callback, api.Value) changed(self.section) end
	end
	function api:Refresh(new)
		values = new
		for _, b in pairs(buttons) do b:Destroy() end
		table.clear(buttons)
		for i, x in ipairs(values) do
			local b = make("TextButton", { Size = UDim2.new(1, -4, 0, 30), BackgroundColor3 = "$Hover", TextColor3 = "$Text", TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = i, Parent = scroll }, { corner(8), pad(8, 0) })
			buttons[x] = b
			b.Activated:Connect(function()
				if api.Locked then return end
				if c.Multi then
					local n = table.clone(api.Value)
					local at = table.find(n, x)
					if at then table.remove(n, at) else table.insert(n, x) end
					api:Set(n)
				else
					api:Set(x)
					toggle(false)
					tw(arrow, 0.3, { Rotation = 0 })
				end
			end)
		end
		paint()
		if panel.Visible then toggle(true) end
	end
	api.Select = api.Set
	search:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower(search.Text)
		for x, b in pairs(buttons) do b.Visible = string.find(string.lower(tostring(x)), q, 1, true) ~= nil end
	end)
	local open = false
	root.Activated:Connect(function()
		if api.Locked then return end
		open = not panel.Visible
		toggle(open)
		tw(arrow, 0.3, { Rotation = open and 180 or 0 })
	end)
	api.Value = c.Multi and {} or nil
	api:Set(c.Value, true)
	api:Refresh(values)
	return register(self, c, api)
end

function Elements:Keybind(c)
	local api, row, root = card(self, c, 90)
	api.section = self
	local b = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(82, 26), BackgroundColor3 = "$Bg",
		TextColor3 = "$Text", Font = Enum.Font.Code, Parent = row }, { corner(6), stroke() })
	local listening = false
	function api:Set(k, silent)
		if typeof(k) == "EnumItem" then k = k.Name end
		api.Value = k or "None"
		b.Text = api.Value
		if not silent then safe(c.Changed, api.Value) changed(self.section) end
	end
	b.Activated:Connect(function() if not api.Locked then listening = true Drip.Binding = true b.Text = "..." end end)
	connect(UIS.InputBegan, function(i, processed)
		if listening and i.UserInputType == Enum.UserInputType.Keyboard then
			listening = false
			task.defer(function() Drip.Binding = false end)
			if i.KeyCode == Enum.KeyCode.Escape then api:Set(api.Value, true)
			elseif i.KeyCode == Enum.KeyCode.Backspace then api:Set("None")
			else api:Set(i.KeyCode.Name) end
		elseif not processed and not api.Locked and i.KeyCode.Name == api.Value and root.Parent then
			safe(c.Callback, api.Value)
		end
	end)
	api:Set(c.Value or "None", true)
	return register(self, c, api)
end

function Elements:Colorpicker(c)
	local api, row, root = card(self, c, 42)
	api.section = self
	local preview = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 1), Size = UDim2.fromOffset(34, 24), Parent = row }, { corner(6), stroke() })
	local panel, toggle = drawer(root, function() return 140 end)
	local sv = make("TextButton", { Size = UDim2.new(1, 0, 0, 108), Parent = panel }, { corner(8) })
	local function layer(col, rot, a, b)
		make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = col, Parent = sv },
			{ corner(8), make("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(a, b) }) })
	end
	layer(Color3.new(1,1,1), 0, 0, 1)
	layer(Color3.new(0,0,0), 90, 1, 0)
	local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, ZIndex = 3, Parent = sv }, { corner(6), stroke(Color3.new(1,1,1), 2) })
	local hue = make("TextButton", { Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Color3.new(1,1,1), Parent = panel }, { corner(9) })
	local keys = {}
	for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1))) end
	make("UIGradient", { Color = ColorSequence.new(keys), Parent = hue })
	local h, s, v = 0, 0, 1
	local function apply(silent)
		api.Value = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = api.Value
		sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		dot.Position = UDim2.fromScale(s, 1 - v)
		if not silent then safe(c.Callback, api.Value) changed(self) end
	end
	function api:Set(col, silent)
		h, s, v = color(col, Color3.new(1,1,1)):ToHSV()
		apply(silent)
	end
	local page = self.page
	local function rel(o, p, axis) return math.clamp((p[axis] - o.AbsolutePosition[axis]) / math.max(o.AbsoluteSize[axis], 1), 0, 1) end
	local function picker(o, fn)
		drag(o, function(i) if not api.Locked then page.ScrollingEnabled = false fn(i.Position) end end,
			function(_, p) if not api.Locked then fn(p) end end, function() page.ScrollingEnabled = true end)
	end
	picker(sv, function(p) s, v = rel(sv, p, "X"), 1 - rel(sv, p, "Y") apply() end)
	picker(hue, function(p) h = rel(hue, p, "X") apply() end)
	root.Activated:Connect(function() if not api.Locked then toggle() end end)
	api:Set(c.Default or c.Value or Color3.new(1,1,1), true)
	return register(self, c, api)
end

function Elements:Paragraph(c) return (card(self, c)) end

function Elements:Image(c)
	self.count = self.count + 1
	local img = make("ImageButton", { Size = UDim2.new(1, 0, 0, c.Height or 120), BackgroundColor3 = "$Card", Image = asset(c.Image),
		ScaleType = c.Fit and Enum.ScaleType.Fit or Enum.ScaleType.Crop, LayoutOrder = self.count, Parent = self:_holder() }, { corner(10), stroke() })
	img.Activated:Connect(function() safe(c.Callback) end)
	return { Root = img, SetImage = function(_, v) img.Image = asset(v) end }
end

function Elements:Divider()
	self.count = self.count + 1
	local f = make("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1,1,1), BackgroundTransparency = 0.7, LayoutOrder = self.count, Parent = self:_holder() })
	shine(f)
end

function Elements:Code(c)
	local api = self:Paragraph({ Title = c.Title or "Código", Desc = c.Code })
	for _, o in ipairs(api.Root:GetDescendants()) do
		if o:IsA("TextLabel") and o.Text == c.Code then o.RichText, o.Font = false, Enum.Font.Code end
	end
	api.Root.Activated:Connect(function() if setclipboard then setclipboard(c.Code) Drip:Notify({ Title = "Código copiado", Type = "success" }) end end)
	return api
end

function Elements:Discord(c)
	if c.Banner then self:Image({ Image = c.Banner, Height = 90 }) end
	return self:Button({ Title = c.Title or "Entrar no Discord", Desc = c.Desc or "Toque para copiar o convite", Image = c.Image,
		Icon = c.Icon or "geist:logo-discord", Color = c.Color or "#2EAA60", Callback = function()
			if setclipboard then
				setclipboard(c.Link)
				Drip:Notify({ Title = "Link copiado", Content = c.Link, Type = "success" })
			else
				Drip:Notify({ Title = "Copie o link", Content = c.Link, Duration = 10 })
			end
			safe(c.Callback)
		end })
end

function Elements:Space(c)
	self.count = self.count + 1
	make("Frame", { Size = UDim2.new(1, 0, 0, c and c.Height or 8), BackgroundTransparency = 1, LayoutOrder = self.count, Parent = self:_holder() })
end

function Drip:AddTheme(t) Themes[t.Name] = theme(t) end
function Drip:SetTheme(name)
	if not Themes[name] then return end
	T = Themes[name]
	for o, props in pairs(bound) do
		for prop, key in pairs(props) do o[prop] = T[key] end
	end
	for _, fn in ipairs(repaint) do fn() end
end
function Drip:GetThemes()
	local n = {}
	for k in pairs(Themes) do table.insert(n, k) end
	table.sort(n)
	return n
end

function Drip:CreateWindow(cfg)
	if cfg.Theme then Drip:SetTheme(cfg.Theme) end
	local W = { searchables = {}, tabs = {}, open = true }
	local want = cfg.Size or UDim2.fromOffset(640, 430)
	local function fit(w, h)
		local v = screen()
		return math.max(280, math.min(w, v.X - 16)), math.max(220, math.min(h, v.Y - 16))
	end
	local width, height = fit(want.X.Offset, want.Y.Offset)

	local main = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Color3.new(1,1,1), Active = true, Parent = Gui }, { corner(16) })
	W.Frame = main -- exposto pra permitir salvar/restaurar o tamanho da janela de fora da lib
	local bg = make("UIGradient", { Rotation = 90, Parent = main })
	local function paintBg() bg.Color = ColorSequence.new(T.Panel, T.Bg) end
	paintBg()
	table.insert(repaint, paintBg)
	local edge = stroke(Color3.new(1,1,1), 1.4)
	edge.Parent = main
	shine(edge, 50)
	local scale = make("UIScale", { Scale = 0.85, Parent = main })
	local function fitScale() return math.min(1, (screen().X - 8) / main.Size.X.Offset, (screen().Y - 8) / main.Size.Y.Offset) end

	local top = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Parent = main })
	make("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = "$Stroke", Parent = top })
	local logo = icon(cfg.Icon or "droplet", 26, "$Accent", top)
	logo.Position = UDim2.fromOffset(16, 13)
	local nameW = width < 500 and 106 or 140
	local title = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 9), Size = UDim2.fromOffset(nameW, 20), Text = cfg.Title or "Drip Menu",
		Font = Enum.Font.GothamBlack, TextSize = width < 500 and 15 or 18, TextColor3 = Color3.new(1,1,1), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
	shine(title, 70)
	make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 29), Size = UDim2.fromOffset(nameW, 14), Text = "by " .. (cfg.Author or "willz"),
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = "$Sub", TextXAlignment = Enum.TextXAlignment.Left, Parent = top })
	local tags = make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(58 + nameW, 10), Size = UDim2.new(1, -(58 + nameW + 88), 0, 32),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, Parent = top }, { list(6, true), pad(2, 3) })
	local function topButton(x, text)
		local b = make("TextButton", { Position = UDim2.new(1, x, 0, 10), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = "$Card", Text = text, TextSize = 18, TextColor3 = "$Text", Parent = top }, { corner(9), stroke() })
		b.MouseEnter:Connect(function() tw(b, 0.2, { BackgroundColor3 = T.Hover }) end)
		b.MouseLeave:Connect(function() tw(b, 0.2, { BackgroundColor3 = T.Card }) end)
		return b
	end
	local minimize, close = topButton(-80, "–"), topButton(-42, "×")

	local rail = make("Frame", { BackgroundTransparency = 1, Active = true, Position = UDim2.fromOffset(0, 52), Size = UDim2.new(0, 60, 1, -52), Parent = main })
	make("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = "$Stroke", Parent = rail })
	local railScroll = make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -61),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, Parent = rail })
	local indicator = make("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = "$Hover", Visible = false, Parent = railScroll }, { corner(12) })
	local tabList = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 2, Parent = railScroll }, { list(6), pad(3, 3) })
	local avatar = make("ImageButton", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = "$Card", Parent = rail }, { corner(20) })
	local ring = stroke(Color3.new(1,1,1), 2)
	ring.Parent = avatar
	shine(ring, 90)
	task.spawn(function()
		pcall(function() avatar.Image = Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
	end)
	avatar.Activated:Connect(function() Drip:Notify({ Title = LP.DisplayName, Content = "@" .. LP.Name, Icon = "user" }) end)

	local body = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 52), Size = UDim2.new(1, -60, 1, -52), ClipsDescendants = true, Parent = main })
	local heading = make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(0.5, -16, 0, 30), Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = "$Text", TextXAlignment = Enum.TextXAlignment.Left, Parent = body })
	local find = make("TextBox", { Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.new(0.5, -12, 0, 28), BackgroundColor3 = "$Card", TextColor3 = "$Text", PlaceholderColor3 = "$Sub",
		PlaceholderText = "Pesquisar...", ClearTextOnFocus = false, Parent = body }, { corner(8), stroke() })
	find:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower(find.Text)
		for _, e in ipairs(W.searchables) do
			if e.root.Parent then e.root.Visible = string.find(string.lower(e.title.Text), q, 1, true) ~= nil end
		end
	end)

	local function clamp(x, y)
		local v, k = screen(), scale.Scale
		local mx, my = math.max(0, (v.X - main.Size.X.Offset * k) / 2), math.max(0, (v.Y - main.Size.Y.Offset * k) / 2)
		return UDim2.new(0.5, math.clamp(x, -mx, mx), 0.5, math.clamp(y, -my, my))
	end
	local origin
	drag(top, function(input)
		local p, a, z = input.Position, tags.AbsolutePosition, tags.AbsoluteSize
		if tags.AbsoluteCanvasSize.X > z.X + 2 and p.X >= a.X and p.X <= a.X + z.X then return false end
		origin = main.Position
		tw(edge, 0.2, { Thickness = 2.4 })
	end, function(d)
		tw(main, 0.09, { Position = clamp(origin.X.Offset + d.X, origin.Y.Offset + d.Y) }, Enum.EasingStyle.Sine)
	end, function() tw(edge, 0.3, { Thickness = 1.4 }) end)
	local grip = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Text = "◢", TextSize = 11, TextColor3 = "$Sub", ZIndex = 5, Parent = main })
	local startSize
	drag(grip, function() startSize = main.Size end, function(d)
		local w, h = fit(startSize.X.Offset + d.X * 2, startSize.Y.Offset + d.Y * 2)
		main.Size = UDim2.fromOffset(w, h)
	end, function() main.Position = clamp(main.Position.X.Offset, main.Position.Y.Offset) end)

	local ob = cfg.OpenButton or {}
	local float = make("TextButton", { Position = UDim2.new(0, 14, 0.3, 0), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = "$Panel", Visible = ob.AlwaysShow or false, ZIndex = 40, Parent = Gui }, { corner(14) })
	local fs = stroke(Color3.new(1,1,1), 1.6)
	fs.Parent = float
	shine(fs, 90)
	local floatScale = make("UIScale", { Parent = float })
	local floatIcon = icon(ob.Icon or cfg.Icon or "droplet", 28, "$Accent", float)
	floatIcon.AnchorPoint, floatIcon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

	local function setOpen(v)
		W.open = v
		if v then
			main.Visible = true
			tw(scale, 0.45, { Scale = fitScale() }, Enum.EasingStyle.Back)
		else
			tw(scale, 0.22, { Scale = 0.8 * fitScale() }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			task.delay(0.22, function() if not W.open then main.Visible = false end end)
		end
	end
	local function showFloat()
		if float.Visible then return end
		float.Visible = true
		floatScale.Scale = 0
		tw(floatScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	function W:Toggle() if W.open then showFloat() end setOpen(not W.open) end
	function W:SetToggleKey(k) W.key = k end
	function W:SetOpenButtonIcon(v)
		floatIcon:Destroy()
		floatIcon = icon(v, 28, "$Accent", float)
		floatIcon.AnchorPoint, floatIcon.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	end
	local fOrigin, moved
	drag(float, function() fOrigin, moved = float.Position, false tw(floatScale, 0.15, { Scale = 0.9 }) end, function(d)
		if d.Magnitude > 8 then moved = true end
		if moved then
			local v = Gui.AbsoluteSize
			float.Position = UDim2.fromOffset(math.clamp(fOrigin.X.Scale * v.X + fOrigin.X.Offset + d.X, 0, v.X - 52), math.clamp(fOrigin.Y.Scale * v.Y + fOrigin.Y.Offset + d.Y, 0, v.Y - 52))
		end
	end, function()
		tw(floatScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		if not moved then setOpen(not W.open) end
	end)
	minimize.Activated:Connect(function() showFloat() setOpen(false) end)
	W.key = cfg.ToggleKey or Enum.KeyCode.RightShift
	connect(UIS.InputBegan, function(i, processed)
		if not processed and not Drip.Binding and i.KeyCode == W.key then W:Toggle() end
	end)

	function W:Dialog(c)
		local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 1, ZIndex = 20, Parent = main }, { corner(16) })
		local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.min(320, main.Size.X.Offset - 32), 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = "$Panel", Parent = shade }, { corner(14), stroke(), list(12), pad(18) })
		local bs = make("UIScale", { Scale = 0.7, Parent = box })
		label(box, c.Title, Enum.Font.GothamBold, 16, "$Text", 1)
		if c.Content then label(box, c.Content, Enum.Font.Gotham, 13, "$Sub", 2) end
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), LayoutOrder = 3, Parent = box }, { list(8, true) })
		for i, b in ipairs(c.Buttons) do
			local col = color(b.Color, T.Hover)
			local btn = make("TextButton", { Text = b.Title, Font = Enum.Font.GothamBold, BackgroundColor3 = col, TextColor3 = contrast(col), LayoutOrder = i,
				Size = UDim2.new(1 / #c.Buttons, -8 * (#c.Buttons - 1) / #c.Buttons, 1, 0), Parent = row }, { corner(9) })
			btn.Activated:Connect(function() shade:Destroy() safe(b.Callback) end)
		end
		tw(shade, 0.25, { BackgroundTransparency = 0.35 })
		tw(bs, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	function W:Destroy()
		Gui:Destroy()
	end
	close.Activated:Connect(function()
		W:Dialog({ Title = "Tem certeza que deseja fechar o " .. (cfg.Title or "DripMenu") .. "?", Buttons = {
			{ Title = "Não", Color = GREEN },
			{ Title = "Sim", Color = RED, Callback = function()
				safe(W.onClose)
				setOpen(false)
				task.delay(0.25, function() W:Destroy() end)
			end },
		} })
	end)
	function W:OnClose(fn) W.onClose = fn end

	function W:Tag(c)
		local col = color(c.Color, T.Accent)
		local f = make("Frame", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = "$Card", Parent = tags }, { corner(13), pad(10, 0), list(6, true) })
		local s = stroke(col, 1, 0.35)
		s.Parent = f
		f.UIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		if c.Icon then icon(c.Icon, 13, col, f) else make("Frame", { Size = UDim2.fromOffset(7, 7), BackgroundColor3 = col, Parent = f }, { corner(4) }) end
		local t = make("TextLabel", { BackgroundTransparency = 1, Text = c.Title, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = "$Text", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = f })
		return { SetTitle = function(_, v) t.Text = v end, Destroy = function() f:Destroy() end }
	end

	local index, current = 0, nil
	function W:Tab(c)
		index = index + 1
		local at = index
		local tab = setmetatable({ window = W, count = 0, sections = {} }, Elements)
		local button = make("TextButton", { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, LayoutOrder = at, ZIndex = 3, Parent = tabList })
		local ic = icon(c.Locked and "lock" or c.Icon or "circle", 20, "$Sub", button)
		ic.AnchorPoint, ic.Position, ic.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 3
		local page = make("ScrollingFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -42), Visible = false,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 2, ScrollBarImageColor3 = "$Sub", Parent = body })
		tab.page = page
		local border = stroke(Color3.new(1,1,1), 1.6, 1)
		border.Parent = button
		corner(12).Parent = button
		shine(border, 110)
		tab.border = border
		if not Icons then button.Text, button.TextColor3, ic.Visible = string.sub(c.Title or "?", 1, 1), T.Text, false end
		local columns = {}
		for i = 1, 2 do
			columns[i] = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.5, -15, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = page }, { list(12), pad(0, 3) })
		end

		local queued = false
		local function arrange()
			if queued then return end
			queued = true
			task.defer(function()
				task.wait()
				queued = false
				local two = main.Size.X.Offset - 60 >= 440
				columns[1].Position, columns[1].Size = UDim2.fromOffset(10, 0), two and UDim2.new(0.5, -15, 0, 0) or UDim2.new(1, -20, 0, 0)
				columns[2].Position, columns[2].Visible = UDim2.new(0.5, 5, 0, 0), two
				local h = { 0, 0 }
				for i, s in ipairs(tab.sections) do
					local col = 1
					if two then col = s.side == "Left" and 1 or s.side == "Right" and 2 or (h[2] < h[1] and 2 or 1) end
					s.frame.LayoutOrder, s.frame.Parent = i, columns[col]
					h[col] = h[col] + (s.frame.AbsoluteSize.Y > 0 and s.frame.AbsoluteSize.Y or s.count * 50) + 12
				end
			end)
		end
		connect(main:GetPropertyChangedSignal("Size"), arrange)

		function tab:Section(sc)
			sc = sc or {}
			local frame = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = columns[1] }, { list(8) })
			local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = frame }, { list(8), pad(2, 0) })
			local section = setmetatable({ window = W, page = page, count = 0, frame = frame, side = sc.Side }, Elements)
			function section:_holder() return holder end
			if sc.Title then
				local head = make("TextButton", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Text = sc.Title, Font = Enum.Font.GothamBold, TextSize = 14,
					TextColor3 = "$Text", TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = frame }, { make("UIPadding", { PaddingLeft = UDim.new(0, 11) }) })
				shine(make("Frame", { Position = UDim2.fromOffset(-9, 4), Size = UDim2.fromOffset(3, 14), BackgroundColor3 = Color3.new(1,1,1), Parent = head }, { corner(2) }), 120)
				head.Activated:Connect(function() holder.Visible = not holder.Visible end)
			end
			table.insert(tab.sections, section)
			arrange()
			return section
		end
		function tab:_holder()
			if not tab.loose then tab.loose = tab:Section() end
			return tab.loose:_holder()
		end
		function tab:Select()
			if c.Locked then Drip:Notify({ Title = "Aba bloqueada", Type = "warning", Duration = 3 }) return end
			if current == tab then return end
			if current then
				current.page.Visible = false
				tw(current.border, 0.25, { Transparency = 1 })
				local old = current.icon
				if bound[old] and bound[old].ImageColor3 then bound[old].ImageColor3 = "Sub" old.ImageColor3 = T.Sub end
			end
			current = tab
			tw(border, 0.35, { Transparency = 0 })
			heading.Text = c.Title or ""
			find.Text = ""
			page.Visible = true
			page.Position = UDim2.fromOffset(0, 62)
			tw(page, 0.4, { Position = UDim2.fromOffset(0, 42) })
			if bound[ic] and bound[ic].ImageColor3 then bound[ic].ImageColor3 = "Text" tw(ic, 0.25, { ImageColor3 = T.Text }) end
			local pos = UDim2.fromOffset(3, 3 + (at - 1) * 50)
			if indicator.Visible then tw(indicator, 0.45, { Position = pos }, Enum.EasingStyle.Back)
			else indicator.Position, indicator.Visible = pos, true end
			arrange()
		end
		tab.icon = ic
		button.Activated:Connect(function() tab:Select() end)
		if not current and not c.Locked then tab:Select() end
		return tab
	end

	function W:Section(sc)
		return { Tab = function(_, c) return W:Tab(c) end, Title = sc and sc.Title }
	end
	function W:EditOpenButton(o)
		if o.Icon then W:SetOpenButtonIcon(o.Icon) end
		if o.Enabled == false then float.Visible = false end
	end

	function W:Dashboard(c)
		c = c or {}
		local tab = W:Tab({ Title = c.Title or "Painel", Icon = c.Icon or "lucide:layout-dashboard" })
		local left = tab:Section({ Title = "Jogo atual", Side = "Left" })
		local right = tab:Section({ Title = "Desempenho", Side = "Right" })
		local function panel(section, h)
			section.count = section.count + 1
			local f = make("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = "$Card", LayoutOrder = section.count, Parent = section:_holder() }, { corner(12) })
			local line = stroke(Color3.new(1,1,1), 1.2, 0.45)
			line.Parent = f
			shine(line, 45)
			return f
		end
		local function txt(parent, text, x, y, w, h, size, font, col)
			return make("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, w, 0, h), Text = text, TextSize = size,
				Font = font or Enum.Font.Gotham, TextColor3 = col or "$Sub", TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
		end

		local gameCard = panel(left, 92)
		make("ImageLabel", { Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = "$Hover",
			Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150", Parent = gameCard }, { corner(12) })
		local gameName = txt(gameCard, "Carregando...", 88, 16, -98, 40, 14, Enum.Font.GothamBold, "$Text")
		txt(gameCard, "ID " .. game.PlaceId, 88, 60, -98, 16, 11)
		task.spawn(function()
			local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
			gameName.Text = ok and info.Name or game.Name
		end)

		local people = panel(left, 92)
		txt(people, "JOGADORES NO SERVIDOR", 14, 10, -28, 14, 10, Enum.Font.GothamBold)
		local count = txt(people, "0", 14, 28, -28, 36, 30, Enum.Font.GothamBlack, "$Text")
		local track = make("Frame", { Position = UDim2.new(0, 14, 1, -18), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = "$Stroke", Parent = people }, { corner(3) })
		local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1,1,1), Parent = track }, { corner(3) })
		shine(fill, 100)

		local meter = panel(right, 130)
		txt(meter, "FPS", 14, 10, -28, 14, 10, Enum.Font.GothamBold)
		local number = txt(meter, "--", 14, 24, -28, 46, 44, Enum.Font.GothamBlack, Color3.new(1,1,1))
		shine(number, 80)
		local quality = txt(meter, "", 14, 10, -28, 14, 11, Enum.Font.GothamBold)
		quality.TextXAlignment = Enum.TextXAlignment.Right
		local graph = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 14, 1, -52), Size = UDim2.new(1, -28, 0, 40), Parent = meter })
		local bars, history = {}, {}
		for i = 1, 24 do
			bars[i] = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) / 24, 1, 1, 0), Size = UDim2.new(1 / 24, -2, 0, 2),
				BackgroundColor3 = "$Accent", BackgroundTransparency = 1 - (0.2 + i / 30), Parent = graph }, { corner(2) })
		end

		local net = panel(right, 62)
		txt(net, "PING", 14, 10, -28, 14, 10, Enum.Font.GothamBold)
		local ping = txt(net, "--", 14, 28, -28, 24, 20, Enum.Font.GothamBlack, "$Text")
		local session = panel(right, 62)
		txt(session, "TEMPO DE SESSÃO", 14, 10, -28, 14, 10, Enum.Font.GothamBold)
		local time = txt(session, "00:00:00", 14, 28, -28, 24, 20, Enum.Font.Code, "$Text")

		left:Button({ Title = "Copiar ID do servidor", Icon = "lucide:copy", Callback = function()
			if setclipboard then setclipboard(game.JobId) Drip:Notify({ Title = "ID copiado", Type = "success" }) end
		end })
		left:Button({ Title = "Reentrar no servidor", Icon = "lucide:refresh-cw", Callback = function()
			W:Dialog({ Title = "Reentrar neste servidor?", Buttons = {
				{ Title = "Não", Color = GREEN },
				{ Title = "Sim", Color = RED, Callback = function()
					game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
				end },
			} })
		end })

		local started, wait = os.clock(), 1
		connect(RunService.Heartbeat, function(dt)
			wait = wait + dt
			if wait < 0.5 or not (main.Visible and tab.page.Visible) then return end
			wait = 0
			number.Text = tostring(fps)
			quality.Text = fps >= 50 and "ÓTIMO" or fps >= 30 and "BOM" or "BAIXO"
			quality.TextColor3 = fps >= 50 and GREEN or fps >= 30 and rgb(240,180,60) or RED
			table.insert(history, fps)
			if #history > 24 then table.remove(history, 1) end
			local top_ = math.max(60, table.unpack(history))
			for i = 1, 24 do
				local v = history[#history - 24 + i]
				bars[i].Size = UDim2.new(1 / 24, -2, 0, v and math.max(2, 40 * v / top_) or 2)
			end
			local n, max = #Players:GetPlayers(), Players.MaxPlayers
			count.Text = n .. " / " .. max
			tw(fill, 0.4, { Size = UDim2.fromScale(math.clamp(n / math.max(max, 1), 0, 1), 1) })
			local ok, ms = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
			ping.Text = ok and math.floor(ms) .. " ms" or "--"
			local e = math.floor(os.clock() - started)
			time.Text = string.format("%02d:%02d:%02d", math.floor(e / 3600), math.floor(e / 60) % 60, e % 60)
		end)
		return tab
	end

	local folder = cfg.Folder or "DripUI"
	local function path(name) return folder .. "/" .. (name or "default") .. ".json" end
	function W:SaveConfig(name)
		if not writefile then return false end
		local data = {}
		for flag, el in pairs(Drip.Flags) do
			local v = el.Value
			if typeof(v) == "Color3" then v = { hex = v:ToHex() } end
			data[flag] = v
		end
		return (pcall(function()
			if not isfolder(folder) then makefolder(folder) end
			writefile(path(name), Http:JSONEncode(data))
		end))
	end
	function W:LoadConfig(name)
		return (pcall(function()
			for flag, v in pairs(Http:JSONDecode(readfile(path(name)))) do
				local el = Drip.Flags[flag]
				if el then
					if type(v) == "table" and v.hex then v = v.hex end
					el:Set(v)
				end
			end
		end))
	end
	local pending = false
	function W:_autosave()
		if not cfg.AutoSave or pending then return end
		pending = true
		task.delay(1, function() pending = false W:SaveConfig() end)
	end

	connect(Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		local w, h = fit(main.Size.X.Offset, main.Size.Y.Offset)
		main.Size, main.Position = UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.5)
		if W.open then scale.Scale = fitScale() end
	end)
	function W:SetTheme(n) Drip:SetTheme(n) end
	setOpen(true)
	return W
end

return Drip
