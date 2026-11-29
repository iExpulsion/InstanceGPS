-- The right-click menu of the tracker's title (also /igps menu): quick switches, the route or wing to follow, this
-- run's progress, and the way into the options window. The arrow and the 3D view get a short one about where they
-- lead, as QuestGPS's arrow does: skip the quest stop, the route to follow, navigation here, the options. Drawn in
-- the style kit's menu look; a click anywhere else closes it.
local _, ns = ...
local DN, S = ns.DN, ns.Style
local C = S.colors

local MENU_W, HEADING_H = 210, 20
local menu

local function Build()
	menu = CreateFrame("Frame", "InstanceGPSMenu", UIParent)
	menu:SetFrameStrata("FULLSCREEN_DIALOG")
	menu:SetClampedToScreen(true)
	menu:EnableMouse(true)
	DN.PixelScale(menu)
	S.Frame(menu, "menu")
	menu:Hide()
	menu.items = {}
	S.TrackPopup(menu)
end

local function Item(i)
	local item = menu.items[i]
	if not item then
		item = CreateFrame("Button", nil, menu)
		S.Highlight(item)
		item.text = S.Text(item, "small")
		item.text:SetPoint("LEFT", 8, 0)
		item.text:SetPoint("RIGHT", -8 - S.CHECK_H, 0)
		item.heading = S.Text(item, "small", C.muted)
		item.heading:SetPoint("LEFT", 8, -2)
		item.check = S.Check(item)
		item.check:SetPoint("RIGHT", -6, 0)
		item.check:EnableMouse(false)
		item:SetScript("OnClick", function(self)
			if not self.keepOpen then menu:Hide() end
			self.action()
			if self.keepOpen then DN:ShowMenu(menu.owner, true) end
		end)
		menu.items[i] = item
	end
	return item
end

local function Toggle(key)
	return function()
		DN.opt[key] = not DN.opt[key]
		DN:ApplyOptions()
	end
end

-- The route or wing to follow, when there's a choice
local function RouteEntries(list, inst)
	if inst and #inst.routes > 1 then
		list[#list + 1] = { heading = "Route / Wing" }
		for i, r in ipairs(inst.routes) do
			list[#list + 1] = { text = r.name or ("Route " .. i), checked = DN.routeIndex == i,
				action = function() DN:SetRoute(i, true) end }
		end
		list[#list + 1] = { text = "Follow Me (Automatic)", checked = not DN.routeManual,
			action = function() DN.routeManual = false end }
	end
end

-- The arrow's and the 3D view's entries
local function ShortEntries()
	local inst, target = DN.inst, DN.wp.boss
	local list = { { heading = DN.Window.Title() } }
	if inst and target and target.quest then
		list[#list + 1] = { text = "Skip This Quest Stop", action = function() DN:SkipQuest(target) end }
	end
	RouteEntries(list, inst)
	if inst then
		if #list > 1 then list[#list + 1] = { heading = inst.name } end
		list[#list + 1] = { text = "Turn Off Navigation Here", action = function() DN:SetOff(inst.mapId, true) end }
	end
	list[#list + 1] = { text = "Options...", action = function() DN:OpenOptions() end }
	return list
end

-- The menu's entries: { text, action, checked = true/false for a switch, keepOpen, danger } or { heading }
local function Entries()
	local o, inst = DN.opt, DN.inst
	local list = {
		{ heading = DN.Window.Title() },
		{ text = "Show Arrow", checked = o.arrow, action = Toggle("arrow"), keepOpen = true },
		{ text = "Show Boss Tracker", checked = o.tracker, action = Toggle("tracker"), keepOpen = true },
	}
	if DN:QuestGPS() then
		list[#list + 1] = { text = "Merge with QuestGPS's Tracker", checked = o.questTracker,
			action = function()
				Toggle("questTracker")()
				DN:RefreshQuestCard(true)
			end }
	end
	local rest = {
		{ text = "Route on the Dungeon Map", checked = o.mapOverlay, action = Toggle("mapOverlay"), keepOpen = true },
		{ text = "Path on the Minimap", checked = o.pathMinimap, action = Toggle("pathMinimap"), keepOpen = true },
		{ text = "Path HUD Around the Character", checked = o.pathHud, action = Toggle("pathHud"), keepOpen = true },
		{ text = "3D Path View", checked = o.pathView, action = Toggle("pathView"), keepOpen = true },
		{ text = "Lock Frames", checked = o.lockFrames, action = Toggle("lockFrames"), keepOpen = true },
	}
	for _, e in ipairs(rest) do list[#list + 1] = e end
	RouteEntries(list, inst)
	local target = inst and DN.wp.boss
	if target and target.quest then
		list[#list + 1] = { heading = "Quest" }
		list[#list + 1] = { text = "Skip This Quest Stop", action = function() DN:SkipQuest(target) end }
	end
	if inst then
		list[#list + 1] = { heading = inst.name }
		list[#list + 1] = { text = "Navigation Here", checked = not DN:IsOff(inst.mapId), keepOpen = true,
			action = function() DN:SetOff(inst.mapId, not DN:IsOff(inst.mapId)) end }
		list[#list + 1] = { text = "Reset Progress for This Run", danger = true,
			action = function() StaticPopup_Show("INSTANCEGPS_RESET") end }
	end
	list[#list + 1] = { heading = "Options" }
	list[#list + 1] = { text = "Instances...", action = function() DN:OpenOptions(true) end }
	list[#list + 1] = { text = "All Options...", action = function() DN:OpenOptions() end }
	return list
end

-- Opens the menu at the cursor (or where it already is, when `again` redraws it after a switch); `short` for the
-- arrow's and the 3D view's
function DN:ShowMenu(anchor, again, short)
	if not menu then Build() end
	menu.short = (again and menu.short) or (not again and short) or false
	local list = menu.short and ShortEntries() or Entries()
	local m = S.metrics.menuInset
	local y, width = -m, MENU_W
	for i, e in ipairs(list) do
		local item = Item(i)
		local h = e.heading and HEADING_H or S.CONTROL_H
		item:SetHeight(h)
		item:ClearAllPoints()
		item:SetPoint("TOPLEFT", m, y)
		item:SetPoint("TOPRIGHT", -m, y)
		y = y - h
		item.action, item.keepOpen = e.action, e.keepOpen
		if e.heading then
			item.heading:SetText(e.heading)
			item.heading:Show()
			item.text:Hide()
			item.check:Hide()
			item:Disable()
			width = math.max(width, math.ceil(item.heading:GetStringWidth() or 0) + 16)
		else
			item.heading:Hide()
			item.text:SetText(e.text)
			item.text:SetTextColor(unpack(e.danger and C.bad or C.text))
			item.text:Show()
			if e.checked ~= nil then
				item.check:SetChecked(e.checked and true or false)
				item.check:Show()
			else
				item.check:Hide()
			end
			item:Enable()
			width = math.max(width, math.ceil(item.text:GetStringWidth() or 0) + 16 + S.CHECK_H)
		end
		item:Show()
	end
	for i = #list + 1, #menu.items do menu.items[i]:Hide() end
	menu:SetSize(width + 2 * m, -y + m)
	menu.owner = anchor
	if not again then
		local scale = menu:GetEffectiveScale()
		local x, cy = GetCursorPosition()
		menu:ClearAllPoints()
		menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, cy / scale)
		S.CloseMenus()
	end
	menu:Show()
end
