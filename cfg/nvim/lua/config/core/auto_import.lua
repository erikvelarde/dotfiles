-- Imports the symbol under the cursor.
-- 1. use the server's "add import" code action
-- 2. if it has none (pyright for example), use the auto-import completion of the same name
local M = {}

-- titles the different servers give to their "import this" code actions
local patterns = {
	"^Add import", -- ts_ls, gopls
	"^Update import", -- ts_ls, when the module is already imported
	"^Import ", -- rust_analyzer, jdtls
	"^Include ", -- clangd
	"^Add include", -- clangd
}

local function is_import(action)
	for _, pattern in ipairs(patterns) do
		if action.title:match(pattern) then
			return true
		end
	end
	return false
end

-- start and end columns (0-based bytes, end exclusive) of the word under the cursor
local function word_range()
	local line = vim.api.nvim_get_current_line()
	local col = vim.api.nvim_win_get_cursor(0)[2]
	local from = 0
	while true do
		local s, e = vim.fn.matchstrpos(line, [[\k\+]], from)[2], vim.fn.matchstrpos(line, [[\k\+]], from)[3]
		if s < 0 then
			return
		end
		if col < e then
			if col >= s then
				return line:sub(s + 1, e), s, e
			end
			return
		end
		from = e
	end
end

local function diagnostics_for(bufnr, row, s, e)
	local list = {}
	for _, d in ipairs(vim.diagnostic.get(bufnr, { lnum = row })) do
		if d.user_data and d.user_data.lsp then
			table.insert(list, d.user_data.lsp)
		end
	end
	-- plain JavaScript files don't report undefined names, so tell ts_ls about it ourselves
	if #vim.lsp.get_clients({ bufnr = bufnr, name = "ts_ls" }) > 0 then
		local line = vim.api.nvim_get_current_line()
		table.insert(list, {
			code = 2304,
			message = "Cannot find name",
			range = {
				start = { line = row, character = vim.str_utfindex(line, "utf-16", s) },
				["end"] = { line = row, character = vim.str_utfindex(line, "utf-16", e) },
			},
		})
	end
	return list
end

-- apply straight away when there is only one choice, otherwise ask
local function choose(word, choices, apply)
	if #choices == 1 then
		return apply(choices[1])
	end
	vim.ui.select(choices, {
		prompt = "Import " .. word,
		format_item = function(choice)
			return choice.title
		end,
	}, function(choice)
		if choice then
			apply(choice)
		end
	end)
end

local function apply_action(bufnr, choice)
	local client, action = choice.client, choice.action
	if not action.edit and not action.command and client:supports_method("codeAction/resolve") then
		local resolved = client:request_sync("codeAction/resolve", action, 3000, bufnr)
		action = resolved and resolved.result or action
	end
	if action.edit then
		vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
	end
	local command = action.command
	if command then
		-- a code action holds a command table, a bare command is the action itself
		client:exec_cmd(type(command) == "table" and command or action, { bufnr = bufnr })
	end
end

local function from_completion(bufnr, word, row, e)
	local found, seen = {}, {}
	local line = vim.api.nvim_get_current_line()
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/completion" })) do
		local response = client:request_sync("textDocument/completion", {
			textDocument = vim.lsp.util.make_text_document_params(bufnr),
			position = { line = row, character = vim.str_utfindex(line, client.offset_encoding, e) },
		}, 3000, bufnr)
		local result = response and response.result or {}
		for _, item in ipairs(result.items or result) do
			if item.label == word then
				if not item.additionalTextEdits and client:supports_method("completionItem/resolve") then
					local resolved = client:request_sync("completionItem/resolve", item, 3000, bufnr)
					item = resolved and resolved.result or item
				end
				local edits = item.additionalTextEdits
				if edits and #edits > 0 then
					local text = vim.trim(table.concat(vim.tbl_map(function(edit)
						return edit.newText
					end, edits)))
					if text ~= "" and not seen[text] then
						seen[text] = true
						table.insert(found, { title = text, edits = edits, encoding = client.offset_encoding })
					end
				end
			end
		end
	end

	if #found == 0 then
		return vim.notify("No import found for " .. word, vim.log.levels.INFO)
	end
	choose(word, found, function(choice)
		vim.lsp.util.apply_text_edits(choice.edits, bufnr, choice.encoding)
	end)
end

function M.import()
	local word, s, e = word_range()
	if not word then
		return vim.notify("Put the cursor on a name to import it", vim.log.levels.INFO)
	end

	local bufnr = vim.api.nvim_get_current_buf()
	if #vim.lsp.get_clients({ bufnr = bufnr, method = "textDocument/codeAction" }) == 0 then
		return vim.notify("No language server can import in this file", vim.log.levels.WARN)
	end

	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	local diagnostics = diagnostics_for(bufnr, row, s, e)

	vim.lsp.buf_request_all(bufnr, "textDocument/codeAction", function(client)
		local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
		params.context = { diagnostics = diagnostics }
		return params
	end, function(responses)
		local choices = {}
		for client_id, response in pairs(responses) do
			for _, action in ipairs(response.result or {}) do
				if is_import(action) then
					local client = vim.lsp.get_client_by_id(client_id)
					table.insert(choices, { title = action.title, action = action, client = client })
				end
			end
		end
		if #choices == 0 then
			return from_completion(bufnr, word, row, e)
		end
		choose(word, choices, function(choice)
			apply_action(bufnr, choice)
		end)
	end)
end

return M
