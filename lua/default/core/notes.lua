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

-- Toggle today's daily note (or switch to it if another note is open)
vim.keymap.set("n", "<leader>nt", function()
	local today = notes_dir .. "/daily/" .. os.date("%Y-%m-%d") .. ".md"
	open_note_float(today)
end, { desc = "Toggle today's note" })

-- Create or open a named note in ~/Notes inside the float
vim.keymap.set("n", "<leader>nn", function()
	vim.ui.input({ prompt = "Note name: " }, function(name)
		if not name then
			return
		end
		name = vim.trim(name)
		if name == "" then
			return
		end
		if not name:lower():match("%.md$") then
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
end, { desc = "Grep inside ~/Notes" })
