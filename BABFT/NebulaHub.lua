--======================================================================

--  BABFT.lua — NebulaUI v2 + функции для Build A Boat For Treasure

--  Папки в workspace исполнителя: builds/ (.Build), Music/ (MP3)

--======================================================================

--[[

============================================================================

  NebulaUI v2 — строгий минималистичный GUI для Roblox

============================================================================

  Всё в одном файле: копируй целиком в LocalScript

  (StarterPlayer >> StarterPlayerScripts) или выполняй в экзекьюторе.

  Редактируй только блок "ФИЧИ" внизу файла:

    Tabs     — список вкладок (иконка = первая буква названия)

    Features — Tab / Type ("Toggle"|"Slider"|"Button") / Name / Callback

  Управление:

    RightShift или кнопка "-" — свернуть окно в Dynamic Island сверху.

    Клик по острову — развернуть обратно. Окно таскается за заголовок.

============================================================================

]]

local Players          = game:GetService("Players")

local TextService      = game:GetService("TextService")

local TweenService     = game:GetService("TweenService")

local UserInputService = game:GetService("UserInputService")

local RunService       = game:GetService("RunService")

local Lighting         = game:GetService("Lighting")

local LocalPlayer      = Players.LocalPlayer

--==========================================================================

-- Темы: строгая монохромная Dark/Light, один акцент.

-- Переключение: Library.SetTheme("Light") / Window:SetTheme("Light")

--==========================================================================

local Themes = {

    Dark = {

        WindowSize  = UDim2.fromOffset(560, 360),

        Background  = Color3.fromRGB(19, 19, 19),     -- окно

        Panel       = Color3.fromRGB(35, 35, 35),     -- иконки / бейджи

        Card        = Color3.fromRGB(27, 27, 27),     -- карточки фич

        CardHover   = Color3.fromRGB(34, 34, 34),

        Stroke      = Color3.fromRGB(43, 43, 43),     -- рамка окна

        StrokeHover = Color3.fromRGB(74, 74, 74),     -- рамка острова при наведении

        Divider     = Color3.fromRGB(38, 38, 38),

        Text        = Color3.fromRGB(242, 242, 242),

        Muted       = Color3.fromRGB(143, 143, 143),

        TrackOff    = Color3.fromRGB(46, 46, 46),     -- выключенный тумблер

        ButtonHover = Color3.fromRGB(221, 221, 221),

    },

    Light = {

        WindowSize  = UDim2.fromOffset(560, 360),

        Background  = Color3.fromRGB(245, 245, 245),

        Panel       = Color3.fromRGB(232, 232, 232),

        Card        = Color3.fromRGB(255, 255, 255),

        CardHover   = Color3.fromRGB(240, 240, 240),

        Stroke      = Color3.fromRGB(220, 220, 220),

        StrokeHover = Color3.fromRGB(191, 191, 191),

        Divider     = Color3.fromRGB(228, 228, 228),

        Text        = Color3.fromRGB(23, 23, 23),

        Muted       = Color3.fromRGB(122, 122, 122),

        TrackOff    = Color3.fromRGB(216, 216, 216),

        ButtonHover = Color3.fromRGB(51, 51, 51),

    },

}

local currentThemeName = "Dark"

local Theme = Themes.Dark

local Library -- forward-объявление, заполняется ниже

local allWindows = {} -- все живые окна (перекраска по SetTheme)

local function colorKey(c) -- ключ "r,g,b" для сравнения Color3 по значению

    return math.floor(c.R * 255 + 0.5) .. "," .. math.floor(c.G * 255 + 0.5) .. "," .. math.floor(c.B * 255 + 0.5)

end

-- Перекраска уже построенного GUI: цвета старой палитры -> цвета новой.

-- Значения Dark и Light не пересекаются, поэтому точный матч по RGB надёжен

-- (состояние вкладок/тумблеров перекрашивается правильно само собой).

local function applyTheme(name)

    local target = Themes[name]

    if not target then return false end

    local source = Themes[currentThemeName]

    currentThemeName = name

    Theme = target

    if Library then Library.Theme = Theme end

    local map = {}

    for key, col in pairs(source) do

        if typeof(col) == "Color3" and typeof(target[key]) == "Color3" then

            map[colorKey(col)] = target[key]

        end

    end

    local function mapped(c)

        if c == nil then return c end

        return map[colorKey(c)] or c

    end

    for _, w in ipairs(allWindows) do

        if w.Gui and w.Gui.Parent then

            for _, d in ipairs(w.Gui:GetDescendants()) do

                if d:IsA("UIStroke") then

                    d.Color = mapped(d.Color)

                elseif d:IsA("GuiObject") then

                    d.BackgroundColor3 = mapped(d.BackgroundColor3)

                    if d:IsA("TextLabel") or d:IsA("TextButton") then

                        d.TextColor3 = mapped(d.TextColor3)

                    end

                    if d:IsA("ScrollingFrame") then

                        d.ScrollBarImageColor3 = mapped(d.ScrollBarImageColor3)

                    end

                end

            end

        end

    end

    return true

end

local function tw(obj, dur, props) -- плавный твин Quint Out

    local t = TweenService:Create(obj,

        TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)

    t:Play()

    return t

end

local function twSpring(obj, dur, props) -- лёгкий «пружинный» твин Back Out (появления)

    local t = TweenService:Create(obj,

        TweenInfo.new(dur or 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 1.4), props)

    t:Play()

    return t

end

--==========================================================================

-- Мелкие помощники

--==========================================================================

local function corner(parent, r)

    local c = Instance.new("UICorner")

    c.CornerRadius = UDim.new(0, r or 10)

    c.Parent = parent

    return c

end

local function stroke(parent, color, transp)

    local s = Instance.new("UIStroke")

    s.Color = color or Theme.Stroke

    s.Thickness = 1

    s.Transparency = transp or 0

    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

    s.Parent = parent

    return s

end

local function padding(parent, t, b, l, r)

    local p = Instance.new("UIPadding")

    p.PaddingTop, p.PaddingBottom = UDim.new(0, t or 0), UDim.new(0, b or 0)

    p.PaddingLeft, p.PaddingRight = UDim.new(0, l or 0), UDim.new(0, r or 0)

    p.Parent = parent

    return p

end

local function label(parent, props)

    local l = Instance.new("TextLabel")

    l.BackgroundTransparency = 1

    l.BorderSizePixel = 0

    l.Text = props.Text or ""

    l.Font = props.Font or Enum.Font.Gotham

    l.TextSize = props.TextSize or 14

    l.TextColor3 = props.Color or Theme.Text

    l.TextXAlignment = props.AlignX or Enum.TextXAlignment.Left

    l.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center

    l.TextTruncate = props.Truncate or Enum.TextTruncate.None

    if props.Size then l.Size = props.Size end

    if props.Position then l.Position = props.Position end

    if props.AnchorPoint then l.AnchorPoint = props.AnchorPoint end

    l.Parent = parent

    return l

end

local function nameSafe(v) -- "" / nil -> "?"

    if v == nil or v == "" then return "?" end

    return tostring(v)

end

local function firstLetter(text) -- первая буква, корректно для кириллицы (utf8)

    text = nameSafe(text)

    local nxt = utf8.offset(text, 2)

    if nxt then return string.upper(string.sub(text, 1, nxt - 1)) end

    return string.upper(string.sub(text, 1, 1))

end

local function decimalsOf(step)

    local dot = string.find(tostring(step), ".", 1, true)

    if not dot then return 0 end

    local frac = string.gsub(string.sub(tostring(step), dot + 1), "[^0-9].*$", "")

    return math.min(#frac, 3)

end

local function guiParent()

    if typeof(gethui) == "function" then -- экзекьютер: прячем от PlayerGui

        local ok, hui = pcall(gethui)

        if ok and hui then return hui end

    end

    return LocalPlayer:WaitForChild("PlayerGui")

end

--==========================================================================

-- Окно

--==========================================================================

local function CreateWindow(options)

    if type(options) == "string" then options = { Title = options } end

    options = options or {}

    local titleText = options.Title or "Nebula"

    local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift

    local openSize  = options.Size or Theme.WindowSize

    local gui = Instance.new("ScreenGui")

    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "NebulaUI", false, true

    gui.DisplayOrder = 999

    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    -- Рамка окна. В свёрнутом виде её же размер/позицию анимируем в остров.

    local border = Instance.new("Frame")

    border.Name = "Border"

    border.AnchorPoint = Vector2.new(0.5, 0.5)

    border.Position = UDim2.new(0.5, 0, 0.5, 0)

    border.Size = openSize

    border.BackgroundColor3 = Theme.Background

    border.BorderSizePixel = 0

    local borderCorner = corner(border, 16)

    local borderStroke = stroke(border, Theme.Stroke)

    border.Parent = gui

    -- Авто-масштаб под маленькие экраны

    local baseScale = 1

    pcall(function()

        local vp = workspace.CurrentCamera.ViewportSize

        baseScale = math.min(1, vp.X / (openSize.X.Offset + 32), vp.Y / (openSize.Y.Offset + 32))

    end)

    local uiScale = Instance.new("UIScale")

    uiScale.Scale = baseScale

    uiScale.Parent = border

    ----------------------------------------------------------------------

    -- Главное содержимое (CanvasGroup — общий GroupTransparency для анимаций)

    ----------------------------------------------------------------------

    local main = Instance.new("CanvasGroup")

    main.Name = "Main"

    main.Size = UDim2.new(1, 0, 1, 0)

    main.BackgroundColor3 = Theme.Background

    main.BorderSizePixel = 0

    corner(main, 16)

    main.Parent = border

    padding(main, 12, 12, 12, 12)

    -- Сайдбар: заголовок + вкладки

    local sidebar = Instance.new("Frame")

    sidebar.Name = "Sidebar"

    sidebar.Size = UDim2.new(0, 146, 1, 0)

    sidebar.BackgroundTransparency, sidebar.BorderSizePixel = 1, 0

    sidebar.Parent = main

    local sidebarTop = Instance.new("Frame")

    sidebarTop.Name = "SidebarTop"

    sidebarTop.Size = UDim2.new(1, 0, 0, 30)

    sidebarTop.BackgroundTransparency, sidebarTop.BorderSizePixel = 1, 0

    sidebarTop.Parent = sidebar

    local titleLabel = label(sidebarTop, {

        Text = titleText, Font = Enum.Font.GothamBold, TextSize = 17,

        Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 2, 0, 0),

    })

    local tabList = Instance.new("ScrollingFrame")

    tabList.Name = "TabList"

    tabList.Position = UDim2.new(0, 0, 0, 38)

    tabList.Size = UDim2.new(1, 0, 1, -56)

    tabList.BackgroundTransparency, tabList.BorderSizePixel = 1, 0

    tabList.ScrollBarThickness = 3

    tabList.ScrollBarImageColor3 = Theme.Panel

    tabList.AutomaticCanvasSize = Enum.AutomaticSize.Y

    tabList.CanvasSize = UDim2.new(0, 0, 0, 0)

    tabList.Parent = sidebar

    local tabLayout = Instance.new("UIListLayout")

    tabLayout.FillDirection, tabLayout.SortOrder = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder

    tabLayout.Padding = UDim.new(0, 6)

    tabLayout.Parent = tabList

    label(sidebar, {

        Text = "RightShift — свернуть", TextSize = 11, Color = Theme.Muted,

        Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 2, 1, -16),

    })

    -- Контент: заголовок вкладки + страницы

    local content = Instance.new("Frame")

    content.Position = UDim2.new(0, 160, 0, 0)

    content.Size = UDim2.new(1, -160, 1, 0)

    content.BackgroundTransparency, content.BorderSizePixel = 1, 0

    content.Parent = main

    local contentHeader = Instance.new("Frame")

    contentHeader.Name = "ContentHeader"

    contentHeader.Size = UDim2.new(1, 0, 0, 38)

    contentHeader.BackgroundTransparency, contentHeader.BorderSizePixel = 1, 0

    contentHeader.Parent = content

    local headerTitle = label(contentHeader, {

        Text = titleText, Font = Enum.Font.GothamBold, TextSize = 18,

        Size = UDim2.new(1, -36, 0, 22), Position = UDim2.new(0, 0, 0, 0),

    })

    local headerDesc = label(contentHeader, {

        Text = "Добавь вкладки через CreateTab", TextSize = 11, Color = Theme.Muted,

        Size = UDim2.new(1, -36, 0, 14), Position = UDim2.new(0, 0, 0, 23),

    })

    local minimizeBtn = Instance.new("TextButton")

    minimizeBtn.Name = "Minimize"

    minimizeBtn.AnchorPoint = Vector2.new(1, 0)

    minimizeBtn.Position = UDim2.new(1, 0, 0, 2)

    minimizeBtn.Size = UDim2.new(0, 28, 0, 28)

    minimizeBtn.BackgroundColor3 = Theme.Panel

    minimizeBtn.BorderSizePixel = 0

    minimizeBtn.AutoButtonColor = false

    minimizeBtn.Text, minimizeBtn.Font, minimizeBtn.TextSize = "-", Enum.Font.GothamBold, 16

    minimizeBtn.TextColor3 = Theme.Text

    corner(minimizeBtn, 8)

    minimizeBtn.Parent = contentHeader

    local divider = Instance.new("Frame")

    divider.Position = UDim2.new(0, 0, 0, 42)

    divider.Size = UDim2.new(1, 0, 0, 1)

    divider.BackgroundColor3 = Theme.Divider

    divider.BorderSizePixel = 0

    divider.Parent = content

    local pages = Instance.new("Frame")

    pages.Position = UDim2.new(0, 0, 0, 52)

    pages.Size = UDim2.new(1, 0, 1, -52)

    pages.BackgroundTransparency, pages.BorderSizePixel = 1, 0

    pages.ClipsDescendants = true

    pages.Parent = content

    ----------------------------------------------------------------------

    -- Dynamic Island: содержимое свёрнутого окна (точка + название)

    ----------------------------------------------------------------------

    local titleW = TextService:GetTextSize(titleText, 14, Enum.Font.GothamBold,

        Vector2.new(10000, 30)).X

    local rowW = 8 + 8 + titleW -- точка + отступ + текст

    local islandInfoText = ""

    local function islandDims() -- размер острова: 38 без инфы, 54 с инфой (2 строки)

        local w = math.max(140, math.min(340, math.ceil(rowW) + 40))

        if islandInfoText ~= "" then

            local iw = TextService:GetTextSize(islandInfoText, 11, Enum.Font.Gotham,

                Vector2.new(10000, 30)).X

            w = math.max(w, math.min(340, math.ceil(iw) + 40))

        end

        return UDim2.fromOffset(w, islandInfoText ~= "" and 54 or 38)

    end

    local islandSize = islandDims()

    local islandPos  = UDim2.new(0.5, 0, 0, 33) -- по центру сверху (anchor 0.5,0.5)

    local islandUI = Instance.new("Frame")

    islandUI.Name = "Island"

    islandUI.Size = UDim2.new(1, 0, 1, 0)

    islandUI.BackgroundTransparency, islandUI.BorderSizePixel = 1, 0

    islandUI.Visible = false

    islandUI.Parent = border

    local islandButton = Instance.new("TextButton")

    islandButton.Name = "IslandButton"

    islandButton.Size = UDim2.new(1, 0, 1, 0)

    islandButton.BackgroundTransparency = 1

    islandButton.BorderSizePixel = 0

    islandButton.AutoButtonColor = false

    islandButton.Text = ""

    islandButton.Parent = islandUI

    local islandRow = Instance.new("Frame")

    islandRow.AnchorPoint = Vector2.new(0.5, 0.5)

    islandRow.Position = UDim2.new(0.5, 0, 0.5, 0)

    islandRow.Size = UDim2.new(1, -8, 1, 0)

    islandRow.BackgroundTransparency, islandRow.BorderSizePixel = 1, 0

    islandRow.Parent = islandUI

    local islandLayout = Instance.new("UIListLayout")

    islandLayout.FillDirection = Enum.FillDirection.Vertical

    islandLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

    islandLayout.VerticalAlignment = Enum.VerticalAlignment.Center

    islandLayout.Padding = UDim.new(0, 2)

    islandLayout.Parent = islandRow

    local islandTitleRow = Instance.new("Frame")

    islandTitleRow.Name = "TitleRow"

    islandTitleRow.Size = UDim2.new(0, rowW, 0, 18)

    islandTitleRow.BackgroundTransparency, islandTitleRow.BorderSizePixel = 1, 0

    islandTitleRow.Parent = islandRow

    local titleLayout = Instance.new("UIListLayout")

    titleLayout.FillDirection = Enum.FillDirection.Horizontal

    titleLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

    titleLayout.VerticalAlignment = Enum.VerticalAlignment.Center

    titleLayout.Padding = UDim.new(0, 8)

    titleLayout.Parent = islandTitleRow

    local dot = Instance.new("Frame")

    dot.Name = "Dot"

    dot.Size = UDim2.new(0, 8, 0, 8)

    dot.BackgroundColor3 = Theme.Text

    dot.BorderSizePixel = 0

    corner(dot, 4)

    dot.Parent = islandTitleRow

    label(islandTitleRow, {

        Text = titleText, Font = Enum.Font.GothamBold, TextSize = 14,

        Size = UDim2.new(0, titleW, 0, 18),

    })

    local islandInfoLabel = label(islandRow, {

        Text = "", Font = Enum.Font.Gotham, TextSize = 11, Color = Theme.Muted,

        AlignX = Enum.TextXAlignment.Center,

        Size = UDim2.new(0, 100, 0, 14),

    })

    islandInfoLabel.Visible = false

    --======================================================================

    -- Состояния окна: open <-> island, с анимациями и токенами отмены

    --======================================================================

    local Window = { Gui = gui, Title = titleText, Visible = true, Tabs = {}, TabsByName = {} }

    table.insert(allWindows, Window)

    local mode = "open"           -- open | collapsing | island | expanding

    local transition = 0          -- поколение анимации: старые цепочки отменяются

    local openPos = border.Position

    local dotTween = nil

    local function startPulse()

        if dotTween then dotTween:Cancel() end

        dot.BackgroundColor3 = Theme.Text

        dotTween = TweenService:Create(dot,

            TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),

            { BackgroundColor3 = Theme.Muted })

        dotTween:Play()

    end

    local function stopPulse()

        if dotTween then dotTween:Cancel() dotTween = nil end

        dot.BackgroundColor3 = Theme.Text

    end

    function Window:Collapse()

        if mode ~= "open" then return end

        mode, self.Visible = "collapsing", false

        transition = transition + 1

        local token = transition

        task.spawn(function()

            tw(main, 0.16, { GroupTransparency = 1 }).Completed:Wait()

            if token ~= transition then return end

            main.Visible = false

            islandUI.Visible = true

            mode = "island"

            startPulse()

            tw(uiScale, 0.45, { Scale = baseScale })

            tw(borderCorner, 0.45, { CornerRadius = UDim.new(0, 19) })

            tw(border, 0.45, { Size = islandSize, Position = islandPos }).Completed:Wait()

            if token ~= transition then return end

            border.Size, border.Position = islandSize, islandPos

        end)

    end

    function Window:Expand()

        if mode ~= "island" then return end

        mode, self.Visible = "expanding", true

        transition = transition + 1

        local token = transition

        stopPulse()

        islandUI.Visible = false

        task.spawn(function()

            tw(borderCorner, 0.45, { CornerRadius = UDim.new(0, 16) })

            tw(border, 0.45, { Size = openSize, Position = openPos }).Completed:Wait()

            if token ~= transition then return end

            border.Size, border.Position = openSize, openPos

            main.Visible = true

            main.GroupTransparency = 1

            uiScale.Scale = baseScale * 0.97

            mode = "open"

            tw(main, 0.22, { GroupTransparency = 0 })

            tw(uiScale, 0.22, { Scale = baseScale })

        end)

    end

    function Window:ToggleVisible()

        if mode == "open" then self:Collapse()

        elseif mode == "island" then self:Expand() end

    end

    function Window:SetVisible(v) -- совместимость со старым API

        if v then if mode == "island" then self:Expand() end

        else self:Collapse() end

    end

    function Window:IsCollapsed() return mode == "island" or mode == "collapsing" end

    function Window:GetTab(n) return self.TabsByName[n] end

    function Window:SetIslandInfo(text) -- вторая строка острова: фарм/пинг/работа

        islandInfoText = text or ""

        if islandInfoText ~= "" then

            islandInfoLabel.Text = islandInfoText

            local iw = TextService:GetTextSize(islandInfoText, 11, Enum.Font.Gotham,

                Vector2.new(10000, 30)).X

            islandInfoLabel.Size = UDim2.new(0, math.ceil(iw), 0, 14)

            islandInfoLabel.Visible = true

        else

            islandInfoLabel.Visible = false

        end

        islandSize = islandDims()

        if mode == "island" or mode == "collapsing" then

            tw(border, 0.3, { Size = islandSize })

        end

    end

    function Window:GetIslandInfo() return islandInfoText end

    function Window:SetTheme(name)

        local ok = applyTheme(name)

        if ok and mode == "island" then stopPulse() startPulse() end -- пульс точки новыми цветами

        return ok

    end

    function Window:Destroy()

        for i, w in ipairs(allWindows) do

            if w == self then table.remove(allWindows, i) break end

        end

        gui:Destroy()

    end

    local function refreshHeaderDesc(tab)

        if tab.Description and tab.Description ~= "" then

            headerDesc.Text = tab.Description

        else

            headerDesc.Text = "Функций: " .. #tab.Features

        end

    end

    local function SelectTab(tab, animate)

        for _, t in ipairs(Window.Tabs) do

            local active = (t == tab)

            t.IsActive = active

            t.Page.Visible = active

            tw(t.Button, 0.18, { BackgroundTransparency = active and 0 or 1 })

            tw(t.Icon, 0.18, { BackgroundColor3 = active and Theme.Text or Theme.Panel })

            tw(t.IconText, 0.18, { TextColor3 = active and Theme.Background or Theme.Muted })

            tw(t.NameLabel, 0.18, { TextColor3 = active and Theme.Text or Theme.Muted })

        end

        headerTitle.Text = tab.Name

        refreshHeaderDesc(tab)

        if animate then -- лёгкий сдвиг страницы снизу при переключении

            tab.Page.Position = UDim2.new(0, 0, 0, 14)

            tw(tab.Page, 0.3, { Position = UDim2.new(0, 0, 0, 0) })

        else

            tab.Page.Position = UDim2.new(0, 0, 0, 0)

        end

    end

    Window.SelectTab = SelectTab

    --======================================================================

    -- Вкладка

    --======================================================================

    function Window:CreateTab(tabName, tabDescription)

        tabName = nameSafe(tabName)

        local tab = {

            Name = tabName, Description = tabDescription,

            Features = {}, FeaturesByName = {}, IsActive = false, _order = 0,

        }

        local page = Instance.new("ScrollingFrame")

        page.Name = "Page_" .. tabName

        page.Size = UDim2.new(1, 0, 1, 0)

        page.BackgroundTransparency, page.BorderSizePixel = 1, 0

        page.ScrollBarThickness = 3

        page.ScrollBarImageColor3 = Theme.Panel

        page.AutomaticCanvasSize = Enum.AutomaticSize.Y

        page.CanvasSize = UDim2.new(0, 0, 0, 0)

        page.Visible = false

        page.Parent = pages

        padding(page, 2, 8, 2, 4)

        local pageLayout = Instance.new("UIListLayout")

        pageLayout.FillDirection, pageLayout.SortOrder = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder

        pageLayout.Padding = UDim.new(0, 8)

        pageLayout.Parent = page

        tab.Page = page

        local btn = Instance.new("TextButton")

        btn.Name = "Tab_" .. tabName

        btn.Size = UDim2.new(1, -4, 0, 38)

        btn.BackgroundColor3 = Theme.Panel

        btn.BackgroundTransparency = 1

        btn.BorderSizePixel = 0

        btn.AutoButtonColor = false

        btn.Text = ""

        btn.LayoutOrder = #Window.Tabs + 1

        corner(btn, 9)

        btn.Parent = tabList

        local icon = Instance.new("Frame")

        icon.Name = "Icon"

        icon.AnchorPoint = Vector2.new(0, 0.5)

        icon.Position = UDim2.new(0, 7, 0.5, 0)

        icon.Size = UDim2.new(0, 26, 0, 26)

        icon.BackgroundColor3 = Theme.Panel

        icon.BorderSizePixel = 0

        corner(icon, 13)

        icon.Parent = btn

        local iconText = label(icon, {

            Text = firstLetter(tabName), Font = Enum.Font.GothamBold, TextSize = 13,

            Color = Theme.Muted, AlignX = Enum.TextXAlignment.Center,

            Size = UDim2.new(1, 0, 1, 0),

        })

        local nameLbl = label(btn, {

            Text = tabName, Font = Enum.Font.GothamBold, TextSize = 13, Color = Theme.Muted,

            Truncate = Enum.TextTruncate.AtEnd,

            Size = UDim2.new(1, -44, 0, 18), Position = UDim2.new(0, 42, 0.5, 0),

            AnchorPoint = Vector2.new(0, 0.5),

        })

        tab.Button, tab.Icon, tab.IconText, tab.NameLabel = btn, icon, iconText, nameLbl

        btn.MouseButton1Click:Connect(function() SelectTab(tab, true) end)

        btn.MouseEnter:Connect(function()

            if not tab.IsActive then tw(btn, 0.15, { BackgroundTransparency = 0.9 }) end

        end)

        btn.MouseLeave:Connect(function()

            if not tab.IsActive then tw(btn, 0.15, { BackgroundTransparency = 1 }) end

        end)

        local function createCard(height)

            tab._order = tab._order + 1

            local card = Instance.new("Frame")

            card.Size = UDim2.new(1, 0, 0, height)

            card.BackgroundColor3 = Theme.Card

            card.BorderSizePixel = 0

            card.ClipsDescendants = true

            card.LayoutOrder = tab._order

            corner(card, 10)

            stroke(card, Theme.Stroke, 0.55)

            card.Parent = page

            card.MouseEnter:Connect(function() tw(card, 0.15, { BackgroundColor3 = Theme.CardHover }) end)

            card.MouseLeave:Connect(function() tw(card, 0.15, { BackgroundColor3 = Theme.Card }) end)

            return card

        end

        local function register(f)

            table.insert(tab.Features, f)

            if f.Name then tab.FeaturesByName[f.Name] = f end

            if tab.Page.Visible then refreshHeaderDesc(tab) end

            return f

        end

        function tab:GetFeature(n) return self.FeaturesByName[n] end

        --[[ ТУМБЛЕР: Tab:AddToggle({Name, Default, Description, Callback=function(state)}) ]]

        function tab:AddToggle(o)

            o = o or {}

            local state = o.Default and true or false

            local desc = (o.Description ~= nil and o.Description ~= "")

            local card = createCard(desc and 58 or 48)

            label(card, {

                Text = o.Name or "Toggle", Font = Enum.Font.GothamBold, TextSize = 14,

                Truncate = Enum.TextTruncate.AtEnd,

                Size = UDim2.new(1, -84, 0, 18),

                Position = desc and UDim2.new(0, 13, 0, 9) or UDim2.new(0, 13, 0.5, 0),

                AnchorPoint = desc and Vector2.new(0, 0) or Vector2.new(0, 0.5),

            })

            if desc then

                label(card, {

                    Text = o.Description, TextSize = 11, Color = Theme.Muted,

                    Truncate = Enum.TextTruncate.AtEnd,

                    Size = UDim2.new(1, -84, 0, 14), Position = UDim2.new(0, 13, 0, 29),

                })

            end

            local track = Instance.new("TextButton")

            track.Name = "Track"

            track.AnchorPoint = Vector2.new(1, 0.5)

            track.Position = UDim2.new(1, -13, 0.5, 0)

            track.Size = UDim2.new(0, 42, 0, 22)

            track.BackgroundColor3 = Theme.TrackOff

            track.BorderSizePixel = 0

            track.AutoButtonColor = false

            track.Text = ""

            corner(track, 11)

            track.Parent = card

            local knob = Instance.new("Frame")

            knob.Name = "Knob"

            knob.AnchorPoint = Vector2.new(0, 0.5)

            knob.Size = UDim2.new(0, 16, 0, 16)

            knob.BackgroundColor3 = Theme.Text

            knob.BorderSizePixel = 0

            knob.Active = false

            corner(knob, 8)

            knob.Parent = track

            local feature = { Name = o.Name or "Toggle", Type = "Toggle" }

            local function refresh(animate)

                local x = state and 23 or 3

                local tc = state and Theme.Text or Theme.TrackOff

                local kc = state and Theme.Background or Theme.Text

                if animate then

                    tw(track, 0.22, { BackgroundColor3 = tc })

                    tw(knob, 0.22, { Position = UDim2.new(0, x, 0.5, 0), BackgroundColor3 = kc })

                else

                    track.BackgroundColor3, knob.BackgroundColor3 = tc, kc

                    knob.Position = UDim2.new(0, x, 0.5, 0)

                end

            end

            local function setValue(v, fire)

                state = v and true or false

                refresh(true)

                if fire ~= false and o.Callback then o.Callback(state) end

            end

            function feature:GetValue() return state end

            function feature:SetValue(v, fire) setValue(v, fire) end

            track.MouseButton1Click:Connect(function() setValue(not state, true) end)

            refresh(false)

            return register(feature)

        end

        --[[ ПОЛЗУНОК: Tab:AddSlider({Name, Min, Max, Default, Increment, Callback=function(v)}) ]]

        function tab:AddSlider(o)

            o = o or {}

            local desc = (o.Description ~= nil and o.Description ~= "")

            local minV, maxV = o.Min or 0, o.Max or 100

            if maxV < minV then minV, maxV = maxV, minV end

            if maxV == minV then maxV = minV + 1 end

            local inc = o.Increment

            if not inc or inc <= 0 then inc = (maxV - minV) <= 1 and 0.01 or 1 end

            local dec = decimalsOf(inc)

            local function snap(raw)

                local s = math.floor(raw / inc + 0.5) * inc

                s = math.max(minV, math.min(maxV, s))

                return tonumber(string.format("%." .. dec .. "f", s)) or s

            end

            local value = snap(o.Default or minV)

            local card = createCard(desc and 74 or 62)

            label(card, {

                Text = o.Name or "Slider", Font = Enum.Font.GothamBold, TextSize = 14,

                Truncate = Enum.TextTruncate.AtEnd,

                Size = UDim2.new(1, -88, 0, 18), Position = UDim2.new(0, 13, 0, 9),

            })

            if desc then

                label(card, {

                    Text = o.Description, TextSize = 11, Color = Theme.Muted,

                    Truncate = Enum.TextTruncate.AtEnd,

                    Size = UDim2.new(1, -26, 0, 14), Position = UDim2.new(0, 13, 0, 28),

                })

            end

            local badge = Instance.new("Frame")

            badge.AnchorPoint = Vector2.new(1, 0)

            badge.Position = UDim2.new(1, -11, 0, 9)

            badge.Size = UDim2.new(0, 52, 0, 20)

            badge.BackgroundColor3 = Theme.Panel

            badge.BorderSizePixel = 0

            corner(badge, 6)

            badge.Parent = card

            local valueLabel = label(badge, {

                Text = string.format("%." .. dec .. "f", value),

                Font = Enum.Font.GothamBold, TextSize = 12,

                AlignX = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0),

            })

            local area = Instance.new("TextButton")

            area.Name = "SliderArea"

            area.AnchorPoint = Vector2.new(0, 1)

            area.Position = UDim2.new(0, 13, 1, -8)

            area.Size = UDim2.new(1, -26, 0, 24)

            area.BackgroundTransparency = 1

            area.BorderSizePixel = 0

            area.AutoButtonColor = false

            area.Text = ""

            area.Parent = card

            local vtrack = Instance.new("Frame")

            vtrack.AnchorPoint = Vector2.new(0.5, 0.5)

            vtrack.Position = UDim2.new(0.5, 0, 0.5, 0)

            vtrack.Size = UDim2.new(1, 0, 0, 6)

            vtrack.BackgroundColor3 = Theme.TrackOff

            vtrack.BorderSizePixel = 0

            corner(vtrack, 3)

            vtrack.Parent = area

            local fill = Instance.new("Frame")

            fill.Name = "Fill"

            fill.Size = UDim2.new(0, 0, 1, 0)

            fill.BackgroundColor3 = Theme.Text

            fill.BorderSizePixel = 0

            corner(fill, 3)

            fill.Parent = vtrack

            local knob = Instance.new("Frame")

            knob.Name = "Knob"

            knob.AnchorPoint = Vector2.new(0.5, 0.5)

            knob.Position = UDim2.new(0, 0, 0.5, 0)

            knob.Size = UDim2.new(0, 14, 0, 14)

            knob.BackgroundColor3 = Theme.Text

            knob.BorderSizePixel = 0

            corner(knob, 7)

            stroke(knob, Theme.Background, 0.35)

            knob.Parent = vtrack

            local knobScale = Instance.new("UIScale")

            knobScale.Parent = knob

            local feature = { Name = o.Name or "Slider", Type = "Slider" }

            local function refresh()

                local a = (value - minV) / (maxV - minV)

                fill.Size = UDim2.new(a, 0, 1, 0)

                knob.Position = UDim2.new(a, 0, 0.5, 0)

                valueLabel.Text = string.format("%." .. dec .. "f", value)

            end

            local function setValue(v, fire)

                value = snap(v)

                refresh()

                if fire ~= false and o.Callback then o.Callback(value) end

            end

            function feature:GetValue() return value end

            function feature:SetValue(v, fire) setValue(v, fire) end

            local function updateFromX(x)

                local w = vtrack.AbsoluteSize.X

                if not w or w <= 0 then return end

                local a = math.max(0, math.min(1, (x - vtrack.AbsolutePosition.X) / w))

                setValue(minV + a * (maxV - minV), true)

            end

            local dragging = false

            area.InputBegan:Connect(function(input)

                if input.UserInputType == Enum.UserInputType.MouseButton1

                    or input.UserInputType == Enum.UserInputType.Touch then

                    dragging = true

                    tw(knobScale, 0.15, { Scale = 1.2 }) -- ручка чуть больше под пальцем

                    updateFromX(input.Position.X)

                end

            end)

            UserInputService.InputChanged:Connect(function(input)

                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement

                    or input.UserInputType == Enum.UserInputType.Touch) then

                    updateFromX(input.Position.X)

                end

            end)

            UserInputService.InputEnded:Connect(function(input)

                if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1

                    or input.UserInputType == Enum.UserInputType.Touch) then

                    dragging = false

                    tw(knobScale, 0.15, { Scale = 1 })

                end

            end)

            refresh()

            return register(feature)

        end

        --[[ КНОПКА: Tab:AddButton({Name, ButtonText, Callback=function()}) ]]

        function tab:AddButton(o)

            o = o or {}

            local card = createCard(48)

            label(card, {

                Text = o.Name or "Button", Font = Enum.Font.GothamBold, TextSize = 14,

                Truncate = Enum.TextTruncate.AtEnd,

                Size = UDim2.new(1, -140, 0, 18), Position = UDim2.new(0, 13, 0.5, 0),

                AnchorPoint = Vector2.new(0, 0.5),

            })

            local btn = Instance.new("TextButton")

            btn.Name = "ActionButton"

            btn.AnchorPoint = Vector2.new(1, 0.5)

            btn.Position = UDim2.new(1, -11, 0.5, 0)

            btn.Size = UDim2.new(0, 108, 0, 30)

            btn.BackgroundColor3 = Theme.Text

            btn.BorderSizePixel = 0

            btn.AutoButtonColor = false

            btn.Text = o.ButtonText or "Нажать"

            btn.Font, btn.TextSize, btn.TextColor3 = Enum.Font.GothamBold, 12, Theme.Background

            corner(btn, 8)

            btn.Parent = card

            local btnScale = Instance.new("UIScale")

            btnScale.Parent = btn

            local feature = { Name = o.Name or "Button", Type = "Button" }

            btn.MouseEnter:Connect(function() tw(btn, 0.15, { BackgroundColor3 = Theme.ButtonHover }) end)

            btn.MouseLeave:Connect(function() tw(btn, 0.15, { BackgroundColor3 = Theme.Text }) end)

            btn.MouseButton1Click:Connect(function()

                if o.Callback then o.Callback() end

                tw(btnScale, 0.08, { Scale = 0.95 }).Completed:Wait()

                tw(btnScale, 0.14, { Scale = 1 })

            end)

            return register(feature)

        end

        --[[ ВЫПАДАЮЩИЙ СПИСОК: Tab:AddDropdown({Name, Options={...}, Default, Callback=function(v)})

             feature:SetOptions(list) — обновить список (например, файлы из папки) ]]

        function tab:AddDropdown(o)

            o = o or {}

            local options = o.Options or {}

            local value = o.Default or options[1]

            local card = createCard(48)

            label(card, {

                Text = o.Name or "Dropdown", Font = Enum.Font.GothamBold, TextSize = 14,

                Truncate = Enum.TextTruncate.AtEnd,

                Size = UDim2.new(1, -160, 0, 18), Position = UDim2.new(0, 13, 0.5, 0),

                AnchorPoint = Vector2.new(0, 0.5),

            })

            local btn = Instance.new("TextButton")

            btn.Name = "DropdownButton"

            btn.AnchorPoint = Vector2.new(1, 0.5)

            btn.Position = UDim2.new(1, -11, 0.5, 0)

            btn.Size = UDim2.new(0, 140, 0, 30)

            btn.BackgroundColor3 = Theme.Panel

            btn.BorderSizePixel = 0

            btn.AutoButtonColor = false

            btn.Font, btn.TextSize, btn.TextColor3 = Enum.Font.Gotham, 12, Theme.Text

            btn.TextTruncate = Enum.TextTruncate.AtEnd

            btn.Text = tostring(value or "") .. "  v"

            corner(btn, 8)

            btn.Parent = card

            local btnStroke = Instance.new("UIStroke")

            btnStroke.Color, btnStroke.Thickness, btnStroke.Transparency = Theme.Stroke, 1, 0.35

            btnStroke.Parent = btn

            local popup = Instance.new("ScrollingFrame")

            popup.Name = "DropdownPopup"

            popup.Size = UDim2.new(0, 180, 0, 0)

            popup.BackgroundColor3 = Theme.Panel

            popup.BorderSizePixel = 0

            popup.ScrollBarThickness = 3

            popup.ScrollBarImageColor3 = Theme.Panel

            popup.AutomaticCanvasSize = Enum.AutomaticSize.Y

            popup.CanvasSize = UDim2.new(0, 0, 0, 0)

            popup.ZIndex = 60

            popup.Visible = false

            corner(popup, 10)

            local popStroke = Instance.new("UIStroke")

            popStroke.Color, popStroke.Thickness = Theme.Stroke, 1

            popStroke.Parent = popup

            local popLayout = Instance.new("UIListLayout")

            popLayout.FillDirection, popLayout.SortOrder = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder

            popLayout.Padding = UDim.new(0, 2)

            popLayout.Parent = popup

            local popPad = Instance.new("UIPadding")

            popPad.PaddingTop, popPad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)

            popPad.PaddingLeft, popPad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)

            popPad.Parent = popup

            popup.Parent = page

            local feature = { Name = o.Name or "Dropdown", Type = "Dropdown", _open = false }

            local function closePopup()

                if not feature._open then return end

                feature._open = false

                popup.Visible = false

                if tab._openDropdown == closePopup then tab._openDropdown = nil end

            end

            local function openPopup()

                if tab._openDropdown and tab._openDropdown ~= closePopup then

                    tab._openDropdown()

                end

                tab._openDropdown = closePopup

                local bp, pp = btn.AbsolutePosition, page.AbsolutePosition

                local relX = bp.X - pp.X - 40

                local relY = bp.Y - pp.Y + btn.AbsoluteSize.Y + 6 + page.CanvasPosition.Y

                popup.Position = UDim2.fromOffset(relX, relY)

                feature._open = true

                popup.Visible = true

                local sc = popup:FindFirstChildOfClass("UIScale")

                if not sc then sc = Instance.new("UIScale") sc.Parent = popup end

                sc.Scale = 0.95

                twSpring(sc, 0.22, { Scale = 1 })

            end

            local function rebuild(list)

                for _, ch in ipairs(popup:GetChildren()) do

                    if ch:IsA("TextButton") then ch:Destroy() end

                end

                for i, opt in ipairs(list) do

                    local ob = Instance.new("TextButton")

                    ob.Name = "Option"

                    ob.LayoutOrder = i

                    ob.Size = UDim2.new(1, 0, 0, 28)

                    ob.BackgroundTransparency = 1

                    ob.BorderSizePixel = 0

                    ob.AutoButtonColor = false

                    ob.Text = ""

                    ob.ZIndex = 61

                    corner(ob, 7)

                    ob.Parent = popup

                    local ot = label(ob, {

                        Text = tostring(opt), Font = Enum.Font.Gotham, TextSize = 12,

                        Truncate = Enum.TextTruncate.AtEnd,

                        Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 10, 0.5, 0),

                        AnchorPoint = Vector2.new(0, 0.5),

                    })

                    ot.ZIndex = 62

                    ob.MouseEnter:Connect(function() tw(ob, 0.12, { BackgroundTransparency = 0, BackgroundColor3 = Theme.Panel2 or Theme.Panel }) end)

                    ob.MouseLeave:Connect(function() tw(ob, 0.12, { BackgroundTransparency = 1 }) end)

                    ob.MouseButton1Click:Connect(function()

                        value = opt

                        btn.Text = tostring(opt) .. "  v"

                        closePopup()

                        if o.Callback then o.Callback(opt) end

                    end)

                end

                popup.Size = UDim2.new(0, 180, 0, math.min(160, #list * 30 + 12))

            end

            btn.MouseButton1Click:Connect(function()

                if feature._open then closePopup() else openPopup() end

            end)

            rebuild(options)

            function feature:GetValue() return value end

            function feature:SetValue(v)

                value = v

                btn.Text = tostring(v or "") .. "  v"

            end

            function feature:SetOptions(list)

                options = list or {}

                rebuild(options)

                local found = false

                for _, opt in ipairs(options) do if opt == value then found = true break end end

                if not found then

                    value = options[1]

                    btn.Text = tostring(value or "") .. "  v"

                end

            end

            feature.RefreshOptions = feature.SetOptions

            return register(feature)

        end

        --[[ ТЕКСТОВОЕ ПОЛЕ: Tab:AddTextBox({Name, Placeholder, Default, Callback=function(text)}) ]]

        function tab:AddTextBox(o)

            o = o or {}

            local card = createCard(48)

            label(card, {

                Text = o.Name or "TextBox", Font = Enum.Font.GothamBold, TextSize = 14,

                Truncate = Enum.TextTruncate.AtEnd,

                Size = UDim2.new(1, -180, 0, 18), Position = UDim2.new(0, 13, 0.5, 0),

                AnchorPoint = Vector2.new(0, 0.5),

            })

            local box = Instance.new("TextBox")

            box.Name = "TextBox"

            box.AnchorPoint = Vector2.new(1, 0.5)

            box.Position = UDim2.new(1, -11, 0.5, 0)

            box.Size = UDim2.new(0, 160, 0, 30)

            box.BackgroundColor3 = Theme.Panel

            box.BorderSizePixel = 0

            box.Font, box.TextSize, box.TextColor3 = Enum.Font.Gotham, 12, Theme.Text

            box.PlaceholderText = o.Placeholder or ""

            box.PlaceholderColor3 = Theme.Muted

            box.Text = o.Default or ""

            box.ClearTextOnFocus = false

            corner(box, 8)

            box.Parent = card

            local stroke = Instance.new("UIStroke")

            stroke.Color, stroke.Thickness, stroke.Transparency = Theme.Stroke, 1, 0.35

            stroke.Parent = box

            box.Focused:Connect(function() tw(stroke, 0.15, { Transparency = 0 }) end)

            box.FocusLost:Connect(function(entered)

                tw(stroke, 0.15, { Transparency = 0.35 })

                if entered and o.Callback then o.Callback(box.Text) end

            end)

            local feature = { Name = o.Name or "TextBox", Type = "TextBox" }

            function feature:GetValue() return box.Text end

            function feature:SetValue(v) box.Text = tostring(v or "") end

            return register(feature)

        end

        --[[ СТАТИЧНЫЙ ТЕКСТ / СТАТИСТИКА: Tab:AddLabel({Name, Text, Height}) -> feature:SetText(t) ]]

        function tab:AddLabel(o)

            o = o or {}

            local card = createCard(o.Height or 48)

            local lbl = label(card, {

                Text = o.Text or "", Font = Enum.Font.Gotham, TextSize = 12, Color = Theme.Muted,

                AlignX = Enum.TextXAlignment.Left, AlignY = Enum.TextYAlignment.Top,

                Size = UDim2.new(1, -20, 1, -12), Position = UDim2.new(0, 11, 0, 6),

            })

            lbl.TextWrapped = true

            local feature = { Name = o.Name or "Label", Type = "Label" }

            function feature:SetText(t) lbl.Text = tostring(t or "") end

            function feature:GetText() return lbl.Text end

            return register(feature)

        end

        --[[ СПИСОК ВЫБОРА: Tab:AddList({Name, Items={{Title,Subtitle,Value}}, Height, Callback=function(v,item)})

             feature:SetItems(items) / :GetValue() / :SetValue(v) / :ClearSelection() ]]

        function tab:AddList(o)

            o = o or {}

            local listH = o.Height or 150

            local card = createCard(listH + 14)

            label(card, {

                Text = o.Name or "List", Font = Enum.Font.GothamBold, TextSize = 14,

                Truncate = Enum.TextTruncate.AtEnd,

                Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 13, 0, 7),

            })

            local scroll = Instance.new("ScrollingFrame")

            scroll.Name = "ListScroll"

            scroll.Position = UDim2.new(0, 9, 0, 28)

            scroll.Size = UDim2.new(1, -18, 1, -36)

            scroll.BackgroundTransparency, scroll.BorderSizePixel = 1, 0

            scroll.ScrollBarThickness = 3

            scroll.ScrollBarImageColor3 = Theme.Panel

            scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y

            scroll.CanvasSize = UDim2.new(0, 0, 0, 0)

            scroll.Parent = card

            local layout = Instance.new("UIListLayout")

            layout.FillDirection, layout.SortOrder = Enum.FillDirection.Vertical, Enum.SortOrder.LayoutOrder

            layout.Padding = UDim.new(0, 4)

            layout.Parent = scroll

            local feature = { Name = o.Name or "List", Type = "List" }

            local value = nil

            local rows = {}

            local function paintRows()

                for _, r in ipairs(rows) do

                    local sel = (r.value ~= nil and r.value == value)

                    tw(r.btn, 0.15, { BackgroundTransparency = sel and 0 or 1,

                        BackgroundColor3 = sel and (Theme.Panel2 or Theme.Panel) or (Theme.Panel2 or Theme.Panel) })

                end

            end

            function feature:SetItems(items)

                for _, r in ipairs(rows) do r.btn:Destroy() end

                rows = {}

                local found = false

                for i, it in ipairs(items or {}) do

                    local btn = Instance.new("TextButton")

                    btn.Name = "ListRow"

                    btn.LayoutOrder = i

                    btn.Size = UDim2.new(1, -6, 0, 36)

                    btn.BackgroundColor3 = Theme.Panel2 or Theme.Panel

                    btn.BackgroundTransparency = 1

                    btn.BorderSizePixel = 0

                    btn.AutoButtonColor = false

                    btn.Text = ""

                    corner(btn, 8)

                    btn.Parent = scroll

                    local title = label(btn, {

                        Text = tostring(it.Title or it.Value or ""), Font = Enum.Font.GothamBold, TextSize = 12,

                        Truncate = Enum.TextTruncate.AtEnd,

                        Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 9, 0, 4),

                    })

                    label(btn, {

                        Text = tostring(it.Subtitle or ""), Font = Enum.Font.Gotham, TextSize = 10, Color = Theme.Muted,

                        Truncate = Enum.TextTruncate.AtEnd,

                        Size = UDim2.new(1, -16, 0, 13), Position = UDim2.new(0, 9, 0, 20),

                    })

                    local row = { btn = btn, value = it.Value, item = it }

                    table.insert(rows, row)

                    if it.Value ~= nil and it.Value == value then found = true end

                    btn.MouseEnter:Connect(function()

                        if row.value ~= value then tw(btn, 0.12, { BackgroundTransparency = 0.35 }) end

                    end)

                    btn.MouseLeave:Connect(function()

                        if row.value ~= value then tw(btn, 0.12, { BackgroundTransparency = 1 }) end

                    end)

                    btn.MouseButton1Click:Connect(function()

                        value = it.Value

                        paintRows()

                        if o.Callback then o.Callback(it.Value, it) end

                    end)

                end

                if not found then value = nil end

                paintRows()

            end

            function feature:GetValue() return value end

            function feature:SetValue(v)

                value = v

                paintRows()

            end

            function feature:ClearSelection()

                value = nil

                paintRows()

            end

            feature:SetItems(o.Items or {})

            if o.Default ~= nil then value = o.Default paintRows() end

            return register(feature)

        end

        table.insert(Window.Tabs, tab)

        Window.TabsByName[tabName] = tab

        if #Window.Tabs == 1 then SelectTab(tab) end

        return tab

    end

    ----------------------------------------------------------------------

    -- Перетаскивание за заголовок/сайдбар (только в развёрнутом виде)

    ----------------------------------------------------------------------

    local dragStart, dragOffset, draggingWin = nil, nil, false

    local function startDrag(input)

        if mode ~= "open" then return end

        if input.UserInputType == Enum.UserInputType.MouseButton1

            or input.UserInputType == Enum.UserInputType.Touch then

            draggingWin, dragStart, dragOffset = true, input.Position, border.Position

        end

    end

    for _, obj in ipairs({ sidebarTop, contentHeader, titleLabel, headerTitle, headerDesc }) do

        obj.InputBegan:Connect(startDrag)

    end

    UserInputService.InputChanged:Connect(function(input)

        if draggingWin and dragStart and dragOffset then

            if input.UserInputType == Enum.UserInputType.MouseMovement

                or input.UserInputType == Enum.UserInputType.Touch then

                local d = input.Position - dragStart

                border.Position = UDim2.new(dragOffset.X.Scale, dragOffset.X.Offset + d.X,

                                            dragOffset.Y.Scale, dragOffset.Y.Offset + d.Y)

                openPos = border.Position

            end

        end

    end)

    UserInputService.InputEnded:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1

            or input.UserInputType == Enum.UserInputType.Touch then

            draggingWin = false

        end

    end)

    minimizeBtn.MouseButton1Click:Connect(function() Window:Collapse() end)

    islandButton.MouseButton1Click:Connect(function() Window:Expand() end)

    islandButton.MouseEnter:Connect(function() tw(borderStroke, 0.15, { Color = Theme.StrokeHover }) end)

    islandButton.MouseLeave:Connect(function() tw(borderStroke, 0.15, { Color = Theme.Stroke }) end)

    UserInputService.InputBegan:Connect(function(input, processed)

        if not processed and input.KeyCode == toggleKey then

            Window:ToggleVisible()

        end

    end)

    gui.Parent = guiParent()

    -- Появление: fade + лёгкий scale-in

    main.GroupTransparency = 1

    uiScale.Scale = baseScale * 0.97

    tw(main, 0.25, { GroupTransparency = 0 })

    tw(uiScale, 0.25, { Scale = baseScale })

    return Window

end

--==========================================================================

-- Декларативный конструктор (весь интерфейс одним списком)

--==========================================================================

Library = { Theme = Theme, Themes = Themes, CreateWindow = CreateWindow }

function Library.SetTheme(name) return applyTheme(name) end -- Library.SetTheme("Light"|"Dark")

function Library.GetTheme() return currentThemeName end

function Library:BuildFromConfig(config)

    config = config or {}

    local window = CreateWindow(config)

    for _, t in ipairs(config.Tabs or {}) do

        if type(t) == "string" then t = { Name = t } end

        window:CreateTab(t.Name, t.Description)

    end

    for _, f in ipairs(config.Features or {}) do

        local tab = window.TabsByName[f.Tab]

        if tab then

            local kind = string.lower(tostring(f.Type or "Toggle"))

            if kind == "toggle" then tab:AddToggle(f)

            elseif kind == "slider" then tab:AddSlider(f)

            elseif kind == "button" then tab:AddButton(f)

            elseif kind == "dropdown" then tab:AddDropdown(f)

            elseif kind == "textbox" then tab:AddTextBox(f)

            elseif kind == "label" then tab:AddLabel(f) end

        end

    end

    return window

end

--======================================================================

--  BABFT (Build A Boat For Treasure) — функции поверх NebulaUI v2

--  Папки в workspace исполнителя: builds/ (.Build постройки), Music/ (MP3)

--======================================================================

local B_Http = game:GetService("HttpService")

local B_SoundService = game:GetService("SoundService")

local B_VUser = game:GetService("VirtualUser")

local LP = LocalPlayer

local WS = workspace

----------------------------------------------------------------------

-- мелкие помощники

----------------------------------------------------------------------

local function fmtNum(n)

    n = math.floor(tonumber(n) or 0)

    local s = tostring(n)

    local sign = ""

    if s:sub(1, 1) == "-" then sign = "-" s = s:sub(2) end

    local out = ""

    while #s > 3 do

        out = "," .. s:sub(-3) .. out

        s = s:sub(1, -4)

    end

    return sign .. s .. out

end

local function fmtDur(sec)

    sec = math.floor(tonumber(sec) or 0)

    if sec < 0 then sec = 0 end

    local h = math.floor(sec / 3600)

    local m = math.floor((sec % 3600) / 60)

    local s2 = sec % 60

    if h > 0 then return string.format("%d:%02d:%02d", h, m, s2) end

    return string.format("%d:%02d", m, s2)

end

local function clampIdx(v, lo, hi)

    v = math.floor(tonumber(v) or lo)

    if v < lo then return lo end

    if v > hi then return hi end

    return v

end

local function bodVal(name)

    local d = LP and LP:FindFirstChild("Data")

    local v = d and d:FindFirstChild(name)

    if v and type(v.Value) == "number" then return v.Value end

    return 0

end

-- Data[kind].Value is the raw stock passed to BuildingTool. The inventory GUI

-- subtracts Used; keep that distinction instead of treating both as free stock.

local function bodUsed(name)

    local d = LP and LP:FindFirstChild("Data")

    local v = d and d:FindFirstChild(name)

    local used = v and v:FindFirstChild("Used")

    if used and type(used.Value) == "number" then return used.Value end

    return 0

end

local function bodAvail(name)

    return math.max(0, bodVal(name) - bodUsed(name))

end

local function curGold() return bodVal("Gold") end

local function safeFileName(str)

    str = tostring(str or "")

    str = str:gsub("[^%w%-_]", "_")

    str = str:gsub("^_+", ""):gsub("_+$", "")

    if str == "" then str = "build_" .. os.date("%m%d_%H%M") end

    return str:sub(1, 48)

end

local function ensureFolder(path)

    if isfolder then

        local ok, exists = pcall(isfolder, path)

        if ok and not exists and makefolder then pcall(makefolder, path) end

    end

end

local function listDirFiles(dir) -- { {path=..., name=...}, ... }

    local out = {}

    if listfiles then

        local ok, files = pcall(listfiles, dir)

        if ok and type(files) == "table" then

            for _, p in ipairs(files) do

                local ps = tostring(p)

                local nm = ps:match("([^/\\]+)$") or ps

                table.insert(out, { path = ps, name = nm })

            end

        end

    end

    return out

end

local function myZone()

    if not LP then return nil end

    return WS:FindFirstChild(tostring(LP.TeamColor) .. "Zone")

end

local function zoneOf(playerName)

    local plr = Players:FindFirstChild(playerName)

    if plr then

        local z = WS:FindFirstChild(tostring(plr.TeamColor) .. "Zone")

        if z then return z end

    end

    return myZone()

end

local function blocksRoot()

    return WS:FindFirstChild("Blocks")

end

local function blocksFolderOf(name)

    local b = blocksRoot()

    return b and b:FindFirstChild(name) or nil

end

local function myBlocksFolder()

    if not LP then return nil end

    return blocksFolderOf(LP.Name)

end

local function findTool(name)

    if not LP then return nil end

    -- The equipped tool is the active one. Prefer it over a stale Backpack

    -- clone, then fall back to Backpack just like the autobuilder does.

    local t = LP.Character and LP.Character:FindFirstChild(name)

    if not t then

        local bp = LP.Backpack or LP:FindFirstChild("Backpack")

        t = bp and bp:FindFirstChild(name)

    end

    return t

end

local function equipTool(name)

    local t = findTool(name)

    if not t then return nil end

    local char = LP and LP.Character

    if not char or t.Parent == char then return t end

    local function hum()

        return char:FindFirstChildOfClass("Humanoid")

    end

    local h = hum()

    if h then pcall(function() h:UnequipTools() end) end

    task.wait(0.15)

    if h then pcall(function() h:EquipTool(t) end) end

    task.wait(0.3)

    if t.Parent ~= char then

        pcall(function() t.Parent = char end)

        task.wait(0.2)

    end

    if t.Parent ~= char then

        local h2 = hum()

        if h2 then pcall(function() h2:EquipTool(t) end) end

        task.wait(0.25)

    end

    if t.Parent ~= char then

        pcall(function() t.Parent = char end)

        task.wait(0.2)

        local h3 = hum()

        if h3 then pcall(function() h3:EquipTool(t) end) end

        task.wait(0.2)

    end

    return t

end

local function getHumanoid()

    local char = LP and LP.Character

    return char and char:FindFirstChildOfClass("Humanoid") or nil

end

local function getHRP()

    local char = LP and LP.Character

    return char and char:FindFirstChild("HumanoidRootPart") or nil

end

----------------------------------------------------------------------

-- окно и вкладки

----------------------------------------------------------------------

local NebWindow = Library:CreateWindow({ Title = "BABFT" })

local shopTab    = NebWindow:CreateTab("Shop", "Покупка блоков и сосен")

local buildTab   = NebWindow:CreateTab("Build", "Автобилдер: папка builds, предпросмотр, сохранение")

local farmTab    = NebWindow:CreateTab("Farm", "Автофарм золота с целью и статистикой")

local playerTab  = NebWindow:CreateTab("Player", "Персонаж: скорость, полёт, радио-статус")

local radioTab   = NebWindow:CreateTab("Radio", "Радио: MP3 из Music, rbxassetid, файлы")

local miscTab    = NebWindow:CreateTab("Misc", "Тема, остров и выгрузка")

----------------------------------------------------------------------

-- состояние фарма + остров/статистика (цикл 1 сек)

----------------------------------------------------------------------

local Farm = {

    Enabled = false, Goal = 2000000, StageTime = 2.3, Fails = 0,

    StartGold = 0, StartTime = 0, Runs = 0,

    LastGain = 0, BestGain = 0, Rate = 0, -- золота в секунду (EMA)

    Stage = "—", Running = false,

}

local farmStatsLabel, playerStatsLabel, farmToggle

local sessionStart = os.clock()

local function farmEtaText()

    local left = Farm.Goal - curGold()

    if left <= 0 then return "цель достигнута" end

    if Farm.Rate <= 0 then return "—" end

    return fmtDur(left / Farm.Rate)

end

task.spawn(function()

    while true do

        task.wait(1)

        local ok, err = pcall(function()

            if Farm.Enabled then

                local gained = curGold() - Farm.StartGold

                NebWindow:SetIslandInfo(string.format("Фарм +%s · цель %s · ETA %s",

                    fmtNum(gained), fmtNum(Farm.Goal), farmEtaText()))

                if farmStatsLabel then

                    farmStatsLabel:SetText(string.format(

                        "Gold: %s (+%s за сессию фарма)\nЦель: %s · осталось: %s · ETA: %s\nЗабегов: %d · последний: +%s · лучший: +%s · срывов: %d\nСтадия сейчас: %s",

                        fmtNum(curGold()), fmtNum(gained), fmtNum(Farm.Goal),

                        fmtNum(math.max(0, Farm.Goal - curGold())), farmEtaText(),

                        Farm.Runs, fmtNum(Farm.LastGain), fmtNum(Farm.BestGain), Farm.Fails or 0, Farm.Stage))

                end

            else

                local ping = 0

                if LP then pcall(function() ping = math.floor((LP:GetNetworkPing() or 0) * 1000) end) end

                NebWindow:SetIslandInfo(string.format("Работает %s · пинг %d мс · Gold %s",

                    fmtDur(os.clock() - sessionStart), ping, fmtNum(curGold())))

            end

            if playerStatsLabel and LP then

                local bf = myBlocksFolder()

                local nb = bf and #bf:GetChildren() or 0

                playerStatsLabel:SetText(string.format(

                    "%s · команда %s\nGold: %s · сосен: %s\nБлоков на участке: %d",

                    LP.Name, tostring(LP.TeamColor), fmtNum(curGold()), fmtNum(bodVal("PineTree")), nb))

            end

        end)

        if not ok then warn("[BABFT] island: " .. tostring(err)) end

    end

end)

----------------------------------------------------------------------

-- SHOP: покупка через workspace.ItemBoughtFromShop:InvokeServer(имя, кол-во)

-- имя — внутреннее (без пробелов): "PineTree", "WoodBlock", ...

----------------------------------------------------------------------

local shopStatusLabel, shopItemKeyBox

local shopKey = "PineTree"

local shopAmount = 10

local pineAmount = 25

local autoBuyPine = false

local function shopStatus(t)

    if shopStatusLabel then shopStatusLabel:SetText(t) end

end

local SHOP_RF = WS:FindFirstChild("ItemBoughtFromShop")

local function buyItem(key, amount)

    local rf = SHOP_RF or WS:FindFirstChild("ItemBoughtFromShop")

    if not rf then return false, "нет ремоута ItemBoughtFromShop" end

    SHOP_RF = rf

    amount = math.max(1, math.floor(tonumber(amount) or 1))

    local before = bodVal(key)

    local okBulk = pcall(function() return rf:InvokeServer(key, amount) end)

    task.wait(0.7)

    local got = bodVal(key) - before

    if got >= amount then return true, string.format("куплено разом: %s x%d", key, amount) end

    local need = amount - math.max(0, got)

    local sent = 0

    for i = 1, need do

        local ok = pcall(function() return rf:InvokeServer(key, 1) end)

        if ok then sent = sent + 1 end

        if i % 10 == 0 then task.wait() end

    end

    task.wait(0.4)

    got = bodVal(key) - before

    if got > 0 then return true, string.format("%s: получено %d из %d", key, got, amount) end

    return false, "сервер не подтвердил покупку (bulk=" .. tostring(okBulk) .. "): нет золота или предмет недоступен"

end

local SHOP_ITEMS = { "PineTree", "WoodBlock", "PlasticBlock", "MetalBlock", "GlassBlock", "NeonBlock",

    "GoldBlock", "ConcreteBlock", "IceBlock", "StoneBlock", "MarbleBlock", "TitaniumBlock", "ObsidianBlock",

    "FabricBlock", "BrickBlock", "GrassBlock", "SandBlock", "CoalBlock", "RustedBlock", "SmoothWoodBlock",

    "BouncyBlock", "ToyBlock", "CandyBlock" }

shopStatusLabel = shopTab:AddLabel({ Name = "Магазин", Height = 52,

    Text = "Покупка: ItemBoughtFromShop:InvokeServer(внутреннее имя, кол-во). Сосна = PineTree (без пробела)." })

shopTab:AddDropdown({ Name = "Предмет", Options = SHOP_ITEMS, Default = "PineTree",

    Callback = function(v) shopKey = v end })

shopTab:AddSlider({ Name = "Количество", Min = 1, Max = 500, Default = 10, Increment = 1,

    Callback = function(v) shopAmount = math.floor(v) end })

shopTab:AddButton({ Name = "Купить выбранное", ButtonText = "Купить", Callback = function()

    task.spawn(function()

        shopStatus(string.format("Покупаю %s x%d…", shopKey, shopAmount))

        local ok, msg = buyItem(shopKey, shopAmount)

        shopStatus((ok and "OK: " or "Ошибка: ") .. tostring(msg))

    end)

end })

shopTab:AddSlider({ Name = "Сосны: количество", Min = 1, Max = 1000, Default = 25, Increment = 1,

    Callback = function(v) pineAmount = math.floor(v) end })

shopTab:AddButton({ Name = "Купить сосны", ButtonText = "Купить", Callback = function()

    task.spawn(function()

        shopStatus(string.format("Покупаю PineTree x%d…", pineAmount))

        local ok, msg = buyItem("PineTree", pineAmount)

        shopStatus((ok and "OK: " or "Ошибка: ") .. tostring(msg))

    end)

end })

shopTab:AddToggle({ Name = "Авто-покупка сосен", Default = false, Callback = function(state)

    autoBuyPine = state

    if state then

        task.spawn(function()

            while autoBuyPine do

                local ok, msg = buyItem("PineTree", pineAmount)

                shopStatus("Авто-покупка сосен: " .. tostring(msg))

                if not ok then task.wait(2) end

                task.wait(0.8)

            end

        end)

    end

end })

shopTab:AddButton({ Name = "Купить WoodBlock x10", ButtonText = "Купить", Callback = function()

    task.spawn(function()

        local ok, msg = buyItem("WoodBlock", 10)

        shopStatus((ok and "OK: " or "Ошибка: ") .. tostring(msg))

    end)

end })

----------------------------------------------------------------------

-- BUILD: папка builds/, форматы (.Build Butter и др.), предпросмотр, стройка, сохранение

----------------------------------------------------------------------

local SCALABLE = {}

for _, n in ipairs({ "PlasticBlock", "MetalBlock", "WoodBlock", "GlassBlock", "NeonBlock", "ConcreteBlock",

    "GoldBlock", "IceBlock", "StoneBlock", "MarbleBlock", "TitaniumBlock", "ObsidianBlock", "FabricBlock",

    "BrickBlock", "GrassBlock", "SandBlock", "CoalBlock", "RustedBlock", "SmoothWoodBlock", "BouncyBlock",

    "ToyBlock", "CandyBlock" }) do SCALABLE[n] = true end

local function isResizable(kind) return SCALABLE[kind] == true or kind == "DisplayBlock" end

local function unitsFor(kind, size)

    if SCALABLE[kind] and size then

        return math.max(1, math.ceil(size.X * size.Y * size.Z / 8 - 1e-9))

    end

    return 1

end

local function cfFrom12(t)

    if type(t) == "string" then

        local nums = {}

        for n in t:gmatch("%-?%d+%.?%d*") do table.insert(nums, tonumber(n)) end

        if #nums >= 12 then t = nums else return nil end

    end

    if type(t) ~= "table" or #t < 12 then return nil end

    for i = 1, 12 do if type(t[i]) ~= "number" then return nil end end

    return CFrame.new(t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9], t[10], t[11], t[12])

end

local function colorFrom(v)

    if type(v) == "string" then

        local ok, c = pcall(function() return Color3.fromHex(v) end)

        if ok and c then return c end

        local r, g, b = v:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")

        if r then return Color3.fromRGB(clampIdx(tonumber(r), 0, 255), clampIdx(tonumber(g), 0, 255), clampIdx(tonumber(b), 0, 255)) end

        return Color3.fromRGB(163, 162, 165)

    end

    if type(v) == "table" then

        local r = tonumber(v.R or v.r or v[1]) or 0

        local g = tonumber(v.G or v.g or v[2]) or 0

        local b = tonumber(v.B or v.b or v[3]) or 0

        if math.max(r, g, b) > 1 then r, g, b = r / 255, g / 255, b / 255 end

        return Color3.new(r, g, b)

    end

    if type(v) == "number" then

        local n = math.floor(v)

        return Color3.fromRGB(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)

    end

    return Color3.fromRGB(163, 162, 165)

end

local function sizeFrom(v)

    if type(v) == "Vector3" then return v end

    if type(v) == "table" then

        local x = tonumber(v.X or v.x or v[1])

        local y = tonumber(v.Y or v.y or v[2])

        local z = tonumber(v.Z or v.z or v[3])

        if x and y and z then return Vector3.new(x, y, z) end

    end

    if type(v) == "number" then return Vector3.new(v, v, v) end

    return Vector3.new(2, 2, 2)

end

local function newBuildInfo()

    return { items = {}, kinds = {}, blocks = 0, parts = 0, links = 0,

        lo = { math.huge, math.huge, math.huge }, hi = { -math.huge, -math.huge, -math.huge } }

end

local function infoCenter(info)

    return Vector3.new((info.lo[1] + info.hi[1]) / 2, info.lo[2], (info.lo[3] + info.hi[3]) / 2)

end

local function accumulateItem(info, it)

    if it.ocf == nil then it.ocf = it.cf end

    if it.osize == nil then it.osize = it.size end

    if it.okind == nil then it.okind = it.kind end

    info.parts = info.parts + 1

    if type(it.binds) == "table" then info.links = info.links + #it.binds end

    local u = unitsFor(it.kind, it.size)

    info.kinds[it.kind] = (info.kinds[it.kind] or 0) + u

    info.blocks = info.blocks + u

    if it.cf then

        local p = it.cf.Position

        local _, _, _, r11, r12, r13, r21, r22, r23, r31, r32, r33 = it.cf:GetComponents()

        local sz = it.size

        local hx, hy, hz = sz.X / 2, sz.Y / 2, sz.Z / 2

        local ext = {

            math.abs(r11) * hx + math.abs(r12) * hy + math.abs(r13) * hz,

            math.abs(r21) * hx + math.abs(r22) * hy + math.abs(r23) * hz,

            math.abs(r31) * hx + math.abs(r32) * hy + math.abs(r33) * hz,

        }

        local pc = { p.X, p.Y, p.Z }

        for d = 1, 3 do

            info.lo[d] = math.min(info.lo[d], pc[d] - ext[d])

            info.hi[d] = math.max(info.hi[d], pc[d] + ext[d])

        end

    end

end

local function addItem(info, it)

    accumulateItem(info, it)

    table.insert(info.items, it)

end

local function recomputeInfo(info)

    info.kinds, info.blocks, info.parts, info.links = {}, 0, 0, 0

    info.lo = { math.huge, math.huge, math.huge }

    info.hi = { -math.huge, -math.huge, -math.huge }

    for _, it in ipairs(info.items) do accumulateItem(info, it) end

end

local function finalizeInfo(info)

    info.ocenter = infoCenter(info)

    return info

end

local function parseButterData(dataTbl) -- { [kind] = { блок, ... } } (формат Butter .Build)

    local info = newBuildInfo()

    for kind, list in pairs(dataTbl) do

        if type(list) == "table" then

            for _, b in ipairs(list) do

                if type(b) == "table" then

                    local cf = cfFrom12(b.CFrame)

                    if cf then

                        addItem(info, {

                            kind = tostring(kind), cf = cf,

                            size = sizeFrom(b.Size),

                            color = colorFrom(b.Color),

                            tr = tonumber(b.Transparency) or 0,

                            id = b.ID, anchored = b.Anchored, cc = b.CanCollide, cs = b.CastShadow,

                            mv = type(b.MValues) == "table" and b.MValues or {},

                            binds = type(b.Binds) == "table" and b.Binds or {},

                        })

                    end

                end

            end

        end

    end

    return finalizeInfo(info)

end

local function parsePartsArray(arr) ---generic { {Name/Kind, CFrame/Position, Size, Color}, ... }

    local info = newBuildInfo()

    for _, p in ipairs(arr) do

        if type(p) == "table" then

            local cf = cfFrom12(p.CFrame or p.CF or p.cf or p.Transform)

            if not cf then

                local pos = p.Position or p.Pos or p.Location

                if type(pos) == "Vector3" then

                    cf = CFrame.new(pos)

                elseif type(pos) == "table" then

                    local px = tonumber(pos.X or pos.x or pos[1])

                    local py = tonumber(pos.Y or pos.y or pos[2])

                    local pz = tonumber(pos.Z or pos.z or pos[3])

                    if px and py and pz then cf = CFrame.new(px, py, pz) end

                end

            end

            if cf then

                addItem(info, {

                    kind = tostring(p.Name or p.Kind or p.BlockName or p.BlockType or p.blockType or p.Type or p.Block or "WoodBlock"),

                    cf = cf,

                    size = sizeFrom(p.Size or p.Scale or p.Dimensions),

                    color = colorFrom(p.Color or p.Colour),

                    tr = tonumber(p.Transparency) or 0,

                    id = p.ID or p.Id,

                    anchored = p.Anchored, cc = p.CanCollide, cs = p.CastShadow,

                    mv = type(p.MValues) == "table" and p.MValues or {},

                    binds = type(p.Binds) == "table" and p.Binds or {},

                })

            end

        end

    end

    return finalizeInfo(info)

end

local function normalizeBuildTable(data)

    if type(data) ~= "table" then return nil end

    if type(data.Data) == "table" then

        local info = parseButterData(data.Data)

        if info.parts > 0 then return info end

        return nil

    end

    if type(data.data) == "table" then

        local info = parseButterData(data.data)

        if info.parts > 0 then return info end

        return nil

    end

    for _, key in ipairs({ "Blocks", "Parts", "Items", "blocks", "parts", "items", "Builds", "builds", "DataBlocks" }) do

        if type(data[key]) == "table" and #data[key] > 0 then

            local info = parsePartsArray(data[key])

            if info.parts > 0 then return info end

        end

    end

    if #data > 0 then

        local info = parsePartsArray(data)

        if info.parts > 0 then return info end

        return nil

    end

    local looksDict = true

    for k, v in pairs(data) do

        if type(k) ~= "string" or type(v) ~= "table" then looksDict = false break end

    end

    if looksDict then

        local info = parseButterData(data)

        if info.parts > 0 then return info end

    end

    return nil

end

local function parseBuildFile(path)

    if readfile == nil then return nil, "readfile недоступен в этом исполнителе" end

    local ok, text = pcall(readfile, path)

    if not ok or type(text) ~= "string" then return nil, "не читается файл " .. tostring(path) end

    if text:sub(1, 11) == "BuilderHub_" then return nil, "формат BuilderHub (BH2) не поддерживается" end

    local ok2, data = pcall(function() return B_Http:JSONDecode(text) end)

    if ok2 and type(data) == "table" then

        local info = normalizeBuildTable(data)

        if info then return info end

    end

    -- Lua-таблица (так постройки сохраняют некоторые хабы, напр. Asu): файл = Lua-код `return {...}`

    if loadstring then

        local fn = loadstring(text)

        if fn then

            local ok3, tbl = pcall(fn)

            if ok3 and type(tbl) == "table" then

                local info = normalizeBuildTable(tbl)

                if info then return info end

            end

        end

    end

    return nil, "неизвестный формат файла (не Butter JSON и не Lua-таблица)"

end

-- сохранение постройки (своей или чужой команды) в формат Butter

local MV_NUM = { WaitDuration = "WaitDuration", Speed = "Speed", ExtendLength = "ExtendLength", SemitoneOffset = "Key" }

local MV_BOOL = { "Additive", "Not", "Or", "And", "Xor", "NoWelds" }

local BIND_NAMES = { "BindFire", "BindUp", "BindDown", "BindLeft", "BindRight" }

local function r4(v) return math.floor((tonumber(v) or 0) * 10000 + 0.5) / 10000 end

local function bindKeyOf(m)

    for _, n in ipairs(BIND_NAMES) do

        local v = m and m:FindFirstChild(n)

        if v and v:IsA("ValueBase") and type(v.Value) == "number" and v.Value ~= -1 then return v.Value end

    end

    return -1

end

local function snapshotBuild(ownerName)

    local folder = blocksFolderOf(ownerName)

    if not folder then return nil, "нет папки Blocks/" .. tostring(ownerName) end

    local zone = zoneOf(ownerName)

    if not zone then return nil, "не найдена зона участка игрока " .. tostring(ownerName) end

    local base = zone.CFrame

    local list, ids = {}, {}

    for _, m in ipairs(folder:GetChildren()) do

        local pp = m:IsA("Model") and (m.PrimaryPart or m:FindFirstChild("PPart"))

        if pp and pp:IsA("BasePart") then

            table.insert(list, { m = m, pp = pp })

            ids[m] = #list

        end

    end

    if #list == 0 then return nil, "на участке пусто" end

    local data, links = {}, 0

    for i = 1, #list do

        local m, pp = list[i].m, list[i].pp

        local comps = { base:ToObjectSpace(pp.CFrame):GetComponents() }

        for k = 1, 12 do comps[k] = r4(comps[k]) end

        local sz = pp.Size

        local trAttr = nil

        pcall(function() trAttr = m:GetAttribute("Transparency") end)

        local b = {

            ID = i, CFrame = comps,

            Size = { r4(sz.X), r4(sz.Y), r4(sz.Z) },

            Color = pp.Color:ToHex(),

            Transparency = r4(tonumber(trAttr) or pp.Transparency or 0),

            Anchored = pp.Anchored,

            CanCollide = not m:HasTag("NotCanCollideByTool"),

            CastShadow = pp.CastShadow,

        }

        local mv = {}

        for child, key in pairs(MV_NUM) do

            local v = m:FindFirstChild(child)

            if v and v:IsA("ValueBase") and type(v.Value) == "number" then mv[key] = r4(v.Value) end

        end

        for _, n in ipairs(MV_BOOL) do

            local v = m:FindFirstChild(n)

            if v and v:IsA("BoolValue") then mv[n] = v.Value end

        end

        if m:HasTag("Legacy") then mv.Legacy = true end

        if next(mv) then b.MValues = mv end

        local binds, key = {}, nil

        for _, ch in ipairs(m:GetChildren()) do

            if ch.Name == "ControllerRef" and ch:IsA("ObjectValue") and ch.Value and ids[ch.Value] then

                local src, k = ch.Value, -1

                if src:HasTag("SeatInput") then

                    if key == nil then key = bindKeyOf(m) end

                    k = key

                end

                table.insert(binds, { ids[src], "BindFire", k })

            end

        end

        if #binds > 0 then b.Binds = binds links = links + #binds end

        data[m.Name] = data[m.Name] or {}

        table.insert(data[m.Name], b)

        if i % 250 == 0 then task.wait() end

    end

    return { Data = data, AutoBuild_Version = "v1" }, #list, links

end

-- движок стройки: предпросмотр-призрак, размещение, размеры, краска, настройки, связи

local BuildEng = {

    Running = false, Stop = false,

    Info = nil, Path = nil, Name = nil,

    Offset = Vector3.new(0, 0, 0), Rot = 0, Speed = 4, Scale = 1, Inf = false,

    Ghost = nil,

}

local buildStatusLabel, buildNeedLabel, buildFileList, saveOwnerDropdown, saveNameBox

local buildKindsList, replaceToList, panelToggle

local Panel = { Frame = nil, Viewport = nil, World = nil, Cam = nil, Model = nil, Visible = false,

    InfoLabel = nil, NeedLabel = nil, StatusLabel = nil, Radius = 20 }

local function buildStatus(t)

    if buildStatusLabel then buildStatusLabel:SetText(t) end

    if Panel.StatusLabel then Panel.StatusLabel.Text = t end

end

local function buildCenter(info)

    return Vector3.new((info.lo[1] + info.hi[1]) / 2, info.lo[2], (info.lo[3] + info.hi[3]) / 2)

end

local function toWorldCF(info, fileCF, offset, rot)

    local zone = myZone()

    if not zone or not info or not fileCF then return nil end

    local c = buildCenter(info)

    return zone.CFrame * CFrame.new(c + offset) * CFrame.Angles(0, math.rad(90 * rot), 0) * CFrame.new(-c) * fileCF

end

local function clearGhost()

    if BuildEng.Ghost then

        pcall(function() BuildEng.Ghost:Destroy() end)

        BuildEng.Ghost = nil

    end

end

local function showGhost()

    local info = BuildEng.Info

    clearGhost()

    if not info then return end

    if not myZone() then buildStatus("Не найдена зона участка (нет <TeamColor>Zone)") return end

    local model = Instance.new("Model")

    model.Name = "NebulaGhost"

    local n = #info.items

    local step = math.max(1, math.ceil(n / 3500))

    local made, iter = 0, 0

    for i = 1, n, step do

        local it = info.items[i]

        local wcf = toWorldCF(info, it.cf, BuildEng.Offset, BuildEng.Rot)

        if wcf then

            local p = Instance.new("Part")

            p.Name = it.kind

            p.Size = it.size

            p.CFrame = wcf

            p.Anchored = true

            p.CanCollide = false

            p.CanQuery = false

            p.CanTouch = false

            p.Material = Enum.Material.SmoothPlastic

            p.Color = it.color

            p.Transparency = 0.45

            p.Parent = model

            made = made + 1

        end

        iter = iter + 1

        if iter % 300 == 0 then task.wait() end

    end

    model.Parent = WS

    BuildEng.Ghost = model

    buildStatus(string.format("Предпросмотр: %s · деталей %d (показано ~%d) · блоков по инвентарю: %d · связей: %d",

        BuildEng.Name or "?", n, made, info.blocks, info.links))

end

local ghostThrottleAt = 0

local function refreshGhostSoon()

    local t = os.clock()

    if t - ghostThrottleAt < 0.4 then return end

    ghostThrottleAt = t

    if BuildEng.Info and not BuildEng.Running then showGhost() end

end

local function fullName(inst)

    local parts, cur = {}, inst

    local guard = 0

    while cur and cur ~= WS and guard < 12 do

        guard = guard + 1

        table.insert(parts, 1, tostring(cur.Name))

        local par = nil

        pcall(function() par = cur.Parent end)

        cur = par

    end

    return table.concat(parts, ".")

end

local function modelPP(m)

    if not m then return nil end

    local pp = nil

    pcall(function() pp = m.PrimaryPart end)

    if not pp then pcall(function() pp = m:FindFirstChild("PPart") end) end

    return pp

end

local function blocksSubtreeModels()

    local out = {}

    local rootB = blocksRoot()

    if rootB then

        for _, folder in ipairs(rootB:GetChildren()) do

            if folder:IsA("Model") then

                table.insert(out, folder)

            else

                for _, ch in ipairs(folder:GetChildren()) do

                    if ch:IsA("Model") then table.insert(out, ch) end

                end

            end

        end

    end

    if #out == 0 then

        local mine = myBlocksFolder()

        if mine then

            for _, ch in ipairs(mine:GetChildren()) do

                if ch:IsA("Model") then table.insert(out, ch) end

            end

        end

    end

    return out

end

local function snapshotBlockModels()

    local snap = {}

    for _, m in ipairs(blocksSubtreeModels()) do snap[m] = true end

    return snap

end

local function findNewBlockModel(snap, kind, nearPos)

    local best, bestKind, bestDist = nil, false, nil

    for _, m in ipairs(blocksSubtreeModels()) do

        if not snap[m] then

            local pp = modelPP(m)

            local dist = 1e9

            if pp and nearPos then

                local okd, d = pcall(function() return (pp.Position - nearPos).Magnitude end)

                if okd and type(d) == "number" then dist = d end

            end

            local kindMatch = (m.Name == kind)

            if not best

                or (kindMatch and not bestKind)

                or (kindMatch == bestKind and dist < (bestDist or 1e9)) then

                best, bestKind, bestDist = m, kindMatch, dist

            end

        end

    end

    return best, bestDist

end

local function invokeLogged(tag, fn)

    local ok, a, b, c = pcall(fn)

    if tag then

        print(string.format("[BABFT] %s -> ok=%s ret=%s/%s/%s", tag, tostring(ok), tostring(a), tostring(b), tostring(c)))

    end

    return ok, a, b, c

end

local function guiBool(path, fallback)

    local ok, v = pcall(function()

        local cur = LP and LP.PlayerGui

        for _, seg in ipairs(path) do

            if cur == nil then return nil end

            cur = cur[seg]

        end

        return cur and cur.Value

    end)

    if ok and type(v) == "boolean" then return v end

    return fallback

end

local function guiAnchorValue()

    return guiBool({ "BuildGui", "InventoryFrame", "MoreFrame", "AnchorBlock", "Anchor" }, true)

end

local function guiMakeBindsValue()

    return guiBool({ "BuildGui", "InventoryFrame", "MoreFrame", "MakeBinds", "MakeBinds" }, false)

end

local Index = { claimed = {}, byKind = {} }

local function indexAdd(m)

    local pp = modelPP(m)

    Index.byKind[m.Name] = Index.byKind[m.Name] or {}

    table.insert(Index.byKind[m.Name], { m = m, pos = pp and pp.Position or nil })

end

local function indexReset()

    Index.claimed, Index.byKind = {}, {}

    for _, m in ipairs(blocksSubtreeModels()) do indexAdd(m) end

end

local function indexFind(kind, wpos, tol)

    local arr = Index.byKind[kind]

    if not arr then return nil end

    local best, bestD = nil, tol or 1.5

    for _, e in ipairs(arr) do

        if not Index.claimed[e.m] and e.m.Parent then

            local pp = modelPP(e.m)

            if pp then

                e.pos = pp.Position

                local d = (pp.Position - wpos).Magnitude

                if d < bestD then best, bestD = e, d end

            end

        end

    end

    if best then Index.claimed[best.m] = true return best.m end

    return nil

end

local function claimRefresh(job, tol)

    indexReset()

    for _, j in ipairs(job.items) do

        if j.model then Index.claimed[j.model] = true end

    end

    for _, passTol in ipairs({ tol or 2.5, 4.5, 7, 10 }) do

        for _, j in ipairs(job.items) do

            if not j.model and j.wpos then

                j.model = indexFind(j.kind, j.wpos, passTol)

            end

        end

    end

end

-- запасной захват: модели, появившиеся после снимка, по порядку появления

local function claimByArrival(job, snap)

    if not snap then return end

    local byKind = {}

    for _, m in ipairs(blocksSubtreeModels()) do

        if not snap[m] and not Index.claimed[m] then

            byKind[m.Name] = byKind[m.Name] or {}

            table.insert(byKind[m.Name], m)

        end

    end

    for _, j in ipairs(job.items) do

        if not j.model then

            local arr = byKind[j.kind]

            if arr and #arr > 0 then

                j.model = table.remove(arr, 1)

                Index.claimed[j.model] = true

            end

        end

    end

end

local function concForSpeed(speed)

    local t = { 1, 2, 4, 8, 16, 32, 48, 64, 96, 128 }

    return t[clampIdx(speed, 1, 10)] or 8

end

local function runPool(concurrency, total, worker)

    if total <= 0 then return end

    concurrency = math.max(1, math.min(concurrency or 1, total))

    local nextI, alive = 0, concurrency

    for _ = 1, concurrency do

        task.spawn(function()

            while not BuildEng.Stop do

                nextI = nextI + 1

                local i = nextI

                if i > total then break end

                worker(i)

            end

            alive = alive - 1

        end)

    end

    while alive > 0 do task.wait(0.05) end

end

local function prepJob(info)

    local items, byId = {}, {}

    for _, it in ipairs(info.items) do

        local wcf = toWorldCF(info, it.cf, BuildEng.Offset, BuildEng.Rot)

        local j = { it = it, kind = it.kind, wcf = wcf, wpos = wcf and wcf.Position or nil, model = nil }

        table.insert(items, j)

        if it.id ~= nil then byId[it.id] = j end

    end

    return { items = items, byId = byId, info = info }

end

local ensureInfStock

do

-- Inf Blocks: reference-based material preparation.

-- Public reference: https://github.com/datadaniklan/script-rb/blob/main/src/game_adapter.lua

-- It documents an independent port of the recovered luau.pro lifecycle. The

-- staging pose and dimensions below are copied from that reference, not claimed

-- as current server rules. The dumped ScalingTool confirms RF(model, size, CF).

local INF_STAGE_Y = -250000

local INF_STAGE_YAW = math.rad(40.135)

local INF_THIN = 1.1755e-38

local INF_LONG = 390.632

local INF_HEIGHT = 2048

local INF_REFERENCE_YIELD = 99.0017938123301

local INF_MAX_REQUESTS = 4096

local INF_COHORT = 100

local function infHelperValid(model, root, kind, snap)

    if not model or (snap and snap[model]) then return false end

    if model.Parent ~= root or model.Name ~= kind then return false end

    local pp = modelPP(model)

    if not pp or not pp:IsA("BasePart") then return false end

    return true

end

local function infNear(model, cf, tolerance)

    local pp = modelPP(model)

    if not pp then return false end

    local ok, distance = pcall(function() return (pp.Position - cf.Position).Magnitude end)

    return ok and type(distance) == "number" and distance <= (tolerance or 2.5)

end

-- Only a new model in the local player's own Blocks folder can be a helper.

-- A returned server instance is strongest evidence; location is the fallback.

local function infFindHelper(snap, root, kind, cf, returned)

    if typeof(returned) == "Instance" then

        local candidate = returned

        if candidate:IsA("Part") then candidate = candidate.Parent end

        if infHelperValid(candidate, root, kind, snap) then return candidate end

    end

    -- Without a server-returned instance, only a new model at the exact staging

    -- point is accepted. An unrelated new block elsewhere is never a helper.

    local candidates = {}

    for _, model in ipairs(root:GetChildren()) do

        if not snap[model] and infHelperValid(model, root, kind, snap) and infNear(model, cf, 0.5) then

            table.insert(candidates, model)

        end

    end

    if #candidates == 1 then return candidates[1] end

    if #candidates > 1 then return nil, "ambiguous" end

    return nil, "not found"

end

-- Dispatch a cohort together, as in the public reference. Every request must

-- reply before cleanup; a timeout leaves the identified helper untouched.

local function infScaleCohort(model, rf, size, cf, count)

    local replies, done = {}, 0

    local pp = modelPP(model)

    local oldSize = pp and pp.Size

    for i = 1, count do

        task.spawn(function(index)

            local ok, first, second = pcall(function()

                return rf:InvokeServer(model, size, cf)

            end)

            replies[index] = { ok = ok, first = first, second = second }

            done += 1

        end, i)

    end

    local deadline = os.clock() + 12

    while done < count and os.clock() < deadline do task.wait(0.05) end

    if done < count then return false, "timeout", done, 0 end

    local function checkReplies()

        local confirmed = 0

        for i = 1, count do

            local reply = replies[i]

            if not reply or not reply.ok or reply.first == false then

                return false, "rejected", done, confirmed

            end

            local current = modelPP(model)

            local changed = current and oldSize and current.Size

                and (current.Size - oldSize).Magnitude > 0.0001

            -- ScalingTool returns the accepted size/CFrame. A replicated geometry

            -- change also counts when an executor returns nil instead of the size.

            if typeof(reply.first) == "Vector3" or changed then confirmed += 1 end

        end

        return true, nil, done, confirmed

    end

    local ok, reason, replied, confirmed = checkReplies()

    -- Replication can lag the RF reply. Give nil-returning executors one second

    -- to show the accepted geometry before declaring the cohort unconfirmed.

    if ok and confirmed == 0 then

        local confirmDeadline = os.clock() + 1

        while os.clock() < confirmDeadline and confirmed == 0 do

            task.wait(0.05)

            ok, reason, replied, confirmed = checkReplies()

            if not ok then break end

        end

    end

    if not ok then return ok, reason, replied, confirmed end

    if confirmed == 0 then return false, "unconfirmed", done, 0 end

    return true, nil, done, confirmed

end

local function infDeleteHelper(model, tool)

    local rf = tool and tool:FindFirstChild("RF")

    if not rf then return false, false, nil, nil end

    local ok, first, second = pcall(function() return rf:InvokeServer(model) end)

    local deadline = os.clock() + 5

    while os.clock() < deadline do

        if model.Parent == nil then return true, ok, first, second end

        task.wait(0.1)

    end

    return model.Parent == nil, ok, first, second

end

local function infWaitInventory(kind)

    local current = bodAvail(kind)

    local changedAt = os.clock()

    local deadline = os.clock() + 5

    while os.clock() < deadline do

        local nextValue = bodAvail(kind)

        if nextValue ~= current then current, changedAt = nextValue, os.clock() end

        if os.clock() - changedAt >= 0.5 then break end

        task.wait(0.1)

    end

    return bodAvail(kind)

end

local function infWaitForGain(kind, baseline, timeout)

    local deadline = os.clock() + (timeout or 5)

    while os.clock() < deadline do

        local current = bodAvail(kind)

        if current > baseline then return current end

        task.wait(0.1)

    end

    return bodAvail(kind)

end

-- One shared-helper preparation session. The optional count caps scale requests;

-- targetNeed stops early when the required available stock has been observed.

local function dupeOnce(kind, scaleCount, targetNeed)

    scaleCount = math.floor(tonumber(scaleCount) or 1)

    scaleCount = math.max(1, math.min(scaleCount, INF_MAX_REQUESTS))

    targetNeed = tonumber(targetNeed)

    local root, zone = myBlocksFolder(), myZone()

    if not SCALABLE[kind] or not root or not zone then

        return false, 0, { reason = "invalid kind/zone/root", scaleRequests = 0 }

    end

    local bt, st, dt = findTool("BuildingTool"), findTool("ScalingTool"), findTool("DeleteTool")

    if not bt or not st or not dt

        or not bt:FindFirstChild("RF") or not st:FindFirstChild("RF") or not dt:FindFirstChild("RF") then

        return false, 0, { reason = "BuildingTool/ScalingTool/DeleteTool RF missing", scaleRequests = 0 }

    end

    local before = bodAvail(kind)

    local stock = bodVal(kind)

    if before < 1 or stock < 1 then

        return false, 0, { reason = "no available stock", scaleRequests = 0 }

    end

    local snap = snapshotBlockModels()

    local stageCF = CFrame.new(zone.Position.X, INF_STAGE_Y, zone.Position.Z)

        * CFrame.Angles(0, INF_STAGE_YAW, 0)

    local isWhite = LP.Team and string.lower(tostring(LP.Team.Name)) == "white"

    local size = isWhite and Vector3.new(INF_THIN, INF_HEIGHT, INF_LONG)

        or Vector3.new(INF_LONG, INF_HEIGHT, INF_THIN)

    local localCF = zone.CFrame:ToObjectSpace(stageCF)

    equipTool("BuildingTool")

    bt = findTool("BuildingTool")

    local brf = bt and bt:FindFirstChild("RF")

    if not brf then return false, 0, { reason = "BuildingTool RF disappeared", scaleRequests = 0 } end

    local okPlace, ret1, ret2 = pcall(function()

        -- Zone-aware eight-argument form used by the public image builder.

        return brf:InvokeServer(kind, stock, zone, localCF, true, nil, nil, false)

    end)

    print(string.format("[BABFT] inf place %s ok=%s ret=%s/%s", kind, tostring(okPlace), tostring(ret1), tostring(ret2)))

    if not okPlace or ret1 == false then

        return false, 0, { reason = "placement rejected/error", scaleRequests = 0 }

    end

    local model, findErr = nil, "not found"

    local deadline = os.clock() + 5

    while os.clock() < deadline do

        model, findErr = infFindHelper(snap, root, kind, stageCF, ret1)

        if model or findErr == "ambiguous" then break end

        task.wait(0.1)

    end

    if not model then

        return false, bodAvail(kind) - before, {

            reason = "helper not identified: " .. tostring(findErr), scaleRequests = 0,

        }

    end

    equipTool("ScalingTool")

    st = findTool("ScalingTool")

    local srf = st and st:FindFirstChild("RF")

    local remaining, totalScales, scaleError = scaleCount, 0, nil

    local measuredYield, roundBefore, firstCohort = nil, before, true

    if not srf then scaleError = "ScalingTool RF disappeared" end

    while remaining > 0 and not scaleError do

        local current = bodAvail(kind)

        if targetNeed and current >= targetNeed then break end

        local estimate

        if targetNeed then

            if measuredYield and measuredYield > 0 then

                estimate = math.ceil((targetNeed - current) / measuredYield)

            else

                estimate = math.ceil((targetNeed - current) / INF_REFERENCE_YIELD)

            end

        else

            estimate = remaining

        end

        local count = math.max(1, math.min(INF_COHORT, remaining, estimate))

        totalScales += count

        local ok, reason, replied, confirmed = infScaleCohort(model, srf, size, stageCF, count)

        print(string.format("[BABFT] inf scale %s cohort=%d replied=%d confirmed=%d ok=%s reason=%s",

            kind, count, replied, confirmed, tostring(ok), tostring(reason)))

        remaining -= count

        if not ok then

            scaleError = reason

        elseif not infHelperValid(model, root, kind, snap) then

            scaleError = "helper changed"

        else

            local observed = infWaitForGain(kind, roundBefore, firstCohort and 5 or 1)

            local gained = observed - roundBefore

            if targetNeed and observed >= targetNeed then

                roundBefore = observed

                break

            end

            if gained <= 0 then

                scaleError = firstCohort and "no gain probe" or "no gain in cohort"

            else

                measuredYield = gained / count

                roundBefore = observed

                firstCohort = false

            end

        end

    end

    if not scaleError and targetNeed and bodAvail(kind) < targetNeed and remaining <= 0 then

        scaleError = "request limit reached before required stock"

    end

    -- Never resend a delete after an uncertain scale/delete. If the helper is

    -- already gone or moved, only the identified original folder is relevant.

    local removed = model.Parent == nil

    local deleteAttempted, deleteRPCOK = false, false

    local deleteRet1, deleteError = nil, nil

    if not removed and scaleError ~= "timeout" and scaleError ~= "helper changed" then

        if infHelperValid(model, root, kind, snap) then

            deleteAttempted = true

            equipTool("DeleteTool")

            dt = findTool("DeleteTool") or dt

            local deleteRet2

            removed, deleteRPCOK, deleteRet1, deleteRet2 = infDeleteHelper(model, dt)

            if not deleteRPCOK then deleteError = tostring(deleteRet1) end

            if deleteRet1 == false then deleteError = "delete RF returned false" end

            if not removed then deleteError = "delete not confirmed: " .. tostring(deleteRet1) end

        else

            deleteError = "helper changed; not deleting"

        end

    elseif not removed then

        deleteError = scaleError or "helper not deleted"

    end

    print(string.format("[BABFT] inf delete %s removed=%s rpcOK=%s err=%s",

        kind, tostring(removed), tostring(deleteRPCOK), tostring(deleteError)))

    local after = removed and infWaitInventory(kind) or bodAvail(kind)

    local gain = after - before

    local info = { reason = scaleError or deleteError, scaleRequests = totalScales }

    if not removed then

        info.reason = info.reason or "helper remains; no delete retry"

        return false, gain, info

    end

    if scaleError then return false, gain, info end

    if deleteAttempted and (not deleteRPCOK or deleteRet1 == false) then

        info.reason = info.reason or "delete RPC failed"

        return false, gain, info

    end

    if gain <= 0 then

        info.reason = "no net available-stock gain"

        return false, gain, info

    end

    if targetNeed and after < targetNeed then

        info.reason = "insufficient available stock after preparation"

        return false, gain, info

    end

    return true, gain, info

end

function ensureInfStock(job)

    if not BuildEng.Inf then return true end

    local totalRequests = 0

    for kind, need in pairs(job.info.kinds) do

        if SCALABLE[kind] and not BuildEng.Stop then

            local have = bodAvail(kind)

            if have < need and totalRequests < INF_MAX_REQUESTS then

                local before = have

                local ok, gain, info = dupeOnce(kind, INF_MAX_REQUESTS - totalRequests, need)

                local requests = info and info.scaleRequests or 0

                totalRequests += requests

                have = bodAvail(kind)

                if not ok then

                    buildStatus(string.format("Inf Blocks: %s остановлен: %s; доступно %.3f, нужно %.0f",

                        kind, tostring(info and info.reason or "unknown error"), have, need))

                    return false

                end

                buildStatus(string.format("Inf Blocks: %s %.3f -> %.3f (нужно %.0f, запросов %d)",

                    kind, before, have, need, requests))

                if have < need then

                    buildStatus(string.format("Inf Blocks: %s не набрал достаточно: %.3f/%.0f",

                        kind, have, need))

                    return false

                end

            end

        end

    end

    -- The shared request cap can be exhausted before every material is ready.

    -- Verify the final inventory rather than returning success early.

    for kind, need in pairs(job.info.kinds) do

        if SCALABLE[kind] and bodAvail(kind) < need then

            buildStatus(string.format("Inf Blocks: %s не набрал достаточно: %.3f/%.0f",

                kind, bodAvail(kind), need))

            return false

        end

    end

    return true

end

end

local function stagePlace(job)

    local root = myBlocksFolder()

    if not root and not blocksRoot() then buildStatus("Нет папки Blocks в workspace") return false end

    if not ensureInfStock(job) then return false end

    if BuildEng.Stop then return false end

    indexReset()

    job.snapBefore = snapshotBlockModels()

    local conn = nil

    if root then

        conn = root.ChildAdded:Connect(function(m)

            task.spawn(function()

                if m:IsA("Model") then indexAdd(m) end

            end)

        end)

    end

    local todo = {}

    for _, j in ipairs(job.items) do

        local m = j.wpos and indexFind(j.kind, j.wpos, 1.0)

        if m then j.model = m else table.insert(todo, j) end

    end

    local bt = equipTool("BuildingTool")

    local rf = bt and bt:FindFirstChild("RF")

    if not rf then

        if conn then conn:Disconnect() end

        buildStatus("Нет BuildingTool в инвентаре")

        return false

    end

    local anchoredArg = guiAnchorValue()

    local bindsArg = guiMakeBindsValue()

    local total = #todo

    local done = 0

    local errCount, firstErr = 0, nil

    buildStatus(string.format("Стройка: размещение… 0/%d (уже стоит: %d)", total, #job.items - total))

    runPool(concForSpeed(BuildEng.Speed), total, function(i)

        local j = todo[i]

        if j and j.wcf then

            local d = LP and LP.Data and LP.Data:FindFirstChild(j.kind)

            local okI, r1, r2 = pcall(function()

                return rf:InvokeServer(j.kind, d and d.Value or 1, nil, nil, anchoredArg, j.wcf, false, bindsArg)

            end)

            if not okI then

                errCount = errCount + 1

                if not firstErr then firstErr = tostring(r1) .. " / " .. tostring(r2) end

            end

        end

        done = done + 1

        if done % 25 == 0 or done == total then

            buildStatus(string.format("Стройка: размещение… %d/%d", done, total))

        end

    end)

    local t0 = os.clock()

    while os.clock() - t0 < 12 and not BuildEng.Stop do

        claimRefresh(job, 2.5)

        claimByArrival(job, job.snapBefore)

        local missing = false

        for _, j in ipairs(job.items) do

            if not j.model then missing = true break end

        end

        if not missing then break end

        task.wait(0.4)

    end

    if conn then conn:Disconnect() end

    local placed = 0

    for _, j in ipairs(job.items) do if j.model then placed = placed + 1 end end

    print(string.format("[BABFT] claimed %d/%d models, placeErrors=%d %s", placed, #job.items, errCount, firstErr and ("first: " .. firstErr) or ""))

    return placed

end

local function stageScale(job)

    local st = findTool("ScalingTool")

    local rf = st and st:FindFirstChild("RF")

    if not rf then print("[BABFT] scale: нет ScalingTool.RF") return 0 end

    equipTool("ScalingTool")

    local totalFixed = 0

    local errCount = 0

    for round = 1, 3 do

        if BuildEng.Stop then break end

        claimRefresh(job)

        claimByArrival(job, job.snapBefore)

        local todo = {}

        for _, j in ipairs(job.items) do

            if j.model and j.model.Parent and j.model.PrimaryPart and isResizable(j.kind) then

                local cur = j.model.PrimaryPart.Size

                local want = j.it.size

                if math.abs(cur.X - want.X) > 0.02 or math.abs(cur.Y - want.Y) > 0.02 or math.abs(cur.Z - want.Z) > 0.02 then

                    table.insert(todo, j)

                end

            end

        end

        if #todo == 0 then break end

        buildStatus(string.format("Стройка: размеры… круг %d, %d блоков", round, #todo))

        local done = 0

        runPool(math.min(concForSpeed(BuildEng.Speed), 24), #todo, function(i)

            local j = todo[i]

            local cfArg = j.wcf

            if round >= 2 and j.model and j.model.PrimaryPart then

                cfArg = j.model.PrimaryPart.CFrame

            end

            local okI, r1, r2 = pcall(function() return rf:InvokeServer(j.model, j.it.size, cfArg) end)

            if not okI or r1 == false then

                errCount = errCount + 1

                if errCount <= 2 then

                    print(string.format("[BABFT] scale invoke fail: ok=%s ret=%s err=%s", tostring(okI), tostring(r1), tostring(okI and r2 or r1)))

                end

            end

            done = done + 1

            if done % 50 == 0 or done == #todo then

                buildStatus(string.format("Стройка: размеры… %d/%d", done, #todo))

            end

        end)

        totalFixed = totalFixed + #todo

        task.wait(0.4)

    end

    local remaining = 0

    for _, j in ipairs(job.items) do

        if j.model and j.model.PrimaryPart and isResizable(j.kind) then

            local cur = j.model.PrimaryPart.Size

            local want = j.it.size

            if math.abs(cur.X - want.X) > 0.02 or math.abs(cur.Y - want.Y) > 0.02 or math.abs(cur.Z - want.Z) > 0.02 then

                remaining = remaining + 1

            end

        end

    end

    print(string.format("[BABFT] scale attempts=%d errors=%d remaining=%d", totalFixed, errCount, remaining))

    return totalFixed

end

local function stagePaint(job)

    local pt = findTool("PaintingTool")

    local rf = pt and pt:FindFirstChild("RF")

    if not rf then print("[BABFT] paint: нет PaintingTool.RF") return 0 end

    equipTool("PaintingTool")

    local totalFixed = 0

    local errCount = 0

    for round = 1, 3 do

        if BuildEng.Stop then break end

        claimRefresh(job)

        claimByArrival(job, job.snapBefore)

        local list = {}

        for _, j in ipairs(job.items) do

            local m = j.model

            if m and m.Parent and m.PrimaryPart then

                local cur = m.PrimaryPart.Color

                local want = j.it.color

                if math.abs(cur.R - want.R) > 0.01 or math.abs(cur.G - want.G) > 0.01 or math.abs(cur.B - want.B) > 0.01 then

                    table.insert(list, { m, want })

                end

            end

        end

        if #list == 0 then break end

        local total = #list

        local i = 1

        while i <= total and not BuildEng.Stop do

            local chunk = {}

            for k = i, math.min(i + 99, total) do table.insert(chunk, list[k]) end

            local okI, r1 = pcall(function() return rf:InvokeServer(chunk) end)

            if not okI or r1 == false then

                errCount = errCount + 1

                if errCount <= 2 then

                    print(string.format("[BABFT] paint invoke fail: ok=%s ret=%s", tostring(okI), tostring(r1)))

                end

            end

            i = i + 100

            buildStatus(string.format("Стройка: краска… круг %d, %d/%d", round, math.min(i - 1, total), total))

            task.wait()

        end

        totalFixed = totalFixed + total

        task.wait(0.4)

    end

    local remaining = 0

    for _, j in ipairs(job.items) do

        local m = j.model

        if m and m.PrimaryPart then

            local cur = m.PrimaryPart.Color

            local want = j.it.color

            if math.abs(cur.R - want.R) > 0.01 or math.abs(cur.G - want.G) > 0.01 or math.abs(cur.B - want.B) > 0.01 then

                remaining = remaining + 1

            end

        end

    end

    print(string.format("[BABFT] paint attempts=%d errors=%d remaining=%d", totalFixed, errCount, remaining))

    return totalFixed

end

local function stagePropsPass(job)

    local pt = findTool("PropertiesTool")

    local rf = pt and pt:FindFirstChild("SetPropertieRF")

    if not rf then return 0 end

    local groups, order = {}, {}

    local function add(name, text, m)

        local k = name .. "|" .. tostring(text)

        if not groups[k] then

            groups[k] = { name = name, text = text, models = {} }

            table.insert(order, groups[k])

        end

        table.insert(groups[k].models, m)

    end

    local function lim(v, lo, hi)

        v = tonumber(v)

        if v == nil then return nil end

        return math.max(lo, math.min(hi, v))

    end

    for _, j in ipairs(job.items) do

        local m, it = j.model, j.it

        if m and m.Parent and m.PrimaryPart then

            local mv = it.mv or {}

            local function num(child)

                local v = m:FindFirstChild(child)

                if v and v:IsA("ValueBase") and type(v.Value) == "number" then return v.Value end

                return nil

            end

            local function diff(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) > 0.011 end

            local wd = lim(mv.WaitDuration, 0.05, 10)

            if diff(wd, num("WaitDuration")) then add("Delay time", tostring(wd), m) end

            local sp = lim(mv.Speed, 1, 600)

            if diff(sp, num("Speed")) then add("Piston speed", tostring(sp), m) end

            local el = lim(mv.ExtendLength, 0.3, 10.5)

            if diff(el, num("ExtendLength")) then add("Piston length", tostring(el), m) end

            local tr = tonumber(it.tr) or 0

            local curTr = 0

            pcall(function() curTr = tonumber(m:GetAttribute("Transparency")) or 0 end)

            if math.abs(curTr - tr) > 0.005 then add("Transparency", tostring(math.floor(tr * 100 + 0.5)), m) end

            if type(mv.Density) == "number" then

                add("Density", tostring(math.max(0.0001, math.min(100, mv.Density))), m)

            end

            local function flag(name, want, cur)

                if type(want) == "boolean" and type(cur) == "boolean" and want ~= cur then add(name, nil, m) end

            end

            local hasNoCollideTag = false

            pcall(function() hasNoCollideTag = m:HasTag("NotCanCollideByTool") end)

            flag("Collision", it.cc, not hasNoCollideTag)

            flag("Cast shadow", it.cs, m.PrimaryPart.CastShadow)

            local function bv(child)

                local v = m:FindFirstChild(child)

                if v and v:IsA("BoolValue") then return v.Value end

                return nil

            end

            flag("Additive", mv.Additive, bv("Additive"))

            local hasLegacy = false

            pcall(function() hasLegacy = m:HasTag("Legacy") end)

            if type(mv.Legacy) == "boolean" then flag("Legacy", mv.Legacy, hasLegacy) end

            flag("Not", mv.Not, bv("Not"))

            local wantMode = nil

            for _, g in ipairs({ "Or", "And", "Xor" }) do if mv[g] == true then wantMode = g end end

            if wantMode and bv(wantMode) == false then add(wantMode, nil, m) end

            for _, g in ipairs({ "Or", "And", "Xor" }) do

                if mv[g] == false and bv(g) == true and g ~= wantMode then add(g, nil, m) end

            end

            if type(mv.Key) == "number" then

                add("Key", tostring(math.floor(mv.Key + 0.5)), m)

            end

        end

    end

    local totalOps = 0

    for _, g in ipairs(order) do totalOps = totalOps + #g.models end

    if totalOps == 0 then return 0 end

    equipTool("PropertiesTool")

    buildStatus(string.format("Стройка: настройки… %d операций", totalOps))

    local tasks = {}

    for _, g in ipairs(order) do

        local idx = 1

        while idx <= #g.models do

            local chunk = {}

            for k = idx, math.min(idx + 99, #g.models) do table.insert(chunk, g.models[k]) end

            table.insert(tasks, { name = g.name, text = g.text, models = chunk })

            idx = idx + 100

        end

    end

    local done = 0

    runPool(math.min(concForSpeed(BuildEng.Speed), 16), #tasks, function(i)

        local t = tasks[i]

        pcall(function()

            if t.text ~= nil then rf:InvokeServer(t.name, t.models, t.text)

            else rf:InvokeServer(t.name, t.models) end

        end)

        done = done + #t.models

        buildStatus(string.format("Стройка: настройки… ~%d/%d", math.min(done, totalOps), totalOps))

    end)

    return totalOps

end

local function stageProps(job)

    local total = 0

    for round = 1, 2 do

        if BuildEng.Stop then break end

        claimRefresh(job)

        local n = stagePropsPass(job)

        total = total + n

        if n == 0 then break end

        task.wait(0.3)

    end

    print(string.format("[BABFT] props operations: %d", total))

    return total

end

local function stageAnchoredPass(job)

    local pt = findTool("PropertiesTool")

    local rf = pt and pt:FindFirstChild("SetPropertieRF")

    if not rf then return 0 end

    local list = {}

    for _, j in ipairs(job.items) do

        local m = j.model

        if m and m.Parent and m.PrimaryPart and type(j.it.anchored) == "boolean"

            and j.it.anchored ~= m.PrimaryPart.Anchored then

            table.insert(list, m)

        end

    end

    if #list == 0 then return 0 end

    buildStatus(string.format("Стройка: закрепление… %d блоков", #list))

    local i = 1

    while i <= #list and not BuildEng.Stop do

        local chunk = {}

        for k = i, math.min(i + 99, #list) do table.insert(chunk, list[k]) end

        pcall(function() rf:InvokeServer("Anchored", chunk) end)

        i = i + 100

        task.wait()

    end

    return #list

end

local function stageAnchored(job)

    local total = 0

    for round = 1, 2 do

        if BuildEng.Stop then break end

        claimRefresh(job)

        local n = stageAnchoredPass(job)

        total = total + n

        if n == 0 then break end

        task.wait(0.3)

    end

    return total

end

local function addInputs(inputs, receiver)

    for _, c in ipairs(receiver:GetChildren()) do

        if c.Name:sub(1, 4) == "Bind" and c.Name ~= "BindingSB" and c:FindFirstChild("ActionName") then

            local a = c.ActionName.Value

            inputs[a] = inputs[a] or {}

            table.insert(inputs[a], c)

        end

    end

end

local function linkSetOf(r)

    local set = {}

    for _, c in ipairs(r:GetChildren()) do

        if c.Name == "ControllerRef" and c:IsA("ObjectValue") and c.Value then set[c.Value] = true end

    end

    return set

end

local function stageBinds(job)

    local bt = findTool("BindTool")

    local rf = bt and bt:FindFirstChild("RF")

    local totalLinks = 0

    for _, j in ipairs(job.items) do

        if type(j.it.binds) == "table" then totalLinks = totalLinks + #j.it.binds end

    end

    if not rf or totalLinks == 0 then return totalLinks end

    local function missingTasks()

        local tasks, sets = {}, {}

        for _, j in ipairs(job.items) do

            if j.model and j.model.Parent and type(j.it.binds) == "table" and #j.it.binds > 0 then

                sets[j.model] = sets[j.model] or linkSetOf(j.model)

                local srcs, seenSrc = {}, {}

                for _, b in ipairs(j.it.binds) do

                    local src = job.byId[b[1]]

                    local sm = src and src.model

                    if sm and sm.Parent and not sets[j.model][sm] and not seenSrc[sm] then

                        seenSrc[sm] = true

                        table.insert(srcs, sm)

                    end

                end

                if #srcs > 0 then table.insert(tasks, { r = j.model, ss = srcs }) end

            end

        end

        return tasks

    end

    equipTool("BindTool")

    local gapBySpeed = { 0.25, 0.2, 0.15, 0.12, 0.1, 0.08, 0.06, 0.05, 0.04, 0.03 }

    local gap = gapBySpeed[clampIdx(BuildEng.Speed, 1, 10)] or 0.1

    for round = 1, 3 do

        if BuildEng.Stop then break end

        local tasks = missingTasks()

        if #tasks == 0 then break end

        buildStatus(string.format("Стройка: связи… круг %d, получателей %d", round, #tasks))

        for _, t in ipairs(tasks) do

            if BuildEng.Stop then break end

            local inputs = {}

            addInputs(inputs, t.r)

            local srcs = {}

            for _, s in ipairs(t.ss) do table.insert(srcs, s) end

            task.spawn(function()

                pcall(function() rf:InvokeServer(inputs, srcs, {}, false, false) end)

            end)

            task.wait(gap)

        end

        task.wait(1.2)

    end

    return totalLinks

end

local function runBuild()

    if BuildEng.Running then buildStatus("Стройка уже идёт") return end

    local info = BuildEng.Info

    if not info then buildStatus("Сначала выберите файл и нажмите «Предпросмотр»") return end

    if not myZone() then buildStatus("Не найдена зона участка") return end

    BuildEng.Running = true

    BuildEng.Stop = false

    clearGhost()

    local t0 = os.clock()

    local job = prepJob(info)

    local okAll, err = pcall(function()

        local placed = stagePlace(job)

        if placed == false or BuildEng.Stop then return end

        buildStatus(string.format("Стройка: размеры… (моделей %d/%d)", placed, #job.items))

        local nScale = stageScale(job)

        if BuildEng.Stop then return end

        local nPaint = stagePaint(job)

        if BuildEng.Stop then return end

        local nProps = stageProps(job)

        if BuildEng.Stop then return end

        local totalLinks = stageBinds(job)

        if BuildEng.Stop then return end

        local nAnch = stageAnchored(job)

        local placedN = 0

        for _, j in ipairs(job.items) do if j.model then placedN = placedN + 1 end end

        print(string.format("[BABFT] build done: placed=%d/%d scale=%d paint=%d props=%d links=%d anchored=%d",

            placedN, #job.items, nScale, nPaint, nProps, totalLinks, nAnch))

        buildStatus(string.format("Готово за %s · стоит %d/%d · размеры: %d · краска: %d · настройки: %d · связей: %d",

            fmtDur(os.clock() - t0), placedN, #job.items, nScale, nPaint, nProps, totalLinks))

    end)

    if not okAll then buildStatus("Ошибка стройки: " .. tostring(err)) end

    if BuildEng.Stop then buildStatus("Стройка остановлена пользователем") end

    BuildEng.Running = false

end

-- список файлов построек: builds/ + Butter-Builds/

-- отдельное окно предпросмотра сбоку: 3D-постройка во ViewportFrame (как в Asu Hub)

local function panelCorner(obj, r)

    local c = Instance.new("UICorner")

    c.CornerRadius = UDim.new(0, r)

    c.Parent = obj

end

local function needText(info)

    if not info then return "Файл не выбран." end

    local lines = { string.format("Блоков (инв.): %d · деталей: %d · связей: %d",

        info.blocks, info.parts, info.links) }

    local kinds = {}

    for k in pairs(info.kinds) do table.insert(kinds, k) end

    table.sort(kinds, function(a, b) return info.kinds[a] > info.kinds[b] end)

    for _, k in ipairs(kinds) do

        local need = info.kinds[k]

        local have = bodAvail(k)

        local mark = have >= need and "" or "  НЕ ХВАТАЕТ x" .. (need - have)

        table.insert(lines, string.format("%s: надо %d · есть %.3f%s", k, need, have, mark))

    end

    return table.concat(lines, "\n")

end

local function rebuildPanelPreview()

    if not Panel.World then return end

    for _, ch in ipairs(Panel.World:GetChildren()) do ch:Destroy() end

    Panel.Model = nil

    local info = BuildEng.Info

    if not info then return end

    local c = info.ocenter or buildCenter(info)

    local model = Instance.new("Model")

    model.Name = "PanelPreview"

    local n = #info.items

    local step = math.max(1, math.ceil(n / 2500))

    local iter = 0

    for i = 1, n, step do

        local it = info.items[i]

        local part = Instance.new("Part")

        part.Name = it.kind

        part.Size = it.size

        part.CFrame = CFrame.new(it.cf.Position - c) * it.cf.Rotation

        part.Anchored = true

        part.CanCollide = false

        part.CanQuery = false

        part.CanTouch = false

        part.Material = Enum.Material.SmoothPlastic

        part.Color = it.color

        part.Transparency = 0.15

        part.Parent = model

        iter = iter + 1

        if iter % 300 == 0 then task.wait() end

    end

    model.Parent = Panel.World

    Panel.Model = model

    local dx, dy, dz = info.hi[1] - info.lo[1], info.hi[2] - info.lo[2], info.hi[3] - info.lo[3]

    Panel.Radius = math.max(8, math.sqrt(dx * dx + dy * dy + dz * dz) / 2)

end

local function updatePanelInfo()

    if not Panel.Frame then return end

    local info = BuildEng.Info

    if Panel.InfoLabel then

        if info then

            Panel.InfoLabel.Text = (BuildEng.Name or "?") .. " · деталей " .. info.parts .. " · связей " .. info.links

        else

            Panel.InfoLabel.Text = "Файл не выбран"

        end

    end

    if Panel.NeedLabel then

        Panel.NeedLabel.Text = needText(info)

    end

end

local function setPanelVisible(v)

    buildPreviewPanel()

    if not Panel.Frame then return end

    Panel.Visible = v and true or false

    Panel.Frame.Visible = Panel.Visible

    if Panel.Visible then

        rebuildPanelPreview()

        updatePanelInfo()

    end

end

function buildPreviewPanel()

    if Panel.Frame then return end

    local gui = NebWindow.Gui

    if not gui then return end

    local fr = Instance.new("Frame")

    fr.Name = "BuilderPanel"

    fr.AnchorPoint = Vector2.new(1, 0.5)

    fr.Position = UDim2.new(1, -14, 0.5, 0)

    fr.Size = UDim2.fromOffset(304, 452)

    fr.BackgroundColor3 = Theme.Panel

    fr.BorderSizePixel = 0

    fr.ZIndex = 40

    panelCorner(fr, 14)

    local stroke = Instance.new("UIStroke")

    stroke.Color, stroke.Thickness = Theme.Stroke, 1

    stroke.Parent = fr

    Panel.Frame = fr

    local header = Instance.new("TextButton")

    header.Name = "PanelHeader"

    header.Size = UDim2.new(1, 0, 0, 36)

    header.BackgroundTransparency = 1

    header.AutoButtonColor = false

    header.Text = ""

    header.ZIndex = 41

    header.Parent = fr

    local title = Instance.new("TextLabel")

    title.BackgroundTransparency = 1

    title.Font, title.TextSize, title.TextColor3 = Enum.Font.GothamBold, 13, Theme.Text

    title.TextXAlignment = Enum.TextXAlignment.Left

    title.Text = "Предпросмотр постройки"

    title.Position = UDim2.new(0, 12, 0, 8)

    title.Size = UDim2.new(1, -50, 0, 18)

    title.ZIndex = 42

    title.Parent = fr

    local closeBtn = Instance.new("TextButton")

    closeBtn.Name = "PanelClose"

    closeBtn.Position = UDim2.new(1, -34, 0, 6)

    closeBtn.Size = UDim2.new(0, 24, 0, 24)

    closeBtn.BackgroundColor3 = Theme.Panel

    closeBtn.BorderSizePixel = 0

    closeBtn.AutoButtonColor = false

    closeBtn.Font, closeBtn.TextSize, closeBtn.TextColor3 = Enum.Font.GothamBold, 12, Theme.Text

    closeBtn.Text = "X"

    closeBtn.ZIndex = 42

    panelCorner(closeBtn, 7)

    closeBtn.Parent = fr

    closeBtn.MouseButton1Click:Connect(function()

        Panel.Visible = false

        fr.Visible = false

        if panelToggle then panelToggle:SetValue(false) end

    end)

    local dragging, dragStart, startPos = false, nil, nil

    header.InputBegan:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true

            dragStart = input.Position

            startPos = fr.Position

        end

    end)

    UserInputService.InputChanged:Connect(function(input)

        if dragging and dragStart and startPos

            and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then

            local delta = input.Position - dragStart

            fr.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,

                startPos.Y.Scale, startPos.Y.Offset + delta.Y)

        end

    end)

    UserInputService.InputEnded:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then

            dragging = false

        end

    end)

    local vp = Instance.new("ViewportFrame")

    vp.Name = "PreviewViewport"

    vp.Position = UDim2.new(0, 10, 0, 42)

    vp.Size = UDim2.new(1, -20, 0, 216)

    vp.BackgroundColor3 = Theme.Background

    vp.BorderSizePixel = 0

    vp.ZIndex = 41

    panelCorner(vp, 10)

    vp.Parent = fr

    local world = Instance.new("WorldModel")

    world.Parent = vp

    local cam = Instance.new("Camera")

    cam.FieldOfView = 50

    cam.Parent = vp

    vp.CurrentCamera = cam

    Panel.Viewport, Panel.World, Panel.Cam = vp, world, cam

    local function plabel(y, h, bold)

        local l = Instance.new("TextLabel")

        l.BackgroundTransparency = 1

        l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham

        l.TextSize = bold and 12 or 11

        l.TextColor3 = bold and Theme.Text or Theme.Muted

        l.TextXAlignment = Enum.TextXAlignment.Left

        l.TextYAlignment = Enum.TextYAlignment.Top

        l.TextWrapped = true

        l.Position = UDim2.new(0, 12, 0, y)

        l.Size = UDim2.new(1, -24, 0, h)

        l.ZIndex = 41

        l.Parent = fr

        return l

    end

    Panel.InfoLabel = plabel(266, 32, true)

    Panel.InfoLabel.Text = "Файл не выбран"

    Panel.NeedLabel = plabel(300, 84, false)

    Panel.NeedLabel.Text = "…"

    Panel.StatusLabel = plabel(388, 34, false)

    Panel.StatusLabel.Text = ""

    local startB = Instance.new("TextButton")

    startB.Name = "PanelStart"

    startB.Position = UDim2.new(0, 10, 1, -44)

    startB.Size = UDim2.new(0.5, -15, 0, 32)

    startB.BackgroundColor3 = Theme.Text

    startB.BorderSizePixel = 0

    startB.AutoButtonColor = false

    startB.Font, startB.TextSize, startB.TextColor3 = Enum.Font.GothamBold, 13, Theme.Background

    startB.Text = "Стройка"

    startB.ZIndex = 42

    panelCorner(startB, 9)

    startB.Parent = fr

    startB.MouseButton1Click:Connect(function() task.spawn(runBuild) end)

    local stopB = Instance.new("TextButton")

    stopB.Name = "PanelStop"

    stopB.Position = UDim2.new(0.5, 5, 1, -44)

    stopB.Size = UDim2.new(0.5, -15, 0, 32)

    stopB.BackgroundColor3 = Theme.Panel

    stopB.BorderSizePixel = 0

    stopB.AutoButtonColor = false

    stopB.Font, stopB.TextSize, stopB.TextColor3 = Enum.Font.GothamBold, 13, Theme.Text

    stopB.Text = "Стоп"

    stopB.ZIndex = 42

    panelCorner(stopB, 9)

    stopB.Parent = fr

    stopB.MouseButton1Click:Connect(function() BuildEng.Stop = true end)

    fr.Parent = gui

    fr.Visible = false

end

task.spawn(function()

    while true do

        task.wait()

        if Panel.Visible and Panel.Frame and Panel.Frame.Visible and Panel.Model and Panel.Cam then

            local t = os.clock() * 0.35

            local r = (Panel.Radius or 20) * 1.5

            local pos = Vector3.new(math.sin(t) * r, (Panel.Radius or 20) * 0.85 + 4, math.cos(t) * r)

            Panel.Cam.CFrame = CFrame.new(pos, Vector3.zero)

        end

    end

end)

-- диагностика тулзов: ставит один блок и проверяет размер/краску/прозрачность вживую

local function testBuildTools()

    task.spawn(function()

        local lines = { "Диагностика тулзов:" }

        local function dl(t)

            table.insert(lines, t)

            if #lines > 14 then table.remove(lines, 2) end

            buildStatus(table.concat(lines, "\n"))

            print("[BABFT-DIAG] " .. t)

        end

        local zone = myZone()

        local root = myBlocksFolder()

        if not zone then dl("FAIL: нет зоны участка") return end

        dl("игрок=" .. tostring(LP and LP.Name) .. " зона=" .. tostring(zone.Name))

        dl("моя папка блоков: " .. (root and fullName(root) or "НЕТ"))

        local broot = blocksRoot()

        if broot then

            local names = {}

            for _, f in ipairs(broot:GetChildren()) do table.insert(names, tostring(f.Name)) end

            dl("папки в Blocks: " .. table.concat(names, ", "))

        else

            dl("нет workspace.Blocks")

        end

        for _, tn in ipairs({ "BuildingTool", "ScalingTool", "PaintingTool", "PropertiesTool", "DeleteTool" }) do

            local t = findTool(tn)

            if t then

                dl(tn .. ": есть, родитель=" .. tostring(t.Parent and t.Parent.Name))

            else

                dl(tn .. ": НЕ НАЙДЕН")

            end

        end

        local spot = zone.CFrame * CFrame.new(0, 8, 0)

        dl(string.format("точка теста: %.1f, %.1f, %.1f", spot.Position.X, spot.Position.Y, spot.Position.Z))

        local snap = snapshotBlockModels()

        local wsSnap = {}

        for _, c in ipairs(WS:GetChildren()) do wsSnap[c] = true end

        local bt = equipTool("BuildingTool")

        local brf = bt and bt:FindFirstChild("RF")

        if not brf then dl("FAIL: нет BuildingTool.RF") return end

        dl("BuildingTool в персонаже: " .. tostring(bt and bt.Parent == LP.Character))

        local d = LP and LP.Data and LP.Data:FindFirstChild("WoodBlock")

        local woodBefore = bodVal("WoodBlock")

        local woodAvailBefore = bodAvail("WoodBlock")

        local okI, r1, r2 = invokeLogged(nil, function()

            return brf:InvokeServer("WoodBlock", d and d.Value or 1, nil, nil, guiAnchorValue(), spot, false, guiMakeBindsValue())

        end)

        dl(string.format("вызов постановки: ok=%s ret=%s/%s", tostring(okI), tostring(r1), tostring(r2)))

        local model = nil

        if typeof(r1) == "Instance" and r1:IsA("Model") then model = r1 end

        local t0 = os.clock()

        while os.clock() - t0 < 12 and not model do

            model = findNewBlockModel(snap, "WoodBlock", spot.Position)

            if not model then task.wait(0.25) end

        end

        if not model then

            dl("постановка: FAIL — новой модели в workspace.Blocks нет за 12 сек")

            dl(string.format("WoodBlock raw: %s -> %s; available (Value-Used): %.3f -> %.3f",

                tostring(woodBefore), tostring(bodVal("WoodBlock")), woodAvailBefore, bodAvail("WoodBlock")))

            for _, c in ipairs(WS:GetChildren()) do

                if not wsSnap[c] and c.Name == "WoodBlock" then

                    dl("НО: новый WoodBlock появился прямо в workspace: " .. fullName(c))

                end

            end

            dl("пришлите эти строки — по ним видно, что ответил сервер")

            return

        end

        local pp0 = modelPP(model)

        dl("постановка: OK найдена: " .. fullName(model))

        dl(string.format("позиция: %.1f, %.1f, %.1f размер: %s", pp0 and pp0.Position.X or -1, pp0 and pp0.Position.Y or -1, pp0 and pp0.Position.Z or -1, pp0 and tostring(pp0.Size) or "?"))

        indexReset()

        local claimed = indexFind("WoodBlock", spot.Position, 10)

        dl(claimed and "захват по позиции: OK" or "захват по позиции: FAIL (но модель найдена по снимку)")

        -- Scaling

        local st = equipTool("ScalingTool")

        local srf = st and st:FindFirstChild("RF")

        local scaleOk = false

        if srf then

            local function tryScale(arg, label)

                local pp = modelPP(model)

                local cf = pp and pp.CFrame or spot

                local okS, sr1, sr2 = invokeLogged(nil, function() return srf:InvokeServer(arg, Vector3.new(6, 3, 3), cf) end)

                task.wait(0.6)

                local pp2 = modelPP(model)

                local good = pp2 and math.abs(pp2.Size.X - 6) < 0.05

                dl(string.format("scaling(%s): ok=%s ret=%s/%s размерOK=%s", label, tostring(okS), tostring(sr1), tostring(sr2), tostring(good)))

                return good

            end

            scaleOk = tryScale(model, "модель")

            if not scaleOk then

                local pp = modelPP(model)

                if pp then scaleOk = tryScale(pp, "part") end

            end

        else

            dl("scaling: нет ScalingTool.RF")

        end

        dl(scaleOk and "размер: OK" or "размер: FAIL (ScalingTool)")

        -- Painting

        local pt = equipTool("PaintingTool")

        local prf = pt and pt:FindFirstChild("RF")

        local paintOk = false

        if prf then

            local red = Color3.fromRGB(255, 0, 0)

            local function tryPaint(arg, label)

                local okP, pr1 = invokeLogged(nil, function() return prf:InvokeServer({ { arg, red } }) end)

                task.wait(0.6)

                local pp = modelPP(model)

                local c = pp and pp.Color

                local good = c and c.R > 0.9 and c.G < 0.1

                dl(string.format("painting(%s): ok=%s ret=%s краскаOK=%s", label, tostring(okP), tostring(pr1), tostring(good)))

                return good

            end

            paintOk = tryPaint(model, "модель")

            if not paintOk then

                local pp = modelPP(model)

                if pp then paintOk = tryPaint(pp, "part") end

            end

        else

            dl("painting: нет PaintingTool.RF")

        end

        dl(paintOk and "краска: OK" or "краска: FAIL (PaintingTool)")

        -- Properties transparency

        local prt = equipTool("PropertiesTool")

        local trf = prt and prt:FindFirstChild("SetPropertieRF")

        if trf then

            local okT, tr1 = invokeLogged(nil, function() return trf:InvokeServer("Transparency", { model }, "50") end)

            task.wait(0.6)

            local tr = 0

            pcall(function() tr = tonumber(model:GetAttribute("Transparency")) or 0 end)

            local pp = modelPP(model)

            dl(string.format("прозрачность: вызов ok=%s ret=%s атрибут=%s partTransparency=%s", tostring(okT), tostring(tr1), tostring(tr), tostring(pp and pp.Transparency)))

        else

            dl("прозрачность: нет PropertiesTool.SetPropertieRF")

        end

        local dt = equipTool("DeleteTool")

        local drf = dt and dt:FindFirstChild("RF")

        if drf then

            invokeLogged("delete", function() return drf:InvokeServer(model) end)

        end

        task.wait(0.8)

        dl(model.Parent == nil and "тестовый блок удалён" or "тестовый блок НЕ удалился (остался на участке)")

        dl("готово. Если выше есть FAIL — пришлите все строки [BABFT-DIAG]")

    end)

end

local buildFilesByName = {}

local function fileSizeText(path)

    if readfile then

        local ok, data = pcall(readfile, path)

        if ok and type(data) == "string" then

            return string.format("%.1f KB", #data / 1024)

        end

    end

    return "?"

end

local function refreshBuildList()

    ensureFolder("builds")

    buildFilesByName = {}

    local items, seenPath = {}, {}

    local function scan(dir)

        for _, f in ipairs(listDirFiles(dir)) do

            local low = f.name:lower()

            if low:sub(-6) == ".build" or low:sub(-5) == ".json" or low:sub(-4) == ".asu" or low:sub(-4) == ".lua" then

                if not seenPath[f.path] then

                    seenPath[f.path] = true

                    buildFilesByName[f.name] = f.path

                    table.insert(items, { Title = f.name, Subtitle = dir .. " \194\183 " .. fileSizeText(f.path), Value = f.path })

                end

            end

        end

    end

    scan("builds")

    scan("Butter-Builds")

    table.sort(items, function(a, b) return a.Title:lower() < b.Title:lower() end)

    if buildFileList then buildFileList:SetItems(items) end

    if #items == 0 then

        buildStatus("В builds/ нет файлов построек (.Build/.json/.asu/.lua). Положите файлы в папку builds в workspace исполнителя.")

    else

        buildStatus(string.format("Файлов построек: %d. Кликните файл в списке — откроется предпросмотр.", #items))

    end

    return items

end

-- трансформации постройки: масштаб + замена одного вида блока на другой

local replaceFrom, replaceTo = "(нет)", "WoodBlock"

local function updateNeedLabel()

    if not buildNeedLabel then return end

    buildNeedLabel:SetText(needText(BuildEng.Info))

end

local function applyTransforms()

    local info = BuildEng.Info

    if not info then return end

    local f = BuildEng.Scale or 1

    local c = info.ocenter

    for _, it in ipairs(info.items) do

        it.kind = it.okind

        if f ~= 1 and it.ocf and c then

            it.cf = CFrame.new(c + (it.ocf.Position - c) * f) * it.ocf.Rotation

            it.size = it.osize * f

        else

            it.cf = it.ocf

            it.size = it.osize

        end

        if replaceFrom ~= "(нет)" and it.kind == replaceFrom then

            it.kind = replaceTo

        end

    end

    recomputeInfo(info)

    refreshGhostSoon()

    updateNeedLabel()

    if Panel.Visible then

        rebuildPanelPreview()

        updatePanelInfo()

    end

end

local function inventoryListItems()

    local seen, rows = {}, {}

    local function add(k)

        if not seen[k] then

            seen[k] = true

            table.insert(rows, { Title = k, Subtitle = "есть " .. bodAvail(k), Value = k })

        end

    end

    for _, k in ipairs(SHOP_ITEMS) do add(k) end

    local d = LP and LP:FindFirstChild("Data")

    if d then

        for _, ch in ipairs(d:GetChildren()) do

            if ch.Name ~= "Gold" then add(ch.Name) end

        end

    end

    table.sort(rows, function(a, b) return a.Title:lower() < b.Title:lower() end)

    return rows

end

local function doPreview()

    if not BuildEng.Path then buildStatus("Сначала выберите файл постройки в списке") return end

    buildStatus("Читаю файл…")

    task.spawn(function()

        local info, err = parseBuildFile(BuildEng.Path)

        if not info then buildStatus("Ошибка файла: " .. tostring(err)) return end

        BuildEng.Info = info

        if buildKindsList then

            local kindsSet, kindsList = {}, {}

            for _, it in ipairs(info.items) do

                if not kindsSet[it.okind] then

                    kindsSet[it.okind] = true

                    table.insert(kindsList, it.okind)

                end

            end

            local rows = {}

            for _, k in ipairs(kindsList) do

                table.insert(rows, { Title = k,

                    Subtitle = "надо " .. (info.kinds[k] or 0) .. " · есть " .. bodAvail(k), Value = k })

            end

            table.sort(rows, function(a, b) return a.Title:lower() < b.Title:lower() end)

            buildKindsList:SetItems(rows)

        end

        if replaceToList then

            replaceToList:SetItems(inventoryListItems())

        end

        applyTransforms()

        showGhost()

        updateNeedLabel()

        setPanelVisible(true)

        if panelToggle then panelToggle:SetValue(true) end

        buildStatus(string.format("%s\nБлоков: %d (деталей %d) \194\183 связей: %d",

            BuildEng.Name or BuildEng.Path, info.blocks, info.parts, info.links))

    end)

end

local saveOwner = LP and LP.Name or ""

local saveName = ""

local function refreshPlayers()

    local names = {}

    if Players then

        local ok, list = pcall(function() return Players:GetPlayers() end)

        if ok and type(list) == "table" then

            for _, p in ipairs(list) do table.insert(names, p.Name) end

        end

    end

    table.sort(names)

    if saveOwnerDropdown then saveOwnerDropdown:SetOptions(names) end

    return names

end

local function doSaveBuild()

    task.spawn(function()

        local owner = saveOwner

        if not owner or owner == "" then buildStatus("Выберите, чья постройка сохраняется") return end

        buildStatus("Снимаю постройку " .. owner .. "…")

        local tbl, n, linksOrErr = snapshotBuild(owner)

        if not tbl then buildStatus("Сохранение: " .. tostring(n)) return end

        local links = linksOrErr

        ensureFolder("builds")

        local fname = safeFileName(saveName ~= "" and saveName or (owner .. "_build"))

        local path = "builds/" .. fname .. ".Build"

        if isfile then

            local k = 1

            while isfile(path) do

                k = k + 1

                path = "builds/" .. fname .. "_" .. k .. ".Build"

            end

        end

        if writefile == nil then buildStatus("writefile недоступен в этом исполнителе") return end

        local okEnc, text = pcall(function() return B_Http:JSONEncode(tbl) end)

        if not okEnc then buildStatus("Не удалось собрать JSON файла") return end

        local okW, errW = pcall(writefile, path, text)

        if not okW then buildStatus("Не записался файл: " .. tostring(errW)) return end

        buildStatus(string.format("Сохранено: %s · деталей %d · связей %d", path, n, links))

        refreshBuildList()

    end)

end

buildStatusLabel = buildTab:AddLabel({ Name = "Автобилдер", Height = 52,

    Text = "Папка builds/ в workspace исполнителя. Клик по файлу в списке — предпросмотр постройки." })

buildNeedLabel = buildTab:AddLabel({ Name = "Нужно / есть", Height = 132, Text = "Файл не выбран." })

buildFileList = buildTab:AddList({ Name = "Файлы построек", Height = 168, Items = {},

    Callback = function(path, item)

        BuildEng.Path = path

        BuildEng.Name = item and item.Title or path

        doPreview()

    end })

buildTab:AddButton({ Name = "Обновить список файлов", ButtonText = "Обновить", Callback = refreshBuildList })

buildTab:AddButton({ Name = "Предпросмотр постройки", ButtonText = "Предпросмотр", Callback = doPreview })

buildTab:AddButton({ Name = "Скрыть предпросмотр", ButtonText = "Скрыть", Callback = function()

    clearGhost()

    buildStatus("Предпросмотр скрыт")

end })

buildTab:AddSlider({ Name = "Скорость стройки", Min = 1, Max = 10, Default = 4, Increment = 1,

    Callback = function(v) BuildEng.Speed = clampIdx(v, 1, 10) end })

buildTab:AddSlider({ Name = "Масштаб постройки", Min = 0.25, Max = 3, Default = 1, Increment = 0.05,

    Callback = function(v)

        BuildEng.Scale = math.floor(v * 20 + 0.5) / 20

        applyTransforms()

    end })

buildKindsList = buildTab:AddList({ Name = "Блоки в постройке (замена: шаг 1)", Height = 150, Items = {},

    Callback = function(kind)

        replaceFrom = kind

        applyTransforms()

        buildStatus("Замена: " .. tostring(replaceFrom) .. " → " .. tostring(replaceTo) .. " (шаг 2: выберите, на какой заменить, ниже)")

    end })

replaceToList = buildTab:AddList({ Name = "Заменить на (шаг 2)", Height = 150, Items = {},

    Callback = function(kind)

        replaceTo = kind

        applyTransforms()

        buildStatus("Замена: " .. tostring(replaceFrom) .. " → " .. tostring(replaceTo))

    end })

buildTab:AddButton({ Name = "Сбросить замену", ButtonText = "Сброс", Callback = function()

    replaceFrom = "(нет)"

    if buildKindsList then buildKindsList:ClearSelection() end

    applyTransforms()

    buildStatus("Замена блоков сброшена")

end })

buildTab:AddLabel({ Name = "Замена подсказка", Height = 40,

    Text = "Шаг 1: кликните вид в постройке. Шаг 2: кликните, на какой его заменить. Сброс — кнопка выше." })

panelToggle = buildTab:AddToggle({ Name = "Панель предпросмотра", Default = false, Callback = function(state)

    setPanelVisible(state)

end })

buildTab:AddDropdown({ Name = "Поворот", Options = { "0", "90", "180", "270" }, Default = "0",

    Callback = function(v) BuildEng.Rot = math.floor((tonumber(v) or 0) / 90) refreshGhostSoon() end })

buildTab:AddSlider({ Name = "Сдвиг X", Min = -60, Max = 60, Default = 0, Increment = 1, Callback = function(v)

    BuildEng.Offset = Vector3.new(v, BuildEng.Offset.Y, BuildEng.Offset.Z) refreshGhostSoon()

end })

buildTab:AddSlider({ Name = "Сдвиг Y", Min = -20, Max = 20, Default = 0, Increment = 1, Callback = function(v)

    BuildEng.Offset = Vector3.new(BuildEng.Offset.X, v, BuildEng.Offset.Z) refreshGhostSoon()

end })

buildTab:AddSlider({ Name = "Сдвиг Z", Min = -60, Max = 60, Default = 0, Increment = 1, Callback = function(v)

    BuildEng.Offset = Vector3.new(BuildEng.Offset.X, BuildEng.Offset.Y, v) refreshGhostSoon()

end })

buildTab:AddToggle({ Name = "Inf Blocks (dupe)", Default = false, Callback = function(state)

    BuildEng.Inf = state

end })

buildTab:AddLabel({ Name = "Inf подсказка", Height = 64,

    Text = "Inf Blocks: временный блок ставится на Y=-250000, ScalingTool получает размер/CFrame, DeleteTool удаляет его. Запас проверяется как Value - Used; недостаток останавливает стройку. Ориентир luau.pro — минимум 5 масштабируемых блоков, но сервер может отличаться." })

buildTab:AddButton({ Name = "Стройка", ButtonText = "СТАРТ", Callback = function() task.spawn(runBuild) end })

buildTab:AddButton({ Name = "Остановить стройку", ButtonText = "Стоп", Callback = function()

    BuildEng.Stop = true

    buildStatus("Останавливаю стройку…")

end })

buildTab:AddButton({ Name = "Диагностика тулзов", ButtonText = "Тест", Callback = testBuildTools })

buildTab:AddLabel({ Name = "Сохранение", Height = 40,

    Text = "Снять постройку с участка (своей или чужой команды) и сохранить в builds/*.Build (формат Butter)." })

saveOwnerDropdown = buildTab:AddDropdown({ Name = "Чья постройка", Options = { LP and LP.Name or "?" },

    Default = LP and LP.Name or nil,

    Callback = function(v) saveOwner = v end })

buildTab:AddButton({ Name = "Обновить игроков", ButtonText = "Обновить", Callback = refreshPlayers })

saveNameBox = buildTab:AddTextBox({ Name = "Имя файла", Placeholder = "my_boat", Default = "",

    Callback = function(t) saveName = t end })

buildTab:AddButton({ Name = "Сохранить постройку", ButtonText = "Сохранить", Callback = doSaveBuild })

----------------------------------------------------------------------

-- FARM: стадии 1..10 → сундук, цель/ETA/статистика, отключение рендера

----------------------------------------------------------------------

local function stagesNormal()

    local bs = WS:FindFirstChild("BoatStages")

    return bs and bs:FindFirstChild("NormalStages") or nil

end

local function teleportCharTo(cf)

    local hrp = getHRP()

    if not hrp or not cf then return false end

    local dist = (hrp.Position - cf.Position).Magnitude

    local dur = math.max(0.4, math.min(2.5, dist / 220))

    local tw = TweenService:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = cf })

    tw:Play()

    tw.Completed:Wait()

    return true

end

-- платформа под ногами на время ожидания стадии: без неё персонаж падает с DarknessPart в воду

local farmPlatform = nil

local function ensureFarmPlatform()

    if farmPlatform and farmPlatform.Parent then return farmPlatform end

    local p = Instance.new("Part")

    p.Name = "NebulaFarmPlatform"

    p.Size = Vector3.new(24, 1, 24)

    p.Anchored = true

    p.CanCollide = true

    p.CanQuery = false

    p.Transparency = 1

    p.Material = Enum.Material.SmoothPlastic

    p.Parent = WS

    farmPlatform = p

    return p

end

local function destroyFarmPlatform()

    if farmPlatform then

        pcall(function() farmPlatform:Destroy() end)

        farmPlatform = nil

    end

end

-- мгновенный телепорт (не твин по прямой через воду) + платформа под ногами + сброс скорости

local function farmTeleportTo(cf)

    local hrp = getHRP()

    if not hrp or not cf then return false end

    local ok = pcall(function()

        hrp.CFrame = cf

        hrp.AssemblyLinearVelocity = Vector3.zero

        hrp.AssemblyAngularVelocity = Vector3.zero

    end)

    if not ok then return false end

    local plat = ensureFarmPlatform()

    pcall(function()

        plat.CFrame = CFrame.new(hrp.Position - Vector3.new(0, 4, 0))

    end)

    return true

end

local function farmWait(sec)

    local t0 = os.clock()

    while Farm.Enabled do

        local left = sec - (os.clock() - t0)

        if left <= 0 then break end

        task.wait(math.min(0.1, left))

    end

    return Farm.Enabled

end

local function waitCharacterAlive(timeout)

    local t0 = os.clock()

    while Farm.Enabled and os.clock() - t0 < (timeout or 20) do

        local hrp = getHRP()

        local hum = getHumanoid()

        if hrp and hum and hum.Health > 0 then return true end

        task.wait(0.2)

    end

    return false

end

local darknessSaved = {}

local function setDarknessOff(off)

    local normal = stagesNormal()

    if not normal then return end

    for i = 1, 10 do

        local st = normal:FindFirstChild("CaveStage" .. i)

        local dp = st and st:FindFirstChild("DarknessPart")

        if dp and dp:IsA("BasePart") then

            if off then

                if darknessSaved[dp] == nil then darknessSaved[dp] = dp.Transparency end

                dp.Transparency = 1

            elseif darknessSaved[dp] ~= nil then

                dp.Transparency = darknessSaved[dp]

            end

        end

    end

end

local stagesRenderSaved = {}

local function setStagesRenderOff(off)

    local normal = stagesNormal()

    if not normal then return end

    local n = 0

    for _, d in ipairs(normal:GetDescendants()) do

        if d:IsA("BasePart") then

            if off then

                if stagesRenderSaved[d] == nil then stagesRenderSaved[d] = d.Transparency end

                d.Transparency = 1

            elseif stagesRenderSaved[d] ~= nil then

                d.Transparency = stagesRenderSaved[d]

            end

        end

        n = n + 1

        if n % 2000 == 0 then task.wait() end

    end

end

local fpsSaved = {}

local function setFpsBoost(on)

    if on then

        pcall(function() Lighting.GlobalShadows = false end)

        local n = 0

        for _, d in ipairs(WS:GetDescendants()) do

            if d:IsA("BasePart") and d.CastShadow then

                if fpsSaved[d] == nil then fpsSaved[d] = true end

                d.CastShadow = false

            end

            n = n + 1

            if n % 3000 == 0 then task.wait() end

        end

    else

        pcall(function() Lighting.GlobalShadows = true end)

        for d in pairs(fpsSaved) do

            if d.Parent then d.CastShadow = true end

        end

        fpsSaved = {}

    end

end

local function farmChest()

    local normal = stagesNormal()

    local endPart = normal and normal:FindFirstChild("TheEnd")

    local chest = endPart and endPart:FindFirstChild("GoldenChest")

    local trigger = chest and chest:FindFirstChild("Trigger") or chest

    if not trigger then return false end

    local beforeChar = LP and LP.Character

    local goldBefore = curGold()

    local t0 = os.clock()

    local attempts = 0

    while Farm.Enabled and os.clock() - t0 < 8 do

        if LP and LP.Character ~= beforeChar then return true end

        if farmTeleportTo(trigger.CFrame) then

            attempts = attempts + 1

        end

        task.wait(0.1)

        if LP and LP.Character ~= beforeChar then return true end

        if curGold() > goldBefore then return true end

        if attempts >= 5 then

            local dayChanged = false

            pcall(function() dayChanged = Lighting.ClockTime ~= 14 end)

            if dayChanged then return true end

        end

    end

    if attempts >= 5 and Farm.Enabled then

        local hrp = getHRP()

        if hrp then

            pcall(function()

                if firetouchinterest then firetouchinterest(hrp, trigger, 0) end

            end)

        end

        task.wait(0.8)

    end

    return (LP and LP.Character ~= beforeChar) or curGold() > goldBefore

end

function Farm.ClaimStageGold(stage)

    -- Asu-like заявка золота: server сам решает, сколько начислить за стену.

    local remote = WS:FindFirstChild("ClaimRiverResultsGold")

    if not remote then

        local ok, found = pcall(function()

            return WS:WaitForChild("ClaimRiverResultsGold", 2)

        end)

        remote = ok and found or nil

    end

    if not remote then

        print("[BABFT] farm claim stage " .. tostring(stage) .. ": ClaimRiverResultsGold not found")

        return false

    end

    local before = curGold()

    print("[BABFT] farm claim stage " .. tostring(stage) .. " remote=" .. fullName(remote))

    local ok, r1, r2, r3 = pcall(function() return remote:FireServer() end)

    print(string.format("[BABFT] farm claim stage %s call ok=%s ret=%s/%s/%s",

        tostring(stage), tostring(ok), tostring(r1), tostring(r2), tostring(r3)))

    if not ok then

        print("[BABFT] farm claim stage " .. tostring(stage) .. " error: " .. tostring(r1))

        return false

    end

    local t0 = os.clock()

    while curGold() <= before and os.clock() - t0 < 1 do

        task.wait(0.05)

    end

    local gain = math.max(0, curGold() - before)

    print(string.format("[BABFT] farm claim stage %s: gold +%d", tostring(stage), gain))

    return gain > 0

end

function Farm.Loop()

    if Farm.Running then return end

    Farm.Running = true

    Farm.StartGold = curGold()

    Farm.StartTime = os.clock()

    while Farm.Enabled do

        local runStart = os.clock()

        local runGoldBefore = curGold()

        local okRun, errRun = pcall(function()

            for i = 1, 10 do

                if not Farm.Enabled then return end

                Farm.Stage = "Стадия " .. i .. " /10"

                local normal = stagesNormal()

                local st = normal and normal:FindFirstChild("CaveStage" .. i)

                local dp = st and st:FindFirstChild("DarknessPart")

                if not dp then error("нет DarknessPart стадии " .. i) end

                if not farmTeleportTo(dp.CFrame) then error("не удалось телепортироваться к стадии " .. i) end

                -- Asu ждёт загрузку стены перед заявкой ClaimRiverResultsGold.

                farmWait(math.max(1.5, Farm.StageTime))

                if not Farm.Enabled then return end

                Farm.ClaimStageGold(i)

            end

            if not Farm.Enabled then return end

            Farm.Stage = "Сундук"

            farmChest()

            Farm.ClaimStageGold("chest")

            Farm.Stage = "Возврат к участку"

            local beforeChar = LP and LP.Character

            local t0 = os.clock()

            while Farm.Enabled and LP and LP.Character == beforeChar and os.clock() - t0 < 10 do

                task.wait(0.2)

            end

            if Farm.Enabled then

                if LP and LP.Character ~= beforeChar then

                    waitCharacterAlive(20)

                else

                    -- Если игра не телепортировала после сундука — возвращаемся сами,

                    -- не останавливаем цикл и не убиваем персонажа за стадию.

                    local zone = myZone()

                    if zone then farmTeleportTo(zone.CFrame * CFrame.new(0, 5, 0)) end

                    farmWait(1)

                end

            end

        end)

        if not okRun then

            Farm.Fails = (Farm.Fails or 0) + 1

            print("[BABFT] farm run error: " .. tostring(errRun) .. " (fails=" .. tostring(Farm.Fails) .. ")")

            if Farm.Enabled then

                waitCharacterAlive(15)

                farmWait(2)

            end

        elseif Farm.Enabled then

            local totalGain = math.max(0, curGold() - runGoldBefore)

            if totalGain > 0 then

                local dt = math.max(1, os.clock() - runStart)

                Farm.Runs = Farm.Runs + 1

                Farm.LastGain = totalGain

                if totalGain > Farm.BestGain then Farm.BestGain = totalGain end

                local rateNow = totalGain / dt

                if Farm.Rate <= 0 then Farm.Rate = rateNow

                else Farm.Rate = Farm.Rate * 0.65 + rateNow * 0.35 end

                print(string.format("[BABFT] farm cycle #%d done: gain=%d gold=%d", Farm.Runs, totalGain, curGold()))

                local goalDone = Farm.Goal and Farm.Goal > 0 and Farm.StartGold < Farm.Goal and curGold() >= Farm.Goal

                if goalDone then

                    Farm.Enabled = false

                    Farm.Stage = "Цель достигнута"

                    if farmToggle and farmToggle.SetValue then

                        task.spawn(function() farmToggle:SetValue(false) end)

                    end

                end

            else

                Farm.Fails = (Farm.Fails or 0) + 1

                print("[BABFT] farm cycle gain=0 (fails=" .. tostring(Farm.Fails) .. ")")

                waitCharacterAlive(15)

                farmWait(2)

            end

            Farm.Stage = "Пауза"

            farmWait(1)

        end

    end

    destroyFarmPlatform()

    Farm.Stage = "—"

    Farm.Running = false

end

----------------------------------------------------------------------

-- КООП-ФАРМ: Cake-стул за пользователем + полёт к другому игроку и зигзаг

----------------------------------------------------------------------

local Coop = { Enabled = false, Running = false, Runs = 0, LastError = nil, Status = "выкл", Contraption = nil, HomeCF = nil, TargetName = "", StatusLabel = nil, SetFly = nil, FlyTarget = nil, FlyTargetPlayer = nil, FlyTargetSeat = nil, Braking = false, MotionBlocked = false, Zigzag = false, ZigzagBase = nil, ZigzagIndex = 0, FlightSpeed = 140, ApproachTimeoutMax = 300, LastApproachReason = nil, LastApproachDistance = 0, StopReason = nil, PropertyToggled = {}, WatchedModels = {} }

function Coop.SetStatus(t)

    Coop.Status = t

    if Coop.StatusLabel then Coop.StatusLabel:SetText("Кооп: " .. t) end

end

function Coop.Wait(sec)

    local t0 = os.clock()

    while Coop.Enabled do

        local left = sec - (os.clock() - t0)

        if left <= 0 then break end

        task.wait(math.min(0.1, left))

    end

    return Coop.Enabled

end

function Coop.WaitAlive(timeout)

    local t0 = os.clock()

    while Coop.Enabled and os.clock() - t0 < (timeout or 20) do

        local hrp = getHRP()

        local hum = getHumanoid()

        if hrp and hum and hum.Health > 0 then return true end

        task.wait(0.2)

    end

    return false

end

function Coop.FindPlayer(name)

    if not name or name == "" or not LP then return nil end

    if name == LP.Name then return LP end

    local low = tostring(name):lower()

    for _, p in ipairs(Players:GetChildren()) do

        if p.Name == name or p.DisplayName == name then return p end

    end

    for _, p in ipairs(Players:GetChildren()) do

        if p.Name:lower() == low or tostring(p.DisplayName):lower() == low then return p end

    end

    return nil

end

function Coop.ChestTrigger()

    local normal = stagesNormal()

    local endPart = normal and normal:FindFirstChild("TheEnd")

    local chest = endPart and endPart:FindFirstChild("GoldenChest")

    return chest and chest:FindFirstChild("Trigger") or chest

end

function Coop.PlaceBlock(kind, cf, anchored, noEquip)

    local bt = noEquip and findTool("BuildingTool") or equipTool("BuildingTool")

    local rf = bt and bt:FindFirstChild("RF")

    if not rf then return nil end

    local snap = snapshotBlockModels()

    local d = LP and LP.Data and LP.Data:FindFirstChild(kind)

    local okI = pcall(function()

        local anchorArg = anchored

        if anchorArg == nil then anchorArg = guiAnchorValue() end

        return rf:InvokeServer(kind, d and d.Value or 1, nil, nil, anchorArg, cf, false, guiMakeBindsValue())

    end)

    if not okI then return nil end

    local model, t0 = nil, os.clock()

    while os.clock() - t0 < 5 and not model and Coop.Enabled do

        model = findNewBlockModel(snap, kind, cf.Position)

        if not model then task.wait(0.15) end

    end

    return model

end

function Coop.PlaceSeat(cf, anchored)

    local model = Coop.PlaceBlock("Seat", cf, anchored)

    if not model then model = Coop.PlaceBlock("CarSeat", cf, anchored) end

    if not model then model = Coop.PlaceBlock("Chair", cf, anchored) end

    if not model then return nil end

    local part = nil

    pcall(function()

        part = model:FindFirstChildWhichIsA("Seat", true)

        if not part then part = model:FindFirstChildWhichIsA("VehicleSeat", true) end

    end)

    if not part then part = modelPP(model) end

    if not part then return nil end

    if not part:IsA("Seat") and not part:IsA("VehicleSeat") then return nil end

    local homeCF = cf

    pcall(function() homeCF = model:GetPivot() end)

    return { model = model, part = part, homeCF = homeCF }

end

function Coop.AirCF(player)

    local char = player and player.Character

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    local zone = myZone()

    -- BuildingTool rejects placements outside the team zone. Use the zone's

    -- X/Z even when the player is currently standing on the river.

    if not zone then return nil end

    local pos = hrp and hrp.Position or nil

    local zonePos = nil

    local okZone, zp = pcall(function() return zone.Position end)

    if okZone and zp then zonePos = zp end

    if not zonePos then return nil end

    local basePos = zonePos

    local originY = math.max(basePos.Y, pos and pos.Y or basePos.Y) + 300

    local origin = Vector3.new(basePos.X, originY, basePos.Z)

    local hit = nil

    local okRay, ray = pcall(function()

        local params = RaycastParams.new()

        params.FilterType = Enum.RaycastFilterType.Exclude

        params.IgnoreWater = true

        if char then params:AddToFilter(char) end

        return WS:Raycast(origin, Vector3.new(0, -500, 0), params)

    end)

    if okRay then hit = ray end

    local groundY = hit and hit.Position.Y or basePos.Y

    -- Keep the seat airborne for the initial sit/Cake contact, but never use

    -- the river/player X/Z as its placement origin. No support block is built.

    local y = math.max(basePos.Y + 45, groundY + 45)

    local result = CFrame.new(basePos.X, y, basePos.Z)

    local function vecText(v)

        return v and string.format("(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z) or "nil"

    end

    print(string.format("[BABFT] coop air origin zone=%s player=%s requested=%s groundY=%.2f",

        vecText(zonePos), vecText(pos), vecText(result.Position), groundY))

    return result

end

function Coop.PropertyRF()

    -- Match the autobuilder: equip the real tool, then use its RF. Do not

    -- substitute a replicated or StarterGear clone when it is not equipped.

    local pt = equipTool("PropertiesTool")

    local rf = pt and pt:FindFirstChild("SetPropertieRF")

    if rf then

        print("[BABFT] coop property RF selected: " .. fullName(rf))

    else

        print("[BABFT] coop equipped PropertiesTool.SetPropertieRF not found")

    end

    return rf

end

function Coop.PropertyName(model, wanted)

    -- Use the exact names used by the autobuilder's stageAnchoredPass and

    -- stagePropsPass. In particular, Anchored is not Anchor. The client module

    -- require is not reliable in this executor and is not needed for these two

    -- boolean calls.

    if wanted == "Anchored" or wanted == "Collision" then return wanted end

    return wanted

end

function Coop.ModelPropertyOn(model, property)

    if not model then return false end

    local function partOn(part)

        if not part or not part:IsA("BasePart") then return false end

        if property == "Anchored" then return part.Anchored end

        if property == "Collision" then return part.CanCollide end

        return false

    end

    local pp = modelPP(model)

    if partOn(pp) then return true end

    for _, d in ipairs(model:GetDescendants()) do

        if partOn(d) then return true end

    end

    return false

end

function Coop.ServerToggleList(models, property)

    local list = {}

    Coop.PropertyToggled = Coop.PropertyToggled or {}

    for _, m in ipairs(models or {}) do

        if m and m.Parent then

            local flags = Coop.PropertyToggled[m]

            if not flags then

                flags = {}

                Coop.PropertyToggled[m] = flags

            end

            -- A boolean property is a toggle, never a set-true/set-false call.

            -- If a previous request was not confirmed, do not toggle it back on.

            if not flags[property] then table.insert(list, m) end

        end

    end

    if #list == 0 then return true end

    -- Coop.PropertyRF equips PropertiesTool before selecting its RF, exactly

    -- like the autobuilder's property stages.

    local rf = Coop.PropertyRF()

    if not rf then

        print("[BABFT] coop property " .. property .. ": SetPropertieRF not found")

        return false

    end

    -- Mark before invoking: even a timeout must not cause a second toggle later.

    for _, m in ipairs(list) do Coop.PropertyToggled[m][property] = true end

    -- PropertiesLS uses InvokeServer(Name, models) for boolean properties.

    local ok, r1, r2, r3 = pcall(function() return rf:InvokeServer(property, list) end)

    print(string.format("[BABFT] coop %s rf=%s ret=%s/%s/%s ok=%s", property,

        fullName(rf), tostring(r1), tostring(r2), tostring(r3), tostring(ok)))

    if not ok or r1 == false then

        print("[BABFT] coop property " .. property .. " failed: " .. tostring(r1))

        return false

    end

    local modelNames = {}

    for _, m in ipairs(list) do table.insert(modelNames, tostring(m and m.Name or "nil")) end

    print(string.format("[BABFT] coop %s requested for %d model(s): %s", property, #list, table.concat(modelNames, ", ")))

    return true

end

function Coop.ServerToggle(models, property)

    return Coop.ServerToggleList(models, property)

end

function Coop.ModelFlags(model)

    local anchored, collision = false, false

    if not model then return true, true end

    local pp = modelPP(model)

    if pp then

        anchored = pp.Anchored

        collision = pp.CanCollide

    end

    for _, d in ipairs(model:GetDescendants()) do

        if d:IsA("BasePart") then

            anchored = anchored or d.Anchored

            collision = collision or d.CanCollide

        end

    end

    return anchored, collision

end

function Coop.ModelsFree(models)

    for _, m in ipairs(models or {}) do

        if not m or not m.Parent then return false end

        if Coop.ModelPropertyOn(m, "Anchored") then return false end

        if Coop.ModelPropertyOn(m, "Collision") then return false end

    end

    return true

end

function Coop.FreeModels(models)

    local anchoredGroups, collisionGroups = {}, {}

    for _, m in ipairs(models or {}) do

        if m and m.Parent then

            if Coop.ModelPropertyOn(m, "Anchored") then

                local name = Coop.PropertyName(m, "Anchored")

                anchoredGroups[name] = anchoredGroups[name] or {}

                table.insert(anchoredGroups[name], m)

            end

            if Coop.ModelPropertyOn(m, "Collision") then

                local name = Coop.PropertyName(m, "Collision")

                collisionGroups[name] = collisionGroups[name] or {}

                table.insert(collisionGroups[name], m)

            end

        end

    end

    local okA, okC = true, true

    for name, list in pairs(anchoredGroups) do

        if not Coop.ServerToggleList(list, name) then okA = false end

    end

    for name, list in pairs(collisionGroups) do

        if not Coop.ServerToggleList(list, name) then okC = false end

    end

    if not okA or not okC then return false end

    -- Wait for replicated values. Never set Anchored/CanCollide locally and

    -- mistake that local change for a server-side result.

    print(string.format("[BABFT] coop free models check: count=%d", #(models or {})))

    local t0 = os.clock()

    while os.clock() - t0 < 8 do

        if Coop.ModelsFree(models) then return true end

        task.wait(0.1)

    end

    -- Replication can arrive between the last poll and the timeout. Recheck

    -- before declaring failure; do not report false=false as "not confirmed".

    if Coop.ModelsFree(models) then return true end

    for _, m in ipairs(models or {}) do

        local a, c = Coop.ModelFlags(m)

        local parentName = m and m.Parent and m.Parent.Name or "nil"

        local onA = m and Coop.ModelPropertyOn(m, "Anchored") or false

        local onC = m and Coop.ModelPropertyOn(m, "Collision") or false

        local pp = m and modelPP(m)

        local posText = pp and string.format("(%.2f, %.2f, %.2f)", pp.Position.X, pp.Position.Y, pp.Position.Z) or "no-primary-part"

        print(string.format("[BABFT] coop server property not confirmed: %s parent=%s anchored=%s collision=%s onAnchored=%s onCollision=%s pos=%s",

            tostring(m and m.Name), tostring(parentName), tostring(a), tostring(c), tostring(onA), tostring(onC), posText))

    end

    return false

end

function Coop.FreeModel(model)

    return Coop.FreeModels({ model })

end

function Coop.WatchModel(model, label)

    if not model or Coop.WatchedModels[model] then return end

    Coop.WatchedModels[model] = true

    local function positionText()

        local pp = modelPP(model)

        if not pp then return "no-primary-part" end

        return string.format("(%.2f, %.2f, %.2f)", pp.Position.X, pp.Position.Y, pp.Position.Z)

    end

    -- Model.Destroyed is not available in this client. Destroy also detaches

    -- the instance, so AncestryChanged is the supported disappearance signal.

    local ok, err = pcall(function()

        model.AncestryChanged:Connect(function(_, parent)

            if not parent then

                print("[BABFT] coop model unparented/destroyed: " .. tostring(label) .. " pos=" .. positionText())

            end

        end)

    end)

    if not ok then

        Coop.WatchedModels[model] = nil

        print("[BABFT] coop watch error: " .. tostring(err))

    end

end

function Coop.RigList(c)

    -- Cake is the attachment, not a structural block to toggle blindly. The

    -- seats are the models whose Anchored/Collision flags are released through

    -- PropertiesTool. There is deliberately no PlasticBlock support platform.

    local out, seen = {}, {}

    local function add(m)

        if m and not seen[m] then

            seen[m] = true

            table.insert(out, m)

        end

    end

    if not c then return out end

    if c.seats then

        for _, entry in ipairs(c.seats) do add(entry.model) end

    end

    if c.hookSeat then add(c.hookSeat.model) end

    return out

end

function Coop.TargetSeatedOnMe(c, target)

    target = target or (c and c.hookTarget)

    if not c or not target or not c.seats then return false end

    local char = target.Character

    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if not hum then return false end

    for _, entry in ipairs(c.seats) do

        local part = entry and entry.part

        if part and part.Parent then

            if hum.SeatPart == part then return true end

            local ok, occupant = pcall(function() return part.Occupant end)

            if ok and occupant == hum then return true end

        end

    end

    return false

end

function Coop.AttachmentObserved(c)

    -- The seat and Cake are the complete coop rig. Do not require a separate

    -- platform: an unanchored support block can fall and must not stop flight.

    if not c or not c.seatModel or not c.seatModel.Parent

        or not c.cakeModel or not c.cakeModel.Parent then

        return false

    end

    local hrp = getHRP()

    local cakePP = modelPP(c.cakeModel)

    local seatPP = modelPP(c.seatModel)

    if not hrp or not cakePP or not seatPP then return false end

    -- These are gross-separation checks, not a claim that a weld exists. They

    -- catch a Cake/seat left behind while the player flies away.

    if (cakePP.Position - seatPP.Position).Magnitude >= 45

        or (cakePP.Position - hrp.Position).Magnitude >= 70 then

        return false

    end

    if c.farming and (seatPP.Position - hrp.Position).Magnitude >= 40 then

        return false

    end

    return true

end

function Coop.CheckAttachmentMotion(c)

    if not c or not c.attachmentPending or c.attached then return end

    local hrp = getHRP()

    local seatPP = c.seatModel and modelPP(c.seatModel)

    if not hrp or not seatPP then return end

    if not c.attachReference then

        c.attachReference = { player = hrp.Position, seat = seatPP.Position }

        return

    end

    local playerDelta = hrp.Position - c.attachReference.player

    if playerDelta.Magnitude > 400 then

        -- A respawn is a new reference, not evidence of attachment.

        c.attachReference = { player = hrp.Position, seat = seatPP.Position }

        return

    end

    local seatDelta = seatPP.Position - c.attachReference.seat

    local followError = (seatDelta - playerDelta).Magnitude

    if playerDelta.Magnitude > 8

        and seatDelta.Magnitude > playerDelta.Magnitude * 0.5

        and followError < math.max(4, playerDelta.Magnitude * 0.35) then

        c.attached = true

        c.attachmentPending = false

        c.attachReference = nil

        c.attachmentWarning = nil

        print(string.format("[BABFT] coop Cake attachment followed player: travel=%.2f followError=%.2f",

            playerDelta.Magnitude, followError))

    end

end

function Coop.SyncRig(c)

    if not c or not Coop.Enabled then return false end

    local attached = Coop.AttachmentObserved(c)

    c.attachmentObserved = attached

    if not attached then

        Coop.MotionBlocked = true

        if not c.attachmentWarning then

            c.attachmentWarning = true

            print("[BABFT] coop Cake/seat separation or missing model; motion blocked")

            Coop.SetStatus("Cake/стул не удерживаются; полёт остановлен")

        end

        return false

    end

    c.attachmentWarning = nil

    Coop.CheckAttachmentMotion(c)

    if c.farming then

        c.targetSeated = Coop.TargetSeatedOnMe(c)

        if not c.targetSeated then

            Coop.MotionBlocked = true

            if not c.targetWarning then

                c.targetWarning = true

                print("[BABFT] coop target left our seat; motion blocked")

                Coop.SetStatus("цель встала; автофарм остановлен")

            end

            return false

        end

        c.targetWarning = nil

    end

    -- Never PivotTo replicated blocks here. Cake must carry the rig through

    -- the game's physics; local teleporting would only simulate the requested

    -- behaviour on our client.

    return true

end

function Coop.Build()

    Coop.PropertyToggled = {}

    local airCF = Coop.AirCF(LP)

    if not airCF then Coop.SetStatus("не удалось определить высоту над землёй") return nil end

    -- Coop rig is only the anchored seat plus Cake. PlasticBlock was a falling

    -- support and is neither created nor required for attachment or flight.

    Coop.SetStatus("строю стул для Cake-конструкции")

    local centerCF = CFrame.new(airCF.Position + Vector3.new(0, 4, 0))

    local entries = {}

    for i = 1, 1 do

        if not Coop.Enabled then return nil end

        local angle = (i - 1) * 2 * math.pi

        local pos = centerCF.Position + Vector3.new(math.cos(angle) * 4.5, 0, math.sin(angle) * 4.5)

        local seatCF = CFrame.new(pos)

        pcall(function() seatCF = CFrame.lookAt(pos, centerCF.Position) end)

        local entry = Coop.PlaceSeat(seatCF, true)

        if not entry then

            Coop.SetStatus("не удалось поставить временное сиденье")

            return nil

        end

        table.insert(entries, entry)

        task.wait(0.15)

    end

    local lead = entries[1]

    for _, entry in ipairs(entries) do

        entry.rel = lead.homeCF:ToObjectSpace(entry.homeCF)

    end

    local c = {

        seats = entries,

        centerCF = centerCF,

        homeCF = centerCF,

        cakeModel = nil,

        cakeKind = nil,

        hookSeat = nil,

        hookTarget = nil,

        targetSeated = false,

        hookOther = nil,

        hookOtherModel = nil,

        attached = false,

        attachmentObserved = false,

        attachmentPending = false,

        attachReference = nil,

        farming = false,

        targetWarning = nil,

        attachmentWarning = nil,

    }

    c.seatModel = lead.model

    c.seatPart = lead.part

    Coop.WatchModel(entries[1].model, "Seat")

    Coop.Contraption = c

    Coop.HomeCF = centerCF

    Coop.SetStatus("Cake-стул построен; сажусь и ставлю Cake")

    print(string.format("[BABFT] coop seat-only rig origin Y=%.2f", airCF.Position.Y))

    return c

end

function Coop.SitOne(c, index, player)

    if not c or not c.seats or not c.seats[index] or not player then return false end

    local entry = c.seats[index]

    local part = entry.part

    local char = player.Character

    local hum = char and char:FindFirstChildOfClass("Humanoid")

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not part or not hum or not hrp or not part.Parent then return false end

    if hum.SeatPart == part then return true end

    if not part:IsA("Seat") and not part:IsA("VehicleSeat") then return false end

    if hum.SeatPart then

        pcall(function() hum.Sit = false end)

        pcall(function() hum.Jump = true end)

        task.wait(0.1)

    end

    for _ = 1, 3 do

        pcall(function()

            hrp.CFrame = part.CFrame * CFrame.new(0, 2.5, 0)

            hrp.AssemblyLinearVelocity = Vector3.zero

            hrp.AssemblyAngularVelocity = Vector3.zero

        end)

        task.wait(0.12)

        local ok, err = pcall(function() part:Sit(hum) end)

        task.wait(0.25)

        if hum.SeatPart == part or part.Occupant == hum then return true end

        if not ok then print("[BABFT] coop Sit error: " .. tostring(err)) end

    end

    return false

end

function Coop.AttachCake(c, player)

    local char = player and player.Character

    local hum = char and char:FindFirstChildOfClass("Humanoid")

    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    if not hum or not hrp or not c or not c.seatModel then return false end

    local torso = char:FindFirstChild("LowerTorso") or char:FindFirstChild("UpperTorso") or hrp

    local placeCF = torso.CFrame

    local seatPP = modelPP(c.seatModel)

    if seatPP then

        local contact = seatPP.Position:Lerp(torso.Position, 0.65)

        if (contact - torso.Position).Magnitude <= 4 then

            placeCF = CFrame.new(contact)

        end

    end

    -- Cake is placed unanchored at the avatar while the avatar is on the

    -- seat. Coop.Sit equips BuildingTool before SitOne; noEquip here avoids

    -- unequipping it and breaking that pose. No local weld or PivotTo is used.

    for _, kind in ipairs({ "Cake" }) do

        local d = LP and LP.Data and LP.Data:FindFirstChild(kind)

        if d and (d.Value or 0) > 0 then

            local model = Coop.PlaceBlock(kind, placeCF, false, true)

            local pp = model and modelPP(model)

            if pp and (pp.Position - torso.Position).Magnitude < 12 then

                c.cakeModel = model

                c.cakeKind = kind

                Coop.WatchModel(model, kind)

                print(string.format("[BABFT] coop %s placed at torso/seat contact: cake-seat distance=%.2f",

                    kind, (pp.Position - (modelPP(c.seatModel) or pp).Position).Magnitude))

                return true

            end

            if model then

                Coop.WatchModel(model, kind .. " (too far)")

                print("[BABFT] coop " .. kind .. " appeared too far from torso")

            end

        end

    end

    return false

end

function Coop.Sit(c)

    if not c or not c.seats or #c.seats < 1 then return false end

    -- Equip the placement tool before sitting; AttachCake can then place Cake

    -- without unequipping it and disturbing the seated contact.

    equipTool("BuildingTool")

    if not Coop.SitOne(c, 1, LP) then

        Coop.SetStatus("не удалось сесть на своё сиденье")

        return false

    end

    if not c.cakeModel or not c.cakeModel.Parent then

        Coop.SetStatus("ставлю Cake у торса для крепления стула")

        if not Coop.AttachCake(c, LP) then

            Coop.SetStatus("Cake не поставился; кооп остановлен")

            return false

        end

    end

    -- Let the server replicate Cake and its contact before releasing the seat.

    task.wait(0.5)

    -- Release the structure only after Cake has been placed. Cake itself must

    -- remain unanchored; it is the glue, not another anchored platform block.

    if not Coop.FreeModels(Coop.RigList(c)) then

        Coop.SetStatus("сервер не снял якорь/коллизию; кооп остановлен")

        return false

    end

    if Coop.ModelPropertyOn(c.cakeModel, "Anchored") then

        if not Coop.ServerToggleList({ c.cakeModel }, "Anchored") then

            Coop.SetStatus("не удалось снять якорь с Cake")

            return false

        end

    end

    if Coop.ModelPropertyOn(c.cakeModel, "Collision") then

        if not Coop.ServerToggleList({ c.cakeModel }, "Collision") then

            Coop.SetStatus("не удалось снять коллизию с Cake")

            return false

        end

    end

    local observed = false

    for _ = 1, 12 do

        if Coop.AttachmentObserved(c) then

            observed = true

            break

        end

        task.wait(0.1)

    end

    if not observed then

        Coop.SetStatus("Cake/стул отстали после снятия якоря; полёт не включён")

        print("[BABFT] coop attachment not observed; refusing to start flight")

        return false

    end

    -- Proximity alone is not proof of a server-side attachment. Keep the

    -- attachment pending until SyncRig observes the seat following the player.

    c.attached = false

    c.attachmentObserved = true

    c.attachmentPending = true

    c.attachReference = nil

    c.attachmentWarning = nil

    c.farming = false

    Coop.MotionBlocked = false

    -- Stand up after the placement/proximity check. Actual seat following is

    -- verified by CheckAttachmentMotion during the verification climb.

    local hum = getHumanoid()

    if hum and hum.SeatPart then

        pcall(function() hum.Sit = false end)

        pcall(function() hum.Jump = true end)

        task.wait(0.2)

    end

    if hum then pcall(function() hum.PlatformStand = true end) end

    local hrp = getHRP()

    local seatPP = modelPP(c.seatModel)

    if hrp and seatPP then

        c.attachReference = { player = hrp.Position, seat = seatPP.Position }

    end

    destroyFarmPlatform()

    Coop.SetStatus((c.cakeKind or "Cake") .. " поставлен; проверяю, что стул следует за мной")

    if Coop.SetFly then Coop.SetFly(true) end

    return true

end

function Coop.HookTarget(c, target)

    if not c or not target then return false end

    if target == LP then

        -- Solo mode has no second player to be seated; do not fabricate one.

        c.hookTarget = target

        c.targetSeated = false

        c.farming = false

        return true

    end

    local entry = c.seats and c.seats[1]

    if not entry or not entry.part or not entry.part.Parent then

        Coop.SetStatus("мой прикреплённый стул недоступен")

        return false

    end

    if not c.attached or not Coop.AttachmentObserved(c) then

        Coop.SetStatus("крепление Cake ещё не подтверждено; посадку цели не начинаю")

        return false

    end

    c.hookSeat = entry

    c.hookTarget = target

    c.hookOther = nil

    c.hookOtherModel = nil

    c.targetSeated = false

    c.farming = false

    c.targetWarning = nil

    Coop.MotionBlocked = false

    local function seatedNow()

        return Coop.TargetSeatedOnMe(c, target)

    end

    local function seated()

        if not c.attached or not Coop.AttachmentObserved(c) then

            Coop.SetStatus("Cake/стул отстали; посадка не подтверждена")

            return false

        end

        c.targetSeated = true

        c.farming = true

        c.targetWarning = nil

        Coop.MotionBlocked = false

        Coop.SetStatus(target.Name .. " сидит на моём Cake-стуле; начинаю кооп-фарм")

        print("[BABFT] coop target seated on my attached seat: " .. target.Name)

        return true

    end

    if seatedNow() then return seated() end

    -- FlyToPlayer has brought us close. A best-effort Sit call can help when

    -- the game accepts it, but another player's replicated SeatPart is the

    -- only confirmation that counts.

    local tchar = target.Character

    local thum = tchar and tchar:FindFirstChildOfClass("Humanoid")

    local thrp = tchar and tchar:FindFirstChild("HumanoidRootPart")

    local seatPP = modelPP(entry.model) or entry.part

    if thum and thrp and seatPP and (thrp.Position - seatPP.Position).Magnitude < 35 then

        for _ = 1, 3 do

            if seatedNow() then return seated() end

            if thum.SeatPart then

                pcall(function() thum.Sit = false end)

                pcall(function() thum.Jump = true end)

                task.wait(0.1)

            end

            pcall(function()

                thrp.CFrame = entry.part.CFrame * CFrame.new(0, 2.5, 0)

                thrp.AssemblyLinearVelocity = Vector3.zero

                thrp.AssemblyAngularVelocity = Vector3.zero

            end)

            task.wait(0.12)

            local ok, err = pcall(function() entry.part:Sit(thum) end)

            task.wait(0.25)

            if seatedNow() then return seated() end

            if not ok then print("[BABFT] coop target Sit error: " .. tostring(err)) end

        end

    end

    Coop.SetStatus(target.Name .. ": сядьте на мой прикреплённый стул; жду 12 секунд")

    local t0 = os.clock()

    while Coop.Enabled and os.clock() - t0 < 12 do

        if seatedNow() then return seated() end

        task.wait(0.2)

    end

    Coop.SetStatus(target.Name .. ": посадка на мой стул не подтверждена; автофарм не начат")

    return false

end

function Coop.StopMotion()

    Coop.FlyTarget = nil

    Coop.FlyTargetPlayer = nil

    Coop.FlyTargetSeat = nil

    Coop.Zigzag = false

    Coop.Braking = true

    local hrp = getHRP()

    if hrp then pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end) end

end

function Coop.FlightTimeout(distance, timeout)

    local speed = math.max(40, Coop.FlightSpeed or 140)

    local auto = distance and (distance / (speed * 0.35) + 20) or 30

    return math.max(timeout or 12, math.min(Coop.ApproachTimeoutMax or 300, auto))

end

function Coop.FlyTo(c, pos, timeout)

    if not pos then return false end

    Coop.FlyTargetPlayer = nil

    Coop.FlyTargetSeat = nil

    Coop.Zigzag = false

    Coop.MotionBlocked = false

    Coop.Braking = false

    Coop.FlyTarget = pos

    if Coop.SetFly then Coop.SetFly(true) end

    local t0 = os.clock()

    local hrp = getHRP()

    local initialDist = hrp and (hrp.Position - pos).Magnitude or nil

    local limit = Coop.FlightTimeout(initialDist, timeout)

    local arrived = false

    while Coop.Enabled and os.clock() - t0 < limit do

        if not Coop.SyncRig(c) then

            Coop.StopMotion()

            return false

        end

        hrp = getHRP()

        if hrp and (hrp.Position - pos).Magnitude < 4 then

            arrived = true

            break

        end

        task.wait(0.04)

    end

    if not arrived then

        print(string.format("[BABFT] coop fly failed initial=%.2f remaining=%.2f elapsed=%.2f limit=%.2f",

            initialDist or -1, hrp and (hrp.Position - pos).Magnitude or -1, os.clock() - t0, limit))

    end

    Coop.StopMotion()

    return arrived

end

function Coop.FlyToPlayer(c, target, timeout)

    if not target then return false end

    Coop.FlyTargetOffset = Vector3.new(0, 5, 0)

    local initialTargetHRP = target.Character and target.Character:FindFirstChild("HumanoidRootPart")

    local initialMeHRP = getHRP()

    local initialDist = nil

    if initialMeHRP and initialTargetHRP then

        initialDist = (initialMeHRP.Position - (initialTargetHRP.Position + Coop.FlyTargetOffset)).Magnitude

    end

    -- A direct flight can cross several stages. Scale the timeout with the

    -- actual distance instead of giving every approach only 12 seconds.

    local limit = Coop.FlightTimeout(initialDist, timeout)

    local arriveRadius = initialDist and math.min(10, math.max(4, initialDist * 0.01)) or 4

    Coop.LastApproachReason = nil

    Coop.LastApproachDistance = initialDist or 0

    Coop.FlyTarget = nil

    Coop.FlyTargetPlayer = target

    -- The target's own seat is not our attachment point. Follow the target

    -- avatar only; HookTarget subsequently asks the target to use our seat.

    Coop.FlyTargetSeat = nil

    Coop.Zigzag = false

    Coop.MotionBlocked = false

    Coop.Braking = false

    if Coop.SetFly then Coop.SetFly(true) end

    local t0 = os.clock()

    local lastLog = t0 - 2

    local lastProgress = t0

    local lastPos = initialMeHRP and initialMeHRP.Position

    local arrived = false

    while Coop.Enabled and os.clock() - t0 < limit do

        local now = os.clock()

        if not Coop.SyncRig(c) then

            Coop.LastApproachReason = "Cake/seat separation or missing model"

            break

        end

        local tchar = target.Character

        local thrp = tchar and tchar:FindFirstChild("HumanoidRootPart")

        if not thrp then

            Coop.LastApproachReason = "target HumanoidRootPart missing"

            break

        end

        local flightPos = thrp.Position + Coop.FlyTargetOffset

        Coop.FlyTarget = flightPos

        local hrp = getHRP()

        if hrp then

            local dist = (hrp.Position - flightPos).Magnitude

            Coop.LastApproachDistance = dist

            if dist < arriveRadius then

                if not c.attachmentPending or c.attached then

                    arrived = true

                    break

                end

                Coop.LastApproachReason = "attachment not confirmed"

                break

            end

            if not lastPos or (hrp.Position - lastPos).Magnitude > 0.5 then

                lastPos = hrp.Position

                lastProgress = now

            elseif now - lastProgress > 15 and dist > 8 then

                -- Do not confuse a blocked path with a target that simply moved

                -- farther away. The log now includes the remaining distance.

                Coop.LastApproachReason = "no movement for 15 seconds"

                break

            end

        end

        if now - lastLog >= 2 then

            print(string.format(

                "[BABFT] coop approach target=%s dist=%.2f initial=%.2f elapsed=%.1f/%.1f attached=%s blocked=%s",

                tostring(target.Name), Coop.LastApproachDistance or -1, initialDist or -1,

                now - t0, limit, tostring(c and c.attached), tostring(Coop.MotionBlocked)))

            lastLog = now

        end

        task.wait(0.04)

    end

    Coop.StopMotion()

    if not arrived then

        Coop.LastApproachReason = Coop.LastApproachReason or "timeout"

        print(string.format(

            "[BABFT] coop approach failed target=%s reason=%s dist=%.2f elapsed=%.2f limit=%.2f",

            tostring(target.Name), tostring(Coop.LastApproachReason),

            Coop.LastApproachDistance or -1, os.clock() - t0, limit))

    end

    return arrived

end

local function coopTriangle(x)

    x = x % 1

    if x < 0.5 then return x * 4 - 1 end

    return 3 - x * 4

end

function Coop.StageCF(dp, index)

    local base = dp.CFrame

    local now = os.clock()

    local side = base.RightVector

    -- Triangle waves make a fast lateral zigzag rather than a single approach

    -- followed by a stop. The base stage position remains the arrival test.

    local lateral = coopTriangle(now * 1.8 + index * 0.13) * 18

    local vertical = coopTriangle(now * 2.3 + index * 0.17) * 4

    local pos = base.Position + side * lateral + Vector3.new(0, 5 + vertical, 0)

    return CFrame.new(pos) * (base - base.Position)

end

function Coop.FlyStage(c, dp, index)

    if not dp or not c or not c.attached then return false end

    local basePos = dp.Position + Vector3.new(0, 4, 0)

    local initialHRP = getHRP()

    local initialDist = initialHRP and (initialHRP.Position - basePos).Magnitude or nil

    local limit = Coop.FlightTimeout(initialDist, 10)

    local t0 = os.clock()

    local arrived = false

    Coop.FlyTargetPlayer = nil

    Coop.FlyTargetSeat = nil

    Coop.Zigzag = true

    Coop.ZigzagBase = dp.CFrame

    Coop.ZigzagIndex = index

    Coop.MotionBlocked = false

    Coop.Braking = false

    if Coop.SetFly then Coop.SetFly(true) end

    while Coop.Enabled and os.clock() - t0 < limit do

        if not Coop.SyncRig(c) then

            Coop.StopMotion()

            return false

        end

        local hrp = getHRP()

        if not hrp then

            Coop.StopMotion()

            return false

        end

        if (hrp.Position - basePos).Magnitude < 22 then

            arrived = true

            break

        end

        Coop.FlyTarget = Coop.StageCF(dp, index).Position

        task.wait(0.03)

    end

    if not arrived then

        local hrpNow = getHRP()

        print(string.format("[BABFT] coop stage fly failed stage=%s remaining=%.2f elapsed=%.2f limit=%.2f",

            tostring(index), hrpNow and (hrpNow.Position - basePos).Magnitude or -1,

            os.clock() - t0, limit))

        Coop.StopMotion()

        return false

    end

    -- Do not stop between stages: the next stage immediately replaces the

    -- zigzag target, keeping the fast cooperative flight continuous.

    return true

end

function Coop.ClaimGold(c, target, stage)

    if not c or not target then return false, 0 end

    if not c.attached or not Coop.AttachmentObserved(c) or Coop.MotionBlocked

        or (target ~= LP and not Coop.TargetSeatedOnMe(c, target)) then

        Coop.SetStatus("крепление/посадка не подтверждены; заявка золота пропущена")

        print("[BABFT] coop gold claim skipped: attachment or target seat not confirmed")

        return false, 0

    end

    local before = curGold()

    local claimed = Farm.ClaimStageGold(stage)

    local gain = math.max(0, curGold() - before)

    print(string.format("[BABFT] coop gold stage=%s claimed=%s gain=%d total=%d targetSeated=%s",

        tostring(stage), tostring(claimed), gain, curGold(), tostring(target == LP or Coop.TargetSeatedOnMe(c, target))))

    return claimed, gain

end

function Coop.TouchChest(c, target, trigger, beforeChar)

    if not trigger then return end

    if not Coop.FlyTo(c, trigger.Position + Vector3.new(0, 3, 0), 12) then

        Coop.SetStatus("не долетели до сундука с прикреплённым стулом")

        return

    end

    if target ~= LP and not Coop.TargetSeatedOnMe(c, target) then

        Coop.SetStatus("цель встала перед сундуком; заявка пропущена")

        return

    end

    local goldBefore = curGold()

    for _ = 1, 6 do

        if not Coop.Enabled then return end

        for _, p in ipairs({ LP, target }) do

            local char = p and p.Character

            local hrp = char and char:FindFirstChild("HumanoidRootPart")

            if hrp then

                pcall(function()

                    if firetouchinterest then

                        firetouchinterest(hrp, trigger, 0)

                        firetouchinterest(hrp, trigger, 1)

                        firetouchinterest(hrp, trigger, 0)

                    end

                end)

            end

        end

        task.wait(0.2)

        if curGold() > goldBefore or (LP and LP.Character ~= beforeChar) then break end

    end

    Coop.ClaimGold(c, target, "chest")

end

function Coop.Loop()

    if Coop.Running then return end

    Coop.Running = true

    Coop.LastError = nil

    Coop.StopReason = nil

    local okAll, errAll = pcall(function()

        while Coop.Enabled do

            local okRun, errRun = pcall(function()

                local target = Coop.FindPlayer(Coop.TargetName)

                if not target or not target.Character then

                    Coop.SetStatus("игрок «" .. tostring(Coop.TargetName) .. "» не найден или без персонажа")

                    Coop.Wait(1)

                    return

                end

                local c = Coop.Contraption

                if not c then

                    Coop.SetStatus("строю Cake-стул без опорной платформы…")

                    c = Coop.Build()

                    if not c then Coop.Wait(2) return end

                elseif not c.seats or #c.seats < 1 then

                    Coop.StopReason = "конструкция повреждена; автоматическая перестройка отключена, нажмите «Заново»"

                    Coop.Enabled = false

                    return

                end

                if not Coop.WaitAlive(20) then return end

                local prepared = c.attached and Coop.AttachmentObserved(c)

                if not prepared then

                    if not Coop.Sit(c) then

                        Coop.SetStatus("ошибка прикрепления; кооп остановлен, включите заново после проверки")

                        Coop.Enabled = false

                        return

                    end

                else

                    c.farming = false

                    c.attachmentWarning = nil

                    Coop.MotionBlocked = false

                    Coop.SetStatus("Cake-стул уже прикреплён; подлетаю к цели")

                end

                if c.attachmentPending and not c.attached then

                    local hrp = getHRP()

                    local verified = hrp and Coop.FlyTo(c, hrp.Position + Vector3.new(0, 25, 0), 4)

                    if not verified or not c.attached then

                        Coop.SetStatus("крепление Cake не подтвердилось; кооп остановлен")

                        Coop.Enabled = false

                        return

                    end

                end

                local beforeChar = LP and LP.Character

                local sessionGold = curGold()

                if target ~= LP then

                    Coop.SetStatus("Cake-стул следует за мной; полёт к " .. target.Name)

                    local tchar = target.Character

                    local thrp = tchar and tchar:FindFirstChild("HumanoidRootPart")

                    if not thrp then

                        Coop.SetStatus("у цели пропал HumanoidRootPart; полёт остановлен")

                        return

                    end

                    if not Coop.FlyToPlayer(c, target, 12) then

                        local reason = Coop.LastApproachReason or "unknown"

                        Coop.StopReason = "не удалось подлететь к " .. target.Name

                            .. " (" .. reason .. "); конструкция сохранена, автоматическая перестройка отключена"

                        print("[BABFT] coop approach stopped without rebuilding: " .. reason)

                        Coop.Enabled = false

                        return

                    end

                    if not Coop.HookTarget(c, target) then

                        Coop.StopReason = "цель не сидит на моём стуле; автофарм не начат, конструкция сохранена"

                        Coop.Enabled = false

                        return

                    end

                end

                for i = 1, 10 do

                    if not Coop.Enabled then return end

                    if target ~= LP and not Coop.TargetSeatedOnMe(c, target) then

                        error("цель встала с моего стула до стадии " .. i)

                    end

                    local normal = stagesNormal()

                    local st = normal and normal:FindFirstChild("CaveStage" .. i)

                    local dp = st and st:FindFirstChild("DarknessPart")

                    if not dp then error("нет DarknessPart стадии " .. i) end

                    Coop.SetStatus("быстрый зигзаг: кооп стадия " .. i .. "/10")

                    if not Coop.FlyStage(c, dp, i) then

                        if not Coop.Enabled then return end

                        error("полёт к стадии " .. i .. " прерван")

                    end

                    Coop.ClaimGold(c, target, i)

                end

                if not Coop.Enabled then return end

                Coop.SetStatus("кооп сундук")

                Coop.TouchChest(c, target, Coop.ChestTrigger(), beforeChar)

                Coop.SetStatus("возврат/возрождение")

                local t0 = os.clock()

                while Coop.Enabled and LP and LP.Character == beforeChar and os.clock() - t0 < 10 do

                    task.wait(0.2)

                end

                if Coop.Enabled then

                    if LP and LP.Character ~= beforeChar then

                        Coop.WaitAlive(20)

                    else

                        local zone = myZone()

                        if zone then Coop.FlyTo(c, zone.Position + Vector3.new(0, 35, 0), 8) end

                        Coop.Wait(1)

                    end

                    if curGold() > sessionGold then

                        Coop.Runs = Coop.Runs + 1

                        print(string.format("[BABFT] coop run #%d done: gain=%d gold=%d",

                            Coop.Runs, math.max(0, curGold() - sessionGold), curGold()))

                    end

                end

            end)

            if not okRun then

                -- A failed build/attachment must not silently create another rig.

                -- Require a manual restart after the complete log has been checked.

                Coop.LastError = tostring(errRun)

                print("[BABFT] coop error; automatic retry disabled: " .. tostring(errRun))

                Coop.Enabled = false

            end

            if Coop.Enabled then Coop.Wait(0.5) end

        end

    end)

    Coop.FlyTarget = nil

    Coop.FlyTargetPlayer = nil

    Coop.FlyTargetSeat = nil

    Coop.Zigzag = false

    Coop.MotionBlocked = false

    Coop.Braking = false

    if Coop.Contraption then

        Coop.Contraption.farming = false

        Coop.Contraption.targetSeated = false

    end

    if Coop.SetFly then Coop.SetFly(false) end

    local humOff = getHumanoid()

    if humOff then pcall(function() humOff.PlatformStand = false end) end

    -- Do not re-anchor or PivotTo replicated blocks from the client here.

    -- Cake is allowed to remain as the game's attachment; no local weld exists.

    destroyFarmPlatform()

    if not okAll then print("[BABFT] coop error: " .. tostring(errAll)) end

    if Coop.StopReason then

        Coop.SetStatus(Coop.StopReason)

    elseif Coop.LastError then

        Coop.SetStatus("ошибка коопа; остановлен, нужен ручной перезапуск")

    else

        Coop.SetStatus("выключен")

    end

    Coop.Running = false

end

farmToggle = farmTab:AddToggle({ Name = "AutoFarm Gold", Default = false, Callback = function(state)

    Farm.Enabled = state

    if state then task.spawn(Farm.Loop) end

end })

farmTab:AddTextBox({ Name = "Цель (Goal), золото", Placeholder = "2000000", Default = "2000000",

    Callback = function(t)

        local n = tonumber(t)

        if n and n > 0 then Farm.Goal = math.floor(n) end

    end })

farmTab:AddSlider({ Name = "Пауза после ТП к стадии, сек", Min = 0, Max = 20, Default = 2.3, Increment = 0.1,

    Callback = function(v) Farm.StageTime = v end })

farmTab:AddTextBox({ Name = "Игрок для кооп-фарма (ник)", Placeholder = "username", Default = "",

    Callback = function(t) Coop.TargetName = t end })

coopToggle = farmTab:AddToggle({ Name = "Кооп-фарм с игроком", Default = false, Callback = function(state)

    Coop.Enabled = state

    if state then task.spawn(Coop.Loop) end

end })

Coop.StatusLabel = farmTab:AddLabel({ Name = "Статус кооп-фарма", Height = 44,

    Text = "Кооп: Cake у торса, PropertiesTool снимает якорь/коллизию, затем полёт к нику. Цель должна сесть на мой Cake-стул; дальше быстрый зигзаг и автофарм." })

farmTab:AddButton({ Name = "Пересобрать Cake-стул", ButtonText = "Заново", Callback = function()

    Coop.Contraption = nil

    Coop.SetStatus("Cake-стул будет пересобран без опорной платформы")

end })

farmStatsLabel = farmTab:AddLabel({ Name = "Статистика фарма", Height = 76,

    Text = "Фарм выключен. Включите AutoFarm Gold — здесь будут золото, цель, ETA и забеги." })

farmTab:AddToggle({ Name = "Без темноты стадий", Default = false, Callback = function(state)

    task.spawn(function() setDarknessOff(state) end)

end })

farmTab:AddToggle({ Name = "Скрыть стадии (рендер)", Default = false, Callback = function(state)

    task.spawn(function() setStagesRenderOff(state) end)

end })

farmTab:AddToggle({ Name = "FPS: выкл. тени мира", Default = false, Callback = function(state)

    task.spawn(function() setFpsBoost(state) end)

end })

farmTab:AddButton({ Name = "Телепорт к сундуку", ButtonText = "К сундуку", Callback = function()

    task.spawn(function()

        local normal = stagesNormal()

        local endPart = normal and normal:FindFirstChild("TheEnd")

        local chest = endPart and endPart:FindFirstChild("GoldenChest")

        local trigger = chest and chest:FindFirstChild("Trigger") or chest

        if trigger then farmTeleportTo(trigger.CFrame) end

    end)

end })

farmTab:AddButton({ Name = "Сбросить статистику", ButtonText = "Сброс", Callback = function()

    Farm.Runs = 0

    Farm.LastGain = 0

    Farm.BestGain = 0

    Farm.Fails = 0

    Farm.Rate = 0

    Farm.StartGold = curGold()

    Farm.StartTime = os.clock()

end })

----------------------------------------------------------------------

-- PLAYER: скорость, прыжок, полёт, NoClip, Anti-AFK

----------------------------------------------------------------------

playerStatsLabel = playerTab:AddLabel({ Name = "Игрок", Height = 62, Text = "…" })

local function setHumanoidSpeed(v)

    local hum = getHumanoid()

    if hum then hum.WalkSpeed = v end

end

local function setHumanoidJump(v)

    local hum = getHumanoid()

    if hum then hum.JumpPower = v end

end

playerTab:AddSlider({ Name = "WalkSpeed", Min = 16, Max = 250, Default = 16, Increment = 1,

    Callback = setHumanoidSpeed })

playerTab:AddSlider({ Name = "JumpPower", Min = 50, Max = 300, Default = 50, Increment = 1,

    Callback = setHumanoidJump })

local FlySt = { On = false, BV = nil, Speed = 50 }

local function setFly(on)

    if on and FlySt.On and FlySt.BV and FlySt.BV.Parent then return end

    FlySt.On = on

    local hrp = getHRP()

    if FlySt.BV then pcall(function() FlySt.BV:Destroy() end) FlySt.BV = nil end

    if not on or not hrp then return end

    local char = LP.Character

    local bv = Instance.new("BodyVelocity")

    bv.Name = "NebulaFly"

    bv.MaxForce = Vector3.new(1000000000, 1000000000, 1000000000)

    bv.Velocity = Vector3.zero

    bv.P = 1250

    bv.Parent = hrp

    FlySt.BV = bv

    task.spawn(function()

        while FlySt.On and bv.Parent do

            local velocity = Vector3.zero

            local hrpNow = getHRP()

            local speedLimit = FlySt.Speed

            if Coop.Enabled and Coop.FlightSpeed then

                speedLimit = math.max(speedLimit, Coop.FlightSpeed)

            end

            if Coop.Enabled and Coop.MotionBlocked then

                velocity = Vector3.zero

                if hrpNow then pcall(function() hrpNow.AssemblyLinearVelocity = Vector3.zero end) end

            elseif Coop.Enabled and Coop.Braking then

                velocity = Vector3.zero

                if hrpNow then pcall(function() hrpNow.AssemblyLinearVelocity = Vector3.zero end) end

            elseif Coop.Enabled and Coop.FlyTargetPlayer then

                local targetPlayer = Coop.FlyTargetPlayer

                local tchar = targetPlayer and targetPlayer.Character

                local thrp = tchar and tchar:FindFirstChild("HumanoidRootPart")

                if thrp and hrpNow then

                    local targetPos = thrp.Position + (Coop.FlyTargetOffset or Vector3.new(0, 5, 0))

                    local delta = targetPos - hrpNow.Position

                    local dist = delta.Magnitude

                    if dist > 2.5 then

                        local speed = math.min(speedLimit, math.max(1.5, dist * 1.5))

                        velocity = delta.Unit * speed

                    else

                        pcall(function() hrpNow.AssemblyLinearVelocity = Vector3.zero end)

                    end

                end

            elseif Coop.Enabled and Coop.FlyTarget then

                local targetPos = Coop.FlyTarget

                if Coop.Zigzag and Coop.ZigzagBase then

                    local now = os.clock()

                    local index = Coop.ZigzagIndex or 0

                    local side = Coop.ZigzagBase.RightVector

                    local lateral = coopTriangle(now * 1.8 + index * 0.13) * 18

                    local vertical = coopTriangle(now * 2.3 + index * 0.17) * 4

                    targetPos = Coop.ZigzagBase.Position + side * lateral

                        + Vector3.new(0, 5 + vertical, 0)

                end

                if hrpNow then

                    local delta = targetPos - hrpNow.Position

                    local dist = delta.Magnitude

                    if dist > 2.5 then

                        local speed = math.min(speedLimit, math.max(1.5, dist * 1.5))

                        velocity = delta.Unit * speed

                    else

                        pcall(function() hrpNow.AssemblyLinearVelocity = Vector3.zero end)

                    end

                end

            else

                local dir = Vector3.zero

                local cam = WS.CurrentCamera

                if cam then

                    local look = cam.CFrame.LookVector

                    local right = cam.CFrame.RightVector

                    if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + look end

                    if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - look end

                    if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + right end

                    if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - right end

                    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end

                    if UserInputService:IsKeyDown(Enum.KeyCode.Q) then dir = dir - Vector3.new(0, 1, 0) end

                    if dir.Magnitude > 0 then dir = dir.Unit end

                end

                velocity = dir * speedLimit

            end

            bv.Velocity = velocity

            task.wait()

        end

        pcall(function() bv:Destroy() end)

        if FlySt.BV == bv then FlySt.BV = nil end

    end)

end

Coop.SetFly = setFly

playerTab:AddToggle({ Name = "Fly", Default = false, Callback = setFly })

playerTab:AddSlider({ Name = "Скорость полёта", Min = 10, Max = 200, Default = 50, Increment = 5,

    Callback = function(v) FlySt.Speed = v end })

local noClipOn = false

task.spawn(function()

    while true do

        local okStepped = pcall(function() RunService.Stepped:Wait() end)

        if not okStepped then task.wait(0.1) end

        if noClipOn then

            local char = LP and LP.Character

            if char then

                local ok = pcall(function()

                    for _, p in ipairs(char:GetDescendants()) do

                        if p:IsA("BasePart") then p.CanCollide = false end

                    end

                end)

                if not ok then task.wait() end

            else

                task.wait()

            end

        end

    end

end)

playerTab:AddToggle({ Name = "NoClip", Default = false, Callback = function(state) noClipOn = state end })

local antiAfkOn = false

playerTab:AddToggle({ Name = "Anti-AFK", Default = false, Callback = function(state)

    antiAfkOn = state

    if state then

        task.spawn(function()

            local conn = nil

            while antiAfkOn do

                local hum = getHumanoid()

                if hum and not conn then

                    conn = hum.Idled:Connect(function()

                        pcall(function()

                            B_VUser:CaptureController()

                            B_VUser:ClickButton2(Vector2.new(), os.clock())

                        end)

                    end)

                end

                task.wait(3)

            end

            if conn then conn:Disconnect() conn = nil end

        end)

    end

end })

playerTab:AddButton({ Name = "Возродиться", ButtonText = "Респавн", Callback = function()

    local hum = getHumanoid()

    if hum then pcall(function() hum.Health = 0 end) end

end })

playerTab:AddButton({ Name = "Сбросить скорость", ButtonText = "Сброс", Callback = function()

    setHumanoidSpeed(16)

    setHumanoidJump(50)

end })

----------------------------------------------------------------------

-- RADIO: MP3 из папки Music (getsynasset/rbxassetfile), rbxassetid, ссылка

----------------------------------------------------------------------

local Radio = { Sound = nil, Volume = 0.5, Track = nil, Playing = false }

local radioStatusLabel, musicList, radioInputBox

local radioTrackPath, radioTrackName = nil, nil

local function radioStatus(t)

    if radioStatusLabel then radioStatusLabel:SetText(t) end

end

local function ensureRadioSound()

    if not Radio.Sound then

        local s = Instance.new("Sound")

        s.Name = "NebulaRadio"

        s.Looped = true

        s.Volume = Radio.Volume

        s.Parent = B_SoundService

        Radio.Sound = s

    end

    return Radio.Sound

end

local function playRadioId(id, label)

    local s = ensureRadioSound()

    s.SoundId = id

    s.Volume = Radio.Volume

    s.Looped = true

    pcall(function() s:Play() end)

    Radio.Track = label

    Radio.Playing = true

    radioStatus("Играет: " .. tostring(label))

end

local function stopRadio()

    if Radio.Sound then pcall(function() Radio.Sound:Stop() end) end

    Radio.Playing = false

    radioStatus("Радио остановлено")

end

local musicFilesByName = {}

local function refreshMusicList()

    ensureFolder("Music")

    musicFilesByName = {}

    local items = {}

    for _, f in ipairs(listDirFiles("Music")) do

        local low = f.name:lower()

        if low:sub(-4) == ".mp3" or low:sub(-4) == ".ogg" or low:sub(-4) == ".wav" then

            musicFilesByName[f.name] = f.path

            table.insert(items, { Title = f.name, Subtitle = "Music \194\183 " .. fileSizeText(f.path), Value = f.path })

        end

    end

    table.sort(items, function(a, b) return a.Title:lower() < b.Title:lower() end)

    if musicList then musicList:SetItems(items) end

    if #items == 0 then

        radioStatus("В папке Music пока нет .mp3/.ogg/.wav — положите файлы в Music/ рядом со скриптом и нажмите «Обновить Music».")

    else

        radioStatus(string.format("В Music: %d файл(ов). Кликните трек в списке, чтобы играть.", #items))

    end

    return items

end

local function playLocalFile(path, name)

    task.spawn(function()

        local snd = ensureRadioSound()

        local attempts = {}

        local getter = getsynasset or getcustomasset

        if getter then

            local ok, a = pcall(getter, path)

            if ok and a and a ~= "" then

                table.insert(attempts, { id = a, label = "getsynasset" })

            end

        end

        table.insert(attempts, { id = "rbxassetfile://" .. path, label = "rbxassetfile (папка)" })

        if readfile and writefile then

            local base = path:match("([^/\\]+)$") or path

            local okR, data = pcall(readfile, path)

            if okR and data then

                local okW = pcall(writefile, base, data)

                if okW then

                    table.insert(attempts, { id = "rbxassetfile://" .. base, label = "rbxassetfile (корень workspace)" })

                end

            end

        end

        table.insert(attempts, { id = "rbxassetfile://" .. tostring(path):gsub("/", "\\"), label = "rbxassetfile (обратные слэши)" })

        for _, att in ipairs(attempts) do

            snd.SoundId = att.id

            snd.Volume = Radio.Volume

            snd.Looped = true

            pcall(function() snd:Play() end)

            task.wait(0.6)

            local loaded = false

            pcall(function() loaded = snd.IsLoaded == true end)

            if loaded then

                Radio.Track = name

                Radio.Playing = true

                radioStatus("Играет: " .. tostring(name) .. " (" .. att.label .. ")")

                return

            end

        end

        Radio.Playing = false

        radioStatus("Не удалось загрузить файл " .. tostring(name) .. ": экзекьютер не отдаёт getsynasset и не видит локальный файл как ассет. Попробуйте rbxassetid или другой экзекьютер (Xeno/Delta обычно умеют).")

    end)

end

local function playUserInput(text)

    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")

    if text == "" then

        radioStatus("Введите rbxassetid (только число), имя файла из Music или путь к файлу.")

        return

    end

    local low = text:lower()

    if low:sub(1, 4) == "http" then

        radioStatus("Прямую http-ссылку Roblox как звук не проиграет. Нужен rbxassetid (число) или файл в папке Music.")

        return

    end

    if text:match("^%d+$") then

        playRadioId("rbxassetid://" .. text, "rbxassetid " .. text)

        return

    end

    local base = text:match("([^/\\]+)$") or text

    local path = musicFilesByName[base] or musicFilesByName[text] or text

    playLocalFile(path, base)

end

radioStatusLabel = radioTab:AddLabel({ Name = "Радио", Height = 54,

    Text = "MP3-файлы берутся из папки Music. Можно указать rbxassetid (число) — прямые ссылки Roblox не поддерживает." })

musicList = radioTab:AddList({ Name = "Треки из Music", Height = 150, Items = {},

    Callback = function(path, item)

        radioTrackPath = path

        radioTrackName = item and item.Title or path

        playLocalFile(path, radioTrackName)

    end })

radioTab:AddButton({ Name = "Обновить Music", ButtonText = "Обновить", Callback = refreshMusicList })

radioTab:AddButton({ Name = "Играть выбранный трек", ButtonText = "Играть", Callback = function()

    if radioTrackPath then

        playLocalFile(radioTrackPath, radioTrackName)

    else

        radioStatus("Сначала нажмите «Обновить Music» и кликните трек в списке.")

    end

end })

radioInputBox = radioTab:AddTextBox({ Name = "rbxassetid / файл", Placeholder = "1843525676",

    Default = "", Callback = playUserInput })

radioTab:AddButton({ Name = "Играть введённое", ButtonText = "Играть", Callback = function()

    local t = radioInputBox and radioInputBox:GetValue() or ""

    playUserInput(t)

end })

radioTab:AddButton({ Name = "Стоп", ButtonText = "Стоп", Callback = stopRadio })

radioTab:AddSlider({ Name = "Громкость", Min = 0, Max = 1, Default = 0.5, Increment = 0.05,

    Callback = function(v)

        Radio.Volume = v

        if Radio.Sound then Radio.Sound.Volume = v end

    end })

----------------------------------------------------------------------

-- MISC

----------------------------------------------------------------------

miscTab:AddToggle({ Name = "Light Theme", Default = false, Callback = function(state)

    Library.SetTheme(state and "Light" or "Dark")

end })

miscTab:AddButton({ Name = "Свернуть в остров", ButtonText = "Остров", Callback = function()

    NebWindow:Collapse()

end })

miscTab:AddButton({ Name = "Развернуть остров", ButtonText = "Развернуть", Callback = function()

    NebWindow:Expand()

end })

miscTab:AddButton({ Name = "Выгрузить GUI", ButtonText = "Выгрузить", Callback = function()

    NebWindow:Destroy()

end })

miscTab:AddLabel({ Name = "Горячие клавиши", Height = 52,

    Text = "RightShift — свернуть/развернуть окно. Клик по острову — развернуть. На острове: фарм/ETA или время работы и пинг." })

----------------------------------------------------------------------

-- инициализация: папки builds/ и Music/, списки файлов и игроков

----------------------------------------------------------------------

ensureFolder("builds")

ensureFolder("Music")

refreshPlayers()

refreshBuildList()

refreshMusicList()

buildStatus("Готово. Положите .Build файлы в папку builds/ и нажмите «Обновить список файлов».")

_G.NebulaBABFT = {

    BuildEng = BuildEng, Farm = Farm, Coop = Coop,

    ApplyTransforms = applyTransforms, ParseBuildFile = parseBuildFile,

}
