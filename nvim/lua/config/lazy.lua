local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"--branch=stable",
		lazyrepo,
		lazypath,
	})
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end

vim.opt.rtp:prepend(lazypath)

---@type LazyConfig
local opts = {
	install = { colorscheme = { "catppuccin-mocha" } },
	-- Look for updates in the background, but don't pop up on every start:
	-- the "Plugin Updates" reminder below appears at most every few days.
	checker = { enabled = true, notify = false, frequency = 3 * 24 * 3600 },
	spec = { { import = "plugins" } },

	-- Allow switching to a local version of a plugin for development:
	--   * clone plugin repo to `~/src/nvim-plugins/`
	--   * add `dev = true` to plugin spec
	dev = {
		path = "~/src/nvim-plugins/",
		fallback = true,
	},
}

require("lazy").setup(opts)

-- Remind about pending plugin updates at startup, but at most every few days.
-- Lazy's own notification would repeat on every start until updates are installed.
local update_notice_interval = 3 * 24 * 3600
local update_notice_stamp = vim.fn.stdpath("state") .. "/lazy/last-update-notice"

vim.api.nvim_create_autocmd("User", {
	pattern = "VeryLazy",
	once = true,
	callback = function()
		local updated = require("lazy.manage.checker").updated
		if #updated == 0 then return end

		local stat = vim.uv.fs_stat(update_notice_stamp)
		if stat and os.time() - stat.mtime.sec < update_notice_interval then return end

		local lines = { "# Plugin Updates" }
		for _, name in ipairs(updated) do
			table.insert(lines, "- **" .. name .. "**")
		end
		vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "lazy.nvim" })

		vim.fn.mkdir(vim.fs.dirname(update_notice_stamp), "p")
		vim.fn.writefile({}, update_notice_stamp)
	end,
})
