--==== core.luau ====-
--== Cocoleaks / MymyLeaks — core ==--
-- Copyright (c) 2026 Cocoleaks. All rights reserved.
-- Proprietary build. Redistribution, resale and rebranding are not allowed.

local C = {
    version = "1.0.5",
    channel = "stable",
    base = "https://raw.githubusercontent.com/Gahaglet/cocoleaks/main/",
    github = "https://github.com/Gahaglet/cocoleaks",
    watermark = "COCO-PUBLIC-1.0.5",
    accent = Color3.fromRGB(255, 132, 180),
    accent2 = Color3.fromRGB(128, 224, 220),
    bg = Color3.fromRGB(18, 14, 22),
    panel = Color3.fromRGB(27, 21, 31),
    panel2 = Color3.fromRGB(37, 29, 43),
    panel3 = Color3.fromRGB(47, 37, 55),
    text = Color3.fromRGB(242, 232, 242),
    muted = Color3.fromRGB(166, 150, 172),
    good = Color3.fromRGB(130, 230, 170),
    warn = Color3.fromRGB(255, 210, 120),
    bad = Color3.fromRGB(255, 120, 130),
    state = {
        tab = "rip",
        ripMode = "place",
        ripSelected = {},
        ripSelectedOrder = {},
        ripBusy = false,
        pickMode = false,
        saveRoot = "Cocoleaks",
        gameName = nil,
        optBinary = true,
        optDecompile = true,
        optSafeMode = false,
        optIgnoreDefaults = true,
        optReadme = true,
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
local ContentProvider = game:GetService("ContentProvider")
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

--== Профиль исполнителя ==--

do
    local name = nil
    local detectors = { "identifyexecutor", "getexecutorname", "identify_executor" }
    for index = 1, #detectors do
        local fn = C.globalFn(detectors[index])
        if fn then
            local ok, value = pcall(fn)
            if ok and type(value) == "string" and #value > 0 then
                name = value
                break
            end
        end
    end
    C.executor = name or "Unknown"

    local touchOnly = false
    pcall(function()
        touchOnly = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    end)

    -- Potassium — Windows-инжектор (kernel-level, $22.99), ему нужен полный профиль.
    local mobileNames = {
        delta = true, fluxus = true, hydrogen = true, codex = true,
        arceus = true, cryptix = true, trigon = true, vegax = true,
        ape = true, wave = true, onion = true,
    }
    local lowEnd = touchOnly or mobileNames[string.lower(C.executor)] == true

    C.profile = {
        name = C.executor,
        mobile = touchOnly,
        lowEnd = lowEnd,
        chunk = lowEnd and 150 or 600,
        scanLimit = lowEnd and 12000 or 30000,
        compression = lowEnd and 3 or 9,
    }
end

-- Отдаёт поток, чтобы тяжёлые проходы по дереву не вешали клиент.
function C.breathe()
    local ok = pcall(function()
        task.wait()
    end)
    if ok then
        return
    end
    pcall(function()
        game:GetService("RunService").Heartbeat:Wait()
    end)
end

-- Обход дерева порциями: без game:GetDescendants() и без гигантских таблиц.
-- visit(inst, index) может вернуть true, чтобы остановиться.
function C.walk(root, opts)
    opts = opts or {}
    local limit = opts.limit or C.profile.scanLimit
    local chunk = opts.chunk or C.profile.chunk
    local visit = opts.visit
    local count = 0
    local stack = { root or game }
    local cursor = 1
    local sinceYield = 0

    while cursor <= #stack do
        local inst = stack[cursor]
        cursor = cursor + 1

        count = count + 1
        if count > limit then
            break
        end

        if visit then
            local ok, stop = pcall(visit, inst, count)
            if ok and stop then
                break
            end
        end

        local kids = C.children(inst)
        for index = 1, #kids do
            stack[#stack + 1] = kids[index]
        end

        sinceYield = sinceYield + 1
        if sinceYield >= chunk then
            sinceYield = 0
            C.breathe()
        end
    end

    return count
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
    c.CornerRadius = UDim.new(0, radius)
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
        Font = font or Enum.Font.Gotham,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false,
    }, parent)
end

function C.textBox(parent, placeholder, default)
    local box = new("TextBox", {
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
        Text = default or "",
        PlaceholderText = placeholder or "",
        PlaceholderColor3 = C.muted,
        TextColor3 = C.text,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
    }, parent)
    corner(box, 9)
    stroke(box, C.panel3, 0.15, 1)
    return box
end

function C.button(parent, text, opts)
    opts = opts or {}
    local b = new("TextButton", {
        BackgroundColor3 = opts.bg or C.panel2,
        BackgroundTransparency = opts.transparency or 0,
        BorderSizePixel = 0,
        Text = text or "",
        TextColor3 = opts.color or C.text,
        Font = opts.font or Enum.Font.GothamBold,
        TextSize = opts.size or 13,
        AutoButtonColor = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
    corner(b, opts.radius or 10)
    if opts.stroke ~= false then
        stroke(b, opts.strokeColor or C.panel3, opts.strokeTransparency or 0.25, 1)
    end
    if not opts.noHover then
        b.MouseEnter:Connect(function()
            TweenService:Create(b, TweenInfo.new(0.12), {
                BackgroundTransparency = math.max(0, (opts.transparency or 0) - 0.08),
            }):Play()
        end)
        b.MouseLeave:Connect(function()
            TweenService:Create(b, TweenInfo.new(0.12), {
                BackgroundTransparency = opts.transparency or 0,
            }):Play()
        end)
    end
    return b
end

function C.checkbox(parent, text, default, onChange)
    local row = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, parent)

    local box = new("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(0, 0, 0.5, -9),
        BackgroundColor3 = default and C.accent or C.panel2,
        BorderSizePixel = 0,
    }, row)
    corner(box, 5)
    local boxStroke = stroke(box, C.accent, default and 0 or 0.65, 1)

    local check = C.label(box, default and "✓" or "", 12, C.bg, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
    check.Size = UDim2.fromScale(1, 1)

    local label = C.label(row, text, 13, C.text)
    label.Position = UDim2.new(0, 28, 0, 0)
    label.Size = UDim2.new(1, -28, 1, 0)

    local value = default
    row.MouseButton1Click:Connect(function()
        value = not value
        box.BackgroundColor3 = value and C.accent or C.panel2
        boxStroke.Transparency = value and 0 or 0.65
        check.Text = value and "✓" or ""
        if onChange then
            onChange(value)
        end
    end)
    return row, function()
        return value
    end
end

function C.divider(parent, y)
    local line = new("Frame", {
        Position = UDim2.new(0, 0, 0, y or 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
    }, parent)
    return line
end

function C.makeLogo(parent, size)
    local holder = new("Frame", {
        Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, parent)
    corner(holder, math.floor(size * 0.28))
    new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, C.accent),
            ColorSequenceKeypoint.new(1, C.accent2),
        }),
        Rotation = 135,
    }, holder)
    if C.iconAsset then
        local img = new("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = C.iconAsset,
            ScaleType = Enum.ScaleType.Fit,
        }, holder)
        return holder, img
    end
    local face = C.label(holder, "=^..^=", math.floor(size * 0.22), C.bg, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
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
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -22 - (index - 1) * 66),
        Size = UDim2.fromOffset(330, 56),
        BackgroundColor3 = C.panel2,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
    }, C.root)
    corner(holder, 14)
    stroke(holder, color or C.accent, 0.45, 1)

    local t = C.label(holder, title or "Cocoleaks", 13, color or C.accent, Enum.Font.GothamBold)
    t.Position = UDim2.new(0, 14, 0, 8)
    t.Size = UDim2.new(1, -28, 0, 18)

    local b = C.label(holder, body or "", 11, C.muted)
    b.Position = UDim2.new(0, 14, 0, 26)
    b.Size = UDim2.new(1, -28, 0, 20)
    b.TextTruncate = Enum.TextTruncate.AtEnd

    holder.BackgroundTransparency = 1
    TweenService:Create(holder, TweenInfo.new(0.2), { BackgroundTransparency = 0.05 }):Play()

    task.delay(2.6, function()
        if holder and holder.Parent then
            TweenService:Create(holder, TweenInfo.new(0.25), {
                BackgroundTransparency = 1,
                Position = holder.Position + UDim2.fromOffset(0, 12),
            }):Play()
            task.wait(0.3)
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
    for tabId, frame in pairs(C.tabFrames) do
        frame.Visible = tabId == id
    end
    for tabId, btn in pairs(C.tabButtons) do
        local active = tabId == id
        btn.TextColor3 = active and C.accent or C.muted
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
        Size = UDim2.fromOffset(900, 600),
        BackgroundColor3 = C.bg,
        BorderSizePixel = 0,
    }, C.root)
    corner(win, 22)
    stroke(win, C.accent, 0.78, 1.5)
    new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(26, 19, 30)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 11, 18)),
        }),
        Rotation = 135,
    }, win)
    C.window = win

    local header = new("Frame", {
        Size = UDim2.new(1, 0, 0, 64),
        BackgroundTransparency = 1,
    }, win)

    local logo = C.makeLogo(header, 36)
    logo.Position = UDim2.new(0, 18, 0, 14)

    local title = C.label(header, "Cocoleaks", 20, C.text, Enum.Font.GothamBlack)
    title.Position = UDim2.new(0, 64, 0, 11)
    title.Size = UDim2.new(0, 240, 0, 24)

    local sub = C.label(header, "aka MymyLeaks · rip & leak check", 11, C.muted)
    sub.Position = UDim2.new(0, 65, 0, 35)
    sub.Size = UDim2.new(0, 300, 0, 16)

    local pill = new("Frame", {
        Position = UDim2.new(1, -166, 0, 20),
        Size = UDim2.fromOffset(86, 24),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0,
    }, header)
    corner(pill, 12)
    stroke(pill, C.accent, 0.6, 1)
    local pillText = C.label(pill, "v" .. C.version, 11, C.accent, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
    pillText.Size = UDim2.fromScale(1, 1)

    local min = C.button(header, "—", { bg = C.panel2, color = C.muted, size = 16, radius = 8, stroke = false })
    min.Size = UDim2.fromOffset(30, 30)
    min.Position = UDim2.new(1, -70, 0, 17)

    local close = C.button(header, "×", { bg = C.panel2, color = C.muted, size = 18, radius = 8, stroke = false })
    close.Size = UDim2.fromOffset(30, 30)
    close.Position = UDim2.new(1, -36, 0, 17)

    local dragging = false
    local dragStart = nil
    local startPos = nil
    header.InputBegan:Connect(function(input)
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
        Position = UDim2.new(0, 0, 0, 64),
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
    }, win)
    new("Frame", {
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = C.panel3,
        BackgroundTransparency = 0.4,
        BorderSizePixel = 0,
    }, tabBar)

    C.tabFrames = {}
    C.tabButtons = {}
    C.tabUnderlines = {}
    C.content = new("Frame", {
        Position = UDim2.new(0, 0, 0, 108),
        Size = UDim2.new(1, 0, 1, -138),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, win)

    local function addTab(id, text, order)
        local btn = C.button(tabBar, text, {
            bg = C.panel,
            transparency = 1,
            color = C.muted,
            size = 13,
            radius = 0,
            stroke = false,
            noHover = true,
        })
        btn.Position = UDim2.new(0, 18 + (order - 1) * 104, 0, 0)
        btn.Size = UDim2.new(0, 96, 1, 0)
        local under = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 1, -3),
            Size = UDim2.fromOffset(30, 3),
            BackgroundColor3 = C.accent,
            BorderSizePixel = 0,
            Visible = false,
        }, btn)
        corner(under, 2)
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
        Position = UDim2.new(0, 0, 1, -30),
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
    }, win)
    C.footerStatus = C.label(footer, "готов", 11, C.muted)
    C.footerStatus.Position = UDim2.new(0, 18, 0, 0)
    C.footerStatus.Size = UDim2.new(1, -280, 1, 0)
    local ver = C.label(footer, "Cocoleaks v" .. C.version .. " · " .. C.channel, 11, C.muted, Enum.Font.Gotham, Enum.TextXAlignment.Right)
    ver.Position = UDim2.new(1, -262, 0, 0)
    ver.Size = UDim2.new(0, 244, 1, 0)

    local uiScale = Instance.new("UIScale")
    uiScale.Parent = win
    local function fit()
        if not uiScale.Parent then
            return
        end
        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        uiScale.Scale = math.clamp(math.min(vp.X / 1000, vp.Y / 700), 0.62, 1)
    end
    fit()
    if workspace.CurrentCamera then
        workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
    end

    close.MouseButton1Click:Connect(function()
        C.destroy()
    end)
    min.MouseButton1Click:Connect(function()
        win.Visible = false
        local restore = C.button(C.root, "C", { bg = C.accent, color = C.bg, size = 18, radius = 14 })
        restore.Size = UDim2.fromOffset(46, 46)
        restore.Position = UDim2.new(0, 18, 0, 18)
        corner(restore, 14)
        restore.MouseButton1Click:Connect(function()
            restore:Destroy()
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
    C.setStatus("готов · v" .. C.version, C.good)

    if genv.CocoleaksCloseLoader then
        pcall(genv.CocoleaksCloseLoader)
    end
    C.toast("Cocoleaks загружен", "v" .. C.version .. " · rip & leak check", C.good)
end

--==== rip.luau ====-
--== Cocoleaks — Rip + Explorer ==--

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
    C.toast("Добавлено в рип", inst.Name, C.good)
end

function C.clearRip()
    C.state.ripSelected = {}
    C.state.ripSelectedOrder = {}
    C.refreshRipSelection()
end

function C.buildRip(parent)
    local pad = new("UIPadding", {
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
    }, parent)

    local left = new("Frame", {
        Size = UDim2.new(1, -352, 1, 0),
        BackgroundTransparency = 1,
    }, parent)

    local title = C.label(left, "Rip", 22, C.text, Enum.Font.GothamBlack)
    title.Size = UDim2.new(1, 0, 0, 26)

    local subtitle = C.label(left, "сохрани место, модель или скрипты в файл для Roblox Studio", 11, C.muted)
    subtitle.Position = UDim2.new(0, 0, 0, 27)
    subtitle.Size = UDim2.new(1, 0, 0, 16)

    local modeFrame = new("Frame", {
        Position = UDim2.new(0, 0, 0, 50),
        Size = UDim2.new(1, 0, 0, 64),
        BackgroundTransparency = 1,
    }, left)

    C.modeCards = {}
    local modes = {
        { id = "place", title = "Всё место", desc = "сервисы + скрипты → .rbxl" },
        { id = "selection", title = "Выбранное", desc = "отмеченное → .rbxm" },
        { id = "scripts", title = "Только скрипты", desc = "код + декомпил → .rbxl" },
    }
    for index, mode in ipairs(modes) do
        local card = C.button(modeFrame, "", {
            bg = C.panel,
            radius = 14,
            stroke = false,
        })
        card.Position = UDim2.new(0, (index - 1) * 172, 0, 0)
        card.Size = UDim2.fromOffset(164, 64)
        local border = stroke(card, C.panel3, 0.3, 1)

        local t = C.label(card, mode.title, 13, C.text, Enum.Font.GothamBold)
        t.Position = UDim2.new(0, 12, 0, 10)
        t.Size = UDim2.new(1, -24, 0, 18)

        local d = C.label(card, mode.desc, 10, C.muted)
        d.Position = UDim2.new(0, 12, 0, 31)
        d.Size = UDim2.new(1, -24, 0, 22)
        d.TextWrapped = true
        d.TextYAlignment = Enum.TextYAlignment.Top

        C.modeCards[mode.id] = { card = card, border = border, title = t, desc = d }
        card.MouseButton1Click:Connect(function()
            C.setRipMode(mode.id)
        end)
    end

    local optLabel = C.label(left, "Опции", 12, C.muted, Enum.Font.GothamBold)
    optLabel.Position = UDim2.new(0, 0, 0, 126)
    optLabel.Size = UDim2.new(1, 0, 0, 18)

    local optFrame = new("Frame", {
        Position = UDim2.new(0, 0, 0, 148),
        Size = UDim2.new(1, 0, 0, 80),
        BackgroundTransparency = 1,
    }, left)
    local colA = new("Frame", { Size = UDim2.new(0, 250, 1, 0), BackgroundTransparency = 1 }, optFrame)
    local colB = new("Frame", { Position = UDim2.new(0, 255, 0, 0), Size = UDim2.new(0, 250, 1, 0), BackgroundTransparency = 1 }, optFrame)
    new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, colA)
    new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, colB)

    C.checkbox(colA, "бинарный, если умеет", C.state.optBinary, function(v)
        C.state.optBinary = v
    end)
    C.checkbox(colA, "декомпилировать", C.state.optDecompile, function(v)
        C.state.optDecompile = v
    end)
    C.checkbox(colA, "safe mode", C.state.optSafeMode, function(v)
        C.state.optSafeMode = v
    end)
    C.checkbox(colB, "игнор дефолтных", C.state.optIgnoreDefaults, function(v)
        C.state.optIgnoreDefaults = v
    end)
    C.checkbox(colB, "readme внутри", C.state.optReadme, function(v)
        C.state.optReadme = v
    end)

    local nameLabel = C.label(left, "Имя файла (расширение подставит saveinstance)", 11, C.muted)
    nameLabel.Position = UDim2.new(0, 0, 0, 234)
    nameLabel.Size = UDim2.new(1, 0, 0, 16)

    C.state.fileName = ""
    local nameBox = C.textBox(left, "авто: " .. C.gameFolder() .. ".rbxl", C.state.fileName)
    nameBox.Position = UDim2.new(0, 0, 0, 252)
    nameBox.Size = UDim2.new(1, 0, 0, 34)
    C.ripNameBox = nameBox
    nameBox.FocusLost:Connect(function()
        C.state.fileName = nameBox.Text
    end)

    C.ripSaveBtn = C.button(left, "Сохранить", {
        bg = C.accent,
        color = C.bg,
        size = 14,
        radius = 12,
    })
    C.ripSaveBtn.Position = UDim2.new(0, 0, 0, 300)
    C.ripSaveBtn.Size = UDim2.new(1, 0, 0, 44)
    C.ripSaveBtn.MouseButton1Click:Connect(function()
        C.saveRip()
    end)

    C.ripPickBtn = C.button(left, "Добавить кликом", {
        bg = C.panel2,
        color = C.text,
        size = 12,
        radius = 10,
    })
    C.ripPickBtn.Position = UDim2.new(0, 0, 0, 352)
    C.ripPickBtn.Size = UDim2.new(0.5, -5, 0, 34)
    C.ripPickBtn.MouseButton1Click:Connect(function()
        C.state.pickMode = not C.state.pickMode
        C.ripPickBtn.Text = C.state.pickMode and "Кликни по объекту в мире" or "Добавить кликом"
        C.ripPickBtn.TextColor3 = C.state.pickMode and C.accent or C.text
        C.setStatus(C.state.pickMode and "выбери объект в мире" or "готов", C.state.pickMode and C.warn or C.good)
    end)

    local clearBtn = C.button(left, "Очистить", {
        bg = C.panel2,
        color = C.muted,
        size = 12,
        radius = 10,
    })
    clearBtn.Position = UDim2.new(0.5, 5, 0, 352)
    clearBtn.Size = UDim2.new(0.5, -5, 0, 34)
    clearBtn.MouseButton1Click:Connect(function()
        C.clearRip()
        C.toast("Рип очищен", "список целей пуст", C.muted)
    end)

    C.ripHint = C.label(left, "", 10.5, C.muted)
    C.ripHint.Position = UDim2.new(0, 0, 0, 394)
    C.ripHint.Size = UDim2.new(1, 0, 0, 32)
    C.ripHint.TextWrapped = true
    C.ripHint.TextYAlignment = Enum.TextYAlignment.Top

    local right = new("Frame", {
        Position = UDim2.new(1, -338, 0, 0),
        Size = UDim2.fromOffset(338, 430),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(right, 14)
    stroke(right, C.panel3, 0.25, 1)

    local rightPad = new("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 10),
    }, right)

    local listTitle = C.label(right, "Что в рипе", 13, C.text, Enum.Font.GothamBold)
    listTitle.Size = UDim2.new(1, 0, 0, 18)
    C.ripCount = C.label(right, "0 объектов", 11, C.muted)
    C.ripCount.Position = UDim2.new(0, 0, 0, 19)
    C.ripCount.Size = UDim2.new(1, 0, 0, 16)

    local list = new("ScrollingFrame", {
        Position = UDim2.new(0, 0, 0, 42),
        Size = UDim2.new(1, 0, 0, 248),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, right)
    C.ripList = list
    local rows = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
    }, list)
    C.ripRows = rows
    new("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, rows)

    local progressLabel = C.label(right, "прогресс", 10, C.muted)
    progressLabel.Position = UDim2.new(0, 0, 0, 300)
    progressLabel.Size = UDim2.new(1, 0, 0, 14)

    local barBg = new("Frame", {
        Position = UDim2.new(0, 0, 0, 316),
        Size = UDim2.new(1, 0, 0, 8),
        BackgroundColor3 = C.panel3,
        BorderSizePixel = 0,
    }, right)
    corner(barBg, 4)
    C.ripBarFill = new("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = C.accent,
        BorderSizePixel = 0,
    }, barBg)
    corner(C.ripBarFill, 4)

    C.ripLog = C.label(right, "Пока пусто. Отметь объекты в Explorer или кликни по миру.", 10.5, C.muted)
    C.ripLog.Position = UDim2.new(0, 0, 0, 336)
    C.ripLog.Size = UDim2.new(1, 0, 0, 76)
    C.ripLog.TextWrapped = true
    C.ripLog.TextYAlignment = Enum.TextYAlignment.Top

    C.setRipMode("place")
    C.refreshRipSelection()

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
        data.border.Color = active and C.accent or C.panel3
        data.border.Transparency = active and 0 or 0.3
        data.title.TextColor3 = active and C.accent or C.text
        data.card.BackgroundColor3 = active and C.panel2 or C.panel
    end
    local hints = {
        place = "Полное место: сервисы, скрипты и ассеты. Файл ляжет в Cocoleaks/Rips/<Игра>/Place.",
        selection = "Только отмеченные объекты. Один объект — своя папка Models/<Объект>.",
        scripts = "Только LuaSourceContainer: Script, LocalScript, ModuleScript. Сохранится в Rips/<Игра>/Scripts.",
    }
    if C.ripHint then
        C.ripHint.Text = hints[id] or ""
    end
    if C.ripNameBox then
        local ext = id == "selection" and ".rbxm" or ".rbxl"
        local base = C.ripNameBox.Text:gsub("%.rbxmx$", ""):gsub("%.rbxm$", ""):gsub("%.rbxlx$", ""):gsub("%.rbxl$", "")
        if #base > 0 then
            C.ripNameBox.Text = base .. ext
            C.state.fileName = C.ripNameBox.Text
        else
            C.ripNameBox.Text = ""
            C.state.fileName = ""
        end
        C.ripNameBox.PlaceholderText = "авто: " .. C.gameFolder() .. ext
    end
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
        C.ripCount.Text = count .. " объект" .. (count == 1 and "" or (count > 1 and "а" or "ов"))
    end

    if count == 0 then
        local empty = C.label(C.ripRows, "Тут пусто.\nExplorer → отметь → «В рип».", 11, C.muted)
        empty.Size = UDim2.new(1, 0, 0, 42)
        empty.TextWrapped = true
        empty.TextYAlignment = Enum.TextYAlignment.Top
        return
    end

    local limit = math.min(count, 120)
    for index = 1, limit do
        local inst = C.state.ripSelectedOrder[index]
        if inst and (inst.Parent ~= nil or inst == game) then
            local row = new("Frame", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = C.panel2,
                BackgroundTransparency = 0.35,
                BorderSizePixel = 0,
                LayoutOrder = index,
            }, C.ripRows)
            corner(row, 8)

            local badge = new("Frame", {
                Position = UDim2.new(0, 6, 0.5, -9),
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = C.accent,
                BackgroundTransparency = 0.15,
                BorderSizePixel = 0,
            }, row)
            corner(badge, 5)
            local badgeText = C.label(badge, inst.ClassName:sub(1, 1), 10, C.bg, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
            badgeText.Size = UDim2.fromScale(1, 1)

            local name = C.label(row, inst.Name, 11, C.text)
            name.Position = UDim2.new(0, 30, 0, 4)
            name.Size = UDim2.new(1, -56, 0, 14)
            name.TextTruncate = Enum.TextTruncate.AtEnd

            local class = C.label(row, inst.ClassName, 9, C.muted)
            class.Position = UDim2.new(0, 30, 0, 18)
            class.Size = UDim2.new(1, -56, 0, 12)
            class.TextTruncate = Enum.TextTruncate.AtEnd

            local remove = C.button(row, "×", {
                bg = C.panel3,
                color = C.muted,
                size = 12,
                radius = 6,
                stroke = false,
            })
            remove.Size = UDim2.fromOffset(20, 20)
            remove.Position = UDim2.new(1, -26, 0.5, -10)
            remove.MouseButton1Click:Connect(function()
                C.state.ripSelected[inst] = nil
                for i, value in ipairs(C.state.ripSelectedOrder) do
                    if value == inst then
                        table.remove(C.state.ripSelectedOrder, i)
                        break
                    end
                end
                C.refreshRipSelection()
            end)
        end
    end

    if count > limit then
        local more = C.label(C.ripRows, "… и ещё " .. (count - limit), 10, C.muted)
        more.Size = UDim2.new(1, 0, 0, 18)
        more.LayoutOrder = limit + 1
    end
end

function C.resolveSavedFile(base, fallback)
    local isfileFn = C.globalFn("isfile")
    if isfileFn then
        local ok, exact = pcall(isfileFn, base)
        if ok and exact then
            return base
        end
        for _, ext in ipairs({ ".rbxl", ".rbxlx", ".rbxm", ".rbxmx" }) do
            local existsOk, exists = pcall(isfileFn, base .. ext)
            if existsOk and exists then
                return base .. ext
            end
        end
    end
    return fallback
end

local function extractResultPath(result)
    if type(result) == "string" and #result > 0 then
        return result
    elseif type(result) == "table" then
        return result.path or result.Path or result.FilePath or result.file or result[1]
    end
    return nil
end

local function resolveOutput(base, ext, result)
    local resultPath = extractResultPath(result)
    if type(resultPath) == "string" and #resultPath > 0 then
        if resultPath:find("%.[%w]+$") then
            return resultPath
        end
        return C.resolveSavedFile(resultPath, base .. ext)
    end
    return C.resolveSavedFile(base, base .. ext)
end

-- Some saveinstance wrappers report success but ignore FilePath. Only trust
-- isfile when the executor actually provides it.
local function outputMissing(path)
    local probe = C.globalFn("isfile")
    if not probe then
        return false
    end
    local ok, exists = pcall(probe, path)
    return ok and exists ~= true
end

local function ussiSourceOK(source)
    if type(source) ~= "string" or #source < 500 then
        return false
    end
    if #source > 20000 and string.find(source, "SaveInstanceOptions", 1, true) then
        return true
    end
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
        error("USSI не скачался. Нет интернета к Codeberg/GitHub.")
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

function C.saveRip()
    if C.state.ripBusy then
        C.toast("Подожди", "сейв уже идёт", C.warn)
        return
    end

    local mode = C.state.ripMode
    local list = C.state.ripSelectedOrder
    if mode == "selection" and #list == 0 then
        C.toast("Нечего сохранять", "отметь объекты в Explorer", C.warn)
        return
    end

    local saveFn = C.globalFn("saveinstance")
    local usingUSSI = false
    if not saveFn then
        local ok, ussi = pcall(C.loadUSSI)
        if ok then
            saveFn = ussi
            usingUSSI = true
        else
            C.toast("saveinstance не найден", "нет native saveinstance и USSI", C.bad)
            C.ripLog.Text = "saveinstance не найден.\nПроверь интернет или запусти Dex++ / USSI."
            return
        end
    end

    local gameName = C.gameFolder()
    local custom = C.ripNameBox and C.ripNameBox.Text or ""
    custom = tostring(custom):match("^%s*(.-)%s*$") or ""
    custom = custom:gsub("%.rbxlx?$", ""):gsub("%.rbxmx?$", "")
    custom = custom:gsub('[<>:"/\\|?*]', "_")

    local folder
    local name
    local ext
    if mode == "place" then
        folder = C.categoryFolder("Place")
        name = #custom > 0 and C.safeName(custom, gameName, 64) or gameName
        ext = C.state.optBinary and ".rbxl" or ".rbxlx"
    elseif mode == "scripts" then
        folder = C.categoryFolder("Scripts")
        name = #custom > 0 and C.safeName(custom, gameName .. "_Scripts", 64) or (gameName .. "_Scripts")
        ext = C.state.optBinary and ".rbxl" or ".rbxlx"
    else
        local first = list[1]
        local target = first and C.safeName(first.Name, first.ClassName or "Object", 48) or "Selection"
        if #list == 1 then
            folder = C.categoryFolder("Models/" .. target)
            name = #custom > 0 and C.safeName(custom, target, 64) or target
        else
            folder = C.categoryFolder("Models")
            local auto = target .. "_and_" .. tostring(#list - 1)
            name = #custom > 0 and C.safeName(custom, auto, 64) or auto
        end
        ext = C.state.optBinary and ".rbxm" or ".rbxmx"
    end

    local base = C.uniqueBase(folder, name, { ext, ".rbxl", ".rbxlx", ".rbxm", ".rbxmx" })
    local fileName = base .. ext

    C.state.ripBusy = true
    C.state.saveToken = (C.state.saveToken or 0) + 1
    local token = C.state.saveToken

    C.ripSaveBtn.Text = "Сохраняю..."
    C.ripSaveBtn.BackgroundColor3 = C.panel3
    C.ripSaveBtn.TextColor3 = C.muted
    C.ripBarFill.Size = UDim2.fromScale(0, 1)
    C.ripLog.Text = "saveinstance работает…\nпрофиль: " .. tostring(C.profile.name)
        .. (C.profile.lowEnd and " · mobile" or " · full")
        .. "\nНе закрывай игру и не трогай окно."
    C.setStatus("сохраняю " .. fileName, C.warn)

    task.spawn(function()
        local p = 0
        while C.state.ripBusy and C.state.saveToken == token do
            p = (p + 0.012) % 1
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(p, 1)
            end
            task.wait(0.08)
        end
    end)

    local function buildOptions(path)
        local opts = {
            FilePath = path,
            Binary = C.state.optBinary,
            Decompile = C.state.optDecompile,
            SafeMode = C.state.optSafeMode,
            KillAllScripts = C.state.optSafeMode,
            IgnoreDefaultProperties = C.state.optIgnoreDefaults,
            ReadMe = C.state.optReadme,
            ShowStatus = false,
            AvoidFileOverwrite = false,
            CompressionMode = C.state.optBinary and "zstd" or false,
            CompressionLevel = C.profile.compression,
            SharedBinaryStrings = true,
            RecoverScriptsFromAssets = true,
            RemovePackageLinks = true,
            RepairCameraType = true,
            AlternativeWritefile = true,
            MaxDepth = 1000,
            IgnoreNotArchivable = true,
            IgnoreDefaultPlayerScripts = true,
            IgnoreSpecialProperties = false,
            AntiIdle = true,
        }
        if mode == "place" then
            opts.mode = "full"
        elseif mode == "scripts" then
            opts.mode = "scripts"
            opts.Decompile = true
        else
            opts.mode = "custom"
            opts.ExtraInstances = list
            opts.IsModel = true
        end
        return opts
    end

    task.spawn(function()
        local opts = buildOptions(base)
        local ok, result = pcall(saveFn, opts)
        local path = ok and resolveOutput(base, ext, result) or nil
        local missing = ok and path ~= nil and outputMissing(path)

        if (not ok or missing) and not usingUSSI then
            C.ripLog.Text = missing
                and "Файл не появился.\nПробую USSI fallback…"
                or "native saveinstance упал.\nПробую USSI fallback…"
            local ussiOk, ussi = pcall(C.loadUSSI)
            if ussiOk then
                usingUSSI = true
                saveFn = ussi
                base = C.uniqueBase(folder, name .. "_ussi", { ext, ".rbxl", ".rbxlx", ".rbxm", ".rbxmx" })
                fileName = base .. ext
                opts = buildOptions(base)
                ok, result = pcall(saveFn, opts)
                path = ok and resolveOutput(base, ext, result) or nil
                missing = ok and path ~= nil and outputMissing(path)
            end
        end

        C.state.ripBusy = false
        if C.ripSaveBtn then
            C.ripSaveBtn.Text = "Сохранить"
            C.ripSaveBtn.BackgroundColor3 = C.accent
            C.ripSaveBtn.TextColor3 = C.bg
        end

        if ok and path and not missing then
            if C.ripBarFill then
                C.ripBarFill.Size = UDim2.fromScale(1, 1)
            end
            local extFound = string.match(path, "%.([%w]+)$")
            local isBinary = extFound == "rbxl" or extFound == "rbxm"
            local formatNote = ""
            if extFound then
                formatNote = isBinary and "\nформат: binary" or "\nформат: XML"
                if C.state.optBinary and not isBinary then
                    formatNote = formatNote .. " (движок не умеет binary)"
                end
            end
            local size = C.fileSize(path)
            if size then
                formatNote = formatNote .. " · " .. C.formatBytes(size)
            end
            C.ripLog.Text = "Готово." .. formatNote .. "\n" .. path
            C.setStatus("сохранено: " .. path, C.good)
            C.toast("Сохранено", path, C.good)
        else
            local reason = (not ok) and tostring(result) or ("файл не появился: " .. tostring(path))
            C.ripLog.Text = "Ошибка saveinstance:\n" .. reason
            C.setStatus("ошибка сейва", C.bad)
            C.toast("Не вышло", reason, C.bad)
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
        C.explorerCount.Text = count .. " отмечено"
        C.explorerCount.TextColor3 = count > 0 and C.accent or C.muted
    end
end

function C.buildExplorer(parent)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
    }, parent)

    local toolbar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
    }, parent)

    local search = C.textBox(toolbar, "поиск по имени или классу…", "")
    search.Position = UDim2.fromOffset(0, 0)
    search.Size = UDim2.fromOffset(300, 32)
    C.explorerSearchBox = search

    local findBtn = C.button(toolbar, "Найти", { bg = C.panel2, size = 12, radius = 9 })
    findBtn.Position = UDim2.fromOffset(308, 0)
    findBtn.Size = UDim2.fromOffset(64, 32)
    findBtn.MouseButton1Click:Connect(function()
        C.state.explorerSearch = search.Text:lower()
        C.renderExplorer()
    end)

    local resetBtn = C.button(toolbar, "Сброс", { bg = C.panel2, color = C.muted, size = 12, radius = 9 })
    resetBtn.Position = UDim2.fromOffset(378, 0)
    resetBtn.Size = UDim2.fromOffset(64, 32)
    resetBtn.MouseButton1Click:Connect(function()
        search.Text = ""
        C.state.explorerSearch = ""
        C.renderExplorer()
    end)

    local addBtn = C.button(toolbar, "Отмеченные →", { bg = C.panel2, color = C.accent, size = 12, radius = 9 })
    addBtn.Position = UDim2.fromOffset(448, 0)
    addBtn.Size = UDim2.fromOffset(126, 32)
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
        C.toast("В рип", added .. " объектов", added > 0 and C.good or C.muted)
    end)

    C.explorerCount = C.label(toolbar, "0 отмечено", 11, C.muted, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    C.explorerCount.Position = UDim2.new(1, -180, 0, 0)
    C.explorerCount.Size = UDim2.fromOffset(180, 32)

    local treeWrap = new("Frame", {
        Position = UDim2.fromOffset(0, 44),
        Size = UDim2.new(1, -352, 1, -44),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(treeWrap, 12)
    stroke(treeWrap, C.panel3, 0.25, 1)

    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.new(1, -12, 1, -12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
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
        Padding = UDim.new(0, 1),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.explorerRows)

    local details = new("Frame", {
        Position = UDim2.new(1, -338, 0, 44),
        Size = UDim2.fromOffset(338, 386),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(details, 12)
    stroke(details, C.panel3, 0.25, 1)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 10),
    }, details)

    local dTitle = C.label(details, "Детали", 12, C.muted, Enum.Font.GothamBold)
    dTitle.Size = UDim2.new(1, 0, 0, 16)

    C.detailName = C.label(details, "Выбери объект", 15, C.text, Enum.Font.GothamBold)
    C.detailName.Position = UDim2.new(0, 0, 0, 24)
    C.detailName.Size = UDim2.new(1, 0, 0, 22)
    C.detailName.TextTruncate = Enum.TextTruncate.AtEnd

    C.detailClass = C.label(details, "", 11, C.accent)
    C.detailClass.Position = UDim2.new(0, 0, 0, 48)
    C.detailClass.Size = UDim2.new(1, 0, 0, 16)

    C.detailPath = C.label(details, "", 10, C.muted)
    C.detailPath.Position = UDim2.new(0, 0, 0, 70)
    C.detailPath.Size = UDim2.new(1, 0, 0, 46)
    C.detailPath.TextWrapped = true
    C.detailPath.TextYAlignment = Enum.TextYAlignment.Top
    C.detailPath.TextTruncate = Enum.TextTruncate.AtEnd

    C.detailMeta = C.label(details, "", 10.5, C.muted)
    C.detailMeta.Position = UDim2.new(0, 0, 0, 122)
    C.detailMeta.Size = UDim2.new(1, 0, 0, 46)
    C.detailMeta.TextWrapped = true
    C.detailMeta.TextYAlignment = Enum.TextYAlignment.Top

    local propsTitle = C.label(details, "Свойства", 10, C.muted, Enum.Font.GothamBold)
    propsTitle.Position = UDim2.new(0, 0, 0, 174)
    propsTitle.Size = UDim2.new(1, 0, 0, 14)

    local propsScroll = new("ScrollingFrame", {
        Position = UDim2.new(0, 0, 0, 190),
        Size = UDim2.new(1, 0, 0, 114),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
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
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.detailPropsRows)

    local addOne = C.button(details, "В рип", { bg = C.accent, color = C.bg, size = 12, radius = 9 })
    addOne.Position = UDim2.new(0, 0, 1, -70)
    addOne.Size = UDim2.new(0.5, -5, 0, 32)
    addOne.MouseButton1Click:Connect(function()
        if C.state.detailsInstance then
            C.addToRip(C.state.detailsInstance)
        end
    end)

    local onlyOne = C.button(details, "Только это", { bg = C.panel2, color = C.text, size = 11, radius = 9 })
    onlyOne.Position = UDim2.new(0.5, 5, 1, -70)
    onlyOne.Size = UDim2.new(0.5, -5, 0, 32)
    onlyOne.MouseButton1Click:Connect(function()
        if C.state.detailsInstance then
            C.clearRip()
            C.addToRip(C.state.detailsInstance)
        end
    end)

    local copyPath = C.button(details, "Копировать путь", { bg = C.panel2, color = C.muted, size = 11, radius = 9 })
    copyPath.Position = UDim2.new(0, 0, 1, -32)
    copyPath.Size = UDim2.new(1, 0, 0, 30)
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
        if C.explorerRowCount >= 600 then
            return
        end
        C.explorerRowCount = C.explorerRowCount + 1
        C.explorerOrder = C.explorerOrder + 1

        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 22),
            BackgroundColor3 = C.panel2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = C.explorerOrder,
        }, C.explorerRows)

        local kids = C.children(inst)
        local hasChildren = #kids > 0
        local expanded = C.state.explorerExpanded[inst] == true
        local checked = C.state.explorerChecked[inst] == true

        local arrow = new("TextButton", {
            Position = UDim2.fromOffset(depth * 12, 0),
            Size = UDim2.fromOffset(16, 22),
            BackgroundTransparency = 1,
            Text = hasChildren and (expanded and "▾" or "▸") or "",
            TextColor3 = C.muted,
            Font = Enum.Font.GothamBold,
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
            Position = UDim2.fromOffset(depth * 12 + 18, 3),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            Text = checked and "☑" or "☐",
            TextColor3 = checked and C.accent or C.muted,
            Font = Enum.Font.GothamBold,
            TextSize = 14,
            AutoButtonColor = false,
        }, row)
        check.MouseButton1Click:Connect(function()
            C.state.explorerChecked[inst] = not checked or nil
            check.Text = C.state.explorerChecked[inst] and "☑" or "☐"
            check.TextColor3 = C.state.explorerChecked[inst] and C.accent or C.muted
            C.updateExplorerCount()
        end)

        local icon = C.label(row, inst.ClassName:sub(1, 1), 10, C.accent, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
        icon.Position = UDim2.fromOffset(depth * 12 + 38, 0)
        icon.Size = UDim2.fromOffset(16, 22)

        local name = C.label(row, inst.Name, 11, C.text)
        name.Position = UDim2.fromOffset(depth * 12 + 56, 0)
        name.Size = UDim2.new(1, -(depth * 12 + 170), 1, 0)
        name.TextTruncate = Enum.TextTruncate.AtEnd

        local class = C.label(row, inst.ClassName, 9.5, C.muted, Enum.Font.Gotham, Enum.TextXAlignment.Right)
        class.Position = UDim2.new(1, -106, 0, 0)
        class.Size = UDim2.fromOffset(100, 22)

        row.MouseEnter:Connect(function()
            row.BackgroundTransparency = 0.88
        end)
        row.MouseLeave:Connect(function()
            row.BackgroundTransparency = 1
        end)
        row.InputBegan:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if input.Target and input.Target:IsA("GuiButton") then
                return
            end
            C.showDetails(inst)
        end)

        if expanded and hasChildren and depth < 8 then
            local limit = math.min(#kids, 80)
            local sorted = sortedChildren(inst)
            for index = 1, limit do
                addRow(sorted[index], depth + 1)
            end
            if #sorted > limit then
                C.explorerRowCount = C.explorerRowCount + 1
                C.explorerOrder = C.explorerOrder + 1
                local more = C.label(C.explorerRows, "… ещё " .. (#sorted - limit), 9.5, C.muted)
                more.Size = UDim2.new(1, 0, 0, 18)
                more.LayoutOrder = C.explorerOrder
            end
        end
    end

    if #query > 0 then
        local found = 0
        C.walk(game, {
            limit = C.profile.scanLimit,
            visit = function(inst)
                if found >= 200 then
                    return true
                end
                local haystack = (inst.Name .. " " .. inst.ClassName):lower()
                if string.find(haystack, query, 1, true) then
                    addRow(inst, 0)
                    found = found + 1
                end
            end,
        })
        if found == 0 then
            local empty = C.label(C.explorerRows, "Ничего не найдено.", 11, C.muted)
            empty.Size = UDim2.new(1, 0, 0, 24)
        end
    else
        local services = sortedChildren(game)
        for _, service in ipairs(services) do
            addRow(service, 0)
        end
    end

    C.explorerRows.Size = UDim2.new(1, 0, 0, math.max(1, C.explorerRowCount * 23))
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
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        LayoutOrder = order,
    }, parent)
    local k = C.label(row, key, 9.5, accent and C.accent2 or C.muted)
    k.Position = UDim2.new(0, 0, 0, 0)
    k.Size = UDim2.fromOffset(104, 16)
    k.TextTruncate = Enum.TextTruncate.AtEnd
    local v = C.label(row, value, 9.5, C.text)
    v.Position = UDim2.new(0, 108, 0, 0)
    v.Size = UDim2.new(1, -108, 0, 16)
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
        local lines = { kids .. " детей" }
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
            C.walk(game, {
                limit = C.profile.scanLimit,
                visit = function(inst)
                    if #list >= 1200 then
                        return true
                    end
                    add(inst)
                end,
            })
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
        local empty = C.label(C.leakRows, "Пока пусто.\nНажми «Сканировать».", 11, C.muted)
        empty.Size = UDim2.new(1, 0, 0, 46)
        empty.TextWrapped = true
        empty.TextYAlignment = Enum.TextYAlignment.Top
        return
    end

    local limit = math.min(#list, 300)
    for index = 1, limit do
        local script = list[index]
        local row = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundColor3 = C.panel2,
            BackgroundTransparency = 0.45,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = index,
        }, C.leakRows)
        corner(row, 7)

        local name = C.label(row, script.Name, 11, C.text)
        name.Position = UDim2.new(0, 8, 0, 3)
        name.Size = UDim2.new(1, -16, 0, 14)
        name.TextTruncate = Enum.TextTruncate.AtEnd

        local class = C.label(row, script.ClassName, 9, C.muted)
        class.Position = UDim2.new(0, 8, 0, 17)
        class.Size = UDim2.new(1, -16, 0, 12)
        class.TextTruncate = Enum.TextTruncate.AtEnd

        row.MouseButton1Click:Connect(function()
            C.analyzeScript(script)
        end)
        row.MouseEnter:Connect(function()
            row.BackgroundTransparency = 0.25
        end)
        row.MouseLeave:Connect(function()
            row.BackgroundTransparency = 0.45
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
    end
    if C.leakBytecodeValue then
        C.leakBytecodeValue.Text = C.state.currentBytecode and ("да · " .. #C.state.currentBytecode .. " байт") or "нет"
    end
    if C.leakProtValue then
        C.leakProtValue.Text = C.state.currentProtection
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
    C.setStatus("выбран скрипт: " .. script.Name, C.good)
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
    local base = C.safeName(script.Name, script.ClassName or "Script", 64)
    local ext = kind == "source" and ".lua" or ".luac"
    local folder = C.rootFolder() .. "/Leaks/" .. C.gameFolder() .. "/" .. (kind == "source" and "Source" or "Bytecode")
    C.ensurePath(folder)
    local path = C.uniqueBase(folder, base, { ext }) .. ext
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
    local path = folder .. "/url_" .. C.stamp() .. ".lua"
    local data = "-- source: " .. tostring(C.state.urlSource or "?") .. "\n" .. body
    local ok, err = C.writeOut(path, data)
    if ok then
        C.toast("Пейлоад сохранён", path, C.good)
    else
        C.toast("Не вышло", tostring(err), C.bad)
    end
end

function C.buildLeak(parent)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
    }, parent)

    local toolbar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
    }, parent)

    C.leakScanBtn = C.button(toolbar, "Сканировать", { bg = C.panel2, color = C.text, size = 12, radius = 9 })
    C.leakScanBtn.Position = UDim2.fromOffset(0, 0)
    C.leakScanBtn.Size = UDim2.fromOffset(116, 32)
    C.leakScanBtn.MouseButton1Click:Connect(function()
        C.scanScripts()
    end)

    local reportBtn = C.button(toolbar, "Копировать отчёт", { bg = C.panel2, color = C.muted, size = 11, radius = 9 })
    reportBtn.Position = UDim2.fromOffset(124, 0)
    reportBtn.Size = UDim2.fromOffset(130, 32)
    reportBtn.MouseButton1Click:Connect(function()
        C.copyLeakReport()
    end)

    C.leakCount = C.label(toolbar, "0 скриптов", 11, C.muted, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
    C.leakCount.Position = UDim2.new(1, -200, 0, 0)
    C.leakCount.Size = UDim2.fromOffset(200, 32)

    local listWrap = new("Frame", {
        Position = UDim2.fromOffset(0, 44),
        Size = UDim2.new(0, 360, 1, -44),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(listWrap, 12)
    stroke(listWrap, C.panel3, 0.25, 1)

    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.new(1, -12, 1, -12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, listWrap)
    C.leakRows = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
    }, scroll)
    new("UIListLayout", {
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, C.leakRows)

    local details = new("Frame", {
        Position = UDim2.new(1, -484, 0, 44),
        Size = UDim2.fromOffset(484, 386),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(details, 12)
    stroke(details, C.panel3, 0.25, 1)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 10),
    }, details)

    C.leakName = C.label(details, "Выбери скрипт", 15, C.text, Enum.Font.GothamBold)
    C.leakName.Size = UDim2.new(1, 0, 0, 22)
    C.leakName.TextTruncate = Enum.TextTruncate.AtEnd

    C.leakClass = C.label(details, "", 10, C.accent)
    C.leakClass.Position = UDim2.new(0, 0, 0, 22)
    C.leakClass.Size = UDim2.new(1, 0, 0, 14)

    C.leakPath = C.label(details, "", 9.5, C.muted)
    C.leakPath.Position = UDim2.new(0, 0, 0, 38)
    C.leakPath.Size = UDim2.new(1, 0, 0, 28)
    C.leakPath.TextWrapped = true
    C.leakPath.TextYAlignment = Enum.TextYAlignment.Top
    C.leakPath.TextTruncate = Enum.TextTruncate.AtEnd

    local function statusLine(y, key)
        local k = C.label(details, key, 10, C.muted)
        k.Position = UDim2.new(0, 0, 0, y)
        k.Size = UDim2.new(0, 86, 0, 14)
        local v = C.label(details, "—", 10, C.text, Enum.Font.GothamBold)
        v.Position = UDim2.new(0, 90, 0, y)
        v.Size = UDim2.new(1, -90, 0, 14)
        return v
    end
    C.leakSourceValue = statusLine(72, "исходник")
    C.leakBytecodeValue = statusLine(88, "байткод")
    C.leakProtValue = statusLine(104, "защита")

    C.leakVerdictFrame = new("Frame", {
        Position = UDim2.new(0, 0, 0, 126),
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = C.bad,
        BackgroundTransparency = 0.9,
        BorderSizePixel = 0,
    }, details)
    corner(C.leakVerdictFrame, 10)
    C.leakVerdict = C.label(C.leakVerdictFrame, "СОРЯН БРАТАН. Выбери скрипт.", 12, C.bad, Enum.Font.GothamBold)
    C.leakVerdict.Position = UDim2.new(0, 12, 0, 0)
    C.leakVerdict.Size = UDim2.new(1, -24, 1, 0)
    C.leakVerdict.TextWrapped = true

    C.leakUrls = C.label(details, "ссылок нет", 9.5, C.muted)
    C.leakUrls.Position = UDim2.new(0, 0, 0, 192)
    C.leakUrls.Size = UDim2.new(1, 0, 0, 38)
    C.leakUrls.TextWrapped = true
    C.leakUrls.TextYAlignment = Enum.TextYAlignment.Top
    C.leakUrls.TextTruncate = Enum.TextTruncate.AtEnd

    local srcBtn = C.button(details, "Исходник", { bg = C.panel2, color = C.text, size = 11, radius = 9 })
    srcBtn.Position = UDim2.new(0, 0, 0, 232)
    srcBtn.Size = UDim2.new(0.33, -4, 0, 30)
    srcBtn.MouseButton1Click:Connect(function()
        C.saveCurrentLeak("source")
    end)

    local bcBtn = C.button(details, "Байткод", { bg = C.panel2, color = C.text, size = 11, radius = 9 })
    bcBtn.Position = UDim2.new(0.33, 4, 0, 232)
    bcBtn.Size = UDim2.new(0.33, -4, 0, 30)
    bcBtn.MouseButton1Click:Connect(function()
        C.saveCurrentLeak("bytecode")
    end)

    local repBtn = C.button(details, "Отчёт", { bg = C.panel2, color = C.muted, size = 11, radius = 9 })
    repBtn.Position = UDim2.new(0.66, 8, 0, 232)
    repBtn.Size = UDim2.new(0.34, -8, 0, 30)
    repBtn.MouseButton1Click:Connect(function()
        C.copyLeakReport()
    end)

    local urlLabel = C.label(details, "Проверить ссылку лоадера", 10, C.muted)
    urlLabel.Position = UDim2.new(0, 0, 0, 274)
    urlLabel.Size = UDim2.new(1, 0, 0, 14)

    C.urlBox = C.textBox(details, "https://raw.githubusercontent.com/…", "")
    C.urlBox.Position = UDim2.new(0, 0, 0, 290)
    C.urlBox.Size = UDim2.new(1, -92, 0, 32)

    local checkBtn = C.button(details, "Чек", { bg = C.accent, color = C.bg, size = 11, radius = 9 })
    checkBtn.Position = UDim2.new(1, -84, 0, 290)
    checkBtn.Size = UDim2.fromOffset(84, 32)
    checkBtn.MouseButton1Click:Connect(function()
        C.checkUrl()
    end)

    local saveBtn = C.button(details, "Скачать", { bg = C.panel2, color = C.muted, size = 10, radius = 8 })
    saveBtn.Position = UDim2.new(0, 0, 0, 328)
    saveBtn.Size = UDim2.fromOffset(80, 26)
    saveBtn.MouseButton1Click:Connect(function()
        C.saveUrlBody()
    end)

    C.urlResult = C.label(details, "вставь ссылку и нажми «Чек»", 9.5, C.muted)
    C.urlResult.Position = UDim2.new(0, 88, 0, 328)
    C.urlResult.Size = UDim2.new(1, -88, 0, 30)
    C.urlResult.TextWrapped = true
    C.urlResult.TextYAlignment = Enum.TextYAlignment.Top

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
        PaddingLeft = UDim.new(0, 22),
        PaddingRight = UDim.new(0, 22),
        PaddingTop = UDim.new(0, 18),
        PaddingBottom = UDim.new(0, 18),
    }, parent)

    local title = C.label(parent, "Cocoleaks", 26, C.text, Enum.Font.GothamBlack)
    title.Size = UDim2.new(1, 0, 0, 32)

    local sub = C.label(parent, "aka MymyLeaks · риппер + честный лик-чекер", 12, C.muted)
    sub.Position = UDim2.new(0, 0, 0, 33)
    sub.Size = UDim2.new(1, 0, 0, 18)

    local versionCard = new("Frame", {
        Position = UDim2.new(0, 0, 0, 62),
        Size = UDim2.new(1, 0, 0, 72),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
    }, parent)
    corner(versionCard, 12)
    stroke(versionCard, C.accent, 0.65, 1)
    local vLabel = C.label(versionCard, "версия " .. C.version .. " · " .. C.channel, 13, C.accent, Enum.Font.GothamBold)
    vLabel.Position = UDim2.new(0, 14, 0, 10)
    vLabel.Size = UDim2.new(1, -28, 0, 18)
    local wLabel = C.label(versionCard, "watermark: " .. C.watermark, 10, C.muted)
    wLabel.Position = UDim2.new(0, 14, 0, 30)
    wLabel.Size = UDim2.new(1, -28, 0, 14)
    C.aboutUpdateLabel = C.label(versionCard, "нажми «Проверить обновления»", 10, C.muted)
    C.aboutUpdateLabel.Position = UDim2.new(0, 14, 0, 46)
    C.aboutUpdateLabel.Size = UDim2.new(1, -28, 0, 16)

    local updateBtn = C.button(parent, "Проверить обновления", { bg = C.panel2, color = C.text, size = 12, radius = 10 })
    updateBtn.Position = UDim2.new(0, 0, 0, 144)
    updateBtn.Size = UDim2.new(0.48, -5, 0, 36)
    updateBtn.MouseButton1Click:Connect(function()
        C.checkUpdates()
    end)

    local githubBtn = C.button(parent, "Скопировать GitHub", { bg = C.panel2, color = C.muted, size = 12, radius = 10 })
    githubBtn.Position = UDim2.new(0.52, 5, 0, 144)
    githubBtn.Size = UDim2.new(0.48, -5, 0, 36)
    githubBtn.MouseButton1Click:Connect(function()
        if C.copy(C.github) then
            C.toast("GitHub скопирован", C.github, C.good)
        end
    end)

    local changelogTitle = C.label(parent, "Что внутри", 12, C.text, Enum.Font.GothamBold)
    changelogTitle.Position = UDim2.new(0, 0, 0, 196)
    changelogTitle.Size = UDim2.new(1, 0, 0, 18)

    local changelog = C.label(parent, table.concat({
        "• Rip: всё место / выбранное / только скрипты, бинарный и XML формат.",
        "• Explorer как в Dex: дерево сервисов, чекбоксы, детали, поиск.",
        "• Leak Check: исходник, байткод, определение Luraph / Moonsec / PSU.",
        "• Проверка URL лоадера и сохранение доступного пейлоада.",
        "• Лоадер с GitHub: версия, sha256, кэш, офлайн-фолбэк.",
        "",
        "Честно: клиентский Luau нельзя защитить на 100%. Лураф и Moonsec",
        "публично не вскрываются — кнопка так и говорит, без фейков.",
    }, "\n"), 10.5, C.muted)
    changelog.Position = UDim2.new(0, 0, 0, 218)
    changelog.Size = UDim2.new(1, 0, 0, 150)
    changelog.TextWrapped = true
    changelog.TextYAlignment = Enum.TextYAlignment.Top

    local footer = C.label(parent, "Mymy (Ongezellig) fan concept · saveinstance by Dex++ / USSI · MIT for loader, proprietary core", 9, C.muted)
    footer.Position = UDim2.new(0, 0, 1, -22)
    footer.Size = UDim2.new(1, 0, 0, 18)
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
