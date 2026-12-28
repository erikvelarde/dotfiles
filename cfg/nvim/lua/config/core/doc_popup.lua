-- Shows docs (of a completion item, or of the symbol under the cursor) in a large, focused window.

local function open(lines, resume_insert)
	local line_nr, col = unpack(vim.api.nvim_win_get_cursor(0))
	local source_win = vim.api.nvim_get_current_win()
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
		title = " q to close ",
		title_pos = "center",
	})
	vim.lsp.util.stylize_markdown(buf, lines, { width = width })
	vim.bo[buf].modifiable = false
	vim.bo[buf].bufhidden = "wipe"
	vim.wo[win].wrap = true
	vim.wo[win].linebreak = true
	vim.wo[win].conceallevel = 2
	-- "minimal" hides the line numbers, so turn them back on
	vim.wo[win].number = true
	vim.wo[win].relativenumber = true

	local function map(lhs, rhs)
		vim.keymap.set("n", lhs, rhs, { buffer = buf, nowait = true, silent = true })
	end
	map("<C-j>", "3<C-e>")
	map("<C-k>", "3<C-y>")

	-- close and go back to where you were
	local function close()
		vim.api.nvim_win_close(win, true)
		vim.api.nvim_set_current_win(source_win)
		vim.api.nvim_win_set_cursor(source_win, { line_nr, col })
		if not resume_insert then
			return
		elseif col >= #vim.api.nvim_get_current_line() then
			vim.cmd("startinsert!")
		else
			vim.cmd.startinsert()
		end
	end
	map("q", close)
	map("<Esc>", close)
end

local M = {}

-- insert mode: docs of the highlighted completion item
function M.completion(fallback)
	local cmp = require("cmp")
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
		cmp.close()
		open(lines, true)
	end))
end

-- normal mode: docs of the symbol under the cursor
function M.hover()
	local params = function(client)
		return vim.lsp.util.make_position_params(0, client.offset_encoding)
	end
	vim.lsp.buf_request_all(0, "textDocument/hover", params, function(results)
		for _, response in pairs(results) do
			local contents = response.result and response.result.contents
			if contents then
				return open(vim.lsp.util.convert_input_to_markdown_lines(contents), false)
			end
		end
		vim.notify("No docs for this symbol", vim.log.levels.WARN)
	end)
end

-- normal mode: full explanation of the errors and warnings on the current line
function M.diagnostic()
	local found = vim.diagnostic.get(0, { lnum = vim.api.nvim_win_get_cursor(0)[1] - 1 })
	if #found == 0 then
		vim.notify("No errors on this line", vim.log.levels.WARN)
		return
	end
	table.sort(found, function(a, b)
		return a.severity < b.severity
	end)
	local lines = {}
	for _, d in ipairs(found) do
		local from = table.concat({ d.source, d.code and tostring(d.code) }, " ")
		table.insert(lines, "**" .. vim.diagnostic.severity[d.severity] .. "** " .. from)
		vim.list_extend(lines, vim.split(d.message, "\n"))
		table.insert(lines, "")
	end
	table.remove(lines)
	open(lines, false)
end

return M
