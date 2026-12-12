-- Opens the docs of the selected completion item in a large, focused window.
local cmp = require("cmp")

local function open(lines)
	local line_nr, col = unpack(vim.api.nvim_win_get_cursor(0))
	local source_win = vim.api.nvim_get_current_win()
	cmp.close()
	vim.cmd.stopinsert()

	local buf = vim.api.nvim_create_buf(false, true)
	local width = math.floor(vim.o.columns * 0.8)
	local height = math.floor(vim.o.lines * 0.7)
	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2) - 1,
		col = math.floor((vim.o.columns - width) / 2),
		style = "minimal",
		border = "rounded",
		title = " docs (q to close) ",
		title_pos = "center",
	})
	vim.lsp.util.stylize_markdown(buf, lines, { width = width })
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.wo[win].wrap = true
	vim.wo[win].linebreak = true
	vim.wo[win].conceallevel = 2

	local function map(lhs, rhs)
		vim.keymap.set("n", lhs, rhs, { buffer = buf, nowait = true, silent = true })
	end
	map("<C-j>", "3<C-e>")
	map("<C-k>", "3<C-y>")

	-- close and go back to typing where you were
	local function close()
		vim.api.nvim_win_close(win, true)
		vim.api.nvim_set_current_win(source_win)
		vim.api.nvim_win_set_cursor(source_win, { line_nr, col })
		if col >= #vim.api.nvim_get_current_line() then
			vim.cmd("startinsert!")
		else
			vim.cmd.startinsert()
		end
	end
	map("q", close)
	map("<Esc>", close)
end

return function(fallback)
	local entry = cmp.visible() and cmp.get_selected_entry()
	if not entry then
		return fallback()
	end
	-- some servers (gopls included) only send the docs after "resolve"
	entry:resolve(vim.schedule_wrap(function()
		local lines = entry:get_documentation()
		if #lines == 0 then
			vim.notify("No docs for this suggestion", vim.log.levels.WARN)
			return
		end
		open(lines)
	end))
end
