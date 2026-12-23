-- Lays out the NOTES page: which piece of text stands where, in which style.
-- It draws nothing and calls nothing of DCS, so it can be tested outside it.
--
-- A text element of the kneeboard has one font, and DCS does not tell how
-- wide a text becomes. A line with a bold word therefore has to be cut into
-- pieces, and each piece placed after the computed width of the one before.
--
-- Usage: local layout = dofile(<mod path> .. "notes.lua")
--        local pieces, scale = layout(mdc.notes_lines, width, rows)
--        width is in kneeboard units, rows in lines of full text size.
--        A piece has a row, counted from 0 in lines of the returned scale,
--        its text with textX, its style, and x and width for its underline.

-- The advance widths of both kneeboard fonts in pixels, from the files
-- font_dejavu_lgc_sans_condensed_17.txt and ..._Bold_17.txt in FUI\\Fonts of
-- DCS. The oblique cuts are as wide as the upright ones.
local REGULAR = {
	[4] = "⁄",
	[5] = "′",
	[6] = "'IJijlÌÍÎÏìíîïĨĩĪīĬĭĮįİıĴĵĺļł",
	[7] = " ,./:;\\|¦·ŀ‘’‚‛",
	[8] = "()-[]ftľţťŧſ″",
	[9] = "!r¡²³¹ŕŗř‹›",
	[10] = "\"ªº‼",
	[11] = "*?_`sz§¨¯°´¸¿śŝşšźżž–‗“”„†‡‾",
	[12] = "FLckvxyçýÿćĉċčĲĳķĸĹĻĽĿŁŷ•",
	[13] = "$0123456789EPSTYabdeghnopqu{}¢£¤¥«µ¶»ÈÉÊËÝÞßàáâãäåèéêëðñòóôõöøùúûüþāăą"
		.. "ďđĒēĔĕĖėĘęĚěĝğġģĥńņňŋōŏőŚŜŞŠŢŤŦũūŭůűųŶŸ€",
	[14] = "ABKVXZÀÁÂÃÄÅĀĂĄĶŹŻŽ",
	[15] = "CRUÇÙÚÛÜĆĈĊČħŔŖŘŨŪŬŮŰŲ",
	[16] = "&DGHNOQÐÑÒÓÔÕÖØĎĐĜĞĠĢĤŃŅŇŊŌŎŐ",
	[17] = "wŉŵ",
	[18] = "#+<=>M^~¬±×÷",
	[19] = "Ħ",
	[20] = "%m¼½¾Ææ",
	[21] = "@W©®œŴ—―…™",
	[22] = "Œ",
	[28] = "‰",
}
local BOLD = {
	[6] = "′",
	[7] = "'ijlìíîïĩīĭįıĵĺļ",
	[8] = " ,./IJ\\|¦·ÌÍÎÏĨĪĬĮİĴł‘’‚‛",
	[9] = "-:;f²³¹ſ‹›",
	[10] = "!()[]rt¡ľŕŗřţťŧ″⁄",
	[11] = "\"*_`§¨¯°´¸–‗†‡‾",
	[12] = "?zªº¿ŀźżž",
	[13] = "Lcs¤¶çćĉċčĹĻĽĿśŝşš•‼",
	[14] = "EFTaekovxy«»ÈÉÊËàáâãäåèéêëðòóôõöøýÿāăąĒēĔĕĖėĘęĚěĳķĸŁōŏőŢŤŦŷ“”„",
	[15] = "$0123456789CPSYZbdghnpqu{}¢£¥µÇÝÞßñùúûüþĆĈĊČďđĝğġģĥńņňŋŚŜŞŠũūŭůűųŶŸŹŻŽ"
		.. "€",
	[16] = "ABKRVXÀÁÂÃÄÅĀĂĄĲĶŔŖŘ",
	[17] = "DGUÙÚÛÜĎĜĞĠĢħŨŪŬŮŰŲ",
	[18] = "#&+<=>HNOQ^~¬±ÐÑÒÓÔÕÖ×Ø÷ĐĤŃŅŇŊŌŎŐ",
	[19] = "wŵ",
	[20] = "Ħ",
	[21] = "%@M©®ŉ—―…™",
	[22] = "m¼½¾æ",
	[23] = "WÆœŴ",
	[24] = "Œ",
	[30] = "‰",
}

-- Kneeboard units per pixel at full text size, measured in game: twice the
-- character width that text() in mdc.lua sets, and less for the bold font.
local REGULAR_UNIT = 0.0026
local BOLD_UNIT = 0.0026 * 0.88

local DEFAULT_WIDTH = 13
local MIN_SCALE = 0.5
local LIST_INDENT = 0.07
local MARKER_GAP = 0.018
-- More than this does not fit the page even at MIN_SCALE. The rest is not
-- looked at, so a very long note cannot hold up the game.
local MAX_CHARACTERS = 6000
local TAB = "    "

local function widths(groups, unit)
	local result = { default = DEFAULT_WIDTH * unit }
	for width, glyphs in pairs(groups) do
		for glyph in glyphs:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			result[glyph] = width * unit
		end
	end
	return result
end

local WIDTHS = { [false] = widths(REGULAR, REGULAR_UNIT), [true] = widths(BOLD, BOLD_UNIT) }

-- One entry per character of a line, at most limit: the character, its style
-- and its width. The second result says whether something was left out.
local function characters(runs, limit)
	local result = {}
	for _, run in ipairs(runs) do
		local bold, italic, underline = run.bold == true, run.italic == true, run.underline == true
		-- A character has at most four bytes.
		for glyph in run.text:sub(1, 4 * limit + 4):gsub("\t", TAB):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			if #result >= limit then
				return result, true
			end
			result[#result + 1] = {
				glyph = glyph, bold = bold, italic = italic, underline = underline,
				width = WIDTHS[bold][glyph] or WIDTHS[bold].default,
			}
		end
	end
	return result, false
end

-- The lines as characters, the indent of list lines, and whether the note was
-- cut. The indent fits the widest marker, so 9. and 10. stand in one column.
local function read(lines, max_lines)
	local result, indent, left = {}, LIST_INDENT, MAX_CHARACTERS
	for i, line in ipairs(lines) do
		if i > max_lines or left <= 0 then
			return result, indent, true
		end
		local chars, cut = characters(line.runs, left)
		local marker = line.marker and characters({ { text = line.marker } }, 10)
		if marker then
			local width = MARKER_GAP
			for _, char in ipairs(marker) do
				width = width + char.width
			end
			indent = math.max(indent, width)
		end
		result[i] = { chars = chars, marker = marker }
		left = left - #chars
		if cut then
			return result, indent, true
		end
	end
	return result, indent, false
end

-- Cuts a line into rows of at most room units: first and last character of
-- each. It breaks at a space, and inside a word only when the word alone is
-- wider than a row. The spaces at a break are dropped.
local function wrap(chars, room)
	local rows, first = {}, 1
	while first <= #chars do
		local used, last, space = 0, first - 1, nil
		while last < #chars and used + chars[last + 1].width <= room do
			last = last + 1
			used = used + chars[last].width
			if chars[last].glyph == " " then
				space = last
			end
		end
		if last < #chars and chars[last + 1].glyph ~= " " and space and space > first then
			last = space
		end
		last = math.max(last, first)
		local nextFirst = last + 1
		if nextFirst <= #chars then
			while nextFirst <= #chars and chars[nextFirst].glyph == " " do
				nextFirst = nextFirst + 1
			end
			while last > first and chars[last].glyph == " " do
				last = last - 1
			end
		end
		rows[#rows + 1] = { first, last }
		first = nextFirst
	end
	return rows
end

-- Joins the characters first to last into pieces of one style each, so a row
-- without formatting stays one text and its spacing is the one of DCS.
local function addPieces(pieces, chars, first, last, row, x)
	local piece
	for i = first, last or #chars do
		local char = chars[i]
		if not piece or piece.bold ~= char.bold or piece.italic ~= char.italic or piece.underline ~= char.underline then
			piece = { row = row, x = x, textX = x, width = 0, text = "", bold = char.bold, italic = char.italic, underline = char.underline }
			pieces[#pieces + 1] = piece
		end
		-- Spaces at the start move the text instead of being drawn.
		if piece.text == "" and char.glyph == " " then
			piece.textX = piece.textX + char.width
		else
			piece.text = piece.text .. char.glyph
		end
		piece.width = piece.width + char.width
		x = x + char.width
	end
end

local function place(lines, list_indent, room)
	local pieces, row = {}, 0
	for _, line in ipairs(lines) do
		local chars, indent = line.chars, 0
		if line.marker then
			indent = list_indent
			addPieces(pieces, line.marker, 1, nil, row, 0)
		end
		local rows = wrap(chars, room - indent)
		for i, range in ipairs(rows) do
			addPieces(pieces, chars, range[1], range[2], row + i - 1, indent)
		end
		row = row + math.max(#rows, 1)
	end
	return pieces, row
end

-- The text is not clipped to its box, so a note that needs more rows than
-- the page has is drawn smaller, down to MIN_SCALE. What does not fit even
-- then is left out, and the last row says so.
return function(lines, width, rows)
	local content, indent, cut = read(lines, math.floor(rows / MIN_SCALE))
	local scale = cut and MIN_SCALE or 1
	while true do
		local room = math.floor(rows / scale + 0.001)
		local pieces, used = place(content, indent, width / scale)
		if cut then
			-- Leaves a row for the dots.
			used = math.max(used, room) + 1
		end
		if used <= room or scale <= MIN_SCALE then
			local kept = {}
			for _, piece in ipairs(pieces) do
				if used <= room or piece.row < room - 1 then
					piece.x, piece.textX, piece.width = piece.x * scale, piece.textX * scale, piece.width * scale
					kept[#kept + 1] = piece
				end
			end
			if used > room then
				kept[#kept + 1] = { row = room - 1, x = 0, textX = 0, width = 0, text = "...", bold = false, italic = false, underline = false }
			end
			return kept, scale
		end
		scale = math.max(scale - 0.05, MIN_SCALE)
	end
end
