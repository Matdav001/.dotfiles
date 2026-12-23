return {
	"stevearc/conform.nvim",
	event = { "BufWritePre" },
	cmd = { "ConformInfo" },
	keys = {
		{
			-- Customise or remove this keymap to your liking
			"<leader>f",
			function()
				require("conform").format({ async = true })
			end,
			mode = "",
			desc = "Format buffer",
		},
	},
	-- This will provide type hinting with LuaLS
	---@module "conform"
	---@type conform.setupOpts
	opts = {
		-- Define your formatters
		formatters_by_ft = {
			qml = { "qmlformat" },
			lua = { "stylua" },
			rust = { "rustfmt" },
			python = { "isort", "black" },
			vhdl = { "vsg" },
			javascript = { "prettierd", "prettier", stop_after_first = true },
		},
		-- Set default options
		default_format_opts = {
			lsp_format = "fallback",
		},
		-- Set up format-on-save
		format_on_save = { timeout_ms = 250 },
		-- Customize formatters
		formatters = {
			qmlformat = {
				-- Use the correct --column-width flag
				command = "/usr/lib/qt6/bin/qmlformat",
				append_args = { "-i", "-n", "--objects-spacing", "--functions-spacing", "-W", "80" },
			},
			shfmt = {
				append_args = { "-i", "2" },
			},
		},
	},
	init = function()
		-- If you want the formatexpr, here is the place to set it
		vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
	end,
}
