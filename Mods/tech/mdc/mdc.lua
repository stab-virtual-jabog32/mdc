dofile(LockOn_Options.common_script_path.."elements_defs.lua")

SetScale(FOV)

local WHITE = MakeMaterial(nil, { 255, 255, 255, 255 })
local BLACK = MakeMaterial(nil, { 0, 0, 0, 255 })
local GREY = MakeMaterial(nil, { 200, 200, 200, 255 })
local FONT = MakeFont({ used_DXUnicodeFontData = "font_dejavu_lgc_sans_condensed_17" }, { 0, 0, 0, 255 })
local BOLD_FONT = MakeFont({ used_DXUnicodeFontData = "font_dejavu_lgc_sans_condensed_Bold_17" }, { 0, 0, 0, 255 })

local WIDTH = 1
local HEIGHT = WIDTH * GetAspect()

local AREA = 0.95

local ROWS = 30

columns = 12

function frame(top, left, bottom, right)
	local frame  = CreateElement("ceMeshPoly")
	frame.material = BLACK
	frame.primitivetype = "lines"
	frame.vertices = {{ left, top }, { right, top }, { right, bottom }, { left, bottom }}
	frame.indices = { 0, 1, 1, 2, 2, 3, 3, 0 }
	frame.level = DEFAULT_LEVEL
	frame.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	frame.blend_mode = blend_mode.IBM_REGULAR
	frame.use_mipfilter = true
	Add(frame)
end

function line(left, right, height)
	local line = CreateElement("ceMeshPoly")
	line.material = BLACK
	line.primitivetype = "lines"
	line.vertices = {{ left, height }, { right, height }}
	line.indices = { 0, 1 }
	line.level = DEFAULT_LEVEL
	line.h_clip_relation = h_clip_relations.COMPARE
	line.blend_mode = blend_mode.IBM_REGULAR
	line.use_mipfilter = true
	Add(line)
end

function text(v_center, h_center, text, font, scale, alignment, stretch)
	local size = scale or 1
	local txt = CreateElement "ceStringPoly"
	txt.value = text
	txt.material = font or FONT
	txt.init_pos = { h_center, v_center }
	txt.alignment = alignment or "CenterCenter"
	local height, width = 1, 1
	if stretch then
		height, width = stretch.height, stretch.width
	end
	txt.stringdefs = { 0.005 * size * height, 0.0013 * size * width, 0, 0 }
	txt.use_mipfilter = true
	txt.h_clip_relation = h_clip_relations.COMPARE
	txt.level = DEFAULT_LEVEL
	Add(txt)
end	

function bg(top, left, bottom, right, color)
	local background = CreateElement "ceMeshPoly"
	background.material = color
	background.vertices = {{ left, top }, { right, top }, { right, bottom }, { left, bottom }}
	background.indices = { 0, 1, 2; 0, 2, 3 }
	background.level = DEFAULT_LEVEL
	background.h_clip_relation = h_clip_relations.REWRITE_LEVEL
	background.blend_mode = blend_mode.IBM_REGULAR
	background.use_mipfilter = true
	Add(background)
end

function multicell(top_row, left_column, bottom_row, right_column, txt, font, background, scale)
	local top = (top_row/ROWS - 0.5) * -2 * HEIGHT * AREA
	local bottom = ((bottom_row+1)/ROWS - 0.5) * -2 * HEIGHT * AREA
	local left = (left_column/columns - 0.5) * 2 * WIDTH * AREA
	local right = ((right_column+1)/columns - 0.5) * 2 * WIDTH * AREA

	if background ~= nil then
		bg(top, left, bottom, right, background)
	end

	frame(top, left, bottom, right)

	local v_center = (((bottom_row+top_row)/2+0.5)/ROWS - 0.5) * -2 * HEIGHT * AREA
	local h_center = (((left_column+right_column)/2+0.5)/columns - 0.5) * 2 * WIDTH * AREA

	text(v_center, h_center, txt, font, scale)
end

function multicellmultiline(top_row, left_column, bottom_row, right_column, txt, font, background)
	local top = (top_row/ROWS - 0.5) * -2 * HEIGHT * AREA
	local bottom = ((bottom_row+1)/ROWS - 0.5) * -2 * HEIGHT * AREA
	local left = (left_column/columns - 0.5) * 2 * WIDTH * AREA
	local right = ((right_column+1)/columns - 0.5) * 2 * WIDTH * AREA

	if background ~= nil then
		bg(top, left, bottom, right, background)
	end

	frame(top, left, bottom, right)

	local v_center = (((bottom_row+top_row)/2+0.5)/ROWS - 0.5) * -2 * HEIGHT * AREA
	local h_center = (((left_column+right_column)/2+0.5)/columns - 0.5) * 2 * WIDTH * AREA

	text(v_center, h_center, txt:gsub("\\([nt])", {n="\n", t="\t"}), font)
end

-- The oblique fonts of the notes. DCS has no file for them like for FONT, so
-- they come from the font files it ships. DCS draws such a font narrower,
-- taller, lower and further right than FONT at the same size. These factors,
-- measured in game, give it the size of FONT and BOLD_FONT; rise lifts it to
-- their line and back moves it to the left, to where the text should start.
local OBLIQUE = { ttf = "DejaVuLGCSansCondensed-Oblique.ttf", height = 0.77, width = 3.155, rise = 0.004, back = 0.0144 }
local BOLD_OBLIQUE = { ttf = "DejaVuLGCSansCondensed-BoldOblique.ttf", height = 0.77, width = 2.815, rise = 0.004, back = 0.0144 }

local function obliquefont(style)
	return MakeFont({ class = "ceUITTF", ttf = style.ttf, size = 17 }, { 0, 0, 0, 255 })
end

-- How far the line of underlined text runs below the middle of its row.
local UNDERLINE_OFFSET = 0.0265
local NOTES_MARGIN = 0.03

-- The notes from the top left of a box over the full page width. lines is
-- mdc.notes_lines, layout is the function of notes.lua.
function formattednotes(top_row, bottom_row, lines, layout)
	local top = (top_row/ROWS - 0.5) * -2 * HEIGHT * AREA
	local bottom = ((bottom_row+1)/ROWS - 0.5) * -2 * HEIGHT * AREA
	local left = -WIDTH * AREA
	local right = WIDTH * AREA
	frame(top, left, bottom, right)

	local italic = obliquefont(OBLIQUE)
	local bold_italic = obliquefont(BOLD_OBLIQUE)
	local pieces, scale = layout(lines, right - left - 2 * NOTES_MARGIN, bottom_row - top_row + 1)
	local row_height = 2 * HEIGHT * AREA / ROWS * scale
	for _, piece in ipairs(pieces) do
		local middle = top - (piece.row + 0.5) * row_height
		local start = left + NOTES_MARGIN
		local font, stretch, rise, back = piece.bold and BOLD_FONT or FONT, nil, 0, 0
		if piece.italic then
			font = piece.bold and bold_italic or italic
			stretch = piece.bold and BOLD_OBLIQUE or OBLIQUE
			rise, back = stretch.rise * scale, stretch.back * scale
		end
		if piece.text ~= "" then
			text(middle + rise, start + piece.textX - back, piece.text, font, scale, "LeftCenter", stretch)
		end
		if piece.underline then
			line(start + piece.x, start + piece.x + piece.width, middle - UNDERLINE_OFFSET * scale)
		end
	end
end

function cell(row, column, text, font, background)
	multicell(row, column, row, column, text, font, background)
end

function head(row, column, text)
	cell(row, column, text, BOLD_FONT, GREY)
end

function multihead(top_row, left_column, bottom_row, right_column, text)
	multicell(top_row, left_column, bottom_row, right_column, text, BOLD_FONT, GREY)
end

function headline(row, text)
	multicell(row, 0, row, columns-1, text, BOLD_FONT, GREY)
end

function texture_box(UL_X, UL_Y, W, H)
	local UL_X = UL_X or 0
	local UL_Y = UL_Y or 0
	local W = W or 1
	local H = H or 1
	return  {
		{ UL_X, UL_Y },
		{ UL_X + W, UL_Y },
		{ UL_X + W, UL_Y + H },
		{ UL_X, UL_Y + H }
	}
end

function image(path, UL_X, UL_Y, W, H, tx_ULX, tx_ULY, tx_W, tx_H)
	local USER_PICTURE = MakeMaterial(path, { 255, 255, 255, 255 })
	local width = W
	local height = H

	if width == nil then
   		width = 2
	end

	if height == nil then
   		height =  2 * GetAspect()
	end

	local UL_X = UL_X or 0
	local UL_Y = UL_Y or 0

	local back = CreateElement "ceTexPoly"
	back.name = create_guid_string()
	back.material = USER_PICTURE
	back.init_pos = { UL_X - 1, GetAspect() - UL_Y }
	back.vertices = {
		{ 0, 0 },
		{ width, 0 },
		{ width, -height },
		{ 0, -height }
	}
	back.indices = { 0, 1, 2; 0, 2, 3 }
	back.tex_coords = texture_box(tx_ULX, tx_ULY, tx_W, tx_H)
	back.h_clip_relation = h_clip_relations.COMPARE
	back.level = DEFAULT_LEVEL
	Add(back)
end

-- The text is not clipped to its cell, so a preset name that is too wide for
-- the NAME cell is drawn smaller, down to PRESET_NAME_MIN_SCALE. A name that
-- does not fit even then is cut and ends in a dot.
-- Widths are the advance widths of DejaVu Sans in 1/2048 em. The kneeboard
-- font is the condensed cut, which is narrower by the same factor for every
-- glyph, so the ratios hold. A NAME cell takes PRESET_NAME_WIDTH units at
-- full size with a small margin; this was measured in game.
local PRESET_NAME_WIDTH = 19500
local PRESET_NAME_MIN_SCALE = 0.6
local GLYPH_DEFAULT_WIDTH = 1300

local GLYPH_WIDTH = {}
for width, glyphs in pairs({
	[563] = "'", [569] = "ijl", [604] = "IJ", [651] = " ,.", [690] = "/:;|",
	[721] = "f", [739] = "-", [799] = "()[]", [803] = "t", [821] = "!",
	[842] = "r", [940] = '"', [1024] = "*_`", [1067] = "s", [1075] = "z",
	[1087] = "?", [1126] = "c", [1141] = "L", [1178] = "F", [1186] = "k",
	[1212] = "vxy", [1235] = "P", [1251] = "TY", [1253] = "o", [1255] = "a",
	[1260] = "e", [1294] = "E", [1298] = "hnu", [1300] = "bdgpqS",
	[1303] = "0123456789${}", [1343] = "K", [1401] = "AV", [1403] = "XZ",
	[1405] = "B", [1423] = "R", [1430] = "C", [1499] = "U", [1532] = "N",
	[1540] = "H", [1577] = "D", [1587] = "G", [1597] = "&", [1612] = "OQ",
	[1675] = "w", [1716] = "#+<=>^~", [1767] = "M", [1946] = "%",
	[1995] = "m", [2025] = "W", [2048] = "@",
}) do
	for i = 1, #glyphs do
		GLYPH_WIDTH[glyphs:sub(i, i)] = width
	end
end

-- The width of the character that starts at position, and the position of
-- the next character. A character outside ASCII takes the default width.
local function glyphwidth(name, position)
	local byte = name:byte(position)
	local length = 1
	if byte >= 240 then
		length = 4
	elseif byte >= 224 then
		length = 3
	elseif byte >= 192 then
		length = 2
	end
	return GLYPH_WIDTH[name:sub(position, position + length - 1)] or GLYPH_DEFAULT_WIDTH, position + length
end

function presetname(name)
	local width, position = 0, 1
	while position <= #name do
		local glyph
		glyph, position = glyphwidth(name, position)
		width = width + glyph
	end
	if width <= PRESET_NAME_WIDTH then
		return name, 1
	end
	local scale = PRESET_NAME_WIDTH / width
	if scale >= PRESET_NAME_MIN_SCALE then
		return name, scale
	end
	-- Keep the first characters that fit at the smallest size, leaving room
	-- for the dot, and never split a UTF-8 character.
	local room = PRESET_NAME_WIDTH / PRESET_NAME_MIN_SCALE - GLYPH_WIDTH["."]
	local used, cut = 0, 0
	position = 1
	while position <= #name do
		local glyph, nextPosition = glyphwidth(name, position)
		if used + glyph > room then
			break
		end
		used = used + glyph
		cut = nextPosition - 1
		position = nextPosition
	end
	return (name:sub(1, cut):gsub("%s+$", "")) .. ".", PRESET_NAME_MIN_SCALE
end

-- The presets of the radios first to last of mdc.radio_presets, one block
-- each: the radio's position, device and preset list as the title, then the
-- presets by number, 1 to 10 on the left and 11 to 20 on the right, so a
-- preset prints where the radio has it. Returns the next free row.
-- A half of the 20 column grid is # (1 column), FREQ (3) and NAME (6).
function radiopresets(row, first, last)
	columns = 20
	for index = first, last do
		local radio = mdc.radio_presets[index]
		if radio == nil then
			break
		end
		headline(row, radio.position .. " - " .. radio.device .. " - " .. radio.list)
		if #radio.presets == 0 then
			multicell(row + 1, 0, row + 1, columns - 1, "No presets in list " .. radio.list)
			row = row + 3
		else
			local byChannel = {}
			for _, preset in ipairs(radio.presets) do
				byChannel[preset.channel] = preset
			end
			for half = 0, 1 do
				local left = half * 10
				head(row + 1, left, "#")
				multihead(row + 1, left + 1, row + 1, left + 3, "FREQ")
				multihead(row + 1, left + 4, row + 1, left + 9, "NAME")
			end
			for line = 1, 10 do
				for half = 0, 1 do
					local left = half * 10
					local number = line + half * 10
					local preset = byChannel[number]
					cell(row + 1 + line, left, number)
					multicell(row + 1 + line, left + 1, row + 1 + line, left + 3, preset and preset.freq or "")
					local name, scale = presetname(preset and preset.name or "")
					multicell(row + 1 + line, left + 4, row + 1 + line, left + 9, name, nil, nil, scale)
				end
			end
			row = row + 13
		end
	end
	return row
end

function plate(path)
	image(path, 0, 0,
	1.35 * GetAspect(), -- horizontal size
	2 * GetAspect(), --vertical size
	0, 0, 1, 1)
end

bg(-HEIGHT, -WIDTH, HEIGHT, WIDTH, WHITE)
