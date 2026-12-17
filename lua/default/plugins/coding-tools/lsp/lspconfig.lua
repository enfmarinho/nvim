return {
	"neovim/nvim-lspconfig",
	event = { "BufReadPre", "BufNewFile" },
	dependencies = {
		"SmiteshP/nvim-navbuddy",
		"hrsh7th/cmp-nvim-lsp",
		"folke/lazydev.nvim",
	},
	config = function()
		vim.api.nvim_create_autocmd("LspAttach", {
			callback = function(ev)
				local opts = { noremap = true, silent = true, buffer = ev.buf }

				opts.desc = "Smart rename"
				vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

				opts.desc = "See available fixes"
				vim.keymap.set({ "n", "v" }, "<leader>lf", vim.lsp.buf.code_action, opts)

				opts.desc = "Go to definition"
				vim.keymap.set("n", "<leader>lg", vim.lsp.buf.definition, opts)

				opts.desc = "Go to declaration"
				vim.keymap.set("n", "<leader>lG", vim.lsp.buf.declaration, opts)

				opts.desc = "Show buffer diagnostics"
				vim.keymap.set("n", "<leader>lD", "<cmd>Telescope diagnostics bufnr=0<CR>", opts)

				opts.desc = "Show line diagnostics"
				vim.keymap.set("n", "<leader>ld", vim.diagnostic.open_float, opts)

				opts.desc = "Go to previous diagnostic"
				vim.keymap.set("n", "<leader>lp", function()
					vim.diagnostic.jump({ count = -1, float = true })
				end, opts)

				opts.desc = "Go to next diagnostic"
				vim.keymap.set("n", "<leader>ln", function()
					vim.diagnostic.jump({ count = 1, float = true })
				end, opts)

				opts.desc = "Show documentation for what is under cursor"
				vim.keymap.set("n", "<leader>lk", vim.lsp.buf.hover, opts)

				opts.desc = "Show LSP references on telescope"
				vim.keymap.set("n", "<leader>fl", "<cmd>Telescope lsp_references<CR>", opts)

				opts.desc = "Show LSP references"
				vim.keymap.set("n", "<leader>lrr", vim.lsp.buf.references, opts)

				opts.desc = "Show LSP implementations on telescope"
				vim.keymap.set("n", "<leader>lti", "<cmd>Telescope lsp_implementations<CR>", opts)

				opts.desc = "Show LSP implementations"
				vim.keymap.set("n", "<leader>lri", vim.lsp.buf.implementation, opts)

				opts.desc = "Show LSP type definitions on telescope"
				vim.keymap.set("n", "<leader>ltt", "<cmd>Telescope lsp_type_definitions<CR>", opts)

				opts.desc = "Show LSP type definitions"
				vim.keymap.set("n", "<leader>lrt", vim.lsp.buf.type_definition, opts)

				opts.desc = "Restart LSP"
				vim.keymap.set("n", "<leader>rs", "<cmd>LspRestart<CR>", opts)

				opts.desc = "Signature help"
				vim.keymap.set("i", "<C-s>", vim.lsp.buf.signature_help, opts)
			end,
		})

		vim.diagnostic.config({
			virtual_text = false,
			signs = {
				text = {
					[vim.diagnostic.severity.ERROR] = "",
					[vim.diagnostic.severity.WARN] = "",
					[vim.diagnostic.severity.HINT] = "",
					[vim.diagnostic.severity.INFO] = "",
				},
			},
		})

		local capabilities = vim.tbl_deep_extend(
			"force",
			require("cmp_nvim_lsp").default_capabilities(),
			{
				general = {
					positionEncodings = { "utf-16" },
				},
				textDocument = {
					completion = {
						editsNearCursor = true,
					},
					semanticTokens = {
						multilineTokenSupport = true,
					},
				},
			}
		)

		vim.lsp.config("*", {
			capabilities = capabilities,
			root_markers = { ".git" },
		})

		vim.lsp.config("markdown_oxide", {
			capabilities = {
				workspace = {
					didChangeWatchedFiles = {
						dynamicRegistration = true,
					},
				},
			},
		})
		vim.lsp.enable("markdown_oxide")
	end,
}
