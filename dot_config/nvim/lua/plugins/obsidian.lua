return {
	"obsidian-nvim/obsidian.nvim",
	version = "*", -- recommended, use latest release instead of latest commit
	lazy = true,
	event = {
		-- NOTE: bumped to `**/*.md` so it also triggers for notes inside
		-- subdirectories (e.g. your `zettelkasten` notes_subdir below).
		"BufReadPre " .. vim.fn.expand("~") .. "/Documents/notes/**/*.md",
		"BufNewFile " .. vim.fn.expand("~") .. "/Documents/notes/**/*.md",
	},
	-- plenary.nvim is no longer a required dependency of this fork.
	-- telescope.nvim just needs to be installed/loaded somewhere in your config
	-- since `picker.name` below asks for it.
	opts = {
		legacy_commands = false, -- disables the old `:ObsidianXxx` commands (removed in 4.0.0)

		workspaces = {
			{
				name = "notes",
				path = "~/Documents/notes/vault",
			},
		},

		notes_subdir = "zettelkasten",
		new_notes_location = "notes_subdir",

		daily_notes = {
			folder = "journal",
		},

		note_id_func = function(title)
			local suffix = ""
			if title ~= nil then
				suffix = title:gsub(" ", "-"):gsub("[^A-Za-z0-9-]", ""):lower()
			else
				for _ = 1, 4 do
					suffix = suffix .. string.char(math.random(65, 90))
				end
			end
			return tostring(os.time()) .. "-" .. suffix
		end,

		note_path_func = function(spec)
			local path = spec.dir / tostring(spec.id)
			return path:with_suffix(".md")
		end,

		-- `wiki_link_func` / `markdown_link_func` are gone; the replacement is
		-- `link.style` ("wiki" | "markdown" | custom function) + `link.format`.
		-- Your old functions just called the built-in prepend-id implementation,
		-- which is already the default, so nothing else is needed here.
		link = {
			style = "wiki",
		},

		-- `follow_url_func` is gone too — `vim.ui.open` is now the built-in default.

		-- `note_frontmatter_func` -> `frontmatter.func`. Same signature (just `note`).
		frontmatter = {
			func = function(note)
				if note.title then
					note:add_alias(note.title)
				end

				local out =
					{ id = note.id, aliases = note.aliases, tags = note.tags, title = note.title, publish = false }

				if note.metadata ~= nil and not vim.tbl_isempty(note.metadata) then
					for k, v in pairs(note.metadata) do
						out[k] = v
					end
				end

				return out
			end,
		},

		picker = {
			name = "telescope.nvim",
			-- `picker.mappings` -> split into `note_mappings` / `tag_mappings`.
			note_mappings = {
				new = "<C-x>",
				insert_link = "<C-l>",
			},
		},

		ui = {
			enabled = false, -- was `enable`
		},

		templates = {
			folder = "templates",
			date_format = "%Y-%m-%d",
			time_format = "%H:%M",
			substitutions = {},
		},

		-- `opts.mappings` no longer exists. Buffer-local keymaps are now set from
		-- the `enter_note` callback (fired for every note buffer you enter) instead.
		callbacks = {
			enter_note = function(_)
				local function map(lhs, rhs, desc)
					vim.keymap.set("n", lhs, rhs, { buffer = true, desc = desc })
				end

				map("<C-p>", "<cmd>Obsidian quick_switch<cr>", "Obsidian quick switch")
				map("<leader>ch", "<cmd>Obsidian toggle_checkbox<cr>", "Obsidian toggle checkbox")
				map("<C-cr>", "<cmd>Obsidian smart_action<cr>", "Obsidian smart action")
				map("<leader>on", "<cmd>Obsidian new<cr>", "Obsidian new note")
				map("<leader>ob", "<cmd>Obsidian backlinks<cr>", "Obsidian backlinks")
				map("<leader>ol", "<cmd>Obsidian links<cr>", "Obsidian links")
				map("<leader>or", vim.lsp.buf.rename, "Obsidian rename (now handled by the LSP)")
				map("<leader>od", "<cmd>Obsidian today<cr>", "Obsidian today")
				map("<leader>ot", "<cmd>Obsidian template<cr>", "Obsidian insert template")
				map("<leader>oo", "<cmd>Obsidian open<cr>", "Obsidian open in app")
			end,
		},
	},
	config = function(_, opts)
		-- FOLDING (unrelated to obsidian, unchanged):
		vim.keymap.set("n", "<CR>", function()
			local line = vim.fn.line(".")
			local foldlevel = vim.fn.foldlevel(line)
			if foldlevel == 0 then
				vim.notify("No fold found", vim.log.levels.INFO)
			else
				vim.cmd("normal! za")
			end
		end, { desc = "[P]Toggle fold" })

		-- `util.gf_passthrough()` is gone: the plugin now ships a real in-process
		-- LSP (`obsidian-ls`) that implements go-to-definition for wiki/markdown
		-- links, so we just wire `gf` to that instead.
		vim.api.nvim_create_autocmd("LspAttach", {
			callback = function(args)
				local client = vim.lsp.get_client_by_id(args.data.client_id)
				if client and client.name == "obsidian-ls" then
					vim.keymap.set("n", "gf", vim.lsp.buf.definition, {
						buffer = args.buf,
						desc = "Obsidian follow link",
					})
				end
			end,
		})

		require("obsidian").setup(opts)
	end,
}
