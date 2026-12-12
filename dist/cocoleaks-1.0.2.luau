--==== core.luau ====-
--== Cocoleaks / MymyLeaks — core ==--
-- Copyright (c) 2026 Cocoleaks. All rights reserved.
-- Proprietary build. Redistribution, resale and rebranding are not allowed.

local C = {
    version = "1.0.2",
    channel = "stable",
    base = "https://raw.githubusercontent.com/Gahaglet/cocoleaks/main/",
    github = "https://github.com/Gahaglet/cocoleaks",
    watermark = "COCO-PUBLIC",

    -- Dex++ palette (the same values Dex++ uses in its theme).
    accent = Color3.fromRGB(11, 90, 175),
    accent2 = Color3.fromRGB(79, 163, 255),
    bg = Color3.fromRGB(52, 52, 52),
    panel = Color3.fromRGB(45, 45, 45),
    panel2 = Color3.fromRGB(60, 60, 60),
    panel2Hover = Color3.fromRGB(68, 68, 68),
    panel3 = Color3.fromRGB(33, 33, 33),
    outline2 = Color3.fromRGB(55, 55, 55),
    textBox = Color3.fromRGB(38, 38, 38),
    menu = Color3.fromRGB(32, 32, 32),
    text = Color3.fromRGB(255, 255, 255),
    muted = Color3.fromRGB(166, 166, 166),
    placeholder = Color3.fromRGB(100, 100, 100),
    good = Color3.fromRGB(130, 220, 130),
    warn = Color3.fromRGB(255, 198, 0),
    bad = Color3.fromRGB(255, 92, 92),

    font = Enum.Font.SourceSans,
    fontBold = Enum.Font.SourceSansBold,
    fontCode = Enum.Font.Code,

    state = {
        tab = "rip",
        ripMode = "place",
        ripSelected = {},
        ripSelectedOrder = {},
        ripBusy = false,
        pickMode = false,
        saveProgress = 0,
        saveToken = 0,
        saveRoot = "Cocoleaks",
        gameName = nil,
        customName = "",
        optBinary = true,
        optDecompile = true,
        optBytecode = false,
        optSafeMode = false,
        optIgnoreDefaults = true,
        optReadme = true,
        optNil = true,
        optCharacters = false,
        optRecover = true,
        optRemovePackages = true,
        optRepairCamera = true,
        optCompress = true,
        optUSSI = true,
        optSplitSelection = true,
        optSharedStrings = false,
        optIsolatePlayers = false,
        explorerExpanded = {},
        explorerChecked = {},
        explorerSearch = "",
        detailsInstance = nil,
        scriptList = {},
        currentScript = nil,
        currentSource = nil,
        currentBytecode = nil,
        currentProtection = nil,
        currentVerdict = nil,
        scanning = false,
        urlBody = nil,
        urlProtection = nil,
    },
}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local genv = (getgenv and getgenv()) or _G
local okCore, CoreGui = pcall(function()
    return game:GetService("CoreGui")
end)
if not okCore then
    CoreGui = nil
end

C.genv = genv
C.iconAsset = genv.CocoleaksIcon

function C.globalFn(name)
    local env = C.genv or _G
    local fn = env[name]
    if type(fn) ~= "function" then
        fn = _G[name]
    end
    if type(fn) ~= "function" then
        fn = rawget(_G, name)
    end
    return fn
end

function C.httpGet(url)
    if type(url) ~= "string" or #url == 0 then
        return nil
    end
    local ok, body = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and type(body) == "string" and #body > 0 then
        return body
    end
    local requestFn = C.globalFn("request")
    if requestFn then
        local ok2, res = pcall(requestFn, { Url = url, Method = "GET" })
        if ok2 and type(res) == "table" and type(res.Body) == "string" then
            return res.Body
        end
        if ok2 and type(res) == "string" then
            return res
        end
    end
    return nil
end

function C.json(body)
    if type(body) ~= "string" or #body == 0 then
        return nil
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(body)
    end)
    return ok and data or nil
end

function C.stamp()
    local ok, value = pcall(os.date, "%Y-%m-%d_%H-%M-%S")
    return ok and value or tostring(math.floor(os.time()))
end

function C.clipText(text, maxLength)
    if #text <= maxLength then
        return text
    end
    if utf8 and utf8.offset then
        local ok, offset = pcall(utf8.offset, text, maxLength + 1)
        if ok and offset then
            return text:sub(1, offset - 1)
        end
    end
    return text:sub(1, maxLength)
end

function C.safeName(name, fallback, maxLength)
    local text = tostring(name or "")
    text = text:gsub("%c", " ")
    text = text:gsub('[<>:"/\\|?*]', "_")
    text = text:gsub("%s+", " ")
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    text = text:gsub("[%. ]+$", "")
    text = C.clipText(text, maxLength or 64)
    if #text == 0 then
        text = tostring(fallback or "file")
    end
    if text:sub(1, 1) == "." then
        text = "_" .. text
    end
    return text
end

function C.getGameName()
    if C.state.gameName and #C.state.gameName > 0 then
        return C.state.gameName
    end

    local name = nil
    local ok, value = pcall(function()
        return game.Name
    end)
    if ok and type(value) == "string" and #value > 0 then
        local lower = value:lower()
        if lower ~= "game" and lower ~= "place" and lower ~= "unknown" then
            name = value
        end
    end

    if not name then
        local infoOk, info = pcall(function()
            return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
        end)
        if infoOk and type(info) == "table" and type(info.Name) == "string" and #info.Name > 0 then
            name = info.Name
        end
    end

    name = C.safeName(name or ("Place_" .. tostring(game.PlaceId)), "Place", 72)
    C.state.gameName = name
    return name
end

function C.placeName()
    return C.getGameName()
end

function C.children(inst)
    local ok, kids = pcall(function()
        return inst:GetChildren()
    end)
    return ok and kids or {}
end

function C.safeSource(script)
    local getters = { "getscriptsource", "decompile", "getscriptcode" }
    for _, name in ipairs(getters) do
        local fn = C.globalFn(name)
        if fn then
            local ok, src = pcall(fn, script)
            if ok and type(src) == "string" and #src > 0 then
                return src
            end
        end
    end
    local ok, src = pcall(function()
        return script.Source
    end)
    if ok and type(src) == "string" and #src > 0 then
        return src
    end
    return nil
end

function C.safeBytecode(script)
    local fn = C.globalFn("getscriptbytecode")
    if not fn then
        return nil
    end
    local ok, code = pcall(fn, script)
    if ok and type(code) == "string" and #code > 0 then
        return code
    end
    return nil
end

function C.ensureFolder(path)
    local fn = C.globalFn("makefolder")
    if fn then
        pcall(fn, path)
    end
end

-- Creates every level: some executors only create one folder per call.
function C.ensurePath(path)
    local current = ""
    for part in tostring(path or ""):gmatch("[^/]+") do
        current = current == "" and part or (current .. "/" .. part)
        C.ensureFolder(current)
    end
    return path
end

function C.fileExists(path)
    local fn = C.globalFn("isfile")
    if not fn then
        return false
    end
    local ok, exists = pcall(fn, path)
    return ok and exists == true
end

function C.fileSize(path)
    local fn = C.globalFn("getfilesize") or C.globalFn("filesize")
    if not fn then
        return nil
    end
    local ok, size = pcall(fn, path)
    if ok and type(size) == "number" and size >= 0 then
        return size
    end
    return nil
end

function C.formatBytes(size)
    if type(size) ~= "number" then
        return ""
    end
    if size >= 1024 * 1024 then
        return string.format("%.1f MB", size / 1024 / 1024)
    elseif size >= 1024 then
        return string.format("%.0f KB", size / 1024)
    end
    return tostring(size) .. " B"
end

function C.readOut(path)
    local fn = C.globalFn("readfile")
    if not fn then
        return nil
    end
    local ok, data = pcall(fn, path)
    if ok and type(data) == "string" and #data > 0 then
        return data
    end
    return nil
end

function C.writeOut(path, data)
    local fn = C.globalFn("writefile")
    if not fn then
        return false, "writefile недоступен"
    end
    local ok, err = pcall(fn, path, data)
    return ok, err
end

function C.copy(text)
    local fn = C.globalFn("setclipboard") or C.globalFn("toclipboard")
    if fn then
        pcall(fn, text)
        return true
    end
    return false
end

function C.rootFolder()
    return C.state.saveRoot or "Cocoleaks"
end

function C.gameFolder()
    return C.safeName(C.getGameName(), "Place_" .. tostring(game.PlaceId), 72)
end

function C.categoryFolder(category)
    local folder = C.rootFolder() .. "/Rips/" .. C.gameFolder() .. "/" .. tostring(category or "Misc")
    C.ensurePath(folder)
    return folder
end

function C.uniqueBase(folder, name, extensions)
    local base = tostring(folder or "") .. "/" .. C.safeName(name, "file", 64)
    local index = 2
    while true do
        local taken = false
        if C.fileExists(base) then
            taken = true
        else
            for _, ext in ipairs(extensions or { ".rbxl", ".rbxlx" }) do
                if C.fileExists(base .. ext) then
                    taken = true
                    break
                end
            end
        end
        if not taken then
            return base
        end
        base = base:gsub("_%d+$", "") .. "_" .. tostring(index)
        index = index + 1
    end
end

local function new(class, props, parent)
    local inst = Instance.new(class)
    if props then
        for key, value in pairs(props) do
            inst[key] = value
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function corner(inst, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 3)
    c.Parent = inst
    return c
end

local function stroke(inst, color, transparency, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or C.panel3
    s.Transparency = transparency or 0
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

function C.label(parent, text, size, color, font, align)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        TextSize = size or 13,
        TextColor3 = color or C.text,
        Font = font or C.font,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false,
    }, parent)
end

function C.textBox(parent, placeholder, default)
    local box = new("TextBox", {
        BackgroundColor3 = C.textBox,
        BorderSizePixel = 0,
        Text = default or "",
        PlaceholderText = placeholder or "",
        PlaceholderColor3 = C.placeholder,
        TextColor3 = C.text,
        Font = C.font,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
    }, parent)
    corner(box, 2)
    stroke(box, C.panel3, 0, 1)
    local pad = new("UIPadding", {
        PaddingLeft = UDim.new(0, 6),
        PaddingRight = UDim.new(0, 6),
    }, box)
    return box
end

function C.searchBox(parent, placeholder)
    local holder = new("Frame", {
        BackgroundColor3 = C.textBox,
        BorderSizePixel = 0,
    }, parent)
    corner(holder, 2)
    stroke(holder, C.panel3, 0, 1)

    local ring = new("Frame", {
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.fromOffset(7, 7),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, holder)
    corner(ring, 4)
    stroke(ring, C.muted, 0.1, 1)

    local handle = new("Frame", {
        Position = UDim2.fromOffset(14, 14),
        Size = UDim2.fromOffset(5, 1),
        BackgroundColor3 = C.muted,
        BorderSizePixel = 0,
        Rotation = 45,
    }, holder)

    local box = new("TextBox", {
        Position = UDim2.fromOffset(22, 0),
        Size = UDim2.new(1, -44, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        PlaceholderText = placeholder or "Search",
        PlaceholderColor3 = C.placeholder,
        TextColor3 = C.text,
        Font = C.font,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
    }, holder)

    local clear = new("TextButton", {
        Position = UDim2.new(1, -22, 0, 0),
        Size = UDim2.fromOffset(20, 26),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = C.placeholder,
        Font = C.fontBold,
        TextSize = 14,
        AutoButtonColor = false,
    }, holder)
    clear.MouseButton1Click:Connect(function()
        box.Text = ""
        if box.FocusLost then
            -- Let callers decide what an empty search means.
        end
    end)

    return box, holder
end

function C.button(parent, text, opts)
    opts = opts or {}
    local b = new("TextButton", {
        BackgroundColor3 = opts.bg or C.panel2,
        BackgroundTransparency = opts.transparency or 0,
        BorderSizePixel = 0,
        Text = text or "",
        TextColor3 = opts.color or C.text,
        Font = opts.font or C.fontBold,
        TextSize = opts.size or 13,
        AutoButtonColor = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
    corner(b, opts.radius or 3)
    if opts.stroke ~= false then
        stroke(b, opts.strokeColor or C.outline2, opts.strokeTransparency or 0, 1)
    end
    if not opts.noHover then
        local baseColor = opts.bg or C.panel2
        local hoverColor = opts.hoverBg or C.panel2Hover
        b.MouseEnter:Connect(function()
            if b and b.Parent then
                b.BackgroundColor3 = hoverColor
            end
        end)
        b.MouseLeave:Connect(function()
            if b and b.Parent then
                b.BackgroundColor3 = baseColor
            end
        end)
    end
    return b
end

function C.checkbox(parent, text, default, onChange)
    local row = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, parent)

    local box = new("Frame", {
        Size = UDim2.fromOffset(14, 14),
        Position = UDim2.new(0, 0, 0.5, -7),
        BackgroundColor3 = default and C.accent or C.textBox,
        BorderSizePixel = 0,
    }, row)
    corner(box, 2)
    local boxStroke = stroke(box, default and C.accent2 or C.outline2, 0, 1)

    local check = C.label(box, default and "✓" or "", 11, C.text, C.fontBold, Enum.TextXAlignment.Center)
    check.Size = UDim2.fromScale(1, 1)

    local label = C.label(row, text, 12, C.text, C.font)
    label.Position = UDim2.new(0, 21, 0, 0)
    label.Size = UDim2.new(1, -21, 1, 0)
    label.TextTruncate = Enum.TextTruncate.AtEnd

    local value = default
    local function set(nextValue)
        value = nextValue and true or false
        box.BackgroundColor3 = value and C.accent or C.textBox
        boxStroke.Color = value and C.accent2 or C.outline2
        check.Text = value and "✓" or ""
        if onChange then
            onChange(value)
        end
    end
    row.MouseButton1Click:Connect(function()
        set(not value)
    end)
    return row, function()
        return value
    end, set
end

function C.divider(parent, y)
    return new("Frame", {
        Position = UDim2.new(0, 0, 0, y or 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
    }, parent)
end

function C.makeLogo(parent, size)
    local holder = new("Frame", {
        Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = C.accent,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, parent)
    corner(holder, math.max(2, math.floor(size * 0.18)))
    if C.iconAsset then
        local img = new("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = C.iconAsset,
            ScaleType = Enum.ScaleType.Fit,
        }, holder)
        return holder, img
    end
    local face = C.label(holder, "C", math.floor(size * 0.62), C.text, C.fontBold, Enum.TextXAlignment.Center)
    face.Size = UDim2.fromScale(1, 1)
    return holder, face
end

function C.toast(title, body, color)
    if not C.root then
        print("[Cocoleaks]", title, body)
        return
    end
    C.toastIndex = (C.toastIndex or 0) + 1
    local index = C.toastIndex
    local holder = new("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -26 - (index - 1) * 54),
        Size = UDim2.fromOffset(310, 46),
        BackgroundColor3 = C.menu,
        BackgroundTransparency = 0.02,
        BorderSizePixel = 0,
    }, C.root)
    corner(holder, 3)
    stroke(holder, color or C.accent2, 0.35, 1)

    local bar = new("Frame", {
        Size = UDim2.fromOffset(3, 46),
        BackgroundColor3 = color or C.accent2,
        BorderSizePixel = 0,
    }, holder)
    corner(bar, 3)

    local t = C.label(holder, title or "Cocoleaks", 12, color or C.accent2, C.fontBold)
    t.Position = UDim2.new(0, 12, 0, 6)
    t.Size = UDim2.new(1, -22, 0, 17)

    local b = C.label(holder, body or "", 11, C.muted)
    b.Position = UDim2.new(0, 12, 0, 24)
    b.Size = UDim2.new(1, -22, 0, 16)
    b.TextTruncate = Enum.TextTruncate.AtEnd

    holder.BackgroundTransparency = 1
    TweenService:Create(holder, TweenInfo.new(0.16), { BackgroundTransparency = 0.02 }):Play()

    task.delay(2.8, function()
        if holder and holder.Parent then
            TweenService:Create(holder, TweenInfo.new(0.2), {
                BackgroundTransparency = 1,
                Position = holder.Position + UDim2.fromOffset(0, 8),
            }):Play()
            task.wait(0.25)
            if holder then
                holder:Destroy()
            end
            C.toastIndex = math.max(0, (C.toastIndex or 1) - 1)
        end
    end)
end

function C.setStatus(text, color)
    if C.footerStatus then
        C.footerStatus.Text = tostring(text or "")
        C.footerStatus.TextColor3 = color or C.muted
    end
end

function C.setTab(id)
    C.state.tab = id
    for tabId, frame in pairs(C.tabFrames or {}) do
        frame.Visible = tabId == id
    end
    for tabId, btn in pairs(C.tabButtons or {}) do
        local active = tabId == id
        btn.BackgroundColor3 = active and C.panel2 or C.panel
        btn.TextColor3 = active and C.text or C.muted
        if C.tabUnderlines[tabId] then
            C.tabUnderlines[tabId].Visible = active
        end
    end
end

function C.destroy()
    if C.gui then
        C.gui:Destroy()
        C.gui = nil
    end
    C.root = nil
    C.window = nil
    C.footerStatus = nil
    C.content = nil
    C.tabFrames = nil
    C.tabButtons = nil
    C.tabUnderlines = nil
end

function C.createWindow()
    local gui = new("ScreenGui", {
        Name = "Cocoleaks",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 999999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    local ok = false
    if CoreGui then
        local protect = C.globalFn("protect_gui") or (genv.syn and genv.syn.protect_gui)
        if protect then
            pcall(protect, gui)
        end
        ok = pcall(function()
            gui.Parent = CoreGui
        end)
    end
    if not ok or not gui.Parent then
        gui.Parent = player:WaitForChild("PlayerGui")
    end
    C.gui = gui
    C.root = new("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, gui)

    local win = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(920, 620),
        BackgroundColor3 = C.bg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, C.root)
    corner(win, 2)
    stroke(win, C.panel3, 0, 1)
    C.window = win

    -- Dex++ window chrome: a compact title bar, flat 26px, square close buttons.
    local titleBar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundColor3 = C.menu,
        BorderSizePixel = 0,
    }, win)
    new("Frame", {
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0,
    }, titleBar)

    local logo = C.makeLogo(titleBar, 16)
    logo.Position = UDim2.fromOffset(6, 5)

    local title = C.label(titleBar, "Cocoleaks", 13, C.text, C.fontBold)
    title.Position = UDim2.fromOffset(28, 0)
    title.Size = UDim2.fromOffset(90, 26)

    local subtitle = C.label(titleBar, "rip & leak check", 11, C.muted, C.font)
    subtitle.Position = UDim2.fromOffset(102, 0)
    subtitle.Size = UDim2.fromOffset(150, 26)

    local version = C.label(titleBar, "v" .. C.version, 11, C.muted, C.font, Enum.TextXAlignment.Right)
    version.AnchorPoint = Vector2.new(1, 0)
    version.Position = UDim2.new(1, -58, 0, 0)
    version.Size = UDim2.fromOffset(80, 26)

    local min = C.button(titleBar, "—", {
        bg = C.menu,
        color = C.muted,
        size = 14,
        radius = 0,
        stroke = false,
        hoverBg = C.panel2,
        noHover = false,
    })
    min.Size = UDim2.fromOffset(26, 20)
    min.Position = UDim2.new(1, -52, 0, 3)

    local close = C.button(titleBar, "×", {
        bg = C.menu,
        color = C.muted,
        size = 15,
        radius = 0,
        stroke = false,
        hoverBg = Color3.fromRGB(150, 45, 45),
    })
    close.Size = UDim2.fromOffset(26, 20)
    close.Position = UDim2.new(1, -26, 0, 3)

    local dragging = false
    local dragStart = nil
    local startPos = nil
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        if input.Target and input.Target:IsA("GuiButton") then
            return
        end
        dragging = true
        dragStart = input.Position
        startPos = win.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not dragging or not win.Parent then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            win.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    local tabBar = new("Frame", {
        Position = UDim2.new(0, 0, 0, 26),
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, win)
    new("Frame", {
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0,
    }, tabBar)

    C.tabFrames = {}
    C.tabButtons = {}
    C.tabUnderlines = {}
    C.content = new("Frame", {
        Position = UDim2.new(0, 0, 0, 56),
        Size = UDim2.new(1, 0, 1, -80),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, win)

    local function addTab(id, text, order)
        local btn = C.button(tabBar, text, {
            bg = C.panel,
            color = C.muted,
            size = 13,
            radius = 0,
            stroke = false,
            noHover = true,
        })
        btn.Position = UDim2.new(0, 8 + (order - 1) * 106, 0, 0)
        btn.Size = UDim2.fromOffset(100, 30)
        local under = new("Frame", {
            Position = UDim2.new(0, 8, 1, -3),
            Size = UDim2.new(1, -16, 0, 2),
            BackgroundColor3 = C.accent2,
            BorderSizePixel = 0,
            Visible = false,
        }, btn)
        C.tabButtons[id] = btn
        C.tabUnderlines[id] = under
        local frame = new("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
        }, C.content)
        C.tabFrames[id] = frame
        btn.MouseButton1Click:Connect(function()
            C.setTab(id)
        end)
    end

    addTab("rip", "Rip", 1)
    addTab("explorer", "Explorer", 2)
    addTab("leak", "Leak Check", 3)
    addTab("about", "About", 4)

    local footer = new("Frame", {
        Position = UDim2.new(0, 0, 1, -24),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundColor3 = C.menu,
        BorderSizePixel = 0,
    }, win)
    new("Frame", {
        Position = UDim2.new(0, 0, 0, 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0,
    }, footer)
    C.footerStatus = C.label(footer, "ready", 11, C.muted)
    C.footerStatus.Position = UDim2.fromOffset(8, 0)
    C.footerStatus.Size = UDim2.new(1, -260, 1, 0)
    local ver = C.label(footer, "Cocoleaks v" .. C.version .. " · " .. C.channel, 10, C.muted, C.font, Enum.TextXAlignment.Right)
    ver.Position = UDim2.new(1, -240, 0, 0)
    ver.Size = UDim2.fromOffset(232, 24)

    local uiScale = Instance.new("UIScale")
    uiScale.Parent = win
    local function fit()
        if not uiScale.Parent then
            return
        end
        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        uiScale.Scale = math.clamp(math.min(vp.X / 980, vp.Y / 690), 0.62, 1)
    end
    fit()
    if workspace.CurrentCamera then
        workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
    end

    close.MouseButton1Click:Connect(function()
        C.destroy()
    end)

    min.MouseButton1Click:Connect(function()
        if C.restoreButton then
            return
        end
        win.Visible = false
        local restore = C.button(C.root, "Cocoleaks", {
            bg = C.panel2,
            color = C.text,
            size = 12,
            radius = 3,
        })
        restore.Size = UDim2.fromOffset(82, 24)
        restore.Position = UDim2.new(0.5, -41, 0, 4)
        C.restoreButton = restore
        restore.MouseButton1Click:Connect(function()
            restore:Destroy()
            C.restoreButton = nil
            win.Visible = true
        end)
    end)
end

function C.init()
    local getcustomassetFn = C.globalFn("getcustomasset")
    if not C.iconAsset and getcustomassetFn then
        local ok, path = pcall(getcustomassetFn, "Cocoleaks/icon.png")
        if ok and type(path) == "string" and #path > 0 then
            C.iconAsset = path
        end
    end

    C.createWindow()
    C.buildRip(C.tabFrames.rip)
    C.buildExplorer(C.tabFrames.explorer)
    C.buildLeak(C.tabFrames.leak)
    C.buildAbout(C.tabFrames.about)
    C.setTab("rip")
    C.setStatus("ready · v" .. C.version, C.good)

    if genv.CocoleaksCloseLoader then
        pcall(genv.CocoleaksCloseLoader)
    end
    C.toast("Cocoleaks loaded", "v" .. C.version .. " · Dex++ style", C.good)
end

--==== rip.luau ====-
--== Cocoleaks — Rip + Explorer ==--
-- Rip is intentionally boring: one job, one folder, one file, honest result.

local function trim(text)
    return (tostring(text or ""):match("^%s*(.-)%s*$"))
end

local function stripExtension(text)
    return trim(text):gsub("%.rbxlx?$", ""):gsub("%.rbxmx?$", ""):gsub("%.lua$", ""):gsub("%.luac$", "")
end

local function selectedAlive()
    local list = {}
    for _, inst in ipairs(C.state.ripSelectedOrder) do
        local alive = false
        pcall(function()
            alive = inst == game or inst.Parent ~= nil
        end)
        if alive then
            table.insert(list, inst)
        end
    end
    return list
end

local function targetName(inst)
    if typeof(inst) ~= "Instance" then
        return "Instance"
    end
    return C.safeName(inst.Name, inst.ClassName, 52)
end

function C.addToRip(inst)
    if typeof(inst) ~= "Instance" then
        return
    end
    if C.state.ripSelected[inst] then
        C.toast("Уже в рипе", inst:GetFullName(), C.warn)
        return
    end
    C.state.ripSelected[inst] = true
    table.insert(C.state.ripSelectedOrder, inst)
    C.refreshRipSelection()
    C.syncRipPath()
    C.toast("Добавлено в рип", inst.Name, C.good)
end

function C.clearRip()
    C.state.ripSelected = {}
    C.state.ripSelectedOrder = {}
    C.refreshRipSelection()
    C.syncRipPath()
end

local function autoRipName(mode)
    local gameName = C.gameFolder()
    if mode == "place" then
        return gameName
    elseif mode == "scripts" then
        return gameName .. "_Scripts"
    end
    local list = selectedAlive()
    if #list == 1 then
        return targetName(list[1])
    elseif #list > 1 then
        return targetName(list[1]) .. "_and_" .. tostring(#list - 1)
    end
    return gameName .. "_Selection"
end

local function ripExtension(mode)
    local model = mode == "selection"
    if C.state.optBinary then
        return model and ".rbxm" or ".rbxl"
    end
    return model and ".rbxmx" or ".rbxlx"
end

local function ripCategory(mode)
    if mode == "place" then
        return "Place"
    elseif mode == "scripts" then
        return "Scripts"
    end
    return "Models"
end

local function previewBaseName(mode)
    local custom = C.ripNameBox and C.ripNameBox.Text or C.state.customName or ""
    custom = stripExtension(custom)
    if #custom > 0 then
        return C.safeName(custom, autoRipName(mode), 64)
    end
    return C.safeName(autoRipName(mode), "Cocoleaks", 64)
end

function C.syncRipPath()
    if not C.ripPathFolder then
        return
    end
    local mode = C.state.ripMode
    local category = ripCategory(mode)
    local gameName = C.gameFolder()
    local baseName = previewBaseName(mode)
    local ext = ripExtension(mode)
    local folder = C.rootFolder() .. "/Rips/" .. gameName .. "/" .. category
    local fileName = baseName .. ext
    local note = "файлы не перезаписываются · при совпадении будет _2"

    if mode == "selection" then
        local list = selectedAlive()
        if C.state.optSplitSelection and #list > 1 then
            folder = folder .. "/<название объекта>"
            fileName = "по одному " .. ext .. " на объект"
            note = tostring(#list) .. " объекта · каждый в своей папке"
        elseif #list == 1 then
            folder = folder .. "/" .. targetName(list[1])
        end
    end

    C.ripPathFolder.Text = folder
    C.ripPathFile.Text = fileName
    C.ripPathNote.Text = note

    if C.ripNameBox then
        C.ripNameBox.PlaceholderText = "авто: " .. autoRipName(mode) .. ext
    end
end

function C.applyRipPreset(kind)
    local values
    if kind == "max" then
        values = {
            optBinary = true,
            optDecompile = true,
            optBytecode = true,
            optSafeMode = false,
            optIgnoreDefaults = true,
            optReadme = true,
            optNil = true,
            optCharacters = false,
            optRecover = true,
            optRemovePackages = true,
            optRepairCamera = true,
            optCompress = true,
            optUSSI = true,
            optSplitSelection = true,
            optSharedStrings = true,
            optIsolatePlayers = false,
        }
        C.toast("MAX preset", "бинарник, байткод, nil, zstd, shared strings и USSI", C.good)
    else
        values = {
            optBinary = true,
            optDecompile = true,
            optBytecode = false,
            optSafeMode = false,
            optIgnoreDefaults = true,
            optReadme = true,
            optNil = false,
            optCharacters = false,
            optRecover = true,
            optRemovePackages = true,
            optRepairCamera = true,
            optCompress = true,
            optUSSI = true,
            optSplitSelection = true,
            optSharedStrings = false,
            optIsolatePlayers = false,
        }
        C.toast("LITE preset", "меньше файл, меньше риск таймаута", C.warn)
    end
    for key, value in pairs(values) do
        if C.optionSetters and C.optionSetters[key] then
            C.optionSetters[key](value)
        end
    end
    C.syncRipPath()
end

local function makePanel(parent, y, height, title)
    local panel = new("Frame", {
        Position = UDim2.new(0, 0, 0, y),
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(panel, 2)
    stroke(panel, C.panel3, 0, 1)
    local header = C.label(panel, title or "", 12, C.text, C.fontBold)
    header.Position = UDim2.fromOffset(8, 5)
    header.Size = UDim2.new(1, -16, 0, 16)
    local line = new("Frame", {
        Position = UDim2.new(0, 0, 0, 23),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0,
    }, panel)
    return panel, header
end

function C.buildRip(parent)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
    }, parent)

    local left = new("Frame", {
        Size = UDim2.new(1, -318, 1, 0),
        BackgroundTransparency = 1,
    }, parent)

    local right = new("Frame", {
        Position = UDim2.new(1, -310, 0, 0),
        Size = UDim2.fromOffset(310, 524),
        BackgroundTransparency = 1,
    }, parent)

    -- Mode row -------------------------------------------------------------
    local modeFrame = new("Frame", {
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundTransparency = 1,
    }, left)

    C.modeCards = {}
    local modes = {
        { id = "place", title = "Всё место", desc = "full · все сервисы" },
        { id = "selection", title = "Выбранное", desc = "модели · .rbxm" },
        { id = "scripts", title = "Только скрипты", desc = "scripts · .rbxl" },
    }
    for index, mode in ipairs(modes) do
        local card = C.button(modeFrame, "", {
            bg = C.panel2,
            radius = 2,
            stroke = true,
            noHover = true,
        })
        card.Position = UDim2.fromOffset((index - 1) * 188, 0)
        card.Size = UDim2.fromOffset(184, 42)
        local border = card:FindFirstChildOfClass("UIStroke")

        local title = C.label(card, mode.title, 12, C.text, C.fontBold)
        title.Position = UDim2.fromOffset(8, 4)
        title.Size = UDim2.new(1, -16, 0, 16)

        local desc = C.label(card, mode.desc, 10, C.muted, C.font)
        desc.Position = UDim2.fromOffset(8, 21)
        desc.Size = UDim2.new(1, -16, 0, 14)

        C.modeCards[mode.id] = {
            card = card,
            border = border,
            title = title,
            desc = desc,
        }
        card.MouseButton1Click:Connect(function()
            C.setRipMode(mode.id)
        end)
    end

    -- Options --------------------------------------------------------------
    local optLabel = C.label(left, "Опции сохранения", 12, C.text, C.fontBold)
    optLabel.Position = UDim2.fromOffset(0, 51)
    optLabel.Size = UDim2.fromOffset(180, 16)

    local maxBtn = C.button(left, "MAX", { bg = C.panel2, color = C.accent2, size = 10, radius = 2 })
    maxBtn.Position = UDim2.new(1, -102, 0, 48)
    maxBtn.Size = UDim2.fromOffset(48, 20)
    maxBtn.MouseButton1Click:Connect(function()
        C.applyRipPreset("max")
    end)

    local liteBtn = C.button(left, "LITE", { bg = C.panel2, color = C.muted, size = 10, radius = 2 })
    liteBtn.Position = UDim2.new(1, -50, 0, 48)
    liteBtn.Size = UDim2.fromOffset(50, 20)
    liteBtn.MouseButton1Click:Connect(function()
        C.applyRipPreset("lite")
    end)

    local options = new("Frame", {
        Position = UDim2.fromOffset(0, 70),
        Size = UDim2.new(1, 0, 0, 190),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, left)
    corner(options, 2)
    stroke(options, C.panel3, 0, 1)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 7),
        PaddingRight = UDim.new(0, 7),
        PaddingTop = UDim.new(0, 6),
        PaddingBottom = UDim.new(0, 2),
    }, options)

    local colA = new("Frame", {
        Size = UDim2.new(0.5, -3, 1, 0),
        BackgroundTransparency = 1,
    }, options)
    local colB = new("Frame", {
        Position = UDim2.new(0.5, 3, 0, 0),
        Size = UDim2.new(0.5, -3, 1, 0),
        BackgroundTransparency = 1,
    }, options)
    new("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, colA)
    new("UIListLayout", { Padding = UDim.new(0, 0), SortOrder = Enum.SortOrder.LayoutOrder }, colB)

    C.optionSetters = {}
    local function option(column, label, key)
        local row, _, set = C.checkbox(column, label, C.state[key], function(value)
            C.state[key] = value
            C.syncRipPath()
        end)
        C.optionSetters[key] = set
    end

    option(colA, "Binary .rbxl", "optBinary")
    option(colA, "Декомпил", "optDecompile")
    option(colA, "Байткод", "optBytecode")
    option(colA, "Safe mode", "optSafeMode")
    option(colA, "Игнор дефолтных", "optIgnoreDefaults")
    option(colA, "ReadMe внутри", "optReadme")
    option(colA, "Nil instances", "optNil")
    option(colA, "Shared strings", "optSharedStrings")

    option(colB, "Персонажи", "optCharacters")
    option(colB, "Recover scripts", "optRecover")
    option(colB, "Remove packages", "optRemovePackages")
    option(colB, "Fix camera", "optRepairCamera")
    option(colB, "Сжатие zstd", "optCompress")
    option(colB, "USSI fallback", "optUSSI")
    option(colB, "Каждый объект", "optSplitSelection")
    option(colB, "Isolate players", "optIsolatePlayers")

    -- Name -----------------------------------------------------------------
    local nameLabel = C.label(left, "Своё имя (необязательно; расширение добавится само)", 10, C.muted, C.font)
    nameLabel.Position = UDim2.fromOffset(0, 269)
    nameLabel.Size = UDim2.new(1, 0, 0, 14)

    C.state.customName = C.state.customName or ""
    local nameBox = C.textBox(left, "авто: " .. autoRipName("place") .. ".rbxl", C.state.customName)
    nameBox.Position = UDim2.fromOffset(0, 285)
    nameBox.Size = UDim2.new(1, 0, 0, 26)
    C.ripNameBox = nameBox
    nameBox.FocusLost:Connect(function()
        C.state.customName = nameBox.Text
        C.syncRipPath()
    end)

    -- Save + pick -----------------------------------------------------------
    C.ripSaveBtn = C.button(left, "Сохранить", {
        bg = C.accent,
        color = C.text,
        size = 14,
        radius = 2,
        hoverBg = Color3.fromRGB(13, 103, 198),
    })
    C.ripSaveBtn.Position = UDim2.fromOffset(0, 319)
    C.ripSaveBtn.Size = UDim2.new(1, 0, 0, 38)
    C.ripSaveBtn.MouseButton1Click:Connect(function()
        C.saveRip()
    end)

    C.ripPickBtn = C.button(left, "Добавить кликом", {
        bg = C.panel2,
        color = C.text,
        size = 11,
        radius = 2,
    })
    C.ripPickBtn.Position = UDim2.fromOffset(0, 365)
    C.ripPickBtn.Size = UDim2.new(0.5, -3, 0, 27)
    C.ripPickBtn.MouseButton1Click:Connect(function()
        C.state.pickMode = not C.state.pickMode
        C.ripPickBtn.Text = C.state.pickMode and "Кликни по объекту" or "Добавить кликом"
        C.ripPickBtn.TextColor3 = C.state.pickMode and C.accent2 or C.text
        C.setStatus(C.state.pickMode and "выбери объект в мире" or "ready", C.state.pickMode and C.warn or C.good)
    end)

    local clearBtn = C.button(left, "Очистить", {
        bg = C.panel2,
        color = C.muted,
        size = 11,
        radius = 2,
    })
    clearBtn.Position = UDim2.new(0.5, 3, 0, 365)
    clearBtn.Size = UDim2.new(0.5, -3, 0, 27)
    clearBtn.MouseButton1Click:Connect(function()
        C.clearRip()
        C.toast("Рип очищен", "список целей пуст", C.muted)
    end)

    C.ripHint = C.label(left, "", 10, C.muted, C.font)
    C.ripHint.Position = UDim2.fromOffset(0, 398)
    C.ripHint.Size = UDim2.new(1, 0, 0, 52)
    C.ripHint.TextWrapped = true
    C.ripHint.TextYAlignment = Enum.TextYAlignment.Top

    -- Destination ----------------------------------------------------------
    local destPanel = makePanel(right, 0, 106, "Куда сохранится")
    local copyPathBtn = C.button(destPanel, "Копировать", { bg = C.panel2, color = C.muted, size = 9, radius = 2 })
    copyPathBtn.Position = UDim2.new(1, -72, 0, 4)
    copyPathBtn.Size = UDim2.fromOffset(64, 17)
    copyPathBtn.MouseButton1Click:Connect(function()
        local text = C.ripPathFolder.Text
        if C.copy(text) then
            C.toast("Путь скопирован", text, C.good)
        end
    end)

    C.ripPathFolder = C.label(destPanel, "", 10, C.muted, C.font)
    C.ripPathFolder.Position = UDim2.fromOffset(8, 28)
    C.ripPathFolder.Size = UDim2.new(1, -16, 0, 27)
    C.ripPathFolder.TextWrapped = true
    C.ripPathFolder.TextYAlignment = Enum.TextYAlignment.Top
    C.ripPathFolder.TextTruncate = Enum.TextTruncate.AtEnd

    C.ripPathFile = C.label(destPanel, "", 11, C.accent2, C.fontBold)
    C.ripPathFile.Position = UDim2.fromOffset(8, 56)
    C.ripPathFile.Size = UDim2.new(1, -16, 0, 16)
    C.ripPathFile.TextTruncate = Enum.TextTruncate.AtEnd

    C.ripPathNote = C.label(destPanel, "", 9, C.placeholder, C.font)
    C.ripPathNote.Position = UDim2.fromOffset(8, 75)
    C.ripPathNote.Size = UDim2.new(1, -16, 0, 24)
    C.ripPathNote.TextWrapped = true
    C.ripPathNote.TextYAlignment = Enum.TextYAlignment.Top

    -- Targets --------------------------------------------------------------
    local targetsPanel = makePanel(right, 114, 208, "Цели")
    C.ripCount = C.label(targetsPanel, "0", 10, C.muted, C.fontBold, Enum.TextXAlignment.Right)
    C.ripCount.Position = UDim2.new(1, -80, 5)
    C.ripCount.Size = UDim2.fromOffset(72, 16)

    local targetScroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 27),
        Size = UDim2.new(1, -12, 0, 175),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.outline2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, targetsPanel)
    C.ripList = targetScroll
    C.ripRows = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
    }, targetScroll)
    new("UIListLayout", {
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.ripRows)

    -- Status ---------------------------------------------------------------
    local statusPanel = makePanel(right, 330, 194, "Статус")
    local barBg = new("Frame", {
        Position = UDim2.fromOffset(8, 30),
        Size = UDim2.new(1, -16, 0, 6),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0,
    }, statusPanel)
    corner(barBg, 2)
    C.ripBarFill = new("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = C.accent2,
        BorderSizePixel = 0,
    }, barBg)
    corner(C.ripBarFill, 2)

    C.ripLog = C.label(statusPanel, "Пока пусто. Explorer → отметь → «В рип» или кликни по миру.", 10, C.muted, C.font)
    C.ripLog.Position = UDim2.fromOffset(8, 43)
    C.ripLog.Size = UDim2.new(1, -16, 0, 142)
    C.ripLog.TextWrapped = true
    C.ripLog.TextYAlignment = Enum.TextYAlignment.Top

    C.setRipMode("place")
    C.refreshRipSelection()
    C.syncRipPath()

    UserInputService.InputBegan:Connect(function(input, processed)
        if not C.state.pickMode or processed then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local mouse = player:GetMouse()
        local target = mouse and mouse.Target
        if not target then
            return
        end
        local model = target:FindFirstAncestorOfClass("Model") or target
        C.state.pickMode = false
        if C.ripPickBtn then
            C.ripPickBtn.Text = "Добавить кликом"
            C.ripPickBtn.TextColor3 = C.text
        end
        C.addToRip(model)
    end)
end

function C.setRipMode(id)
    C.state.ripMode = id
    for modeId, data in pairs(C.modeCards or {}) do
        local active = modeId == id
        data.card.BackgroundColor3 = active and C.accent or C.panel2
        if data.border then
            data.border.Color = active and C.accent2 or C.outline2
        end
        data.title.TextColor3 = active and C.text or C.text
        data.desc.TextColor3 = active and Color3.fromRGB(205, 227, 255) or C.muted
    end

    local hints = {
        place = "Full: все сервисы, Terrain, скрипты, ассеты. Файл получает имя игры и открывается в Studio.",
        selection = "Custom: только отмеченные объекты. При «Каждый объект» каждый получит отдельную папку и своё имя.",
        scripts = "Scripts: Script / LocalScript / ModuleScript с декомпилом. Включи байткод, если нужен запасной путь.",
    }
    if C.ripHint then
        C.ripHint.Text = hints[id] or ""
    end
    C.syncRipPath()
end

function C.refreshRipSelection()
    if not C.ripRows then
        return
    end
    for _, child in ipairs(C.ripRows:GetChildren()) do
        if child:IsA("GuiObject") then
            child:Destroy()
        end
    end

    local count = #C.state.ripSelectedOrder
    if C.ripCount then
        C.ripCount.Text = tostring(count)
        C.ripCount.TextColor3 = count > 0 and C.accent2 or C.muted
    end

    if count == 0 then
        local empty = C.label(C.ripRows, "Тут пусто.\nExplorer → отметь → «В рип».", 10, C.muted, C.font)
        empty.Size = UDim2.new(1, 0, 0, 40)
        empty.TextWrapped = true
        empty.TextYAlignment = Enum.TextYAlignment.Top
        return
    end

    local limit = math.min(count, 100)
    for index = 1, limit do
        local inst = C.state.ripSelectedOrder[index]
        local alive = false
        pcall(function()
            alive = inst == game or inst.Parent ~= nil
        end)
        if alive then
            local row = new("Frame", {
                Size = UDim2.new(1, 0, 0, 23),
                BackgroundColor3 = C.panel2,
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                LayoutOrder = index,
            }, C.ripRows)
            corner(row, 2)

            local icon = C.label(row, inst.ClassName:sub(1, 1), 9, C.accent2, C.fontBold, Enum.TextXAlignment.Center)
            icon.Position = UDim2.fromOffset(4, 0)
            icon.Size = UDim2.fromOffset(14, 23)

            local name = C.label(row, inst.Name, 10, C.text, C.font)
            name.Position = UDim2.fromOffset(21, 2)
            name.Size = UDim2.new(1, -52, 0, 11)
            name.TextTruncate = Enum.TextTruncate.AtEnd

            local class = C.label(row, inst.ClassName, 9, C.muted, C.font)
            class.Position = UDim2.fromOffset(21, 12)
            class.Size = UDim2.new(1, -52, 0, 10)
            class.TextTruncate = Enum.TextTruncate.AtEnd

            local remove = C.button(row, "×", {
                bg = C.panel2,
                color = C.muted,
                size = 11,
                radius = 2,
                stroke = false,
            })
            remove.Size = UDim2.fromOffset(18, 18)
            remove.Position = UDim2.new(1, -22, 0.5, -9)
            remove.MouseButton1Click:Connect(function()
                C.state.ripSelected[inst] = nil
                for i, value in ipairs(C.state.ripSelectedOrder) do
                    if value == inst then
                        table.remove(C.state.ripSelectedOrder, i)
                        break
                    end
                end
                C.refreshRipSelection()
                C.syncRipPath()
            end)
        end
    end

    if count > limit then
        local more = C.label(C.ripRows, "… и ещё " .. tostring(count - limit), 9, C.muted, C.font)
        more.Size = UDim2.new(1, 0, 0, 18)
        more.LayoutOrder = limit + 1
    end
end

function C.resolveSavedFile(base, fallback)
    if C.fileExists(base) then
        return base
    end
    for _, ext in ipairs({ ".rbxl", ".rbxlx", ".rbxm", ".rbxmx" }) do
        if C.fileExists(base .. ext) then
            return base .. ext
        end
    end
    return fallback
end

local function ussiSourceOK(source)
    if type(source) ~= "string" or #source < 500 then
        return false
    end
    if #source > 20000 and string.find(source, "SaveInstanceOptions", 1, true) then
        return true
    end
    -- Small mirror wrappers fetch the real USSI from Codeberg themselves.
    return string.find(source, "UniversalSynSaveInstance", 1, true) ~= nil
        and string.find(source, "loadstring", 1, true) ~= nil
end

function C.loadUSSI()
    if C._ussi then
        return C._ussi
    end

    local cache = C.rootFolder() .. "/lib/ussi.luau"
    local source = C.readOut(cache)
    if not ussiSourceOK(source) then
        local urls = {
            "https://codeberg.org/phoriah/UniversalSynSaveInstance/raw/branch/main/saveinstance.luau",
            "https://raw.githubusercontent.com/rbxlx/UniversalSynSaveInstance/main/saveinstance.luau",
            "https://cdn.jsdelivr.net/gh/rbxlx/UniversalSynSaveInstance@main/saveinstance.luau",
        }
        for _, url in ipairs(urls) do
            local body = C.httpGet(url)
            if ussiSourceOK(body) then
                source = body
                break
            end
        end
        if source then
            C.ensurePath(C.rootFolder() .. "/lib")
            C.writeOut(cache, source)
        end
    end

    if not ussiSourceOK(source) then
        error("USSI не скачался. нет saveinstance и нет интернета к Codeberg/GitHub.")
    end

    local loadFn = C.globalFn("loadstring") or C.globalFn("load") or loadstring or load
    if not loadFn then
        error("executor без loadstring: USSI запустить нельзя")
    end
    local chunk, parseError = loadFn(source, "CocoleaksUSSI")
    if not chunk then
        error("USSI не распарсился: " .. tostring(parseError))
    end
    local ok, fn = pcall(chunk)
    if not ok or type(fn) ~= "function" then
        error("USSI не запустился: " .. tostring(fn))
    end
    C._ussi = fn
    return fn
end

function C.buildSaveOptions(job)
    local options = {
        mode = job.mode,
        FilePath = job.base,
        Binary = C.state.optBinary,
        CompressionMode = C.state.optCompress and "zstd" or false,
        CompressionLevel = 9,
        SafeMode = C.state.optSafeMode,
        KillAllScripts = C.state.optSafeMode,
        BoostFPS = C.state.optSafeMode,
        Decompile = C.state.optDecompile,
        SaveBytecode = C.state.optBytecode,
        DecompileTimeout = 15,
        BytecodeTimeout = 5,
        ReadMe = C.state.optReadme,
        IgnoreDefaultProperties = C.state.optIgnoreDefaults,
        NilInstances = C.state.optNil,
        SavePlayerCharacters = C.state.optCharacters,
        IsolateLocalPlayerCharacter = C.state.optCharacters,
        IsolatePlayers = C.state.optIsolatePlayers,
        SharedBinaryStrings = C.state.optSharedStrings,
        RecoverScriptsFromAssets = C.state.optRecover,
        RemovePackageLinks = C.state.optRemovePackages,
        RepairCameraType = C.state.optRepairCamera,
        AlternativeWritefile = true,
        MaxDepth = 1000,
        IgnoreNotArchivable = true,
        IgnoreDefaultPlayerScripts = true,
        IgnoreSpecialProperties = false,
        AntiIdle = true,
        ShowStatus = false,
        AvoidFileOverwrite = false,
    }

    if job.mode == "custom" then
        options.mode = "custom"
        options.IsModel = true
        options.ExtraInstances = job.instances
    elseif job.mode == "scripts" then
        options.mode = "scripts"
        options.Decompile = true
    end

    return options
end

local function extractResultPath(result)
    if type(result) == "string" and #result > 0 then
        return result
    elseif type(result) == "table" then
        return result.path or result.Path or result.FilePath or result.file or result[1]
    end
    return nil
end

local function resolveOutput(job, result)
    local resultPath = extractResultPath(result)
    if type(resultPath) == "string" and #resultPath > 0 then
        if resultPath:find("%.[%w]+$") then
            return resultPath
        end
        return C.resolveSavedFile(resultPath, job.base .. job.ext)
    end
    return C.resolveSavedFile(job.base, job.base .. job.ext)
end

-- Some saveinstance wrappers ignore FilePath and dump a file elsewhere while
-- still reporting success. Only treat it as missing when we can actually check.
local function outputMissing(path)
    local probe = C.globalFn("isfile")
    if not probe then
        return false
    end
    local ok, exists = pcall(probe, path)
    return ok and exists ~= true
end

local function buildRipJobs()
    local mode = C.state.ripMode
    local list = selectedAlive()
    local custom = stripExtension(C.ripNameBox and C.ripNameBox.Text or C.state.customName or "")
    local gameName = C.gameFolder()
    local jobs = {}

    if mode == "selection" and #list == 0 then
        return nil, "Сначала отметь объекты в Explorer или кликни по миру."
    end

    if mode == "place" then
        local auto = gameName
        local name = #custom > 0 and C.safeName(custom, auto, 64) or auto
        table.insert(jobs, {
            mode = "full",
            folder = C.categoryFolder("Place"),
            name = name,
            ext = ripExtension("place"),
            kind = "place",
        })
    elseif mode == "scripts" then
        local auto = gameName .. "_Scripts"
        local name = #custom > 0 and C.safeName(custom, auto, 64) or auto
        table.insert(jobs, {
            mode = "scripts",
            folder = C.categoryFolder("Scripts"),
            name = name,
            ext = ripExtension("scripts"),
            kind = "scripts",
        })
    else
        if C.state.optSplitSelection and #list > 1 then
            for _, inst in ipairs(list) do
                local target = targetName(inst)
                local name = #custom > 0 and C.safeName(custom .. "_" .. target, target, 64) or target
                table.insert(jobs, {
                    mode = "custom",
                    folder = C.categoryFolder("Models/" .. target),
                    name = name,
                    ext = ripExtension("selection"),
                    kind = "model",
                    instances = { inst },
                })
            end
        else
            local auto
            if #list == 1 then
                auto = targetName(list[1])
            else
                auto = targetName(list[1]) .. "_and_" .. tostring(#list - 1)
            end
            local name = #custom > 0 and C.safeName(custom, auto, 64) or auto
            local folder = C.categoryFolder("Models")
            if #list == 1 then
                folder = C.categoryFolder("Models/" .. targetName(list[1]))
            end
            table.insert(jobs, {
                mode = "custom",
                folder = folder,
                name = name,
                ext = ripExtension("selection"),
                kind = "model",
                instances = list,
            })
        end
    end

    local used = {}
    for _, job in ipairs(jobs) do
        C.ensurePath(job.folder)
        local base = C.uniqueBase(job.folder, job.name, {
            job.ext, ".rbxl", ".rbxlx", ".rbxm", ".rbxmx",
        })
        local suffix = 2
        while used[base] do
            base = base .. "_" .. tostring(suffix)
            suffix = suffix + 1
        end
        used[base] = true
        job.base = base
        job.fileName = job.name .. job.ext
    end

    return jobs
end

function C.writeGameInfo()
    local folder = C.rootFolder() .. "/Rips/" .. C.gameFolder()
    C.ensurePath(folder)
    local lines = {
        "Cocoleaks rip",
        "game: " .. C.getGameName(),
        "placeId: " .. tostring(game.PlaceId),
        "version: " .. C.version,
        "saved: " .. C.stamp(),
        "",
        "Place/   — полное место",
        "Models/  — выбранные модели (каждая в своей папке)",
        "Scripts/ — только скрипты",
        "",
        "Leak Check пишет в Cocoleaks/Leaks/<игра>/Source и Bytecode,",
        "пейлоады из ссылок — в Cocoleaks/Leaks/_URLs.",
        "",
        "USSI by luau / UniversalSynSaveInstance.",
    }
    C.writeOut(folder .. "/README_Cocoleaks.txt", table.concat(lines, "\n"))
end

function C.setRipBusy(busy)
    C.state.ripBusy = busy
    if C.ripSaveBtn then
        C.ripSaveBtn.Text = busy and "Сохраняю…" or "Сохранить"
        C.ripSaveBtn.BackgroundColor3 = busy and C.panel2 or C.accent
        C.ripSaveBtn.TextColor3 = busy and C.muted or C.text
    end
end

function C.saveRip()
    if C.state.ripBusy then
        C.toast("Подожди", "сейв уже идёт", C.warn)
        return
    end

    local jobs, jobError = buildRipJobs()
    if not jobs then
        C.toast("Нечего сохранять", jobError or "выбери цели", C.warn)
        return
    end

    local native = C.globalFn("saveinstance")
    if not native and not C.state.optUSSI then
        C.toast("saveinstance не найден", "включи USSI fallback", C.bad)
        C.ripLog.Text = "saveinstance не найден.\nВключи «USSI fallback» или запусти Dex++ / USSI."
        return
    end

    C.state.saveToken = (C.state.saveToken or 0) + 1
    local token = C.state.saveToken
    C.state.saveProgress = 0
    C.setRipBusy(true)
    if C.ripBarFill then
        C.ripBarFill.Size = UDim2.fromScale(0, 1)
    end
    if C.ripLog then
        C.ripLog.Text = "Готовлю файлы…\n" .. tostring(#jobs) .. " задач(и)"
    end
    C.setStatus("сохраняю " .. C.gameFolder(), C.warn)

    task.spawn(function()
        local started = os.clock()
        while C.state.ripBusy and C.state.saveToken == token do
            local alive = os.clock() - started
            local current = (C.state.saveProgress or 0) + math.min(0.04, alive / 900)
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(math.clamp(current, 0, 0.99), 1)
            end
            task.wait(0.1)
        end
    end)

    task.spawn(function()
        local saveFn = native
        local usingUSSI = false
        if not saveFn then
            if C.ripLog then
                C.ripLog.Text = "saveinstance нет. Тяну USSI с GitHub…"
            end
            C.setStatus("загружаю USSI…", C.warn)
            local ok, loaded = pcall(C.loadUSSI)
            if not ok then
                C.setRipBusy(false)
                if C.ripBarFill then
                    C.ripBarFill.Size = UDim2.fromScale(0, 1)
                end
                C.ripLog.Text = "USSI не загрузился:\n" .. tostring(loaded)
                C.setStatus("saveinstance недоступен", C.bad)
                C.toast("USSI не загрузился", tostring(loaded), C.bad)
                return
            end
            saveFn = loaded
            usingUSSI = true
        end

        local completed = 0
        local failed = 0
        local outputs = {}
        local errors = {}

        for index, job in ipairs(jobs) do
            if not C.state.ripBusy or C.state.saveToken ~= token then
                return
            end
            C.state.saveProgress = (index - 1) / #jobs
            if C.ripLog then
                C.ripLog.Text = string.format("Сохраняю %d/%d\n%s", index, #jobs, job.fileName)
            end
            C.setStatus(string.format("сохранение %d/%d · %s", index, #jobs, job.fileName), C.warn)

            local options = C.buildSaveOptions(job)
            local ok, result = pcall(saveFn, options)
            local path = ok and resolveOutput(job, result) or nil
            local missing = ok and path ~= nil and outputMissing(path)

            -- A native saveinstance can reject modern options, lack binary, or
            -- ignore FilePath. Retry once with the official USSI into a fresh name.
            if (not ok or missing) and C.state.optUSSI and not usingUSSI then
                if C.ripLog then
                    C.ripLog.Text = missing
                        and "Файл не появился по пути.\nПробую USSI fallback…"
                        or "Native saveinstance упал.\nПробую USSI fallback…"
                end
                local ussiOk, ussi = pcall(C.loadUSSI)
                if ussiOk then
                    usingUSSI = true
                    saveFn = ussi
                    job.base = C.uniqueBase(job.folder, job.name .. "_ussi", {
                        job.ext, ".rbxl", ".rbxlx", ".rbxm", ".rbxmx",
                    })
                    options = C.buildSaveOptions(job)
                    ok, result = pcall(saveFn, options)
                    path = ok and resolveOutput(job, result) or nil
                    missing = ok and path ~= nil and outputMissing(path)
                end
            end

            if ok and path and not missing then
                completed = completed + 1
                table.insert(outputs, path)
                local size = C.fileSize(path)
                if C.ripLog then
                    C.ripLog.Text = string.format("Готово: %s%s", path, size and (" · " .. C.formatBytes(size)) or "")
                end
            else
                local reason = (not ok) and tostring(result) or ("файл не появился: " .. tostring(path))
                failed = failed + 1
                table.insert(errors, reason)
                if C.ripLog then
                    C.ripLog.Text = string.format("Ошибка %d/%d:\n%s", index, #jobs, reason)
                end
            end
            C.state.saveProgress = index / #jobs
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(C.state.saveProgress, 1)
            end
        end

        C.setRipBusy(false)
        if completed > 0 then
            C.writeGameInfo()
        end

        if completed == #jobs then
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(1, 1)
            end
            local list = table.concat(outputs, "\n")
            if C.ripLog then
                C.ripLog.Text = "Готово · " .. tostring(completed) .. " файл(ов)\n" .. list
            end
            C.setStatus("сохранено: " .. tostring(completed) .. " файл(ов)", C.good)
            C.toast("Сохранено", "готово · " .. tostring(completed) .. " файл(ов)", C.good)
        elseif completed > 0 then
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(1, 1)
            end
            if C.ripLog then
                C.ripLog.Text = string.format("Частично: %d ок, %d ошибок\n%s", completed, failed, table.concat(outputs, "\n"))
            end
            C.setStatus(string.format("частично: %d/%d", completed, #jobs), C.warn)
            C.toast("Частично", tostring(completed) .. " сохранено, " .. tostring(failed) .. " упало", C.warn)
        else
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(0, 1)
            end
            if C.ripLog then
                C.ripLog.Text = "Ничего не сохранилось:\n" .. table.concat(errors, "\n")
            end
            C.setStatus("ошибка сохранения", C.bad)
            C.toast("Не вышло", errors[1] or "saveinstance error", C.bad)
        end
    end)
end

--== Explorer ==--

function C.updateExplorerCount()
    local count = 0
    for _ in pairs(C.state.explorerChecked) do
        count = count + 1
    end
    if C.explorerCount then
        C.explorerCount.Text = tostring(count) .. " checked"
        C.explorerCount.TextColor3 = count > 0 and C.accent2 or C.muted
    end
end

function C.buildExplorer(parent)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
    }, parent)

    local toolbar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
    }, parent)

    local search, searchHolder = C.searchBox(toolbar, "Search name or class")
    searchHolder.Position = UDim2.fromOffset(0, 0)
    searchHolder.Size = UDim2.fromOffset(286, 26)
    C.explorerSearchBox = search

    local findBtn = C.button(toolbar, "Find", { bg = C.panel2, size = 11, radius = 2 })
    findBtn.Position = UDim2.fromOffset(292, 0)
    findBtn.Size = UDim2.fromOffset(54, 26)
    findBtn.MouseButton1Click:Connect(function()
        C.state.explorerSearch = search.Text:lower()
        C.renderExplorer()
    end)

    local resetBtn = C.button(toolbar, "Reset", { bg = C.panel2, color = C.muted, size = 11, radius = 2 })
    resetBtn.Position = UDim2.fromOffset(350, 0)
    resetBtn.Size = UDim2.fromOffset(54, 26)
    resetBtn.MouseButton1Click:Connect(function()
        search.Text = ""
        C.state.explorerSearch = ""
        C.renderExplorer()
    end)

    local addBtn = C.button(toolbar, "Checked → Rip", { bg = C.panel2, color = C.accent2, size = 11, radius = 2 })
    addBtn.Position = UDim2.fromOffset(408, 0)
    addBtn.Size = UDim2.fromOffset(100, 26)
    addBtn.MouseButton1Click:Connect(function()
        local added = 0
        for inst in pairs(C.state.explorerChecked) do
            local alive = false
            pcall(function()
                alive = inst == game or inst.Parent ~= nil
            end)
            if alive and not C.state.ripSelected[inst] then
                C.state.ripSelected[inst] = true
                table.insert(C.state.ripSelectedOrder, inst)
                added = added + 1
            end
        end
        C.refreshRipSelection()
        C.syncRipPath()
        C.toast("В рип", tostring(added) .. " объектов", added > 0 and C.good or C.muted)
    end)

    C.explorerCount = C.label(toolbar, "0 checked", 10, C.muted, C.fontBold, Enum.TextXAlignment.Right)
    C.explorerCount.Position = UDim2.new(1, -160, 0, 0)
    C.explorerCount.Size = UDim2.fromOffset(160, 26)

    local treeWrap = new("Frame", {
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, -310, 1, -36),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(treeWrap, 2)
    stroke(treeWrap, C.panel3, 0, 1)

    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 1, -8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.outline2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, treeWrap)
    C.explorerScroll = scroll

    C.explorerRows = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
    }, scroll)
    new("UIListLayout", {
        Padding = UDim.new(0, 0),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.explorerRows)

    local details = new("Frame", {
        Position = UDim2.new(1, -302, 0, 36),
        Size = UDim2.fromOffset(302, 488),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(details, 2)
    stroke(details, C.panel3, 0, 1)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 6),
        PaddingBottom = UDim.new(0, 6),
    }, details)

    local dTitle = C.label(details, "Properties", 12, C.text, C.fontBold)
    dTitle.Size = UDim2.new(1, 0, 0, 16)

    C.detailName = C.label(details, "Выбери объект", 14, C.text, C.fontBold)
    C.detailName.Position = UDim2.fromOffset(0, 22)
    C.detailName.Size = UDim2.new(1, 0, 0, 20)
    C.detailName.TextTruncate = Enum.TextTruncate.AtEnd

    C.detailClass = C.label(details, "", 10, C.accent2, C.font)
    C.detailClass.Position = UDim2.fromOffset(0, 43)
    C.detailClass.Size = UDim2.new(1, 0, 0, 14)

    C.detailPath = C.label(details, "", 9, C.muted, C.font)
    C.detailPath.Position = UDim2.fromOffset(0, 59)
    C.detailPath.Size = UDim2.new(1, 0, 0, 38)
    C.detailPath.TextWrapped = true
    C.detailPath.TextYAlignment = Enum.TextYAlignment.Top
    C.detailPath.TextTruncate = Enum.TextTruncate.AtEnd

    C.detailMeta = C.label(details, "", 9, C.muted, C.font)
    C.detailMeta.Position = UDim2.fromOffset(0, 100)
    C.detailMeta.Size = UDim2.new(1, 0, 0, 30)
    C.detailMeta.TextWrapped = true
    C.detailMeta.TextYAlignment = Enum.TextYAlignment.Top

    local propsTitle = C.label(details, "Свойства", 10, C.muted, C.fontBold)
    propsTitle.Position = UDim2.fromOffset(0, 136)
    propsTitle.Size = UDim2.new(1, 0, 0, 14)

    local propsScroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 152),
        Size = UDim2.new(1, 0, 0, 240),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = C.outline2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, details)
    C.detailPropsScroll = propsScroll

    C.detailPropsRows = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, propsScroll)
    new("UIListLayout", {
        Padding = UDim.new(0, 1),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.detailPropsRows)

    local addOne = C.button(details, "В рип", { bg = C.accent, color = C.text, size = 11, radius = 2 })
    addOne.Position = UDim2.new(0, 0, 1, -60)
    addOne.Size = UDim2.new(0.5, -3, 0, 26)
    addOne.MouseButton1Click:Connect(function()
        if C.state.detailsInstance then
            C.addToRip(C.state.detailsInstance)
        end
    end)

    local onlyOne = C.button(details, "Только это", { bg = C.panel2, color = C.text, size = 10, radius = 2 })
    onlyOne.Position = UDim2.new(0.5, 3, 1, -60)
    onlyOne.Size = UDim2.new(0.5, -3, 0, 26)
    onlyOne.MouseButton1Click:Connect(function()
        if C.state.detailsInstance then
            C.clearRip()
            C.addToRip(C.state.detailsInstance)
        end
    end)

    local copyPath = C.button(details, "Copy path", { bg = C.panel2, color = C.muted, size = 10, radius = 2 })
    copyPath.Position = UDim2.new(0, 0, 1, -28)
    copyPath.Size = UDim2.new(1, 0, 0, 24)
    copyPath.MouseButton1Click:Connect(function()
        if C.state.detailsInstance then
            if C.copy(C.state.detailsInstance:GetFullName()) then
                C.toast("Путь скопирован", C.state.detailsInstance:GetFullName(), C.good)
            end
        end
    end)

    search.FocusLost:Connect(function(enter)
        if enter then
            C.state.explorerSearch = search.Text:lower()
            C.renderExplorer()
        end
    end)

    C.renderExplorer()
end

local function sortedChildren(inst)
    local kids = C.children(inst)
    table.sort(kids, function(a, b)
        if a.ClassName ~= b.ClassName then
            return a.ClassName < b.ClassName
        end
        return a.Name:lower() < b.Name:lower()
    end)
    return kids
end

function C.renderExplorer()
    if not C.explorerRows then
        return
    end
    local scroll = C.explorerScroll
    local savedPos = scroll and scroll.CanvasPosition or Vector2.new(0, 0)

    for _, child in ipairs(C.explorerRows:GetChildren()) do
        if child:IsA("GuiObject") then
            child:Destroy()
        end
    end

    C.explorerRowCount = 0
    C.explorerOrder = 0
    local query = C.state.explorerSearch or ""

    local function addRow(inst, depth)
        if C.explorerRowCount >= 700 then
            return
        end
        C.explorerRowCount = C.explorerRowCount + 1
        C.explorerOrder = C.explorerOrder + 1

        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundColor3 = C.accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = C.explorerOrder,
        }, C.explorerRows)

        local kids = C.children(inst)
        local hasChildren = #kids > 0
        local expanded = C.state.explorerExpanded[inst] == true
        local checked = C.state.explorerChecked[inst] == true

        local arrow = new("TextButton", {
            Position = UDim2.fromOffset(depth * 11, 0),
            Size = UDim2.fromOffset(14, 20),
            BackgroundTransparency = 1,
            Text = hasChildren and (expanded and "▾" or "▸") or "",
            TextColor3 = C.muted,
            Font = C.fontBold,
            TextSize = 10,
            AutoButtonColor = false,
        }, row)
        if hasChildren then
            arrow.MouseButton1Click:Connect(function()
                C.state.explorerExpanded[inst] = not expanded
                C.renderExplorer()
            end)
        else
            arrow.Active = false
        end

        local check = new("TextButton", {
            Position = UDim2.fromOffset(depth * 11 + 15, 2),
            Size = UDim2.fromOffset(15, 15),
            BackgroundTransparency = 1,
            Text = checked and "☑" or "☐",
            TextColor3 = checked and C.accent2 or C.muted,
            Font = C.fontBold,
            TextSize = 13,
            AutoButtonColor = false,
        }, row)
        check.MouseButton1Click:Connect(function()
            C.state.explorerChecked[inst] = not checked or nil
            check.Text = C.state.explorerChecked[inst] and "☑" or "☐"
            check.TextColor3 = C.state.explorerChecked[inst] and C.accent2 or C.muted
            C.updateExplorerCount()
        end)

        local icon = C.label(row, inst.ClassName:sub(1, 1), 9, C.accent2, C.fontBold, Enum.TextXAlignment.Center)
        icon.Position = UDim2.fromOffset(depth * 11 + 33, 0)
        icon.Size = UDim2.fromOffset(14, 20)

        local name = C.label(row, inst.Name, 10, C.text, C.font)
        name.Position = UDim2.fromOffset(depth * 11 + 49, 0)
        name.Size = UDim2.new(1, -(depth * 11 + 150), 1, 0)
        name.TextTruncate = Enum.TextTruncate.AtEnd

        local class = C.label(row, inst.ClassName, 9, C.muted, C.font, Enum.TextXAlignment.Right)
        class.Position = UDim2.new(1, -98, 0, 0)
        class.Size = UDim2.fromOffset(94, 20)
        class.TextTruncate = Enum.TextTruncate.AtEnd

        row.MouseEnter:Connect(function()
            if C.state.detailsInstance ~= inst then
                row.BackgroundTransparency = 0.86
            end
        end)
        row.MouseLeave:Connect(function()
            if C.state.detailsInstance ~= inst then
                row.BackgroundTransparency = 1
            end
        end)
        row.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if input.Target and input.Target:IsA("GuiButton") then
                return
            end
            C.showDetails(inst)
            row.BackgroundTransparency = 0
            C.explorerSelectedRow = row
        end)

        if expanded and hasChildren and depth < 9 then
            local sorted = sortedChildren(inst)
            local limit = math.min(#sorted, 90)
            for index = 1, limit do
                addRow(sorted[index], depth + 1)
            end
            if #sorted > limit then
                C.explorerRowCount = C.explorerRowCount + 1
                C.explorerOrder = C.explorerOrder + 1
                local more = C.label(C.explorerRows, "… ещё " .. tostring(#sorted - limit), 9, C.muted, C.font)
                more.Size = UDim2.new(1, 0, 0, 17)
                more.LayoutOrder = C.explorerOrder
            end
        end
    end

    if #query > 0 then
        local ok, descendants = pcall(function()
            return game:GetDescendants()
        end)
        local found = 0
        local visited = 0
        if ok and type(descendants) == "table" then
            for _, inst in ipairs(descendants) do
                visited = visited + 1
                if found >= 250 or visited > 40000 then
                    break
                end
                local haystack = (inst.Name .. " " .. inst.ClassName):lower()
                if string.find(haystack, query, 1, true) then
                    addRow(inst, 0)
                    found = found + 1
                end
            end
        end
        if found == 0 then
            local empty = C.label(C.explorerRows, "Ничего не найдено.", 10, C.muted, C.font)
            empty.Size = UDim2.new(1, 0, 0, 22)
        end
    else
        for _, service in ipairs(sortedChildren(game)) do
            addRow(service, 0)
        end
    end

    C.explorerRows.Size = UDim2.new(1, 0, 0, math.max(1, C.explorerRowCount * 20))
    C.updateExplorerCount()
    if scroll then
        scroll.CanvasPosition = savedPos
    end
end

local PROPERTY_SETS = {
    basePart = {
        "Size", "Position", "CFrame", "Orientation", "Anchored", "CanCollide",
        "CanTouch", "Transparency", "Reflectance", "Color", "Material",
        "CastShadow", "Massless", "CollisionGroup",
    },
    model = { "PrimaryPart", "WorldPivot", "ModelStreamingMode" },
    script = { "Enabled", "RunContext", "Disabled" },
    gui = {
        "Size", "Position", "AnchorPoint", "BackgroundColor3",
        "BackgroundTransparency", "Visible", "ZIndex", "LayoutOrder",
    },
    text = { "Text", "TextColor3", "TextSize", "Font", "TextScaled", "TextWrapped" },
    image = { "Image", "ImageColor3", "ImageTransparency", "ScaleType" },
    sound = { "SoundId", "Volume", "Looped", "Playing", "PlaybackSpeed" },
    humanoid = {
        "Health", "MaxHealth", "WalkSpeed", "JumpPower", "JumpHeight",
        "DisplayName", "HipHeight",
    },
    tool = { "RequiresHandle", "CanBeDropped", "TextureId" },
    team = { "TeamColor", "AutoAssignable" },
    light = { "Brightness", "Range", "Color", "Enabled", "Shadows" },
    attachment = { "CFrame", "Position", "Orientation", "Visible" },
    particle = { "Texture", "Rate", "Lifetime", "Speed", "Enabled" },
}

local function shortValue(value)
    local kind = typeof(value)
    if kind == "string" then
        local text = value:gsub("[\r\n]+", " ")
        if #text > 56 then
            text = text:sub(1, 56) .. "…"
        end
        return "\"" .. text .. "\""
    elseif kind == "boolean" or kind == "number" then
        return tostring(value)
    elseif kind == "Vector3" then
        return string.format("(%.1f, %.1f, %.1f)", value.X, value.Y, value.Z)
    elseif kind == "Vector2" then
        return string.format("(%.1f, %.1f)", value.X, value.Y)
    elseif kind == "CFrame" then
        local p = value.Position
        return string.format("(%.1f, %.1f, %.1f)", p.X, p.Y, p.Z)
    elseif kind == "Color3" then
        return string.format("RGB(%d, %d, %d)", math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5))
    elseif kind == "UDim2" then
        return string.format("(%.2f, %d, %.2f, %d)", value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset)
    elseif kind == "UDim" then
        return string.format("(%.2f, %d)", value.Scale, value.Offset)
    elseif kind == "Instance" then
        return value:GetFullName()
    elseif kind == "EnumItem" then
        return tostring(value)
    elseif kind == "table" then
        return "{…}"
    end
    return tostring(value)
end

function C.propertyNamesFor(inst)
    local names = {}
    local seen = {}
    local function add(list)
        for _, name in ipairs(list) do
            if not seen[name] then
                seen[name] = true
                table.insert(names, name)
            end
        end
    end

    if inst:IsA("BasePart") then
        add(PROPERTY_SETS.basePart)
        if inst:IsA("MeshPart") then
            add({ "MeshId", "TextureID", "RenderFidelity" })
        end
    end
    if inst:IsA("Model") then
        add(PROPERTY_SETS.model)
    end
    if inst:IsA("LuaSourceContainer") then
        add(PROPERTY_SETS.script)
    end
    if inst:IsA("GuiObject") then
        add(PROPERTY_SETS.gui)
    end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        add(PROPERTY_SETS.text)
    end
    if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
        add(PROPERTY_SETS.image)
    end
    if inst:IsA("Sound") then
        add(PROPERTY_SETS.sound)
    end
    if inst:IsA("Humanoid") then
        add(PROPERTY_SETS.humanoid)
    end
    if inst:IsA("Tool") then
        add(PROPERTY_SETS.tool)
    end
    if inst:IsA("Team") then
        add(PROPERTY_SETS.team)
    end
    if inst:IsA("Light") then
        add(PROPERTY_SETS.light)
    end
    if inst:IsA("Attachment") then
        add(PROPERTY_SETS.attachment)
    end
    if inst:IsA("ParticleEmitter") then
        add(PROPERTY_SETS.particle)
    end
    add({ "Archivable" })
    return names
end

function C.propertyRow(parent, key, value, order, accent)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 15),
        BackgroundTransparency = 1,
        LayoutOrder = order,
    }, parent)
    local k = C.label(row, key, 9, accent and C.accent2 or C.muted, C.font)
    k.Position = UDim2.fromOffset(0, 0)
    k.Size = UDim2.fromOffset(96, 15)
    k.TextTruncate = Enum.TextTruncate.AtEnd
    local v = C.label(row, value, 9, C.text, C.font)
    v.Position = UDim2.fromOffset(100, 0)
    v.Size = UDim2.new(1, -100, 0, 15)
    v.TextTruncate = Enum.TextTruncate.AtEnd
    return row
end

function C.showDetails(inst)
    if typeof(inst) ~= "Instance" then
        return
    end
    C.state.detailsInstance = inst
    if C.detailName then
        C.detailName.Text = inst.Name
        C.detailClass.Text = inst.ClassName
        C.detailPath.Text = inst:GetFullName()
        local kids = #C.children(inst)
        local lines = { tostring(kids) .. " детей" }
        if inst:IsA("LuaSourceContainer") then
            local src = C.safeSource(inst)
            table.insert(lines, "исходник: " .. (src and ("да, " .. #src .. " симв.") or "нет"))
        end
        C.detailMeta.Text = table.concat(lines, " · ")
    end

    if C.detailPropsRows then
        for _, child in ipairs(C.detailPropsRows:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
        local order = 0
        local ok, attrs = pcall(function()
            return inst:GetAttributes()
        end)
        if ok and type(attrs) == "table" then
            local keys = {}
            for key in pairs(attrs) do
                table.insert(keys, tostring(key))
            end
            table.sort(keys)
            for index, key in ipairs(keys) do
                if index > 8 then
                    break
                end
                order = order + 1
                C.propertyRow(C.detailPropsRows, "@" .. key, shortValue(attrs[key]), order, true)
            end
        end

        local names = C.propertyNamesFor(inst)
        for _, name in ipairs(names) do
            local readOk, value = pcall(function()
                return inst[name]
            end)
            if readOk then
                order = order + 1
                C.propertyRow(C.detailPropsRows, name, shortValue(value), order, false)
                if order >= 60 then
                    break
                end
            end
        end
        if C.detailPropsScroll then
            C.detailPropsScroll.CanvasPosition = Vector2.new(0, 0)
        end
    end
end

--==== leak.luau ====-
--== Cocoleaks — Leak Check + About ==--

local LEAK_SIGNATURES = {
    { name = "Luraph", keys = { "luraph", "lph_", "lura.ph" } },
    { name = "Moonsec", keys = { "moonsec", "moon sec" } },
    { name = "PSU", keys = { "psu", "psu-obfuscator" } },
    { name = "IronBrew", keys = { "ironbrew", "iron brew" } },
    { name = "Hercules", keys = { "hercules" } },
    { name = "WeAreDevs", keys = { "wearedevs" } },
    { name = "Asteria", keys = { "asteria" } },
    { name = "LuaObfuscator", keys = { "luaobfuscator" } },
}

function C.detectProtection(src)
    if type(src) ~= "string" or #src == 0 then
        return "скрыт"
    end
    local lower = src:lower()
    for _, sig in ipairs(LEAK_SIGNATURES) do
        for _, key in ipairs(sig.keys) do
            if string.find(lower, key, 1, true) then
                return sig.name
            end
        end
    end
    local hasLoad = string.find(lower, "loadstring", 1, true) or string.find(lower, "load(", 1, true)
    local hasHttp = string.find(lower, "httpget", 1, true) or string.find(lower, "request(", 1, true)
    if hasLoad and hasHttp then
        return "loader"
    end
    return "open"
end

function C.extractUrls(src)
    local urls = {}
    if type(src) ~= "string" then
        return urls
    end
    for url in string.gmatch(src, "https?://[^%s\"'<>]+") do
        table.insert(urls, url)
        if #urls >= 8 then
            break
        end
    end
    return urls
end

function C.verdictFor(src, bytecode, protection)
    if protection == "open" then
        return "МОЖНО. Исходник открыт.", "good"
    elseif protection == "loader" then
        return "МОЖНО КОПАТЬ. Это лоадер, ссылка видна.", "good"
    elseif protection == "скрыт" and bytecode then
        return "ТОЛЬКО БАЙТКОД. Нужен деобф/декомпилятор.", "warn"
    elseif protection == "скрыт" then
        return "СОРЯН БРАТАН. Скрипт не отдаёт код.", "bad"
    else
        return "СОРЯН БРАТАН. " .. protection .. " — VM, публично не вскрою.", "bad"
    end
end

function C.scanScripts()
    if C.state.scanning then
        return
    end
    C.state.scanning = true
    if C.leakScanBtn then
        C.leakScanBtn.Text = "Сканирую..."
        C.leakScanBtn.BackgroundColor3 = C.panel3
    end
    C.setStatus("сканю загруженные скрипты...", C.warn)

    task.spawn(function()
        local list = {}
        local seen = {}
        local function add(script)
            if typeof(script) == "Instance" and script:IsA("LuaSourceContainer") and not seen[script] then
                seen[script] = true
                table.insert(list, script)
            end
        end

        local getscriptsFn = C.globalFn("getscripts")
        if getscriptsFn then
            local ok, scripts = pcall(getscriptsFn)
            if ok and type(scripts) == "table" then
                for _, script in ipairs(scripts) do
                    add(script)
                end
            end
        end

        if #list == 0 then
            local ok, descendants = pcall(function()
                return game:GetDescendants()
            end)
            if ok and type(descendants) == "table" then
                for _, inst in ipairs(descendants) do
                    if #list >= 1200 then
                        break
                    end
                    add(inst)
                end
            end
        end

        table.sort(list, function(a, b)
            return a.Name:lower() < b.Name:lower()
        end)

        C.state.scriptList = list
        C.state.scanning = false
        if C.leakScanBtn then
            C.leakScanBtn.Text = "Сканировать"
            C.leakScanBtn.BackgroundColor3 = C.panel2
        end
        C.renderLeakList()
        C.setStatus("скриптов найдено: " .. #list, #list > 0 and C.good or C.muted)
        C.toast("Leak Check", #list .. " скриптов найдено", #list > 0 and C.good or C.muted)
    end)
end

function C.renderLeakList()
    if not C.leakRows then
        return
    end
    for _, child in ipairs(C.leakRows:GetChildren()) do
        if child:IsA("GuiObject") then
            child:Destroy()
        end
    end

    local list = C.state.scriptList or {}
    if C.leakCount then
        C.leakCount.Text = #list .. " скриптов"
    end
    if #list == 0 then
        local empty = C.label(C.leakRows, "Пока пусто.\nНажми «Сканировать».", 10, C.muted)
        empty.Size = UDim2.new(1, 0, 0, 46)
        empty.TextWrapped = true
        empty.TextYAlignment = Enum.TextYAlignment.Top
        return
    end

    local limit = math.min(#list, 300)
    for index = 1, limit do
        local script = list[index]
        local row = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundColor3 = C.panel2,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = index,
        }, C.leakRows)
        corner(row, 2)

        local name = C.label(row, script.Name, 11, C.text)
        name.Position = UDim2.new(0, 7, 0, 2)
        name.Size = UDim2.new(1, -14, 0, 13)
        name.TextTruncate = Enum.TextTruncate.AtEnd

        local class = C.label(row, script.ClassName .. " · " .. script:GetFullName(), 9, C.muted, C.font)
        class.Position = UDim2.new(0, 7, 0, 16)
        class.Size = UDim2.new(1, -14, 0, 12)
        class.TextTruncate = Enum.TextTruncate.AtEnd

        row.MouseButton1Click:Connect(function()
            C.analyzeScript(script)
        end)
        row.MouseEnter:Connect(function()
            if C.state.currentScript ~= script then
                row.BackgroundTransparency = 0.18
            end
        end)
        row.MouseLeave:Connect(function()
            if C.state.currentScript ~= script then
                row.BackgroundTransparency = 0.35
            end
        end)
    end

    if #list > limit then
        local more = C.label(C.leakRows, "… и ещё " .. (#list - limit), 10, C.muted)
        more.Size = UDim2.new(1, 0, 0, 18)
        more.LayoutOrder = limit + 1
    end
end

function C.analyzeScript(script)
    if typeof(script) ~= "Instance" then
        return
    end
    C.state.currentScript = script
    C.state.currentSource = C.safeSource(script)
    C.state.currentBytecode = C.state.currentSource and nil or C.safeBytecode(script)
    C.state.currentProtection = C.detectProtection(C.state.currentSource)
    local verdict, tone = C.verdictFor(C.state.currentSource, C.state.currentBytecode, C.state.currentProtection)
    C.state.currentVerdict = verdict

    if C.leakName then
        C.leakName.Text = script.Name
        C.leakClass.Text = script.ClassName
        C.leakPath.Text = script:GetFullName()
    end
    if C.leakSourceValue then
        C.leakSourceValue.Text = C.state.currentSource and ("да · " .. #C.state.currentSource .. " симв.") or "нет"
        C.leakSourceValue.TextColor3 = C.state.currentSource and C.good or C.bad
    end
    if C.leakBytecodeValue then
        C.leakBytecodeValue.Text = C.state.currentBytecode and ("да · " .. #C.state.currentBytecode .. " байт") or "нет"
        C.leakBytecodeValue.TextColor3 = C.state.currentBytecode and C.good or C.muted
    end
    if C.leakProtValue then
        C.leakProtValue.Text = C.state.currentProtection
        C.leakProtValue.TextColor3 = C.state.currentProtection == "open" and C.good or C.warn
    end
    if C.leakVerdictFrame and C.leakVerdict then
        local color = tone == "good" and C.good or (tone == "warn" and C.warn or C.bad)
        C.leakVerdictFrame.BackgroundColor3 = color
        C.leakVerdictFrame.BackgroundTransparency = 0.9
        C.leakVerdict.Text = verdict
        C.leakVerdict.TextColor3 = color
    end
    if C.leakUrls then
        local urls = C.extractUrls(C.state.currentSource)
        C.leakUrls.Text = #urls > 0 and table.concat(urls, "\n") or "ссылок нет"
    end
    C.renderLeakList()
    C.setStatus("выбран скрипт: " .. script.Name, C.good)
end

function C.leakFolder(kind)
    local folder = C.rootFolder() .. "/Leaks/" .. C.gameFolder() .. "/" .. (kind or "Source")
    C.ensurePath(folder)
    return folder
end

function C.saveCurrentLeak(kind)
    local script = C.state.currentScript
    if not script then
        C.toast("Ничего не выбрано", "выбери скрипт слева", C.warn)
        return
    end
    local data = kind == "source" and C.state.currentSource or C.state.currentBytecode
    if type(data) ~= "string" or #data == 0 then
        C.toast("Пусто", kind == "source" and "исходник недоступен" or "байткод недоступен", C.bad)
        return
    end

    local ext = kind == "source" and ".lua" or ".luac"
    local folder = C.leakFolder(kind == "source" and "Source" or "Bytecode")
    local base = C.uniqueBase(folder, C.safeName(script.Name, script.ClassName, 64), { ext })
    local path = base .. ext
    local ok, err = C.writeOut(path, data)
    if ok then
        C.toast("Сохранено", path, C.good)
        C.setStatus("файл: " .. path, C.good)
    else
        C.toast("Не вышло", tostring(err), C.bad)
    end
end

function C.copyLeakReport()
    local script = C.state.currentScript
    if not script then
        C.toast("Ничего не выбрано", "выбери скрипт слева", C.warn)
        return
    end
    local lines = {
        "Cocoleaks leak report",
        "version: " .. C.version,
        "game: " .. C.getGameName() .. " (" .. tostring(game.PlaceId) .. ")",
        "script: " .. script.Name,
        "class: " .. script.ClassName,
        "path: " .. script:GetFullName(),
        "source: " .. (C.state.currentSource and ("yes, " .. #C.state.currentSource .. " chars") or "no"),
        "bytecode: " .. (C.state.currentBytecode and ("yes, " .. #C.state.currentBytecode .. " bytes") or "no"),
        "protection: " .. tostring(C.state.currentProtection),
        "urls: " .. table.concat(C.extractUrls(C.state.currentSource), ", "),
        "verdict: " .. tostring(C.state.currentVerdict),
    }
    if C.copy(table.concat(lines, "\n")) then
        C.toast("Отчёт скопирован", "вставь в чат", C.good)
    else
        C.toast("Буфер недоступен", "нет setclipboard", C.bad)
    end
end

function C.checkUrl()
    local url = C.urlBox and C.urlBox.Text:match("^%s*(.-)%s*$") or ""
    if #url == 0 then
        C.toast("Нужна ссылка", "вставь URL лоадера", C.warn)
        return
    end
    if C.urlResult then
        C.urlResult.Text = "тяну…"
        C.urlResult.TextColor3 = C.muted
    end
    task.spawn(function()
        local body = C.httpGet(url)
        local lower = type(body) == "string" and body:lower() or ""
        if not body or #body < 24 or lower:find("<html", 1, true) or lower:find("404: not found", 1, true) then
            if C.urlResult then
                C.urlResult.Text = "не скачалось. проверь ссылку."
                C.urlResult.TextColor3 = C.bad
            end
            return
        end
        if #body > 5000000 then
            if C.urlResult then
                C.urlResult.Text = "файл слишком большой (>5 МБ)."
                C.urlResult.TextColor3 = C.warn
            end
            return
        end
        local protection = C.detectProtection(body)
        local verdict = C.verdictFor(body, nil, protection)
        C.state.urlBody = body
        C.state.urlProtection = protection
        C.state.urlSource = url
        if C.urlResult then
            C.urlResult.Text = string.format("%s · %d байт · %s", protection, #body, verdict)
            C.urlResult.TextColor3 = protection == "open" and C.good or C.warn
        end
        C.toast("URL проверен", protection .. " · " .. #body .. " байт", C.good)
    end)
end

function C.saveUrlBody()
    local body = C.state.urlBody
    if type(body) ~= "string" or #body == 0 then
        C.toast("Нечего сохранять", "сначала проверь ссылку", C.warn)
        return
    end
    local folder = C.rootFolder() .. "/Leaks/_URLs"
    C.ensurePath(folder)
    local base = C.uniqueBase(folder, "url_" .. C.stamp(), { ".lua" })
    local path = base .. ".lua"
    local ok, err = C.writeOut(path, "-- source: " .. tostring(C.state.urlSource or "?") .. "\n" .. body)
    if ok then
        C.toast("Пейлоад сохранён", path, C.good)
    else
        C.toast("Не вышло", tostring(err), C.bad)
    end
end

function C.buildLeak(parent)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
    }, parent)

    local toolbar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
    }, parent)

    C.leakScanBtn = C.button(toolbar, "Сканировать", { bg = C.panel2, color = C.text, size = 12, radius = 2 })
    C.leakScanBtn.Position = UDim2.fromOffset(0, 0)
    C.leakScanBtn.Size = UDim2.fromOffset(104, 26)
    C.leakScanBtn.MouseButton1Click:Connect(function()
        C.scanScripts()
    end)

    local reportBtn = C.button(toolbar, "Копировать отчёт", { bg = C.panel2, color = C.muted, size = 11, radius = 2 })
    reportBtn.Position = UDim2.fromOffset(110, 0)
    reportBtn.Size = UDim2.fromOffset(124, 26)
    reportBtn.MouseButton1Click:Connect(function()
        C.copyLeakReport()
    end)

    C.leakCount = C.label(toolbar, "0 скриптов", 10, C.muted, C.fontBold, Enum.TextXAlignment.Right)
    C.leakCount.Position = UDim2.new(1, -200, 0, 0)
    C.leakCount.Size = UDim2.fromOffset(200, 26)

    local listWrap = new("Frame", {
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(0, 336, 1, -36),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(listWrap, 2)
    stroke(listWrap, C.panel3, 0, 1)

    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 1, -8),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.outline2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, listWrap)
    C.leakRows = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
    }, scroll)
    new("UIListLayout", {
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.leakRows)

    local details = new("Frame", {
        Position = UDim2.new(0, 344, 0, 36),
        Size = UDim2.new(1, -344, 1, -36),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(details, 2)
    stroke(details, C.panel3, 0, 1)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
    }, details)

    C.leakName = C.label(details, "Выбери скрипт", 15, C.text, C.fontBold)
    C.leakName.Size = UDim2.new(1, 0, 0, 20)
    C.leakName.TextTruncate = Enum.TextTruncate.AtEnd

    C.leakClass = C.label(details, "", 10, C.accent2, C.font)
    C.leakClass.Position = UDim2.new(0, 0, 0, 21)
    C.leakClass.Size = UDim2.new(1, 0, 0, 14)

    C.leakPath = C.label(details, "", 9, C.muted, C.font)
    C.leakPath.Position = UDim2.new(0, 0, 0, 36)
    C.leakPath.Size = UDim2.new(1, 0, 0, 26)
    C.leakPath.TextWrapped = true
    C.leakPath.TextYAlignment = Enum.TextYAlignment.Top
    C.leakPath.TextTruncate = Enum.TextTruncate.AtEnd

    local function statusLine(y, key)
        local k = C.label(details, key, 9, C.muted, C.font)
        k.Position = UDim2.new(0, 0, 0, y)
        k.Size = UDim2.new(0, 80, 0, 13)
        local v = C.label(details, "—", 9, C.text, C.fontBold)
        v.Position = UDim2.new(0, 84, 0, y)
        v.Size = UDim2.new(1, -84, 0, 13)
        return v
    end
    C.leakSourceValue = statusLine(68, "исходник")
    C.leakBytecodeValue = statusLine(82, "байткод")
    C.leakProtValue = statusLine(96, "защита")

    C.leakVerdictFrame = new("Frame", {
        Position = UDim2.new(0, 0, 0, 116),
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = C.bad,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
    }, details)
    corner(C.leakVerdictFrame, 2)
    stroke(C.leakVerdictFrame, C.bad, 0.75, 1)
    C.leakVerdict = C.label(C.leakVerdictFrame, "СОРЯН БРАТАН. Выбери скрипт.", 11, C.bad, C.fontBold)
    C.leakVerdict.Position = UDim2.new(0, 8, 0, 0)
    C.leakVerdict.Size = UDim2.new(1, -16, 1, 0)
    C.leakVerdict.TextWrapped = true

    C.leakUrls = C.label(details, "ссылок нет", 9, C.muted, C.font)
    C.leakUrls.Position = UDim2.new(0, 0, 0, 176)
    C.leakUrls.Size = UDim2.new(1, 0, 0, 30)
    C.leakUrls.TextWrapped = true
    C.leakUrls.TextYAlignment = Enum.TextYAlignment.Top
    C.leakUrls.TextTruncate = Enum.TextTruncate.AtEnd

    local srcBtn = C.button(details, "Исходник", { bg = C.panel2, color = C.text, size = 11, radius = 2 })
    srcBtn.Position = UDim2.new(0, 0, 0, 210)
    srcBtn.Size = UDim2.new(0.33, -3, 0, 26)
    srcBtn.MouseButton1Click:Connect(function()
        C.saveCurrentLeak("source")
    end)

    local bcBtn = C.button(details, "Байткод", { bg = C.panel2, color = C.text, size = 11, radius = 2 })
    bcBtn.Position = UDim2.new(0.33, 3, 0, 210)
    bcBtn.Size = UDim2.new(0.33, -3, 0, 26)
    bcBtn.MouseButton1Click:Connect(function()
        C.saveCurrentLeak("bytecode")
    end)

    local repBtn = C.button(details, "Отчёт", { bg = C.panel2, color = C.muted, size = 11, radius = 2 })
    repBtn.Position = UDim2.new(0.66, 6, 0, 210)
    repBtn.Size = UDim2.new(0.34, -6, 0, 26)
    repBtn.MouseButton1Click:Connect(function()
        C.copyLeakReport()
    end)

    local urlLabel = C.label(details, "Проверить ссылку лоадера", 9, C.muted, C.fontBold)
    urlLabel.Position = UDim2.new(0, 0, 0, 248)
    urlLabel.Size = UDim2.new(1, 0, 0, 13)

    C.urlBox = C.textBox(details, "https://raw.githubusercontent.com/…", "")
    C.urlBox.Position = UDim2.new(0, 0, 0, 264)
    C.urlBox.Size = UDim2.new(1, -74, 0, 26)

    local checkBtn = C.button(details, "Чек", { bg = C.accent, color = C.text, size = 11, radius = 2 })
    checkBtn.Position = UDim2.new(1, -68, 0, 264)
    checkBtn.Size = UDim2.fromOffset(68, 26)
    checkBtn.MouseButton1Click:Connect(function()
        C.checkUrl()
    end)

    local saveBtn = C.button(details, "Скачать", { bg = C.panel2, color = C.muted, size = 10, radius = 2 })
    saveBtn.Position = UDim2.new(0, 0, 0, 298)
    saveBtn.Size = UDim2.fromOffset(74, 24)
    saveBtn.MouseButton1Click:Connect(function()
        C.saveUrlBody()
    end)

    C.urlResult = C.label(details, "вставь ссылку и нажми «Чек»", 9, C.muted, C.font)
    C.urlResult.Position = UDim2.new(0, 82, 0, 298)
    C.urlResult.Size = UDim2.new(1, -82, 0, 34)
    C.urlResult.TextWrapped = true
    C.urlResult.TextYAlignment = Enum.TextYAlignment.Top

    local hint = C.label(details, "Leaks сохраняются в Cocoleaks/Leaks/" .. C.gameFolder() .. "/Source · Bytecode. Пейлоады из ссылок — в _URLs.", 9, C.placeholder, C.font)
    hint.Position = UDim2.new(0, 0, 1, -34)
    hint.Size = UDim2.new(1, 0, 0, 30)
    hint.TextWrapped = true
    hint.TextYAlignment = Enum.TextYAlignment.Bottom

    C.renderLeakList()
end

function C.checkUpdates()
    local url = C.base .. "version.json?t=" .. tostring(os.time())
    if C.aboutUpdateLabel then
        C.aboutUpdateLabel.Text = "проверяю…"
        C.aboutUpdateLabel.TextColor3 = C.muted
    end
    task.spawn(function()
        local body = C.httpGet(url)
        local data = C.json(body)
        if not data then
            if C.aboutUpdateLabel then
                C.aboutUpdateLabel.Text = "не смог скачать version.json"
                C.aboutUpdateLabel.TextColor3 = C.bad
            end
            return
        end
        if data.enabled == false then
            if C.aboutUpdateLabel then
                C.aboutUpdateLabel.Text = "обновления отключены автором"
                C.aboutUpdateLabel.TextColor3 = C.warn
            end
            return
        end
        local stable = data.stable
        if stable and stable ~= C.version then
            if C.aboutUpdateLabel then
                C.aboutUpdateLabel.Text = "есть новая версия: " .. stable
                C.aboutUpdateLabel.TextColor3 = C.good
            end
            C.toast("Обновление", "доступна " .. stable, C.good)
        else
            if C.aboutUpdateLabel then
                C.aboutUpdateLabel.Text = "актуальная версия: " .. C.version
                C.aboutUpdateLabel.TextColor3 = C.good
            end
            C.toast("Обновлений нет", "v" .. C.version .. " — последняя", C.good)
        end
    end)
end

function C.buildAbout(parent)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
    }, parent)

    local title = C.label(parent, "Cocoleaks", 24, C.text, C.fontBold)
    title.Size = UDim2.new(1, 0, 0, 28)

    local sub = C.label(parent, "aka MymyLeaks · риппер + честный лик-чекер", 12, C.muted)
    sub.Position = UDim2.new(0, 0, 0, 30)
    sub.Size = UDim2.new(1, 0, 0, 18)

    local versionCard = new("Frame", {
        Position = UDim2.new(0, 0, 0, 56),
        Size = UDim2.new(1, 0, 0, 70),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(versionCard, 2)
    stroke(versionCard, C.panel3, 0, 1)
    local vLabel = C.label(versionCard, "версия " .. C.version .. " · " .. C.channel, 13, C.accent2, C.fontBold)
    vLabel.Position = UDim2.new(0, 10, 0, 8)
    vLabel.Size = UDim2.new(1, -20, 0, 18)
    local wLabel = C.label(versionCard, "watermark: " .. C.watermark, 10, C.muted)
    wLabel.Position = UDim2.new(0, 10, 0, 27)
    wLabel.Size = UDim2.new(1, -20, 0, 14)
    C.aboutUpdateLabel = C.label(versionCard, "нажми «Проверить обновления»", 10, C.muted)
    C.aboutUpdateLabel.Position = UDim2.new(0, 10, 0, 44)
    C.aboutUpdateLabel.Size = UDim2.new(1, -20, 0, 16)

    local updateBtn = C.button(parent, "Проверить обновления", { bg = C.panel2, color = C.text, size = 12, radius = 2 })
    updateBtn.Position = UDim2.new(0, 0, 0, 136)
    updateBtn.Size = UDim2.new(0.48, -4, 0, 30)
    updateBtn.MouseButton1Click:Connect(function()
        C.checkUpdates()
    end)

    local githubBtn = C.button(parent, "Скопировать GitHub", { bg = C.panel2, color = C.muted, size = 12, radius = 2 })
    githubBtn.Position = UDim2.new(0.52, 4, 0, 136)
    githubBtn.Size = UDim2.new(0.48, -4, 0, 30)
    githubBtn.MouseButton1Click:Connect(function()
        if C.copy(C.github) then
            C.toast("GitHub скопирован", C.github, C.good)
        end
    end)

    local changelogTitle = C.label(parent, "Что внутри", 12, C.text, C.fontBold)
    changelogTitle.Position = UDim2.new(0, 0, 0, 180)
    changelogTitle.Size = UDim2.new(1, 0, 0, 16)

    local changelog = C.label(parent, table.concat({
        "• UI как Dex++: тёмные панели, SourceSans, компактные окна и вкладки.",
        "• Rip: всё место / выбранное / только скрипты, бинарник и XML.",
        "• Сохранение по папкам: Cocoleaks/Rips/<игра>/Place, Models, Scripts.",
        "• Имя места = имя игры, имя модели = имя объекта, без перезаписи (_2).",
        "• Explorer как в Dex: дерево, поиск, чекбоксы, свойства.",
        "• Leak Check: исходник, байткод, Luraph / Moonsec / PSU, сохранение в",
        "   Cocoleaks/Leaks/<игра>/Source и Bytecode.",
        "• Проверка URL лоадера, пейлоад в Leaks/_URLs.",
        "• Лоадер с GitHub: версия, sha256, кэш, офлайн-фолбэк.",
        "",
        "Честно: клиентский Luau нельзя защитить на 100%. LV и Moonsec",
        "публично не вскрываются — кнопка так и говорит, без фейков.",
    }, "\n"), 10, C.muted)
    changelog.Position = UDim2.new(0, 0, 0, 200)
    changelog.Size = UDim2.new(1, 0, 0, 280)
    changelog.TextWrapped = true
    changelog.TextYAlignment = Enum.TextYAlignment.Top

    local footer = C.label(parent, "Mymy (Ongezellig) fan concept · saveinstance by Dex++ / USSI · MIT loader, proprietary core", 9, C.muted)
    footer.Position = UDim2.new(0, 0, 1, -20)
    footer.Size = UDim2.new(1, 0, 0, 16)
end

--==== init.luau ====-
--== Cocoleaks — init ==--

local old = genv.Cocoleaks
if old and old.gui then
    pcall(function()
        old.gui:Destroy()
    end)
end

local ok, err = pcall(C.init)
if not ok then
    warn("[Cocoleaks] init error: " .. tostring(err))
    if C.toast then
        C.toast("Ошибка запуска", tostring(err), C.bad)
    end
end

genv.Cocoleaks = {
    version = C.version,
    gui = C.gui,
    state = C.state,
    watermark = C.watermark,
}
genv.CocoleaksInternal = C
