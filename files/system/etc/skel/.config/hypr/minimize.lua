-- Minimize windows to a hidden special workspace, and restore them to the workspace they came from.
-- Loaded from hyprland.lua with require("minimize"). The picker is ~/.local/bin/hypr-minimize-pick,
-- which calls minimize.restore(address) through `hyprctl eval`.
--
--   SUPER + Z          minimize the active window
--   SUPER + SHIFT + Z  restore the most recently minimized window
--   SUPER + ALT + Z    pick a minimized window to restore (DMS launcher)
--   SUPER + CTRL + Z   show/hide the minimized windows as an overlay

local SPECIAL = "special:minimized"
local TAG = "minimized"
local ORIGIN_PREFIX = "minws_" -- second tag holds the origin workspace, so it survives a config reload

minimize = minimize or {}
minimize.order = minimize.order or {} -- addresses, most recent last; lost on reload, tags are the fallback

local function minimized_windows()
	return hl.get_windows({ workspace = SPECIAL })
end

local function origin_of(win)
	local tags = win.tags
	if type(tags) == "string" then
		tags = { tags }
	end
	for _, t in ipairs(tags or {}) do
		local ws = t:match("^" .. ORIGIN_PREFIX .. "(.+)$")
		if ws then
			return ws
		end
	end
end

function minimize.minimize()
	local win = hl.get_active_window()
	if not win or not win.workspace or win.workspace.special then
		return
	end
	local sel = "address:" .. win.address
	hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TAG, window = sel }))
	hl.dispatch(hl.dsp.window.tag({ tag = "+" .. ORIGIN_PREFIX .. win.workspace.name, window = sel }))
	hl.dispatch(hl.dsp.window.move({ workspace = SPECIAL, window = sel, follow = false }))
	table.insert(minimize.order, win.address)
end

function minimize.restore(address)
	local win = address and hl.get_window("address:" .. address)
	if not win or not win.workspace or win.workspace.name ~= SPECIAL then
		return
	end
	local sel = "address:" .. address
	local target = origin_of(win) or hl.get_active_workspace().name
	-- close the overlay first, or the window lands under it
	local shown = hl.get_active_special_workspace()
	if shown and shown.name == SPECIAL then
		hl.dispatch(hl.dsp.workspace.toggle_special("minimized"))
	end
	hl.dispatch(hl.dsp.window.clear_tags({ window = sel }))
	hl.dispatch(hl.dsp.window.move({ workspace = target, window = sel }))
	hl.dispatch(hl.dsp.focus({ window = sel }))
	for i = #minimize.order, 1, -1 do
		if minimize.order[i] == address then
			table.remove(minimize.order, i)
		end
	end
end

function minimize.restore_last()
	local present = {}
	for _, w in ipairs(minimized_windows()) do
		present[w.address] = true
	end
	for i = #minimize.order, 1, -1 do
		local a = minimize.order[i]
		table.remove(minimize.order, i)
		if present[a] then
			return minimize.restore(a)
		end
	end
	-- nothing recorded (e.g. after a reload): take any minimized window
	local w = minimized_windows()[1]
	if w then
		minimize.restore(w.address)
	end
end

hl.bind("SUPER + Z", minimize.minimize, { description = "Minimize window" })
hl.bind("SUPER + SHIFT + Z", minimize.restore_last, { description = "Restore last minimized window" })
hl.bind("SUPER + ALT + Z", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/hypr-minimize-pick"), { description = "Pick a minimized window to restore" })
hl.bind("SUPER + CTRL + Z", hl.dsp.workspace.toggle_special("minimized"), { description = "Show minimized windows" })
