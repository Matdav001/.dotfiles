--
-- Neovim Configs
--

-- Disable default files tree
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.cmd("colorscheme myNvim")
-- Enable plugins managed by lazy
require("config.lazy")

-- Enable extras configs
require("config")

local installedPacks = require("mason-registry").get_installed_packages()
local lspConfigNames = vim.iter(installedPacks):fold({}, function(acc, pack)
	table.insert(acc, pack.spec.neovim and pack.spec.neovim.lspconfig)
	return acc
end)
vim.lsp.enable(lspConfigNames)

local lspconfig = require("lspconfig")

vim.lsp.config["qmlls"] = {
	cmd = { "qmlls6" }, -- Uses your system Qt 6.11.2 language server
	filetypes = { "qml", "qmljs" },
}
vim.lsp.enable("qmlls")

-- Enable spell
vim.opt.spell = true
vim.opt.spelllang = { "en_us" }
