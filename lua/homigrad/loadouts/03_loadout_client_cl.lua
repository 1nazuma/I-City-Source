if not CLIENT then return end

hg = hg or {}
hg.Loadouts = hg.Loadouts or {}

local L = hg.Loadouts

L.Client = L.Client or {}
local State = L.Client
State.presets = State.presets or {}
State.byName = State.byName or {}
State.autoSpawn = State.autoSpawn
State.canGive = State.canGive or false
State.canManage = State.canManage or false
State.playerGive = State.playerGive or false
if State.adminWeapons == nil then
	State.adminWeapons = false
end

local function say(key, ...)
	local text = L.GetPhrase(key, ...)
	chat.AddText(Color(145, 200, 255), "[Loadout] ", color_white, text)
end

local function sendAction(action, name, target)
	net.Start("hg_loadouts_action")
	net.WriteString(action or "list")
	net.WriteString(name or "")
	if action == "give" then
		net.WriteEntity(target)
	end
	net.SendToServer()
end

local function requestList(force)
	local now = SysTime()
	if not force and (State.lastRequest or 0) + 0.75 > now then
		return
	end
	State.lastRequest = now
	sendAction("list", "")
end

local function makePreviewText(name, preset)
	if type(preset) ~= "table" then
		return "-"
	end

	return string.format(
		"%s\n%s %d\n%s %d\n%s %d\n%s %d\n%s %d",
		name,
		L.GetPhrase("preview_weapons"), tonumber(preset.weapons) or 0,
		L.GetPhrase("preview_armor"), tonumber(preset.armor) or 0,
		L.GetPhrase("preview_equipment"), tonumber(preset.equipment) or 0,
		L.GetPhrase("preview_ammo"), tonumber(preset.ammo) or 0,
		L.GetPhrase("preview_accessories"), tonumber(preset.accessories) or 0
	)
end

net.Receive("hg_loadouts_sync", function()
	local list = net.ReadTable()
	local autoSpawn = net.ReadString()
	local canManage = net.ReadBool()
	local canGive = net.ReadBool()
	local playerGive = net.ReadBool()
	local adminWeapons = net.ReadBool()

	State.presets = L.NormalizeSummaryMap(list)
	State.byName = State.presets
	State.autoSpawn = type(autoSpawn) == "string" and autoSpawn ~= "" and autoSpawn or nil
	State.canManage = canManage and true or false
	State.canGive = canGive and true or false
	State.playerGive = playerGive and true or false
	State.adminWeapons = adminWeapons and true or false

	if IsValid(L.Menu) then
		L.Menu:Refresh()
	end
end)

net.Receive("hg_loadouts_notify", function()
	local key = net.ReadString()
	local argCount = net.ReadUInt(4)
	local args = {}

	for i = 1, argCount do
		args[i] = net.ReadString()
	end

	if #args > 0 then
		say(key, unpack(args))
	else
		say(key)
	end
end)

local PANEL = {}

function PANEL:Init()
	self.Presets = {}
	self.SelectedPreset = nil
	self.PendingSelect = nil
	self.RowsByName = {}
	self.SyncingControls = false

	self:SetTitle(L.GetPhrase("title"))
	self:SetSize(ScrW() * 0.42, ScrH() * 0.6)
	self:Center()
	self:MakePopup()

	-- Release the keyboard so a bound key can close the window again. The
	-- name entry takes it back while focused, like the reference addon.
	self:SetKeyboardInputEnabled(false)

	self.Tabs = vgui.Create("DPropertySheet", self)
	self.Tabs:Dock(FILL)
	self.Tabs:DockMargin(8, 4, 8, 8)

	if IsValid(self.Tabs.tabScroller) then
		self.Tabs.tabScroller:DockMargin(0, 0, 3, 0)
	end

	local presetsPage = vgui.Create("DPanel")
	presetsPage.Paint = nil

	self.Top = vgui.Create("DPanel", presetsPage)
	self.Top:Dock(TOP)
	self.Top:SetTall(36)
	self.Top:DockMargin(0, 4, 0, 0)
	self.Top.Paint = nil

	self.NameInput = vgui.Create("DTextEntry", self.Top)
	self.NameInput:Dock(FILL)
	self.NameInput:SetPlaceholderText(L.GetPhrase("name_hint"))
	self.NameInput:SetFont("DermaDefaultBold")
	self.NameInput.Paint = function(s, w, h)
		local isFocus = s:HasFocus()
		local col = isFocus and Color(60, 60, 60, 255) or Color(30, 30, 30, 255)
		local border = isFocus and Color(200, 0, 0, 255) or Color(80, 80, 80, 255)

		draw.RoundedBox(4, 0, 0, w, h, border)
		draw.RoundedBox(2, 1, 1, w - 2, h - 2, col)

		if s:GetText() == "" and not isFocus then
			draw.SimpleText(s:GetPlaceholderText(), "DermaDefault", 8, h / 2, Color(180, 180, 180, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end

		s:DrawTextEntryText(color_white, Color(100, 0, 0), color_white)
	end
	self.NameInput.OnGetFocus = function()
		self:SetKeyboardInputEnabled(true)
	end
	self.NameInput.OnLoseFocus = function()
		self:SetKeyboardInputEnabled(false)
	end
	self.NameInput.OnEnter = function()
		self:SaveCurrent()
	end

	self.AutoSpawn = vgui.Create("DCheckBoxLabel", self.Top)
	self.AutoSpawn:Dock(RIGHT)
	self.AutoSpawn:SetWide(200)
	self.AutoSpawn:DockMargin(10, 8, 0, 0)
	self.AutoSpawn:SetText(L.GetPhrase("autospawn"))
	self.AutoSpawn:SetValue(false)
	self.AutoSpawn:SetEnabled(false)
	self.AutoSpawn.OnChange = function(_, value)
		if self.SyncingControls then
			return
		end
		self:OnAutoSpawnChanged(value)
	end

	self.List = vgui.Create("DListView", presetsPage)
	self.List:Dock(LEFT)
	self.List:SetWide(self:GetWide() * 0.42)
	self.List:DockMargin(0, 8, 8, 8)
	self.List:SetMultiSelect(false)
	self.List:AddColumn("S"):SetFixedWidth(24)
	self.List:AddColumn(L.GetPhrase("col_preset")):SetFixedWidth(146)
	self.List:AddColumn("W")
	self.List:AddColumn("A")
	self.List:AddColumn("C")
	self.List:AddColumn("Acc")

	self.Preview = vgui.Create("DLabel", presetsPage)
	self.Preview:Dock(FILL)
	self.Preview:DockMargin(0, 8, 0, 8)
	self.Preview:SetWrap(true)
	self.Preview:SetText("-")
	self.Preview:SetContentAlignment(7)

	self.Bottom = vgui.Create("DPanel", presetsPage)
	self.Bottom:Dock(BOTTOM)
	self.Bottom:SetTall(36)
	self.Bottom:DockMargin(0, 0, 0, 8)
	self.Bottom.Paint = nil

	self.GivePanel = vgui.Create("DPanel", presetsPage)
	self.GivePanel:Dock(BOTTOM)
	self.GivePanel:SetTall(32)
	self.GivePanel:DockMargin(0, 0, 0, 4)
	self.GivePanel.Paint = nil

	local function addButton(text, parent, dockMode, callback)
		local button = vgui.Create("DButton", parent)
		button:Dock(dockMode)
		button:SetText(text)
		button:DockMargin(0, 0, 6, 0)
		button.DoClick = callback
		return button
	end

	local refreshBtn = addButton("", self.Bottom, RIGHT, function()
		requestList(true)
	end)
	refreshBtn:SetWide(36)
	refreshBtn:SetIcon("icon16/arrow_refresh.png")
	refreshBtn:SetTooltip(L.GetPhrase("refresh"))

	addButton(L.GetPhrase("save_current"), self.Bottom, LEFT, function()
		self:SaveCurrent()
	end):SetWide(85)

	addButton(L.GetPhrase("load_selected"), self.Bottom, LEFT, function()
		self:LoadSelected()
	end):SetWide(85)

	addButton(L.GetPhrase("delete_selected"), self.Bottom, LEFT, function()
		self:DeleteSelected()
	end):SetWide(85)

	addButton(L.GetPhrase("update_selected"), self.Bottom, LEFT, function()
		self:UpdateSelected()
	end):SetWide(83)

	self.GiveButton = addButton(L.GetPhrase("give_player"), self.GivePanel, RIGHT, function()
		self:OpenGiveMenu()
	end)
	self.GiveButton:SetWide(100)
	self.GiveButton:SetIcon("icon16/user_go.png")

	self.List.OnRowSelected = function(_, _, row)
		if IsValid(row) then
			self:SelectPreset(row:GetColumnText(2), false)
		end
	end

	self.List.DoDoubleClick = function(_, _, row)
		if not IsValid(row) then
			return
		end
		local name = row:GetColumnText(2)
		self:SelectPreset(name, false)
		if self.SelectedPreset == name then
			sendAction("load", name)
		end
	end

	self.Tabs:AddSheet(L.GetPhrase("title"), presetsPage, "icon16/box.png")

	self:Refresh()
end

function PANEL:Refresh()
	self:SetPresets(State.presets)
	self:RefreshPermissions()
end

function PANEL:SetPresets(presets)
	self.Presets = L.NormalizeSummaryMap(presets)
	self.RowsByName = {}
	self.List:Clear()

	local names = table.GetKeys(self.Presets)
	table.sort(names, function(a, b)
		return string.lower(tostring(a)) < string.lower(tostring(b))
	end)

	for _, name in ipairs(names) do
		local preset = type(self.Presets[name]) == "table" and self.Presets[name] or {}
		local line = self.List:AddLine(
			State.autoSpawn == name and "★" or "",
			name,
			tostring(tonumber(preset.weapons) or 0),
			tostring(tonumber(preset.armor) or 0),
			tostring(tonumber(preset.equipment) or 0),
			tostring(tonumber(preset.accessories) or 0)
		)
		self.RowsByName[name] = line
	end

	local wanted = self.PendingSelect
	if not wanted or not self.Presets[wanted] then
		wanted = self.SelectedPreset
	end
	if not wanted or not self.Presets[wanted] then
		wanted = State.autoSpawn
	end
	if not wanted or not self.Presets[wanted] then
		wanted = names[1]
	end

	self.PendingSelect = nil
	self:SelectPreset(wanted, true)
end

function PANEL:SelectPreset(name, selectRow)
	if not name or not self.Presets[name] then
		self.SelectedPreset = nil
		self.NameInput:SetValue("")
		self.AutoSpawn:SetEnabled(false)
		self.SyncingControls = true
		self.AutoSpawn:SetValue(false)
		self.SyncingControls = false
		self.Preview:SetText("-")
		return
	end

	self.SelectedPreset = name
	self.NameInput:SetValue(name)

	if selectRow and IsValid(self.RowsByName[name]) then
		self.List:SelectItem(self.RowsByName[name])
	end

	self.AutoSpawn:SetEnabled(true)
	self.SyncingControls = true
	self.AutoSpawn:SetValue(State.autoSpawn == name)
	self.SyncingControls = false
	self.Preview:SetText(makePreviewText(name, self.Presets[name]))
end

function PANEL:RefreshPermissions()
	self.GivePanel:SetVisible(State.canGive == true)

	if State.canManage and not IsValid(self.AdminTab) then
		self.AdminTab = vgui.Create("HGLoadoutsAdminPanel")
		self.Tabs:AddSheet(L.GetPhrase("admin_tab"), self.AdminTab, "icon16/wrench.png")
		local items = self.Tabs:GetItems()
		self.AdminTabItem = items[#items]
	end

	if IsValid(self.AdminTab) then
		if self.AdminTabItem and IsValid(self.AdminTabItem.Tab) then
			local showAdmin = State.canManage == true
			self.AdminTabItem.Tab:SetVisible(showAdmin)

			if not showAdmin and self.Tabs:GetActiveTab() == self.AdminTabItem.Tab then
				local items = self.Tabs:GetItems()
				if items[1] and IsValid(items[1].Tab) then
					items[1].Tab:DoClick()
				end
			end
		end

		self.AdminTab:Refresh()
	end
end

function PANEL:SaveCurrent()
	local name = L.CleanPresetName(self.NameInput:GetValue())
	if not name then
		say("invalid_name")
		return
	end

	self.PendingSelect = name
	sendAction("create", name)
end

function PANEL:UpdateSelected()
	if not self.SelectedPreset then
		say("no_selection")
		return
	end

	local name = self.SelectedPreset
	self.PendingSelect = name
	sendAction("update", name)
end

function PANEL:LoadSelected()
	if not self.SelectedPreset then
		say("no_selection")
		return
	end
	sendAction("load", self.SelectedPreset)
end

function PANEL:DeleteSelected()
	if not self.SelectedPreset then
		say("no_selection")
		return
	end

	local name = self.SelectedPreset
	local query = Derma_Query(
		L.GetPhrase("confirm_delete", name),
		L.GetPhrase("title"),
		L.GetPhrase("delete_yes"),
		function()
			if State.autoSpawn == name then
				self.PendingSelect = nil
			end
			sendAction("delete", name)
		end,
		L.GetPhrase("delete_no"),
		function() end
	)

	if IsValid(query) then
		query:SetParent(self)
	end
end

function PANEL:OnAutoSpawnChanged(value)
	local selected = self.SelectedPreset
	if value then
		if not selected then
			say("no_selection")
			self.SyncingControls = true
			self.AutoSpawn:SetValue(false)
			self.SyncingControls = false
			return
		end
		sendAction("autospawn", selected)
		return
	end

	if selected and State.autoSpawn == selected then
		sendAction("autospawn", "")
	else
		-- This checkbox only represents the selected row.
		self.SyncingControls = true
		self.AutoSpawn:SetValue(State.autoSpawn == selected)
		self.SyncingControls = false
	end
end

function PANEL:OpenGiveMenu()
	if not self.SelectedPreset or not State.canGive then
		return
	end

	local name = self.SelectedPreset
	local menu = DermaMenu()
	menu:AddOption(L.GetPhrase("select_player")):SetIcon("icon16/user.png")
	menu:AddSpacer()

	local added = 0
	for _, ply in ipairs(player.GetAll()) do
		if ply ~= LocalPlayer() then
			local target = ply
			menu:AddOption(target:Nick(), function()
				if not IsValid(target) then
					return
				end
				sendAction("give", name, target)
			end):SetIcon("icon16/user_go.png")
			added = added + 1
		end
	end

	if added == 0 then
		local option = menu:AddOption(L.GetPhrase("no_players"))
		option:SetEnabled(false)
	end

	menu:Open()
end

local ADMIN_PANEL = {}

function ADMIN_PANEL:SendChange(setting, value)
	net.Start("hg_loadouts_admin_set")
	net.WriteString(setting)
	net.WriteBool(value)
	net.SendToServer()
end

function ADMIN_PANEL:Init()
	self.Paint = nil
	self.Updating = false

	local function addCheckbox(labelKey, setting)
		local box = vgui.Create("DCheckBoxLabel", self)
		box:Dock(TOP)
		box:DockMargin(8, 8, 8, 0)
		box:SetText(L.GetPhrase(labelKey))
		box.OnChange = function(_, value)
			if self.Updating then
				return
			end
			self:SendChange(setting, value)
		end
		return box
	end

	self.PlayerGive = addCheckbox("admin_playergive", "playergive")
	self.AdminWeapons = addCheckbox("admin_adminweapons", "adminweapons")

	local note = vgui.Create("DLabel", self)
	note:Dock(TOP)
	note:DockMargin(8, 16, 8, 0)
	note:SetTall(58)
	note:SetWrap(true)
	note:SetText(L.GetPhrase("admin_note"))

	self:Refresh()
end

function ADMIN_PANEL:Refresh()
	self.Updating = true

	if IsValid(self.PlayerGive) then
		self.PlayerGive:SetChecked(State.playerGive == true)
	end
	if IsValid(self.AdminWeapons) then
		self.AdminWeapons:SetChecked(State.adminWeapons == true)
	end

	self.Updating = false
end

vgui.Register("HGLoadoutsAdminPanel", ADMIN_PANEL, "DPanel")
vgui.Register("HGLoadoutsMenu", PANEL, "DFrame")

local function openMenu()
	if IsValid(L.Menu) then
		L.Menu:Close()
		return
	end

	L.Menu = vgui.Create("HGLoadoutsMenu")
	L.Menu:Refresh()
	requestList(true)
end

local function toggleMenu()
	if IsValid(L.Menu) then
		L.Menu:Close()
		return
	end
	openMenu()
end

concommand.Add("hg_loadouts_menu", toggleMenu)

if not _G.HGLoadoutsDesktopRegistered then
	_G.HGLoadoutsDesktopRegistered = true
	list.Add("DesktopWindows", {
		icon = "icon16/package.png",
		title = L.GetPhrase("title"),
		init = function()
			RunConsoleCommand("hg_loadouts_menu")
		end,
	})
end

hook.Add("PopulateToolMenu", "HGLoadouts", function()
	spawnmenu.AddToolMenuOption("Utilities", "User", "hg_loadout_presets", L.GetPhrase("title"), "", "", function(panel)
		panel:ClearControls()
		panel:Help(L.GetPhrase("menu_help"))
		panel:Button(L.GetPhrase("open_menu"), "hg_loadouts_menu")
	end)
end)
