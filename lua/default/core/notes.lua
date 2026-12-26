local notes_dir = vim.fn.expand("~/Notes")
local note_win = nil
local group = vim.api.nvim_create_augroup("NotesFloat", { clear = true })

local function save_note_win(win)
	local buf = vim.api.nvim_win_get_buf(win)
	if not vim.bo[buf].modified then
		return true
	end
	local ok, err = pcall(vim.api.nvim_win_call, win, function()
		vim.cmd("update")
	end)
	if not ok then
		vim.notify("Failed to save note: " .. tostring(err), vim.log.levels.ERROR)
		return false
	end
	return true
end

vim.api.nvim_create_autocmd("BufEnter", {
	group = group,
	callback = function(ev)
		if not note_win or not vim.api.nvim_win_is_valid(note_win) then
			return
		end
		if vim.api.nvim_get_current_win() ~= note_win then
			return
		end
		local name = vim.api.nvim_buf_get_name(ev.buf)
		if name ~= "" then
			vim.api.nvim_win_set_config(note_win, {
				title = " " .. vim.fn.fnamemodify(name, ":t") .. " ",
				title_pos = "center",
			})
		end
	end,
})

vim.api.nvim_create_autocmd("WinClosed", {
	group = group,
	callback = function(ev)
		if note_win and tonumber(ev.match) == note_win then
			note_win = nil
		end
	end,
})

local function open_note_float(path)
	local target = vim.fn.fnamemodify(path, ":p")

	if note_win and vim.api.nvim_win_is_valid(note_win) then
		local cur_name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(note_win))
		local cur_path = cur_name ~= "" and vim.fn.fnamemodify(cur_name, ":p") or ""

		if not save_note_win(note_win) then
			return
		end
		if cur_path == target then
			vim.api.nvim_win_close(note_win, false)
			note_win = nil
			return
		end

		vim.fn.mkdir(vim.fn.fnamemodify(target, ":h"), "p")
		vim.api.nvim_set_current_win(note_win)
	else
		vim.fn.mkdir(vim.fn.fnamemodify(target, ":h"), "p")

		local width = math.floor(vim.o.columns * 0.8)
		local height = math.floor(vim.o.lines * 0.8)
		local tmp = vim.api.nvim_create_buf(false, true)
		vim.bo[tmp].bufhidden = "wipe"

		note_win = vim.api.nvim_open_win(tmp, true, {
			relative = "editor",
			width = width,
			height = height,
			row = math.floor((vim.o.lines - height) / 2),
			col = math.floor((vim.o.columns - width) / 2),
			style = "minimal",
			border = "rounded",
			title = " " .. vim.fn.fnamemodify(target, ":t") .. " ",
			title_pos = "center",
		})
	end

	-- Running :edit inside the float triggers full BufRead/FileType/LspAttach
	vim.cmd.edit(vim.fn.fnameescape(target))
	vim.wo[note_win].wrap = true
	vim.wo[note_win].linebreak = true
end

local function normalize_note_name(name, opts)
	opts = opts or {}
	name = vim.trim(name or "")
	if name == "" then
		return nil
	end
	name = name:gsub("^/+", "")
	if name:find("%.%.", 1, true) then
		if not opts.silent then
			vim.notify("Note name cannot contain ..", vim.log.levels.WARN)
		end
		return nil
	end
	if not name:lower():match("%.md$") then
		name = name .. ".md"
	end
	return name
end

local function note_path_from_name(name, opts)
	opts = opts or {}
	local normalized = normalize_note_name(name, opts)
	if not normalized then
		return nil
	end
	local path = vim.fn.fnamemodify(notes_dir .. "/" .. normalized, ":p")
	local root = vim.fn.fnamemodify(notes_dir, ":p")
	if path:sub(1, #root) ~= root then
		if not opts.silent then
			vim.notify("Note path must stay inside ~/Notes", vim.log.levels.WARN)
		end
		return nil
	end
	return path, normalized
end

local function list_note_files()
	local files = {}
	local root_len = #notes_dir + 2
	for _, path in ipairs(vim.fn.glob(notes_dir .. "/**/*", false, true)) do
		if vim.fn.isdirectory(path) == 0 then
			table.insert(files, path:sub(root_len))
		end
	end
	table.sort(files)
	return files
end

local function open_note_from_telescope(path)
	vim.schedule(function()
		open_note_float(path)
	end)
end

local function find_or_create_note()
	local pickers = require("telescope.pickers")
	local finders = require("telescope.finders")
	local conf = require("telescope.config").values
	local actions = require("telescope.actions")
	local action_state = require("telescope.actions.state")
	local sorters = require("telescope.sorters")
	local previewers = require("telescope.previewers")
	local make_entry = require("telescope.make_entry")

	local notes = list_note_files()
	local file_entry_maker = make_entry.gen_from_file({ cwd = notes_dir })
	local base_sorter = conf.file_sorter({})

	local function create_entry_for(prompt)
		local path, name = note_path_from_name(prompt, { silent = true })
		if not path then
			return nil
		end
		if vim.fn.filereadable(path) == 1 then
			return nil
		end
		return {
			create = true,
			value = name,
			ordinal = name,
			display = "Create note: " .. name,
			path = path,
		}
	end

	pickers
		.new({}, {
			prompt_title = "Notes",
			finder = finders.new_dynamic({
				fn = function(prompt)
					local results = {}
					for _, rel in ipairs(notes) do
						table.insert(results, rel)
					end
					local create_entry = create_entry_for(prompt)
					if create_entry then
						table.insert(results, create_entry)
					end
					return results
				end,
				entry_maker = function(item)
					if type(item) == "table" and item.create then
						return item
					end
					return file_entry_maker(item)
				end,
			}),
			sorter = sorters.Sorter:new({
				init = function()
					base_sorter:_init()
				end,
				start = function(_, prompt)
					base_sorter:_start(prompt)
				end,
				finish = function(_, prompt)
					base_sorter:_finish(prompt)
				end,
				destroy = function()
					base_sorter:_destroy()
				end,
				scoring_function = function(_, prompt, ordinal, entry)
					if entry and entry.create then
						-- Keep the create row visible, but after real matches.
						return 10000
					end
					return base_sorter.scoring_function(base_sorter, prompt, ordinal)
				end,
				highlighter = function(_, prompt, display)
					if base_sorter.highlighter then
						return base_sorter.highlighter(base_sorter, prompt, display)
					end
				end,
			}),
			previewer = previewers.new_buffer_previewer({
				title = "Note Preview",
				define_preview = function(self, entry)
					if not entry then
						return
					end
					if entry.create or vim.fn.filereadable(entry.path) == 0 then
						vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, {
							"New note",
							"",
							entry.path or entry.value,
							"",
							"Press Enter to create it.",
						})
						return
					end
					conf.buffer_previewer_maker(entry.path, self.state.bufnr, {
						bufname = self.state.bufname,
					})
				end,
			}),
			attach_mappings = function(prompt_bufnr, map)
				local function create_from_prompt()
					local prompt = action_state.get_current_line()
					local path = note_path_from_name(prompt)
					if not path then
						if vim.trim(prompt) == "" then
							vim.notify("Type a note name first", vim.log.levels.WARN)
						end
						return
					end
					actions.close(prompt_bufnr)
					open_note_from_telescope(path)
				end

				actions.select_default:replace(function()
					local entry = action_state.get_selected_entry()
					if not entry then
						create_from_prompt()
						return
					end
					actions.close(prompt_bufnr)
					open_note_from_telescope(entry.path)
				end)

				map("i", "<C-n>", create_from_prompt)
				map("n", "<C-n>", create_from_prompt)
				return true
			end,
		})
		:find()
end

-- Toggle today's daily note (or switch to it if another note is open)
vim.keymap.set("n", "<leader>nt", function()
	local today = notes_dir .. "/daily/" .. os.date("%Y-%m-%d") .. ".md"
	open_note_float(today)
end, { desc = "Toggle today's note" })

-- Create or open a named note in ~/Notes inside the float
vim.keymap.set("n", "<leader>nc", function()
	vim.ui.input({ prompt = "Note name: " }, function(name)
		local path = note_path_from_name(name)
		if not path then
			return
		end
		open_note_float(path)
	end)
end, { desc = "Open/create note in ~/Notes" })

-- Find an existing note, or create one from the Telescope prompt
vim.keymap.set("n", "<leader>nn", find_or_create_note, { desc = "Find/create note in ~/Notes" })

vim.keymap.set("n", "<leader>ng", function()
	require("telescope.builtin").live_grep({
		cwd = notes_dir,
		prompt_title = "Grep Notes",
	})
end, { desc = "Grep inside ~/Notes" })
