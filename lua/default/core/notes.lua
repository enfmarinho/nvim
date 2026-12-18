local notes_dir = vim.fn.expand("~/Notes")
local note_win = nil

local function open_note_float(path)
	if note_win and vim.api.nvim_win_is_valid(note_win) then
		vim.api.nvim_win_call(note_win, function()
			vim.cmd("silent! update")
		end)
		vim.api.nvim_win_close(note_win, true)
		note_win = nil
		return
	end

	vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")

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
		title = " " .. vim.fn.fnamemodify(path, ":t") .. " ",
		title_pos = "center",
	})

	-- Running :edit inside the float triggers full BufRead/FileType/LspAttach
	vim.cmd.edit(vim.fn.fnameescape(path))
	vim.wo[note_win].wrap = true
	vim.wo[note_win].linebreak = true
end

-- Toggle today's daily note (press again to save and close)
vim.keymap.set("n", "<leader>nt", function()
	local today = notes_dir .. "/daily/" .. os.date("%Y-%m-%d") .. ".md"
	open_note_float(today)
end, { desc = "Toggle today's note" })

-- Create or open a named note in ~/Notes inside the float
vim.keymap.set("n", "<leader>nn", function()
	vim.ui.input({ prompt = "Note name: " }, function(name)
		if not name or name == "" then
			return
		end
		if not name:match("%.md$") then
			name = name .. ".md"
		end
		open_note_float(notes_dir .. "/" .. name)
	end)
end, { desc = "Open/create note in ~/Notes" })

-- Search notes without changing your project's :pwd
vim.keymap.set("n", "<leader>nf", function()
	require("telescope.builtin").find_files({
		cwd = notes_dir,
		prompt_title = "Notes",
	})
end, { desc = "Find note in ~/Notes" })

vim.keymap.set("n", "<leader>ng", function()
	require("telescope.builtin").live_grep({
		cwd = notes_dir,
		prompt_title = "Grep Notes",
	})
end, { desc = "Grep inside ~/notes" })
