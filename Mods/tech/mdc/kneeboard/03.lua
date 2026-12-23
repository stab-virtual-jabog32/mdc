-- 03 - notes
local lfs = require('lfs')
local dataPath = lfs.writedir() .. 'Data\\mdc\\'
local modPath = lfs.writedir() .. 'Mods\\tech\\mdc\\'

dofile(modPath..'mdc.lua')
dofile(dataPath..'mdc.lua')

headline(0, "NOTES")

columns = 1
if mdc.notes_lines then
	formattednotes(1, 29, mdc.notes_lines, dofile(modPath..'notes.lua'))
else
	-- A server without formatted notes sends only the text.
	multicellmultiline(1, 0, 29, 0, mdc.notes)
end
