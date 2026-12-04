-- Vendored from MaterialCraftUI v1.11.0-7-g1f20c3d. Change it there, then run tools/sync_style.py.
-- MIT License, Copyright (c) 2026 Expulsion: https://github.com/iExpulsion/MaterialCraftUI
-- Classic: the default UI's own look, drawn entirely from textures the 3.3.5 client ships, so there's no art in
-- this folder. Dialog-box windows, red panel buttons, gold text, tooltip-bordered menus and lists, and the quest
-- log's row highlight. Load it after Style.lua; S.UseSkin("classic") switches to it.
local _, NS = ...
local S = NS.Style

local DIALOG_BG = "Interface\\DialogFrame\\UI-DialogBox-Background"
local DIALOG_EDGE = "Interface\\DialogFrame\\UI-DialogBox-Border"
local TOOLTIP_BG = "Interface\\Tooltips\\UI-Tooltip-Background"
local TOOLTIP_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
local BUTTON = "Interface\\Buttons\\UI-Panel-Button-"
local INPUT = "Interface\\Common\\Common-Input-Border"
-- the quest log's title row highlight, made for list rows (the quest greeting's highlight glows past a short row)
local ROW_HIGHLIGHT = "Interface\\QuestFrame\\UI-QuestLogTitleHighlight"
local CHECK = "Interface\\Buttons\\UI-CheckBox-"
local SLIDER, SLIDER_H = "Interface\\Buttons\\UI-SliderBar-", 17
local PLAIN = "Interface\\Buttons\\WHITE8X8"
-- The open Interface Options tab, drawn at its own size (128 by 32) so its one pixel lines stay sharp: the columns
-- where its left cap, middle and right cap start and end, without the empty art outside them, and its first row. The
-- rows past TAB_H + 1 are feet that flare into the stock window's frame. Its side lines are TAB_LINE in from the crop.
local TAB = "Interface\\OptionsFrame\\UI-OptionsFrame-ActiveTab"
local TAB_COLS, TAB_ROW, TAB_H, TAB_LINE = { 10, 20, 108, 118 }, 1, 24, 1
-- how much lower a tab that isn't open is, how dark its lines are, and how far its label drops
local TAB_DROP, TAB_SHADE, TAB_LABEL_DROP = 3, 0.55, 1
-- how much larger than the checkbox its art is drawn: the stock box fills about the middle 60% of its texture
local CHECK_ART = 1.7

-- How far a window's content starts in from its edges: inside the dialog border's 11 pixels.
local EDGE = 12
-- how much black goes over the dialog background, a window's and a popup's
local WINDOW_FILL, POPUP_FILL = 0.5, 0.8
-- The panel button art's caps, as the stock template crops them: 12 of 128 pixels each side, 22 of 32 tall.
local CAP, CAP_U, MID_U, ART_V = 12, 0.09375, 0.53125, 0.6875
local BUTTON_RIGHT = 0.625

-- Label colors for each button kind, from the stock fonts: gold, white when it's the selected one, red for danger.
local GOLD, WHITE, GRAY = { 1, 0.82, 0, 1 }, { 1, 1, 1, 1 }, { 0.5, 0.5, 0.5, 1 }
local LABEL = { primary = GOLD, secondary = GOLD, ghost = GOLD, selected = WHITE, danger = { 1, 0.35, 0.3, 1 } }

local function tooltipPanel(f, alpha)
	f:SetBackdrop({ bgFile = TOOLTIP_BG, edgeFile = TOOLTIP_EDGE, tile = true, tileSize = 16, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	f:SetBackdropColor(0, 0, 0, alpha or 0.9)
	f:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
end

-- Three slices of a texture across a frame: fixed caps of `cap` pixels, the middle stretching.
local function threeSlice(frame, layer, texture, cap, u0, u1, u2, u3, v1)
	local parts = {}
	for i = 1, 3 do parts[i] = frame:CreateTexture(nil, layer) end
	parts[1]:SetTexCoord(u0, u1, 0, v1)
	parts[2]:SetTexCoord(u1, u2, 0, v1)
	parts[3]:SetTexCoord(u2, u3, 0, v1)
	parts[1]:SetPoint("TOPLEFT")
	parts[1]:SetPoint("BOTTOMLEFT")
	parts[3]:SetPoint("TOPRIGHT")
	parts[3]:SetPoint("BOTTOMRIGHT")
	parts[1]:SetWidth(cap)
	parts[3]:SetWidth(cap)
	parts[2]:SetPoint("TOPLEFT", parts[1], "TOPRIGHT")
	parts[2]:SetPoint("BOTTOMRIGHT", parts[3], "BOTTOMLEFT")
	local set = { parts = parts }
	function set:SetTexture(path) for _, t in ipairs(parts) do t:SetTexture(path) end end
	function set:SetVertexColor(...) for _, t in ipairs(parts) do t:SetVertexColor(...) end end
	if texture then set:SetTexture(texture) end
	return set
end

-- The line under a tab bar, in two pieces so the open tab can break it. The texture the caller anchors is an unseen
-- guide they follow.
local function tabLine(parent)
	local guide = parent:CreateTexture(nil, "BORDER")
	guide:SetTexture(PLAIN)
	guide:SetVertexColor(0, 0, 0, 0)
	local function piece(side)
		local t = parent:CreateTexture(nil, "BORDER")
		t:SetTexture(PLAIN)
		t:SetVertexColor(0.6, 0.6, 0.6, 0.9)
		t:SetHeight(1)
		t:SetPoint("TOP" .. side, guide)
		return t
	end
	guide.left, guide.right = piece("LEFT"), piece("RIGHT")
	guide.left:SetPoint("RIGHT", guide)
	guide.right:Hide()
	parent.tabLine = guide
	return guide
end

-- Breaks the line under a tab as it opens, each piece ending under one of its sides, and closes it again when that
-- tab closes, unless another has opened since.
local function breakLine(line, tab, on)
	if on then
		line.open = tab
		line.left:SetPoint("RIGHT", tab, "LEFT", TAB_LINE + 1, 0)
		line.right:SetPoint("LEFT", tab, "RIGHT", -TAB_LINE - 1, 0)
		line.right:Show()
	elseif line.open == tab then
		line.open = nil
		line.left:SetPoint("RIGHT", line)
		line.right:Hide()
	end
end

-- The quest log's highlight over a row, shown while the mouse is over it.
local function rowHighlight(f)
	local t = f:CreateTexture(nil, "HIGHLIGHT")
	t:SetTexture(ROW_HIGHLIGHT)
	t:SetBlendMode("ADD")
	t:SetAllPoints()
	return t
end

S.RegisterSkin("classic", {
	label = "Classic",
	credit = "The default UI's own frames, buttons and fonts.",
	roles = {
		surfaceLowest = "000000", surface = "0b0b0b", surfaceLow = "111111", surfaceContainer = "161616",
		surfaceHigh = "262626", onSurface = "ffffff", onSurfaceVariant = "bfbfbf", outline = "999999",
		outlineVariant = "4d4d4d", primary = "ffd100", onPrimary = "000000", error = "ff3a30", errorContainer = "5a1210",
		success = "1eff00", warning = "ff8000", red = "ff4040", blue = "40a0ff", green = "40ff40", yellow = "ffd100",
	},
	-- rows take a blue wash on hover and a gold one when selected, as the quest log does
	colors = function(c)
		c.heading = GOLD
		c.disabled = GRAY
		c.rowHover = { 0.25, 0.45, 0.95, 0.22 }
		c.rowSelected = { 1, 0.82, 0, 0.18 }
		c.navSelected = WHITE
		c.arrow = GOLD
		c.scrollThumb = { 0.55, 0.55, 0.55, 1 }
		c.scrollThumbHover = { 0.85, 0.85, 0.85, 1 }
		c.scrollTrack = { 0, 0, 0, 0.5 }
	end,
	-- the tooltip border on menus, wells and the sidebar is 4 pixels; rows sit inside it
	metrics = { edge = EDGE, inset = 16, navInset = 4, wellInset = 4, menuInset = 4, tabPad = 12 },
	-- the red panel button: its normal, pushed and disabled faces in three slices, and the stock additive highlight
	button = function(b)
		b.face = threeSlice(b, "BORDER", BUTTON .. "Up", CAP, 0, CAP_U, MID_U, BUTTON_RIGHT, ART_V)
		local glow = b:CreateTexture(nil, "HIGHLIGHT")
		glow:SetTexture(BUTTON .. "Highlight")
		glow:SetTexCoord(0, BUTTON_RIGHT, 0, ART_V)
		glow:SetBlendMode("ADD")
		glow:SetAllPoints()
		b.glow = glow
	end,
	-- a selected segment shows the pushed face, so the row reads as a set of toggles
	paintButton = function(b, enabled)
		local face = not enabled and "Disabled" or (b.down or b.kind == "selected") and "Down" or "Up"
		b.face:SetTexture(BUTTON .. face)
		b.glow:SetAlpha(enabled and 1 or 0)
		b.label:SetTextColor(unpack(enabled and (LABEL[b.kind] or GOLD) or GRAY))
	end,
	frame = function(f, role)
		if role == "menu" then
			tooltipPanel(f, 0.95)
		else
			f:SetBackdrop({ bgFile = DIALOG_BG, edgeFile = DIALOG_EDGE, tile = true, tileSize = 32, edgeSize = 32,
				insets = { left = 11, right = 12, top = 12, bottom = 11 } })
			f:SetBackdropColor(1, 1, 1, 1)
			f:SetBackdropBorderColor(1, 1, 1, 1)
			-- the dialog background is see-through in its art; black over it inside the border makes a window
			-- readable over the world, and a popup over the window behind it
			local fill = f:CreateTexture(nil, "BACKGROUND")
			fill:SetTexture("Interface\\Buttons\\WHITE8X8")
			fill:SetVertexColor(0, 0, 0, role == "popup" and POPUP_FILL or WINDOW_FILL)
			fill:SetPoint("TOPLEFT", 11, -12)
			fill:SetPoint("BOTTOMRIGHT", -12, 11)
			f.fill = fill
		end
	end,
	well = function(f)
		tooltipPanel(f, 0.75)
	end,
	-- no rule under a title bar, which the dialog frame already sets apart; a soft gray line under tab bars, table
	-- headers and beside section headings, like the tooltip border's
	line = function(parent, kind)
		local t
		if kind == "tabs" then
			t = tabLine(parent)
		else
			t = parent:CreateTexture(nil, "BORDER")
			t:SetTexture(PLAIN)
			t:SetVertexColor(0.6, 0.6, 0.6, 0.45)
			if kind == "rule" then t:Hide() end
		end
		return t, 1
	end,
	sidebar = function(side)
		tooltipPanel(side, 0.6)
	end,
	highlight = function(f)
		rowHighlight(f)
	end,
	-- hover is the quest log's highlight; the selected entry keeps it lit in gold
	navEntry = function(b)
		rowHighlight(b)
		b.selectedTex = b:CreateTexture(nil, "BACKGROUND")
		b.selectedTex:SetTexture(ROW_HIGHLIGHT)
		b.selectedTex:SetBlendMode("ADD")
		b.selectedTex:SetVertexColor(1, 0.82, 0)
		b.selectedTex:SetAllPoints()
		b.label:SetPoint("LEFT", S.PAD, 0)
	end,
	paintNav = function(b, on)
		if on then b.selectedTex:Show() else b.selectedTex:Hide() end
	end,
	-- list and table rows light like the quest log's: hover in its highlight, the selected row kept lit in gold
	row = function(r)
		rowHighlight(r)
		r.selectedTex = r:CreateTexture(nil, "BACKGROUND")
		r.selectedTex:SetTexture(ROW_HIGHLIGHT)
		r.selectedTex:SetBlendMode("ADD")
		r.selectedTex:SetVertexColor(1, 0.82, 0)
		r.selectedTex:SetAllPoints()
	end,
	paintRow = function(r, on)
		if on then r.selectedTex:Show() else r.selectedTex:Hide() end
	end,
	-- the Interface Options tab along the bar's bottom, filled so it stands off the window, with the label centered on it
	tab = function(b)
		local h = b:GetHeight() or TAB_H
		b.tabH = math.min(h, TAB_H)
		b.labelY = -math.floor((h - b.tabH) / 2)
		b.parts = {}
		for i = 1, 3 do
			b.parts[i] = b:CreateTexture(nil, "BORDER")
			b.parts[i]:SetTexture(TAB)
		end
		b.parts[1]:SetPoint("BOTTOMLEFT")
		b.parts[1]:SetWidth(TAB_COLS[2] - TAB_COLS[1])
		b.parts[3]:SetPoint("BOTTOMRIGHT")
		b.parts[3]:SetWidth(TAB_COLS[4] - TAB_COLS[3])
		b.parts[2]:SetPoint("BOTTOMLEFT", b.parts[1], "BOTTOMRIGHT")
		b.parts[2]:SetPoint("BOTTOMRIGHT", b.parts[3], "BOTTOMLEFT")
		local function inside(layer)
			local t = b:CreateTexture(nil, layer)
			t:SetTexture(PLAIN)
			t:SetPoint("BOTTOMLEFT", TAB_LINE + 1, 0)
			t:SetPoint("BOTTOMRIGHT", -TAB_LINE - 1, 0)
			return t
		end
		b.fill, b.glow = inside("BACKGROUND"), inside("HIGHLIGHT")
		b.glow:SetBlendMode("ADD")
		b.glow:SetVertexColor(1, 1, 1, 0.08)
	end,
	-- the open tab is lit from the top and runs into the page, breaking the bar's line; the others are lower and dark
	paintTab = function(b, on)
		local h = b.tabH - (on and 0 or TAB_DROP)
		local shade = on and 1 or TAB_SHADE
		for i, t in ipairs(b.parts) do
			t:SetTexCoord(TAB_COLS[i] / 128, TAB_COLS[i + 1] / 128, TAB_ROW / 32, (TAB_ROW + h) / 32)
			t:SetHeight(h)
			t:SetVertexColor(shade, shade, shade)
		end
		b.fill:SetHeight(h - 2)
		b.glow:SetHeight(h - 2)
		if on then
			b.fill:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.14)
		else
			b.fill:SetGradientAlpha("VERTICAL", 0, 0, 0, 0.35, 0, 0, 0, 0.35)
		end
		b.label:SetPoint("LEFT", S.metrics.tabPad, b.labelY - (on and 0 or TAB_LABEL_DROP))
		local line = b.rule or b:GetParent() and b:GetParent().tabLine
		if line and line.left then breakLine(line, b, on) end
	end,
	-- the stock checkbox, its art drawn larger than the box, since the box fills only the middle of it
	check = function(b)
		local size = (b:GetWidth() or 14) * CHECK_ART
		local function layer(name, path)
			local t = b:CreateTexture(nil, name)
			t:SetTexture(path)
			t:SetPoint("CENTER")
			t:SetWidth(size)
			t:SetHeight(size)
			return t
		end
		b.box = layer("BACKGROUND", CHECK .. "Up")
		b.tick = layer("ARTWORK", CHECK .. "Check")
		b.glow = layer("HIGHLIGHT", CHECK .. "Highlight")
		b.glow:SetBlendMode("ADD")
	end,
	paintCheck = function(b)
		if b.on then b.tick:Show() else b.tick:Hide() end
		b.tick:SetTexture(CHECK .. (b.usable and "Check" or "Check-Disabled"))
		b.box:SetDesaturated(not b.usable)
		b.glow:SetAlpha(b.usable and 1 or 0)
	end,
	-- the Interface Options slider: its bordered groove, 17 tall in the middle of the control, and its knob
	slider = function(s)
		s.bar = CreateFrame("Frame", nil, s)
		s.bar:SetHeight(SLIDER_H)
		s.bar:SetPoint("LEFT")
		s.bar:SetPoint("RIGHT")
		s.bar:SetFrameLevel(s:GetFrameLevel())
		s.bar:SetBackdrop({ bgFile = SLIDER .. "Background", edgeFile = SLIDER .. "Border", tile = true, tileSize = 8,
			edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 } })
		local thumb = s:CreateTexture(nil, "OVERLAY")
		thumb:SetTexture(SLIDER .. "Button-Horizontal")
		thumb:SetSize(32, 32)
		s:SetThumbTexture(thumb)
	end,
	paintSlider = function(s)
		local thumb = s:GetThumbTexture()
		local shade = not s.usable and 0.45 or s.hovered and 1 or 0.85
		thumb:SetVertexColor(shade, shade, shade)
		thumb:SetDesaturated(not s.usable)
		if s.usable then s.valueText:SetTextColor(1, 1, 1) else s.valueText:SetTextColor(0.5, 0.5, 0.5) end
	end,
	-- one-line fields are the stock edit box border; tall ones a tooltip-bordered box
	input = function(e, tall)
		e.tall = tall
		if tall then
			tooltipPanel(e.box, 0.75)
		else
			e.border = threeSlice(e, "BACKGROUND", INPUT, 8, 0, 0.0625, 0.9375, 1, 0.625)
		end
	end,
	-- a field brightens while hovered or focused; a tall box's border turns gold while focused
	paintInput = function(e)
		if e.tall then
			if e.focused then e.box:SetBackdropBorderColor(1, 0.82, 0, 1) else e.box:SetBackdropBorderColor(0.6, 0.6, 0.6, 1) end
		else
			local v = (e.focused or e.hovered) and 1 or 0.8
			e.border:SetVertexColor(v, v, v)
		end
	end,
})
