-- Pick a file path from the focused terminal's scrollback, then choose what to do with it.
local T = "com.superlogical.terminal"
local SHELL = T .. ".shell"

-- A path with a slash, or a bare name with an extension; either with optional :line:col.
-- Loose on purpose: candidates that don't exist on disk are dropped afterwards.
local PATH_RE = "[~.]{0,2}/?[[:alnum:]_.@%+=-]+(/[[:alnum:]_.@%+=-]+)+(:[0-9]+){0,2}"
	.. "|[[:alnum:]_.@%+=-]*[[:alnum:]_-]\\.[[:alnum:]]+(:[0-9]+){0,2}"

local function exists(p)
	local f = io.open(p, "r")
	if f then f:close() end
	return f ~= nil
end

local function shell_quote(s)
	return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- Same characters as Vim's fnameescape().
local function vim_escape(s)
	return (s:gsub("([ \t%*%?%[{`%$\\%%#'\"|!<])", "\\%1"))
end

local function foreground(block_id)
	local p = rex.block.call(T, "process", { block_id = block_id })
	return p and p.foreground, p and p.child
end

-- Most recent first, deduplicated, only paths that exist relative to cwd.
local function candidates(text, cwd)
	local r, err = rex.exec({ "grep", "-oE", PATH_RE }, { stdin = text })
	if r == nil then error(err, 0) end

	local home = os.getenv("HOME")
	local seen, out = {}, {}
	local matches = {}
	for m in r.stdout:gmatch("[^\n]+") do matches[#matches + 1] = m end

	for i = #matches, 1, -1 do
		local raw = matches[i]:gsub("%.+$", "")
		local path, line, col = raw:match("^(.-):(%d+):(%d+)$")
		if not path then path, line = raw:match("^(.-):(%d+)$") end
		path = path or raw

		local abs = path:gsub("^~/", home .. "/")
		if abs:sub(1, 1) ~= "/" then abs = cwd .. "/" .. abs end

		local key = abs .. ":" .. (line or "") .. ":" .. (col or "")
		if not seen[key] and exists(abs) then
			seen[key] = true
			out[#out + 1] = { shown = raw, abs = abs, line = tonumber(line), col = tonumber(col) }
		end
	end
	return out
end

-- The nvim running in another pane of the focused block's window, if any.
local function running_nvim(block_id)
	local view = rex.session.view{}
	for _, w in ipairs(view and view.windows or {}) do
		local ids, here = {}, false
		for _, layer in ipairs(w.layers or {}) do
			for _, b in ipairs(layer.blocks or {}) do
				ids[#ids + 1] = b.block_id
				here = here or b.block_id == block_id
			end
		end
		if here then
			for _, id in ipairs(ids) do
				local fg = foreground(id)
				if fg and fg.name == "nvim" then return id end
			end
			return nil
		end
	end
end

local function nvim_args(f)
	if not f.line then return { f.abs } end
	return { "+call cursor(" .. f.line .. "," .. (f.col or 1) .. ")", f.abs }
end

local function drop_into(block_id, f)
	local cmd = "\27:drop " .. vim_escape(f.abs)
	if f.line then cmd = cmd .. "|call cursor(" .. f.line .. "," .. (f.col or 1) .. ")" end
	rex.block.call(T, "write", { block_id = block_id, data = cmd .. "\r" })
	rex.session.focus_block{ block_id = block_id }
end

local HOWS = {
	{ id = "nvim_running", title = "Open in running nvim" },
	{ id = "nvim_split",   title = "Open in nvim, new pane" },
	{ id = "nvim_here",    title = "Open in nvim, this pane" },
	{ id = "client",       title = "Open on this computer" },
	{ id = "copy",         title = "Copy path" },
}

local function run(ctx, f, how, cwd)
	if how == "nvim_running" then
		local id = running_nvim(ctx.block_id)
		if not id then error("no nvim running in this window", 0) end
		drop_into(id, f)

	elseif how == "nvim_split" then
		local command = { "nvim" }
		for _, a in ipairs(nvim_args(f)) do command[#command + 1] = a end
		local _, err = rex.session.new_split{
			anchor_id = ctx.block_id,
			direction = "horizontal",
			side      = "after",
			focus     = true,
			layout    = rex.layout.block{ flavor = SHELL, options = { command = command, cwd = cwd } },
		}
		if err then error(err, 0) end

	elseif how == "nvim_here" then
		local fg, child = foreground(ctx.block_id)
		if fg and fg.name == "nvim" then return drop_into(ctx.block_id, f) end
		if not (fg and child and fg.pid == child.pid) then
			error("this pane is busy running " .. (fg and fg.name or "something"), 0)
		end
		local words = { "nvim" }
		for _, a in ipairs(nvim_args(f)) do words[#words + 1] = shell_quote(a) end
		rex.block.call(T, "write", { block_id = ctx.block_id, data = table.concat(words, " ") .. "\r" })

	elseif how == "client" then
		local argv = { "rex", "open" }
		if ctx.client_id then argv[#argv + 1] = "--client"; argv[#argv + 1] = ctx.client_id end
		argv[#argv + 1] = f.abs
		local r, err = rex.exec(argv)
		if r == nil then error(err, 0) end
		if not r.ok then error(r.stderr, 0) end

	elseif how == "copy" then
		-- No API sets the client's clipboard, so a throwaway pane prints OSC 52 and exits.
		local r = rex.exec({ "base64", "-w0" }, { stdin = f.abs })
		local _, err = rex.session.new_split{
			anchor_id = ctx.block_id,
			direction = "vertical",
			side      = "after",
			ratio     = 0.9,
			focus     = false,
			layout    = rex.layout.block{
				flavor  = SHELL,
				options = { shell = "none", command = { "printf", "\27]52;c;%s\7", r.stdout } },
			},
		}
		if err then error(err, 0) end
	end
end

rex.action{
	name  = "open_path",
	title = "Open Path from Scrollback…",
	args  = { how = "string?" },
	run   = function(ctx, args)
		local fg = foreground(ctx.block_id)
		local cwd = fg and fg.cwd or os.getenv("HOME")

		local screen, err = rex.block.call(T, "format", { block_id = ctx.block_id, trim = true, unwrap = true })
		if screen == nil then error(err, 0) end

		local files = candidates(screen.content, cwd)
		if #files == 0 then error("no existing paths in the scrollback", 0) end

		local items = {}
		for i, f in ipairs(files) do
			items[i] = { id = tostring(i), title = f.shown, subtitle = f.abs, icon = "document" }
		end
		local pick = rex.ui.pick{ title = "Open path", placeholder = "Filter paths", items = items }
		if pick == nil then return end
		local f = files[tonumber(pick)]

		local how = args.how
		if how == nil then
			local hows = {}
			local have_nvim = running_nvim(ctx.block_id) ~= nil
			for _, h in ipairs(HOWS) do
				if h.id ~= "nvim_running" or have_nvim then hows[#hows + 1] = h end
			end
			how = rex.ui.pick{ title = f.shown, items = hows }
			if how == nil then return end
		end

		run(ctx, f, how, cwd)
	end,
}
