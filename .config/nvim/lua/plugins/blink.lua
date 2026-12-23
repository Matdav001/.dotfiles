return {
	"saghen/blink.cmp",
	dependencies = {
		"L3MON4D3/LuaSnip",
		"xzbdmw/colorful-menu.nvim",
	},
	version = "1.*",
	opts = {
		keymap = { preset = "enter" },
		snippets = { preset = "luasnip" },
		appearance = {
			nerd_font_variant = "mono",
		},
		completion = {
			keyword = {
				range = "full",
			},
			menu = {
				auto_show = function(ctx)
					return ctx.mode ~= "default"
				end,
				draw = {
					columns = { { "kind_icon", "label", "label_description", gap = 1 }, { "kind" } },
					components = {
						label = {
							width = { max = 60 },
						},
					},
				},
			},
			documentation = {
				auto_show = true,
			},
		},

		sources = {
			default = { "lsp", "path", "snippets", "buffer" },
		},

		fuzzy = { implementation = "prefer_rust_with_warning" },
	},
	opts_extend = { "sources.default" },
}
