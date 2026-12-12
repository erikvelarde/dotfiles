-- import formatters:
require("config.languages.formatters.ast_grep")
require("config.languages.formatters.php_cs_fixer")


vim.lsp.enable("ts_ls", false)
vim.lsp.enable("lua_ls", true)
-- those language which are disabled is because I am learning it right now. I don't use it in job
vim.lsp.enable("rust_analyzer", false)
-- vim.lsp.enable("phpcsfixer", false)
-- insert function parameters as placeholders when accepting a completion
vim.lsp.config("gopls", { settings = { gopls = { usePlaceholders = true } } })
vim.lsp.enable("gopls", true)
vim.lsp.enable("clangd", false)
-- TODO: integrate the another programming language that I work with.
--
require("config.languages.java")
