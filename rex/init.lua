-- Resume nvim from the sessions nvim/resume.lua keeps.
rex.set("resume.trust.nvim", {
	command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})

-- Pick a path from the scrollback and open it in nvim, on the client, or copy it.
require("open_path")

-- Machine-specific config, untracked.
require("local")
