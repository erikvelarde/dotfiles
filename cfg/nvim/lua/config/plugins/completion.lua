return {
	"hrsh7th/nvim-cmp",
	event = "InsertEnter",
	dependencies = {
		"hrsh7th/cmp-buffer",
		"hrsh7th/cmp-path",
		"L3MON4D3/LuaSnip",
		"saadparwaiz1/cmp_luasnip",
	},
	config = function()
		local cmp = require("cmp")
		local luasnip = require("luasnip")

		require("luasnip.loaders.from_vscode").lazy_load({ priority = 10 })

		-- forget a snippet session once you leave its region, so <Tab> can't jump to a stale snippet node
		luasnip.config.setup({
			history = false,
			region_check_events = "CursorMoved,InsertEnter",
			delete_check_events = "TextChanged,InsertLeave",
		})

		vim.opt.completeopt = "menu,menuone,noselect"
		vim.opt.pumheight = 10 -- keep the menu compact

		cmp.setup({
			snippet = {
				expand = function(args)
					luasnip.lsp_expand(args.body)
				end,
			},
			window = {
				completion = {
					border = "rounded",
					winhighlight = "Normal:Normal,FloatBorder:FloatBorder,CursorLine:PmenuSel,Search:None",
					scrollbar = false,
					side_padding = 0,
					col_offset = -3, -- line the names up with the typed text
				},
				documentation = {
					border = "rounded",
					max_width = 60,
					max_height = 15,
					winhighlight = "Normal:Normal,FloatBorder:FloatBorder",
					scrollbar = false,
				},
			},
			mapping = cmp.mapping.preset.insert({
				["<C-j>"] = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Select }),
				["<C-k>"] = cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Select }),
				["<Down>"] = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Select }),
				["<Up>"] = cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Select }),
				["<C-d>"] = cmp.mapping(require("config.core.doc_popup").completion, { "i" }),
				["<C-b>"] = cmp.mapping.scroll_docs(-4),
				["<C-f>"] = cmp.mapping.scroll_docs(4),
				["<C-Space>"] = cmp.mapping.complete(),
				["<C-e>"] = cmp.mapping.abort(),
				["<CR>"] = cmp.mapping.confirm({ select = true }),
				["<Tab>"] = cmp.mapping(function(fallback)
					if luasnip.in_snippet() and luasnip.jumpable(1) then
						luasnip.jump(1)
					else
						fallback()
					end
				end, { "i", "s" }),
				["<S-Tab>"] = cmp.mapping(function(fallback)
					if luasnip.in_snippet() and luasnip.jumpable(-1) then
						luasnip.jump(-1)
					else
						fallback()
					end
				end, { "i", "s" }),
			}),
			sources = cmp.config.sources({
				{
					name = "nvim_lsp",
					entry_filter = function(entry)
						return require("cmp").lsp.CompletionItemKind.Snippet ~= entry:get_kind()
					end,
				},
				{ name = "luasnip" },
				{ name = "buffer" },
				{ name = "path" },
			}),
			formatting = {
				fields = { "kind", "abbr", "menu" }, -- icon, name, category
				format = function(_, vim_item)
					local icons = {
						Text = "",
						Method = "",
						Function = "",
						Constructor = "",
						Field = "",
						Variable = "",
						Class = "",
						Interface = "",
						Module = "",
						Property = "",
						Unit = "",
						Value = "",
						Enum = "",
						Keyword = "",
						Snippet = "",
						Color = "",
						File = "",
						Reference = "",
						Folder = "",
						EnumMember = "",
						Constant = "",
						Struct = "",
						Event = "",
						Operator = "",
						TypeParameter = "",
					}

					local kind = vim_item.kind
					vim_item.kind = string.format(" %s ", icons[kind] or " ")
					vim_item.menu = string.format(" %s ", (kind or ""):lower())

					-- truncate long names, safe for multibyte characters
					if vim.fn.strchars(vim_item.abbr) > 40 then
						vim_item.abbr = vim.fn.strcharpart(vim_item.abbr, 0, 39) .. "…"
					end

					return vim_item
				end,
			},
			experimental = {
				ghost_text = false,
				native_menu = false,
			},
			sorting = {
				priority_weight = 2.0,
				comparators = {
					cmp.config.compare.offset,
					cmp.config.compare.exact,
					cmp.config.compare.recently_used,
					cmp.config.compare.score,
					cmp.config.compare.locality,
					cmp.config.compare.kind,
					cmp.config.compare.sort_text,
					cmp.config.compare.length,
					cmp.config.compare.order,
				},
			},
		})
	end,
}

-- return {
--   "hrsh7th/nvim-cmp",
--   event = "InsertEnter",
--   dependencies = {
--     "hrsh7th/cmp-buffer", -- source for text in buffer
--     "hrsh7th/cmp-path", -- source for file system paths
--     "onsails/lspkind.nvim",
--     "L3MON4D3/LuaSnip", -- snippet engine
--     "saadparwaiz1/cmp_luasnip", -- for autocompletion
--     -- "rafamadriz/friendly-snippets", -- useful snippets
--   },
--   config = function()
--     local cmp = require("cmp")
--
--     local luasnip = require("luasnip")
--
--     local lspkind = require("lspkind")
--
--     -- load vs-code like snippets from plugins (e.g. friendly-snippets)
--     require("luasnip.loaders.from_vscode").lazy_load({ priority = 10 })
--     require("luasnip.loaders.from_vscode").lazy_load({ paths = { "./snippets" } })
--
--     vim.opt.completeopt = "menu,menuone,noselect"
--     cmp.setup({
--
--       confirm_opts = {
--         behavior = cmp.ConfirmBehavior.Replace,
--         select = true,
--       },
--
--       duplicates_default = 0,
--       snippet = {
--         expand = function(args)
--           luasnip.lsp_expand(args.body)
--         end,
--       },
--       window = {
--         completion = cmp.config.window.bordered(),
--         documentation = cmp.config.window.bordered(),
--       },
--
--       mapping = cmp.mapping.preset.insert({
--         ["<C-k>"] = cmp.mapping.select_prev_item(), -- previous suggestion
--         ["<C-j>"] = cmp.mapping.select_next_item(), -- next suggestion
--         ["<C-b>"] = cmp.mapping.scroll_docs(-4),
--         ["<C-f>"] = cmp.mapping.scroll_docs(4),
--         ["<C-Space>"] = cmp.mapping.complete(), -- show completion suggestions
--         ["<C-e>"] = cmp.mapping.abort(), -- close completion window
--         -- ["<CR>"] = cmp.mapping.confirm({ select = false }),
--         ["<C-o>"] = cmp.mapping.confirm({ select = false }),
--
--         ["<CR>"] = cmp.mapping.confirm({ behavior = cmp.ConfirmBehavior.Insert, select = true }),
--         -- ["<Tab>"] = cmp.mapping.confirm({ behavior = cmp.ConfirmBehavior.Replace, select = true }),
--       }),
--
--       -- sources for autocompletion
--       sources = cmp.config.sources({
--         {
--           name = "nvim_lsp",
--           -- this fucking piece of code is the better code I've ever seen in my whole fucking life
--           -- I've searching for disabling the fucking nonsence "snippets" since like 1 or 2 years ago
--           -- I've read thousend of posts on reddit and github issues.
--           -- and finally I have found the answer here: https://neovim.discourse.group/t/how-to-disable-lsp-snippets/922/4
--           -- finally I don't see that fucking "snippets" in my completions. :D if someone is reading this for some reason
--           -- sorry for the my poor English and for all the bad words, but disabling that fucking "snippets" is the best that
--           -- could happend to me today: 23 february 2025, now I love neovim 100%
--
--           entry_filter = function(entry)
--             return require("cmp").lsp.CompletionItemKind.Snippet ~= entry:get_kind()
--           end,
--           -- end of the best piece of code ever.
--         }, -- lsp
--         { name = "luasnip" }, -- snippets
--         { name = "buffer" }, -- text within current buffer
--         { name = "path" }, -- file system paths
--       }),
--
--       -- configure lspkind for vs-code like icons
--       formatting = {
--         format = lspkind.cmp_format({
--           maxwidth = 55,
--           ellipsis_char = "...",
--           menu = {},
--         }),
--       },
--     })
--   end,
-- }
