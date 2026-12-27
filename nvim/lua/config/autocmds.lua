-- using this group for all autocmds here allows to re-source
-- this file without having to clear the autocmds first
local group = vim.api.nvim_create_augroup("yogan-autocmds", { clear = true })

-- do not add comment leaders (like //)  after 'o' or 'O' (see :help fo-table)
-- (setting it statically in options.lua does not work, probably changed by some
-- LSP stuff)
vim.api.nvim_create_autocmd("BufEnter", {
	group = group,
	desc = "Do not add comment leaders after 'o' or 'O'",
	pattern = "*",
	command = "setlocal formatoptions-=o",
})

vim.api.nvim_create_autocmd("VimResized", {
	group = group,
	desc = "Resize windows when terminal size changes",
	command = "wincmd =",
})

vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	group = group,
	desc = "Enable spell checking for certain file types",
	pattern = {
		"*.js?",
		"*.lua",
		"*.md",
		"*.py",
		"*.tex",
		"*.ts?",
		"*.txt",
		"*.vim",
		"CHANGELOG",
		"README",
	},
	command = "setlocal spell",
})

local fully_ignore_fts = {
	"noice",
	"notify",
	"snacks_dashboard",
}

local no_cursorline_fts = {
	"NvimTree",
	"TelescopePrompt",
	"TelescopeResults",
	"WhichKey",
	"help",
}

local no_colorcolumn_fts = {
	"NvimTree",
	"TelescopePrompt",
	"TelescopeResults",
	"Trouble",
	"WhichKey",
	"help",
	"packer",
	"qf",
}

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	desc = "Disable cursor line for certain filetypes",
	pattern = "*",
	callback = function()
		if vim.tbl_contains(fully_ignore_fts, vim.bo.filetype) then
			return
		end

		if vim.tbl_contains(no_cursorline_fts, vim.bo.filetype) then
			vim.opt_local.cursorline = false
		else
			vim.opt_local.cursorline = true
		end
	end,
})

vim.api.nvim_create_autocmd("WinEnter", {
	group = group,
	desc = "Enable cursor line for active window",
	pattern = "*",
	callback = function()
		if vim.tbl_contains(fully_ignore_fts, vim.bo.filetype) then
			return
		end

		if not vim.tbl_contains(no_cursorline_fts, vim.bo.filetype) then
			vim.opt_local.cursorline = true
		end
	end,
})

-- Color columns are off unless toggled on with <leader>to (see snacks.lua).
-- Filetypes that should always have some set `vim.b.colorcolumn` in ftplugin/.
-- BufEnter is needed because Vim remembers the option per buffer and window, so
-- going back to a buffer would bring back its state from before the toggle.
vim.api.nvim_create_autocmd({ "FileType", "WinEnter", "BufEnter" }, {
	group = group,
	desc = "Set color columns for active window",
	pattern = "*",
	callback = function()
		if vim.tbl_contains(fully_ignore_fts, vim.bo.filetype) then
			return
		end

		local columns = vim.b.colorcolumn
		if not columns and vim.g.show_colorcolumn then
			columns = "+1,+20"
		end
		if vim.tbl_contains(no_colorcolumn_fts, vim.bo.filetype) then
			columns = nil
		end
		vim.opt_local.colorcolumn = columns or "0"
	end,
})

vim.api.nvim_create_autocmd("WinLeave", {
	group = group,
	desc = "Disable color column and cursor line for inactive windows",
	pattern = "*",
	callback = function()
		if vim.tbl_contains(fully_ignore_fts, vim.bo.filetype) then
			return
		end

		vim.opt_local.cursorline = false
		vim.opt_local.colorcolumn = "0"
	end,
})

-- Highlight when yanking text, see `:help vim.highlight.on_yank()`
vim.api.nvim_create_autocmd("TextYankPost", {
	group = group,
	desc = "Highlight when yanking (copying) text",
	callback = function()
		-- "Yank" is custom and defined in `ui.lua`
		vim.highlight.on_yank({ higroup = "Yank", timeout = 200 })
	end,
})

-- Disable Copilot for coding challenges (like Advent of Code, Exercism)
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	group = group,
	desc = "Disable Copilot for coding challenges",
	pattern = "*",
	callback = function()
		local filepath = vim.fn.expand("%:p")
		local home = os.getenv("HOME")
		local disable_patterns = {
			home .. "/work-wsl/advent-of-code/",
			home .. "/work-wsl/exercism/",
		}

		for _, pattern in ipairs(disable_patterns) do
			if filepath:find("^" .. vim.pesc(pattern)) then
				vim.b.copilot_enabled = false
				break
			end
		end
	end,
})

-- Set filetype for .env.* files to match .env
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
	group = group,
	desc = "Set filetype for .env.* files",
	pattern = ".env.*",
	callback = function() vim.bo.filetype = "sh" end,
})

-- Disable diagnostics for .env files when LSP attaches
vim.api.nvim_create_autocmd("LspAttach", {
	group = group,
	desc = "Disable diagnostics for .env and .env.* files",
	callback = function(event)
		local bufnr = event.buf
		local bufname = vim.api.nvim_buf_get_name(bufnr)
		if string.match(bufname, "/%.env$") or string.match(bufname, "/%.env%.") then
			vim.diagnostic.enable(false, { bufnr = bufnr })
		end
	end,
})

-- Hide "[Process exited 0]" shown in Snacks dashboard after nvim-logo.sh exits.
-- See: https://github.com/neovim/neovim/discussions/38315
vim.api.nvim_clear_autocmds({ group = "nvim.terminal", event = "TermClose" })
