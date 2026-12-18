return {
	"williamboman/mason.nvim",
	dependencies = {
		"williamboman/mason-lspconfig.nvim",
		"WhoIsSethDaniel/mason-tool-installer.nvim",
	},
	config = function()
		local mason = require("mason")
		local mason_lspconfig = require("mason-lspconfig")
		local mason_tool_installer = require("mason-tool-installer")

		-- enable mason and configure icons
		mason.setup({
			ui = {
				icons = {
					package_installed = "✓",
					package_pending = "➜",
					package_uninstalled = "✗",
				},
			},
		})

		mason_lspconfig.setup({
			ensure_installed = {
				"clangd",
				"gopls",
			},
			-- auto-install configured servers (with lspconfig)
			automatic_installation = true,
			automatic_enable = { exclude = { "rust_analyzer" } },
		})

		mason_tool_installer.setup({
			ensure_installed = {
				"cmakelang",
				-- "cmake-language-server",
				"clang-format",
				"codelldb",
				"lua-language-server",
				-- "stylua",
				"rust-analyzer",
				"goimports-reviser",
				"gofumpt",
				"golines",
				"ruff",
				"mypy",
				"pyright",
				"reorder-python-imports",
                "markdown-oxide"
				-- "swiftlint",
			},
		})
	end,
}
