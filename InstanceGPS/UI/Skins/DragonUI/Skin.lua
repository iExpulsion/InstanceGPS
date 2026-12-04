-- Vendored from MaterialCraftUI v1.11.0-7-g1f20c3d. Change it there, then run tools/sync_style.py.
-- MIT License, Copyright (c) 2026 Expulsion: https://github.com/iExpulsion/MaterialCraftUI
-- DragonUI: the metal-framed windows, red buttons and minimal controls of the DragonUI addon, drawn from the art
-- DragonUI installs (its ForeverUI atlas), so there's no art in this folder. It registers only when DragonUI is
-- loaded with every piece it draws; list DragonUI under the addon's OptionalDeps so it loads first. Load it after
-- Style.lua; S.UseSkin("dragonui") switches to it.
local _, NS = ...
local S = NS.Style
local DUI = _G.DragonUI
local ATLAS = DUI and DUI.ForeverAtlas
local ROCK = DUI and DUI._dir and DUI._dir .. "UI\\ui-background-rock"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local GOLD, WHITE_TEXT, GRAY = { 1, 0.82, 0, 1 }, { 1, 1, 1, 1 }, { 0.5, 0.5, 0.5, 1 }
local LABEL = { primary = GOLD, secondary = GOLD, ghost = GOLD, selected = WHITE_TEXT, danger = { 1, 0.4, 0.35, 1 } }
local BRONZE = { 0.62, 0.45, 0.26, 1 }

-- How far a window's content starts in: inside the metal, which runs 4 to 10 in from each edge.
local EDGE = 10
-- The metal frame's pieces sit outside the frame by these offsets, so their metal lands 4 in from each edge.
local RING_X, RING_RIGHT, RING_TOP, RING_BOTTOM = -8, -2, 9, -4
-- The top pieces (190 art rows, drawn at half size) carry the title band: rows 0-40 (the top rail and the band's
-- start), 40-68 (plain band, stretched to reach the title bar's rule), 68-190 (the band's bottom rail and below).
-- The bottom rail starts 5 rows into the last slice.
local TOP_ROWS, CUT_A, CUT_B, RAIL_INTO_C = 190, 40, 68, 2.5
local BAND_NATURAL = (CUT_B - CUT_A) / 2
-- The rule under a title bar: the band's bottom rail, rows 73-81 of the top edge.
local RULE_ROWS, RULE_H = { 73, 81 }, 4
-- A popup's diamond-studded frame is drawn at half size; its fill starts inside the wood.
local DIAMOND_SCALE, POPUP_FILL_INSET = 0.5, 7
-- The menu art hangs past the menu's edges, as DragonUI places it.
-- The art's bottom pieces carry about 3 more transparent rows below the border than the top ones above it, so it
-- hangs 3 further down than DragonUI places it, leaving the same room over the first row as under the last.
local MENU = { left = -10, top = 3, right = 10, bottom = -6, cap = 20 }
local MENU_INSET = 10
-- The options box rails, which a well's corner pieces carry 14 and 13 in from their outer edges.
local BOX_X, BOX_Y = 14, 13
local ROCK_TILE = 256
-- How much larger than the checkbox its art is drawn, for the art's own margin.
local CHECK_ART = 1.15

-- Every piece drawn; the skin is offered only when DragonUI has them all.
local PIECES = {
	"ui-frame-metal-cornertopleft", "ui-frame-metal-cornertopright", "ui-frame-metal-cornerbottomleft",
	"ui-frame-metal-cornerbottomright", "_ui-frame-metal-edgetop", "_ui-frame-metal-edgebottom",
	"!ui-frame-metal-edgeleft", "!ui-frame-metal-edgeright",
	"ui-frame-diamondmetal-cornertopleft", "ui-frame-diamondmetal-cornertopright",
	"ui-frame-diamondmetal-cornerbottomleft", "ui-frame-diamondmetal-cornerbottomright",
	"_ui-frame-diamondmetal-edgetop", "_ui-frame-diamondmetal-edgebottom", "!ui-frame-diamondmetal-edgeleft",
	"!ui-frame-diamondmetal-edgeright",
	"optionsframe-nineslice-cornertopleft", "optionsframe-nineslice-cornertopright",
	"optionsframe-nineslice-cornerbottomleft", "optionsframe-nineslice-cornerbottomright",
	"_optionsframe-nineslice-edgetop", "_optionsframe-nineslice-edgebottom", "!optionsframe-nineslice-edgeleft",
	"!optionsframe-nineslice-edgeright",
	"common-dropdown-bg-tl", "common-dropdown-bg-t", "common-dropdown-bg-tr", "common-dropdown-bg-l",
	"common-dropdown-bg-c", "common-dropdown-bg-r", "common-dropdown-bg-bl", "common-dropdown-bg-b",
	"common-dropdown-bg-br",
	"128-redbutton-left", "_128-redbutton-center", "128-redbutton-right", "128-redbutton-left-pressed",
	"_128-redbutton-center-pressed", "128-redbutton-right-pressed", "128-redbutton-left-disabled",
	"_128-redbutton-center-disabled", "128-redbutton-right-disabled", "128-redbutton-highlight",
	"common-dropdown-c-button-slice-left", "common-dropdown-c-button-slice-middle",
	"common-dropdown-c-button-slice-right", "common-dropdown-c-button-hover-1-slice-left",
	"common-dropdown-c-button-hover-1-slice-middle", "common-dropdown-c-button-hover-1-slice-right",
	"common-dropdown-c-button-pressed-1-slice-left", "common-dropdown-c-button-pressed-1-slice-middle",
	"common-dropdown-c-button-pressed-1-slice-right", "common-dropdown-c-button-open-slice-left",
	"common-dropdown-c-button-open-slice-middle", "common-dropdown-c-button-open-slice-right",
	"common-dropdown-c-button-disabled-slice-left", "common-dropdown-c-button-disabled-slice-middle",
	"common-dropdown-c-button-disabled-slice-right",
	"checkbox-minimal", "checkmark-minimal", "checkmark-minimal-disabled",
	"minimal_sliderbar_left", "_minimal_sliderbar_middle", "minimal_sliderbar_right", "minimal_sliderbar_button",
	"minimal-scrollbar-track-top", "!minimal-scrollbar-track-middle", "minimal-scrollbar-track-bottom",
	"minimal-scrollbar-small-thumb-top", "minimal-scrollbar-small-thumb-middle",
	"minimal-scrollbar-small-thumb-bottom", "minimal-scrollbar-small-thumb-top-over",
	"minimal-scrollbar-small-thumb-middle-over", "minimal-scrollbar-small-thumb-bottom-over",
	"common-search-border-left", "common-search-border-middle", "common-search-border-right",
	"options_tab_left", "options_tab_middle", "options_tab_right", "options_tab_active_left",
	"options_tab_active_middle", "options_tab_active_right",
	"options_list_hover", "options_list_active", "options_horizontaldivider",
}

-- The faces of the red button and of a dropdown, each its left, middle and right piece.
local RED = {
	normal = { "128-redbutton-left", "_128-redbutton-center", "128-redbutton-right" },
	pressed = { "128-redbutton-left-pressed", "_128-redbutton-center-pressed", "128-redbutton-right-pressed" },
	disabled = { "128-redbutton-left-disabled", "_128-redbutton-center-disabled", "128-redbutton-right-disabled" },
}
local function dropFace(state)
	local p = "common-dropdown-c-button-" .. state
	return { p .. "slice-left", p .. "slice-middle", p .. "slice-right" }
end
local DROP = {
	normal = dropFace(""), hover = dropFace("hover-1-"), pressed = dropFace("pressed-1-"), open = dropFace("open-"),
	disabled = dropFace("disabled-"),
}
-- The dropdown's body is the middle 48 of its art's 78 rows and starts 14 columns in, the rest being shadow; the red
-- button's is 60 of 64 rows, starting 2 in. Drawn this far past its frame, a dropdown's body is as big as a button's.
local DROP_OUT = { 60 / 64 * 14 / 48 - 2 / 64, (60 / 64 * 78 / 48 - 1) / 2 }
local THUMB = {
	normal = { "minimal-scrollbar-small-thumb-top", "minimal-scrollbar-small-thumb-middle", "minimal-scrollbar-small-thumb-bottom" },
	over = { "minimal-scrollbar-small-thumb-top-over", "minimal-scrollbar-small-thumb-middle-over",
		"minimal-scrollbar-small-thumb-bottom-over" },
}
local TAB = {
	normal = { "options_tab_left", "options_tab_middle", "options_tab_right" },
	active = { "options_tab_active_left", "options_tab_active_middle", "options_tab_active_right" },
}

local function available()
	local missing = not ATLAS
	for _, name in ipairs(PIECES) do
		missing = missing or not ATLAS[name]
	end
	return not missing
end

-- Part of an atlas piece on a texture: l..r and t..b as shares of the piece (the whole piece by default).
local function put(tex, name, l, r, t, b)
	local a = ATLAS[name]
	local u0, u1, v0, v1 = a[4], a[5], a[6], a[7]
	tex:SetTexture(a[1])
	tex:SetTexCoord(u0 + (u1 - u0) * (l or 0), u0 + (u1 - u0) * (r or 1), v0 + (v1 - v0) * (t or 0),
		v0 + (v1 - v0) * (b or 1))
	return a
end

-- The piece turned a quarter, so a horizontal strip runs down.
local function putTurned(tex, name)
	local a = ATLAS[name]
	tex:SetTexture(a[1])
	tex:SetTexCoord(a[4], a[7], a[5], a[7], a[4], a[6], a[5], a[6])
end

local function pieceSize(name)
	return ATLAS[name][2], ATLAS[name][3]
end

-- Runs layout(w, h) now and whenever the frame is resized or shown.
local function follow(frame, layout)
	local function run()
		local w, h = frame:GetWidth(), frame:GetHeight()
		if w and h and w > 0 and h > 0 then layout(w, h) end
	end
	frame:HookScript("OnSizeChanged", run)
	frame:HookScript("OnShow", run)
	run()
end

local function fill(frame, alpha, inset, layer)
	local t = frame:CreateTexture(nil, layer or "BACKGROUND")
	t:SetTexture(WHITE)
	t:SetVertexColor(0, 0, 0, alpha)
	t:SetPoint("TOPLEFT", inset or 0, -(inset or 0))
	t:SetPoint("BOTTOMRIGHT", -(inset or 0), inset or 0)
	return t
end

-- Nine pieces around a frame, each corner at its offset from the frame's corner, the edges between them and the
-- center (if named) inside. names: tl, t, tr, l, c, r, bl, b, br; at: { x, y } per corner; scale: of the pieces.
local function nine(frame, layer, names, at, scale)
	local p = {}
	for _, key in ipairs({ "tl", "t", "tr", "l", "r", "bl", "b", "br" }) do
		p[key] = frame:CreateTexture(nil, layer)
		put(p[key], names[key])
	end
	local function corner(key, point)
		local w, h = pieceSize(names[key])
		p[key]:SetWidth(w * scale)
		p[key]:SetHeight(h * scale)
		p[key]:SetPoint(point, frame, point, at[key][1], at[key][2])
	end
	corner("tl", "TOPLEFT")
	corner("tr", "TOPRIGHT")
	corner("bl", "BOTTOMLEFT")
	corner("br", "BOTTOMRIGHT")
	local function span(key, a, aPoint, b, bPoint)
		p[key]:SetPoint("TOPLEFT", p[a], aPoint)
		p[key]:SetPoint("BOTTOMRIGHT", p[b], bPoint)
	end
	span("t", "tl", "TOPRIGHT", "tr", "BOTTOMLEFT")
	span("b", "bl", "TOPRIGHT", "br", "BOTTOMLEFT")
	span("l", "tl", "BOTTOMLEFT", "bl", "TOPRIGHT")
	span("r", "tr", "BOTTOMLEFT", "br", "TOPRIGHT")
	if names.c then
		p.c = frame:CreateTexture(nil, layer)
		put(p.c, names.c)
		p.c:SetPoint("TOPLEFT", p.tl, "BOTTOMRIGHT")
		p.c:SetPoint("BOTTOMRIGHT", p.br, "TOPLEFT")
	end
	function p:SetVertexColor(r, g, b)
		for _, key in ipairs({ "tl", "t", "tr", "l", "r", "bl", "b", "br" }) do self[key]:SetVertexColor(r, g, b) end
	end
	return p
end

-- Three pieces across a frame: caps of their own width scaled to the frame's height, the middle stretching.
-- With height, they run along the frame's bottom at that height instead of filling it. With out, they reach past the
-- frame by those shares of its height, across and down, for art whose shadow hangs outside its body.
local function three(frame, layer, names, height, out)
	local p = {}
	for i = 1, 3 do
		p[i] = frame:CreateTexture(nil, layer)
		put(p[i], names[i])
	end
	local where = height and "BOTTOM" or "TOP"
	p[1]:SetPoint(where .. "LEFT")
	p[3]:SetPoint(where .. "RIGHT")
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT")
	p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	follow(frame, function(_, h)
		local ch = height or h
		if out then
			local x, y = out[1] * h, out[2] * h
			p[1]:SetPoint("TOPLEFT", -x, y)
			p[3]:SetPoint("TOPRIGHT", x, y)
			ch = h + 2 * y
		end
		local lw, lh = pieceSize(names[1])
		local rw, rh = pieceSize(names[3])
		p[1]:SetWidth(lw * ch / lh)
		p[3]:SetWidth(rw * ch / rh)
		p[1]:SetHeight(ch)
		p[3]:SetHeight(ch)
	end)
	function p:SetFace(face)
		for i = 1, 3 do put(self[i], face[i]) end
	end
	function p:SetVertexColor(r, g, b)
		for i = 1, 3 do self[i]:SetVertexColor(r, g, b) end
	end
	function p:SetShown(on)
		for i = 1, 3 do if on then self[i]:Show() else self[i]:Hide() end end
	end
	return p
end

-- The rock ground, tiled in whole tiles from (x, y) in: one stretched texture would smear its edge pixels, since
-- the client clamps texture coordinates rather than wrapping them.
local function rock(f, inset)
	local tiles = {}
	follow(f, function(w, h)
		local iw, ih = w - 2 * inset, h - 2 * inset
		local cols, rows = math.ceil(iw / ROCK_TILE), math.ceil(ih / ROCK_TILE)
		local n = 0
		for row = 1, rows do
			for col = 1, cols do
				n = n + 1
				local t = tiles[n]
				if not t then
					t = f:CreateTexture(nil, "BACKGROUND")
					t:SetTexture(ROCK)
					tiles[n] = t
				end
				local x, y = (col - 1) * ROCK_TILE, (row - 1) * ROCK_TILE
				local tw, th = math.min(ROCK_TILE, iw - x), math.min(ROCK_TILE, ih - y)
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", f, "TOPLEFT", inset + x, -inset - y)
				t:SetWidth(tw)
				t:SetHeight(th)
				t:SetTexCoord(0, tw / ROCK_TILE, 0, th / ROCK_TILE)
				t:Show()
			end
		end
		for i = n + 1, #tiles do tiles[i]:Hide() end
	end)
	return tiles
end

-- The metal frame, inside the window, with its title band. Each top piece is cut in three across its band, so the
-- band grows to meet a title bar's rule (f.dragonBand(bar)) without the metal growing with it.
local function metalFrame(f)
	local ring = {}
	local function tex() return f:CreateTexture(nil, "BORDER") end
	local function cut(name)
		local s = { tex(), tex(), tex() }
		put(s[1], name, 0, 1, 0, CUT_A / TOP_ROWS)
		put(s[2], name, 0, 1, CUT_A / TOP_ROWS, CUT_B / TOP_ROWS)
		put(s[3], name, 0, 1, CUT_B / TOP_ROWS, 1)
		s[1]:SetHeight(CUT_A / 2)
		s[2]:SetHeight(BAND_NATURAL)
		s[3]:SetHeight((TOP_ROWS - CUT_B) / 2)
		s[2]:SetPoint("TOPLEFT", s[1], "BOTTOMLEFT")
		s[2]:SetPoint("TOPRIGHT", s[1], "BOTTOMRIGHT")
		s[3]:SetPoint("TOPLEFT", s[2], "BOTTOMLEFT")
		s[3]:SetPoint("TOPRIGHT", s[2], "BOTTOMRIGHT")
		return s
	end
	local cw = pieceSize("ui-frame-metal-cornertopleft")
	ring.tl, ring.t, ring.tr = cut("ui-frame-metal-cornertopleft"), cut("_ui-frame-metal-edgetop"),
		cut("ui-frame-metal-cornertopright")
	ring.tl[1]:SetPoint("TOPLEFT", f, "TOPLEFT", RING_X, RING_TOP)
	ring.tl[1]:SetWidth(cw)
	ring.tr[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT", RING_RIGHT, RING_TOP)
	ring.tr[1]:SetWidth(cw)
	ring.t[1]:SetPoint("TOPLEFT", ring.tl[1], "TOPRIGHT")
	ring.t[1]:SetPoint("TOPRIGHT", ring.tr[1], "TOPLEFT")

	local function piece(name, point, x, y)
		local t = tex()
		put(t, name)
		local w, h = pieceSize(name)
		t:SetWidth(w)
		t:SetHeight(h)
		t:SetPoint(point, f, point, x, y)
		return t
	end
	ring.bl = piece("ui-frame-metal-cornerbottomleft", "BOTTOMLEFT", RING_X, RING_BOTTOM)
	ring.br = piece("ui-frame-metal-cornerbottomright", "BOTTOMRIGHT", RING_RIGHT, RING_BOTTOM)
	ring.b, ring.l, ring.r = tex(), tex(), tex()
	put(ring.b, "_ui-frame-metal-edgebottom")
	ring.b:SetPoint("TOPLEFT", ring.bl, "TOPRIGHT")
	ring.b:SetPoint("BOTTOMRIGHT", ring.br, "BOTTOMLEFT")
	put(ring.l, "!ui-frame-metal-edgeleft")
	ring.l:SetPoint("TOPLEFT", ring.tl[3], "BOTTOMLEFT")
	ring.l:SetPoint("BOTTOMRIGHT", ring.bl, "TOPRIGHT")
	put(ring.r, "!ui-frame-metal-edgeright")
	ring.r:SetPoint("TOPLEFT", ring.tr[3], "BOTTOMLEFT")
	ring.r:SetPoint("BOTTOMRIGHT", ring.br, "TOPRIGHT")

	-- the band's plain middle, stretched so its bottom rail lies just under a bar top..top + h down, where the rule is
	function ring:SetBand(top, h)
		local band = math.max(1, top + h - (CUT_A / 2 - RING_TOP) - RAIL_INTO_C)
		for _, s in ipairs({ self.tl, self.t, self.tr }) do s[2]:SetHeight(band) end
		self.band = band
	end
	f.dragonRing = ring
	-- only the bar's height matters, which it has before its width is laid out
	f.dragonBand = function(bar)
		local function run()
			local y, h = select(5, bar:GetPoint(1)), bar:GetHeight()
			if h and h > 0 then ring:SetBand(y and -y or EDGE, h) end
		end
		bar:HookScript("OnSizeChanged", run)
		run()
	end
	return ring
end

local function diamondFrame(f)
	local names = {
		tl = "ui-frame-diamondmetal-cornertopleft", t = "_ui-frame-diamondmetal-edgetop",
		tr = "ui-frame-diamondmetal-cornertopright", l = "!ui-frame-diamondmetal-edgeleft",
		r = "!ui-frame-diamondmetal-edgeright", bl = "ui-frame-diamondmetal-cornerbottomleft",
		b = "_ui-frame-diamondmetal-edgebottom", br = "ui-frame-diamondmetal-cornerbottomright",
	}
	local at = { tl = { 0, 0 }, tr = { 0, 0 }, bl = { 0, 0 }, br = { 0, 0 } }
	return nine(f, "BORDER", names, at, DIAMOND_SCALE)
end

-- DragonUI's dropdown menu panel.
local function menuFrame(f)
	local names = {}
	for _, key in ipairs({ "tl", "t", "tr", "l", "c", "r", "bl", "b", "br" }) do names[key] = "common-dropdown-bg-" .. key end
	local at = { tl = { MENU.left, MENU.top }, tr = { MENU.right, MENU.top }, bl = { MENU.left, MENU.bottom },
		br = { MENU.right, MENU.bottom } }
	local p = nine(f, "BACKGROUND", names, at, 1)
	-- a menu shorter than two corners squeezes them rather than letting them overlap
	follow(f, function(_, h)
		local ch = math.min(MENU.cap, (h + MENU.top - MENU.bottom) / 2)
		for _, key in ipairs({ "tl", "tr", "bl", "br" }) do p[key]:SetHeight(ch) end
	end)
	return p
end

-- The thin rails of DragonUI's options boxes along the frame's edges, over a dark fill.
local function box(f, alpha)
	local names = {
		tl = "optionsframe-nineslice-cornertopleft", t = "_optionsframe-nineslice-edgetop",
		tr = "optionsframe-nineslice-cornertopright", l = "!optionsframe-nineslice-edgeleft",
		r = "!optionsframe-nineslice-edgeright", bl = "optionsframe-nineslice-cornerbottomleft",
		b = "_optionsframe-nineslice-edgebottom", br = "optionsframe-nineslice-cornerbottomright",
	}
	local at = { tl = { -BOX_X, BOX_Y }, tr = { BOX_X, BOX_Y }, bl = { -BOX_X, -BOX_Y }, br = { BOX_X, -BOX_Y } }
	fill(f, alpha, 1)
	return nine(f, "BORDER", names, at, 1)
end

-- The red button: left and right caps scaled to the button's height, both cut down evenly when the button is
-- narrower than they are, so square buttons keep the face's ends.
local function redButton(b)
	b.face = { b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "BORDER") }
	local face = b.face
	face[1]:SetPoint("TOPLEFT")
	face[3]:SetPoint("TOPRIGHT")
	face[2]:SetPoint("TOPLEFT", face[1], "TOPRIGHT")
	face[2]:SetPoint("BOTTOMRIGHT", face[3], "BOTTOMLEFT")
	b.capL, b.capR = 1, 1
	b.glow = b:CreateTexture(nil, "HIGHLIGHT")
	put(b.glow, "128-redbutton-highlight")
	b.glow:SetBlendMode("ADD")
	b.glow:SetAllPoints()
	follow(b, function(w, h)
		local lw0, lh = pieceSize("128-redbutton-left")
		local rw0 = pieceSize("128-redbutton-right")
		local lw, rw = lw0 * h / lh, rw0 * h / lh
		local k = math.min(1, w / (lw + rw))
		b.capL, b.capR = k, k
		face[1]:SetWidth(lw * k)
		face[3]:SetWidth(rw * k)
		face[1]:SetHeight(h)
		face[3]:SetHeight(h)
		if b.redState then b.dragonPaintFace(b) end
	end)
	b.dragonPaintFace = function(self)
		local names = RED[self.redState]
		put(self.face[1], names[1], 0, self.capL)
		put(self.face[2], names[2])
		put(self.face[3], names[3], 1 - self.capR, 1)
	end
end

local function paintButton(b, enabled)
	if b.drop then
		local state = not enabled and "disabled" or (b.menu and b.menu:IsShown()) and "open" or b.down and "pressed"
			or b.hovered and "hover" or "normal"
		b.drop:SetFace(DROP[state])
		b.label:SetTextColor(unpack(enabled and WHITE_TEXT or GRAY))
	else
		b.redState = not enabled and "disabled" or (b.down or b.kind == "selected") and "pressed" or "normal"
		b.dragonPaintFace(b)
		b.glow:SetAlpha(enabled and 1 or 0)
		b.label:SetTextColor(unpack(enabled and (LABEL[b.kind] or GOLD) or GRAY))
	end
end

-- list and nav rows: DragonUI's category list hover on HIGHLIGHT, its active bar while selected
local function listRow(r)
	local hover = r:CreateTexture(nil, "HIGHLIGHT")
	put(hover, "options_list_hover")
	hover:SetAllPoints()
	r.selectedTex = r:CreateTexture(nil, "BACKGROUND")
	put(r.selectedTex, "options_list_active")
	r.selectedTex:SetAllPoints()
	r.selectedTex:Hide()
end

local function paintListRow(r, on)
	if on then r.selectedTex:Show() else r.selectedTex:Hide() end
end

-- Three pieces down a frame's (or region's) length: square caps as wide as it, the middle stretching between them.
local function column(owner, region, layer, names, w)
	local p = { owner:CreateTexture(nil, layer), owner:CreateTexture(nil, layer), owner:CreateTexture(nil, layer) }
	for i = 1, 3 do put(p[i], names[i]) end
	p[1]:SetPoint("TOPLEFT", region, "TOPLEFT")
	p[1]:SetPoint("TOPRIGHT", region, "TOPRIGHT")
	p[1]:SetHeight(w)
	p[3]:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT")
	p[3]:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT")
	p[3]:SetHeight(w)
	p[2]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT")
	p[2]:SetPoint("BOTTOMRIGHT", p[3], "TOPRIGHT")
	return p
end

-- The scroll bar's thumb: an empty thumb texture the slider moves, with the thumb's three pieces laid over it.
local function scrollThumb(bar, w)
	-- A file, not a texture of our own: a new texture replaces a template bar's named <bar>ThumbTexture, which the
	-- stock ScrollFrame_OnScrollRangeChanged then fails to find.
	bar:SetThumbTexture(WHITE)
	local thumb = bar:GetThumbTexture()
	thumb:SetWidth(w)
	thumb:SetHeight(40)
	thumb:SetAlpha(0)
	bar.thumbParts = column(bar, thumb, "OVERLAY", THUMB.normal, w)
end

local function define()
	S.RegisterSkin("dragonui", {
		label = "DragonUI",
		credit = "DragonUI's own frames and controls, drawn from DragonUI.",
		roles = {
			surfaceLowest = "000000", surface = "0b0b0b", surfaceLow = "121110", surfaceContainer = "171614",
			surfaceHigh = "26241f", onSurface = "ffffff", onSurfaceVariant = "c8c3b8", outline = "8c8577",
			outlineVariant = "4a463d", primary = "ffd100", onPrimary = "000000", error = "ff3a30",
			errorContainer = "5a1210", success = "1eff00", warning = "ff8000", red = "ff4040", blue = "40a0ff",
			green = "40ff40", yellow = "ffd100",
		},
		colors = function(c)
			c.heading = GOLD
			c.menuHeading = GOLD
			c.disabled = GRAY
			c.rowHover = { 1, 0.82, 0, 0.12 }
			c.rowSelected = { 1, 0.82, 0, 0.2 }
			c.navSelected = WHITE_TEXT
			c.arrow = GOLD
			c.scrollThumb = BRONZE
			c.scrollThumbHover = { 0.85, 0.66, 0.4, 1 }
			c.scrollTrack = { 0, 0, 0, 0.45 }
		end,
		-- menu rows sit as deep in the dropdown art as DragonUI's own menus put theirs, inside its border
		metrics = { edge = EDGE, inset = 16, navInset = 4, wellInset = 4, menuInset = MENU_INSET, tabPad = 12 },

		button = redButton,
		paintButton = paintButton,
		-- a dropdown is DragonUI's dark dropdown button, its arrow gold
		dropdown = function(b)
			for i = 1, 3 do b.face[i]:Hide() end
			b.glow:Hide()
			b.drop = three(b, "BORDER", DROP.normal, nil, DROP_OUT)
			b.arrow:SetVertexColor(unpack(GOLD))
		end,

		-- a window: the rock ground in the metal frame; a popup: near-black in the diamond-studded frame; a menu:
		-- the dropdown panel
		frame = function(f, role)
			if role == "window" then
				f.rock = rock(f, 4)
				metalFrame(f)
			elseif role == "popup" then
				f.fill = fill(f, 0.94, POPUP_FILL_INSET)
				diamondFrame(f)
			else
				menuFrame(f)
			end
		end,
		well = function(f)
			box(f, 0.45)
		end,
		-- the rule under a title bar or header is the band's bronze rail; under a window's title bar the band grows
		-- to meet it, and the rail hangs below the bar, so what's centered in the bar is centered in the band. The other
		-- dividers are DragonUI's thin options divider.
		line = function(parent, kind, where)
			local t = parent:CreateTexture(nil, "BORDER")
			local thickness, hang = 1, 0
			if kind == "rule" then
				put(t, "_ui-frame-metal-edgetop", 0, 1, RULE_ROWS[1] / TOP_ROWS, RULE_ROWS[2] / TOP_ROWS)
				thickness = RULE_H
				local host = where == "BOTTOM" and parent.GetParent and parent:GetParent()
				if host and host.dragonBand then
					host.dragonBand(parent)
					hang = RULE_H
				end
			else
				put(t, "options_horizontaldivider")
			end
			return t, thickness, hang
		end,
		split = function(holder)
			local t = holder:CreateTexture(nil, "BORDER")
			putTurned(t, "options_horizontaldivider")
			t:SetAllPoints()
			return 1
		end,
		sidebar = function(side)
			fill(side, 0.35)
			local edge = side:CreateTexture(nil, "BORDER")
			putTurned(edge, "options_horizontaldivider")
			edge:SetWidth(1)
			edge:SetPoint("TOPRIGHT")
			edge:SetPoint("BOTTOMRIGHT")
		end,
		highlight = function(f)
			local t = f:CreateTexture(nil, "HIGHLIGHT")
			put(t, "options_list_hover")
			t:SetAllPoints()
		end,
		navEntry = function(b)
			listRow(b)
			b.label:SetPoint("LEFT", S.PAD, 0)
		end,
		paintNav = paintListRow,
		row = listRow,
		paintRow = paintListRow,
		-- DragonUI's options tabs along the bar's bottom, the active one taller; the list hover lights them
		tab = function(b)
			local h = b:GetHeight() or 26
			b.inactive = three(b, "BORDER", TAB.normal, math.min(h, select(2, pieceSize(TAB.normal[1]))))
			b.active = three(b, "BORDER", TAB.active, math.min(h, select(2, pieceSize(TAB.active[1]))))
			local glow = b:CreateTexture(nil, "HIGHLIGHT")
			put(glow, "options_list_hover")
			glow:SetPoint("BOTTOMLEFT", 2, 0)
			glow:SetPoint("BOTTOMRIGHT", -2, 0)
			glow:SetHeight(math.min(h, select(2, pieceSize(TAB.normal[1]))))
			b.labelY = -math.floor((h - select(2, pieceSize(TAB.active[1]))) / 2)
		end,
		paintTab = function(b, on)
			b.active:SetShown(on)
			b.inactive:SetShown(not on)
			b.label:SetPoint("LEFT", S.metrics.tabPad, b.labelY - (on and 0 or 2))
		end,
		-- the minimal checkbox and its gold tick, gray while it can't be changed
		check = function(b)
			local function layer(name, piece)
				local t = b:CreateTexture(nil, name)
				put(t, piece)
				t:SetPoint("CENTER")
				return t
			end
			b.box = layer("BACKGROUND", "checkbox-minimal")
			b.tick = layer("ARTWORK", "checkmark-minimal")
			b.glow = layer("HIGHLIGHT", "checkbox-minimal")
			b.glow:SetBlendMode("ADD")
			follow(b, function(w, h)
				local size = math.min(w, h) * CHECK_ART
				for _, t in ipairs({ b.box, b.tick, b.glow }) do
					t:SetWidth(size)
					t:SetHeight(size)
				end
			end)
		end,
		paintCheck = function(b)
			if b.on then b.tick:Show() else b.tick:Hide() end
			put(b.tick, b.usable and "checkmark-minimal" or "checkmark-minimal-disabled")
			b.box:SetAlpha(b.usable and 1 or 0.5)
			b.glow:SetAlpha(b.usable and 0.35 or 0)
		end,
		-- the minimal slider bar and its diamond handle
		slider = function(s)
			local _, bh = pieceSize("minimal_sliderbar_left")
			s.bar = three(s, "BACKGROUND", { "minimal_sliderbar_left", "_minimal_sliderbar_middle", "minimal_sliderbar_right" }, bh)
			for i = 1, 3 do
				s.bar[i]:ClearAllPoints()
			end
			s.bar[1]:SetPoint("LEFT")
			s.bar[3]:SetPoint("RIGHT")
			s.bar[2]:SetPoint("TOPLEFT", s.bar[1], "TOPRIGHT")
			s.bar[2]:SetPoint("BOTTOMRIGHT", s.bar[3], "BOTTOMLEFT")
			local thumb = s:CreateTexture(nil, "OVERLAY")
			put(thumb, "minimal_sliderbar_button")
			local tw, th = pieceSize("minimal_sliderbar_button")
			thumb:SetWidth(tw)
			thumb:SetHeight(th)
			s:SetThumbTexture(thumb)
		end,
		paintSlider = function(s)
			local shade = not s.usable and 0.45 or s.hovered and 1 or 0.85
			s:GetThumbTexture():SetVertexColor(shade, shade, shade)
			s.bar:SetVertexColor(s.usable and 1 or 0.6, s.usable and 1 or 0.6, s.usable and 1 or 0.6)
			s.valueText:SetTextColor(unpack(s.usable and WHITE_TEXT or GRAY))
		end,
		-- a dark groove in a bronze line, filled in DragonUI's gold, green once complete
		-- framed in bronze, or on a plain bronze track when too thin for a frame, whose inside would come and go with
		-- how the bar falls on the screen's pixels
		progressBar = function(p)
			if (p:GetHeight() or 0) > 4 then
				S.Panel(p, { 0, 0, 0, 0.6 }, BRONZE)
			else
				p.track = S.Solid(p, "BACKGROUND", { BRONZE[1], BRONZE[2], BRONZE[3], 0.35 })
				p.track:SetAllPoints()
			end
			p.fill = p:CreateTexture(nil, "ARTWORK")
			p.fill:SetTexture(WHITE)
			p.fill:SetPoint("TOPLEFT")
			p.fill:SetPoint("BOTTOMLEFT")
		end,
		paintProgress = function(p)
			p.fill:SetVertexColor(unpack(p.complete and S.colors.good or GOLD))
		end,
		-- the minimal scroll bar: its track and its capped thumb, lit on hover
		scrollBar = function(bar)
			local w = bar:GetWidth() or 6
			bar.track = column(bar, bar, "BACKGROUND", { "minimal-scrollbar-track-top", "!minimal-scrollbar-track-middle",
				"minimal-scrollbar-track-bottom" }, w)
			scrollThumb(bar, w)
		end,
		paintScrollBar = function(bar, hovered)
			local names = hovered and THUMB.over or THUMB.normal
			for i = 1, 3 do put(bar.thumbParts[i], names[i]) end
		end,
		-- one-line fields: DragonUI's search box border; tall ones an options box
		input = function(e, tall)
			e.tall = tall
			if tall then
				e.border = box(e.box, 0.55)
			else
				e.border = three(e, "BACKGROUND", { "common-search-border-left", "common-search-border-middle",
					"common-search-border-right" })
			end
		end,
		-- a field brightens while hovered and turns gold while focused
		paintInput = function(e)
			if e.focused then
				e.border:SetVertexColor(1, 0.85, 0.4)
			else
				local v = e.hovered and 1 or 0.75
				e.border:SetVertexColor(v, v, v)
			end
		end,
	})
end

if available() then define() end
