local group = vim.api.nvim_create_augroup("TreesitterAutoActivate", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	callback = function(ev)
		local ft = ev.match
		if not ft or ft == "" or ft == "oil" then
			return
		end
		local lang = vim.treesitter.language.get_lang(ft) or ft
		require("nvim-treesitter").install(lang)
	end,
})
