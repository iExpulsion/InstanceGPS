-- Minimal WoW 3.3.5 API mock for running InstanceGPS logic outside the game.
local mock = {}
_G.MOCK = mock

-- universal stub object: every method exists and returns sensible values
local function Stub(name)
	local o = { __name = name, scripts = {}, shown = false, w = 100, h = 100, events = {} }
	return setmetatable(o, { __index = function(t, k)
		if type(k) ~= "string" or not k:match("^%u") then return nil end
		local f
		if k == "SetScript" then f = function(self, s, fn) self.scripts[s] = fn end
		elseif k == "HookScript" then f = function(self, s, fn) self.scripts[s] = fn end
		elseif k == "GetScript" then f = function(self, s) return self.scripts[s] end
		elseif k == "Show" then f = function(self) self.shown = true end
		elseif k == "Hide" then f = function(self) self.shown = false end
		elseif k == "IsShown" or k == "IsVisible" then f = function(self) return self.shown end
		-- each frame hears an event once, however many events it registers
		elseif k == "RegisterEvent" then f = function(self, e)
			if not next(self.events) then mock.frames[#mock.frames + 1] = self end
			self.events[e] = true
		end
		elseif k == "GetWidth" then f = function(self) return self.w end
		elseif k == "GetHeight" then f = function(self) return self.h end
		elseif k == "SetWidth" then f = function(self, v) self.w = v end
		elseif k == "SetHeight" then f = function(self, v) self.h = v end
		elseif k == "GetFrameLevel" then f = function() return 1 end
		elseif k == "GetEffectiveScale" or k == "GetScale" then f = function() return 1 end
		elseif k == "GetStringHeight" then f = function() return 12 end
		elseif k == "SetFrameStrata" then f = function(self, v) self.strata = v end
		elseif k == "SetToplevel" then f = function(self, v) self.toplevel = v end
		-- given a file path, the thumb is a texture of its own, as in the client
		elseif k == "SetThumbTexture" then f = function(self, tex) self.thumb = type(tex) == "table" and tex or Stub("Thumb") end
		elseif k == "GetThumbTexture" then f = function(self) return self.thumb end
		elseif k == "GetPoint" then f = function() return "CENTER", nil, "CENTER", 0, 0 end
		-- with mock.lean these keep nothing, so the garbage test measures the addon alone
		elseif k == "SetPoint" then f = function(self, ...) if not mock.lean then self.point = { ... } end end
		elseif k == "ClearAllPoints" then f = function(self) self.point = nil end
		elseif k == "SetTexCoord" then f = function(self, ...) if not mock.lean then self.tc = { ... } end end
		elseif k == "SetVertexColor" then f = function(self, r, g, b, a) if not mock.lean then self.color = { r, g, b, a or 1 } end end
		elseif k == "SetAttribute" then f = function(self, a, v) self.attrs = self.attrs or {}; self.attrs[a] = v end
		elseif k == "GetAttribute" then f = function(self, a) return self.attrs and self.attrs[a] end
		elseif k == "SetChecked" then f = function(self, v) self.checked = v and 1 or nil end
		elseif k == "GetChecked" then f = function(self) return self.checked end
		elseif k == "GetStringWidth" then f = function(self) return #(self.text or "") * 6 end
		elseif k == "SetText" then f = function(self, v) self.text = v end
		elseif k == "GetText" then f = function(self) return self.text end
		elseif k == "CreateTexture" then f = function(self, ...)
			local t = Stub(k)
			mock.created[self] = mock.created[self] or {}
			table.insert(mock.created[self], t)
			t.shown = true
			return t
		end
		elseif k == "SetTexture" then f = function(self, v) self.file = v end
		elseif k == "SetSize" then f = function(self, w, h) self.size, self.w, self.h = w, w, h end
		elseif k == "CreateFontString" then f = function(self, ...)
			local t = Stub(k)
			mock.fonts[self] = mock.fonts[self] or {}
			table.insert(mock.fonts[self], t)
			t.shown = true
			return t
		end
		elseif k:match("^Create") then f = function(self, ...) return Stub(k) end
		else f = function(self) return nil end end
		rawset(t, k, f)
		return f
	end })
end
mock.Stub = Stub
mock.frames = {}
mock.created = {}
mock.fonts = {}
mock.all = {}

function CreateFrame(kind, name, parent, template)
	local f = Stub(kind)
	mock.all[#mock.all + 1] = f
	if name then
		_G[name] = f
		for _, part in ipairs({ "Text", "Low", "High" }) do _G[name .. part] = Stub(part) end
		-- a scroll frame template's bar and its arrow buttons, by the names the client gives them
		if template == "UIPanelScrollFrameTemplate" then
			for _, part in ipairs({ "ScrollBar", "ScrollBarScrollUpButton", "ScrollBarScrollDownButton" }) do
				_G[name .. part] = Stub(part)
			end
		end
	end
	return f
end
UIParent = Stub("UIParent")
WorldMapButton = Stub("WorldMapButton")
WorldMapButton.w, WorldMapButton.h = 1002, 668
WorldMapFrame = Stub("WorldMapFrame")
WorldMapTooltip = Stub("tip")
GameTooltip = Stub("tip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("[chat] " .. tostring(m):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end }
StaticPopupDialogs = {}
SlashCmdList = {}
YES, NO, CLOSE = "Yes", "No", "Close"
INSTANCE_RESET_SUCCESS = "%s has been reset."
function GetAddOnMetadata() return "test" end
-- no other addons installed (MaterialCraftUI looks for skin packs)
function GetNumAddOns() return 0 end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function time() return mock.now or os.time() end
function GetTime() return mock.now or os.time() end
function SecondsToTime(s) return tostring(s) .. "s" end
function RequestRaidInfo() end
function GetNumSavedInstances() return 0 end
function GetSavedInstanceInfo() end
function IsInInstance() return mock.inInstance, mock.itype end
function GetInstanceInfo() return mock.instName, mock.itype, mock.diff or 1, mock.diffName or "Normal", mock.maxPlayers or 5 end
function SetMapToCurrentZone() end
function GetMapInfo() return mock.mapFile end
function GetCurrentMapDungeonLevel() return mock.level or 0 end
-- group members' map positions: mock.unitPos[unit] = { mx, my }
function GetPlayerMapPosition(unit)
	local u = mock.unitPos and mock.unitPos[unit]
	if u then return u[1], u[2] end
	return mock.mx or 0, mock.my or 0
end
-- the spell an item casts on use: mock.itemSpells[itemId] = name
mock.itemSpells = {}
function GetItemSpell(id) return mock.itemSpells[id] end
-- the world state lines at the top of the screen: mock.worldStates = { text, ... } (all shown)
function GetNumWorldStateUI() return mock.worldStates and #mock.worldStates or 0 end
function GetWorldStateUIInfo(i) return 0, 1, mock.worldStates[i] end
function GetPlayerFacing() return mock.facing or 0 end
function UnitExists() return false end
function EasyMenu() end
function CloseDropDownMenus() end
function ReloadUI() end
function StaticPopup_Show(which, a1) mock.popup = { which = which, text = a1 } return mock.popup end
function UnitIsDeadOrGhost() return mock.dead end
function tinsert(t, v) table.insert(t, v) end
-- what the vendored style kit (UI/Style.lua) and the windows touch
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
function CreateFont(name)
	local f = Stub("Font")
	if name then _G[name] = f end
	return f
end
function IsMouseButtonDown() return false end
function MouseIsOver() return false end
function hooksecurefunc() end
function HideUIPanel() end
function PlaySound() end
function GetCursorPosition() return 400, 300 end
function IsShiftKeyDown() return false end
UISpecialFrames = {}

-- fire an event on every registered frame
function mock.Fire(event, ...)
	for _, f in ipairs(mock.frames) do
		if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
	end
end

function mock.Tick(dt)
	for _, f in ipairs(mock.all) do
		if f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt or 0.2) end
	end
end
function UnitFactionGroup() return MOCK.faction or "Alliance" end
function UnitGUID(unit) return unit == "player" and not MOCK.noGuid and (MOCK.guid or "0x0000000000000001") or nil end

Minimap = Stub("Minimap"); Minimap.w, Minimap.h = 140, 140
mock.cvars = { minimapZoom = "0", minimapInsideZoom = "2", rotateMinimap = "0" }
mock.zoom = 2
function Minimap:GetZoom() return mock.zoom end
function Minimap:SetZoom(z) mock.zoom = z end
function GetCVar(k) return mock.cvars[k] end
mock.categories = {}
function InterfaceOptions_AddCategory(p) table.insert(mock.categories, p) end
-- dropdowns: Initialize keeps the menu builder, AddButton collects what it adds
function UIDropDownMenu_Initialize(dd, fn) dd.init = fn end
function UIDropDownMenu_SetWidth() end
function UIDropDownMenu_SetText(dd, t) dd.ddText = t end
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(info) table.insert(mock.ddButtons, info) end
mock.ddButtons = {}
function InterfaceOptionsFrame_OpenToCategory() end
function UnitAffectingCombat() return mock.combat end
function InCombatLockdown() return mock.combat end
-- bag contents: mock.bags[itemId] = count
mock.bags = {}
function GetItemCount(id) return mock.bags[id] or 0 end
function GetItemIcon(id) return "Interface\\Icons\\Item" .. id end
-- the skill list: mock.skills = { { "Lockpicking", 250 }, ... }, with a header line first as the client has
mock.skills = {}
function GetNumSkillLines() return #mock.skills + 1 end
function GetSkillLineInfo(i)
	if i == 1 then return "Secondary Skills", 1, 1, 0 end
	local s = mock.skills[i - 1]
	return s[1], nil, nil, s[2]
end
-- group size, and turned-in quests: mock.questsDone[questId] = true, read on QUEST_QUERY_COMPLETE
function GetNumPartyMembers() return mock.party or 0 end
function GetNumRaidMembers() return mock.raid or 0 end
mock.questsDone = {}
function QueryQuestsCompleted() mock.queried = (mock.queried or 0) + 1 end
function GetQuestsCompleted(t)
	t = t or {}
	for q, v in pairs(mock.questsDone) do t[q] = v end
	return t
end
function GetItemCooldown() return 0, 0, 1 end
function GetSpellCooldown() return 0, 0, 1 end
function CooldownFrame_SetTimer() end
-- record texture placement so tests can inspect what the path views draw
mock.placed = 0
-- achievement statistics: mock.stat[id] = count (string "--" when never done, like the client)
mock.stat = {}
function GetStatistic(id) local v = mock.stat[id] return v and tostring(v) or "--" end
mock.achName = {}
function GetAchievementInfo(id) return id, mock.achName[id] or ("Stat " .. id .. " (Test " .. id .. ")") end
