local leetcode_arg = "leetcode.nvim"

return {
	"kawre/leetcode.nvim",
	build = ":TSUpdate html",
	lazy = leetcode_arg ~= vim.fn.argv()[1],
	enabled = true,
	dependencies = {
		"nvim-telescope/telescope.nvim",
		"nvim-lua/plenary.nvim",
		"MunifTanjim/nui.nvim",
		"nvim-treesitter/nvim-treesitter",
		"rcarriga/nvim-notify",
		"nvim-tree/nvim-web-devicons",
	},
	init = function()
		vim.keymap.set("n", "<leader>lbm", "<cmd> Leet <cr>", { desc = "Open leet menu" })
		vim.keymap.set("n", "<leader>lbs", "<cmd> Leet submit <cr>", { desc = "Submit problem" })
		vim.keymap.set("n", "<leader>lbr", "<cmd> Leet run <cr>", { desc = "Run problem" })
		vim.keymap.set("n", "<leader>lbi", "<cmd> Leet info <cr>", { desc = "Problem information" })
		vim.keymap.set("n", "<leader>lbl", "<cmd> Leet list <cr>", { desc = "Open problem list" })
		vim.keymap.set("n", "<leader>lbd", "<cmd> Leet daily <cr>", { desc = "Open daily problem" })
		vim.keymap.set("n", "<leader>lbt", "<cmd> Leet tabs <cr>", { desc = "Open tabs menu" })
		vim.keymap.set("n", "<leader>lbc", "<cmd> Leet console <cr>", { desc = "Open console" })
		vim.keymap.set("n", "<leader>lbd", "<cmd> Leet desc <cr>", { desc = "Open problem description" })
		vim.keymap.set("n", "<leader>lbo", "<cmd> Leet open <cr>", { desc = "Open problem on browser" })
		vim.keymap.set("n", "<leader>lbR", "<cmd> Leet random <cr>", { desc = "Open a random problem" })
	end,
	opts = {
		arg = leetcode_arg,
		lang = "cpp",
		storage_home = vim.fn.stdpath("data") .. "/leetcode/",
		logging = true,
		injector = {
			["cpp"] = {
				before = { "#include <vector>", "#include <string>", "using namespace std;" },
				after = { "int main() {", "Solution s;", "}" },
			},
		},
		cache = {
			update_interval = 60 * 60 * 24 * 7,
		},
		console = {
			open_on_runcode = true,
			dir = "row",
			size = {
				width = "90%",
				height = "75%",
			},
			result = {
				size = "60%",
			},
			testcase = {
				virt_text = true,
				size = "40%",
			},
		},
		description = {
			position = "left",
			width = "40%",
			show_stats = true,
		},
		hooks = {
			LeetEnter = {},
			LeetQuestionNew = {},
		},
		keys = {
			toggle = { "q", "<Esc>" },
			confirm = { "<CR>" },
			reset_testcases = "r",
			use_testcase = "U",
			focus_testcases = "H",
			focus_result = "L",
		},
		image_support = false, -- setting this to `true` will disable question description wrap
	},
	config = function(_, opts)
		require("leetcode").setup(opts)

		-- Cookie storage paths exist only after LeetCode starts, and requiring
		-- the cookie module earlier throws. Install the patches at that point.
		local function install_leetcode_patches()
			-- Firefox "Copy Request Headers" pastes a JSON blob. The cookie prompt
			-- used to send that whole blob, so LeetCode answered isSignedIn=false.
			local function cookie_from_header_list(list)
				if type(list) ~= "table" then
					return
				end
				for _, header in ipairs(list) do
					if type(header) == "table" then
						local name = header.name or header.key
						if type(name) == "string" and name:lower() == "cookie" and type(header.value) == "string" then
							return header.value
						end
					end
				end
			end

			local function extract_cookie(str)
				if type(str) ~= "string" then
					return str
				end

				str = str:gsub("\r", "")
				str = str:match("^%s*(.-)%s*$") or str

				if str:sub(1, 1) == "{" then
					local ok, obj = pcall(vim.json.decode, str)
					if ok and type(obj) == "table" then
						local headers = type(obj.headers) == "table" and obj.headers or nil
						local from_json = cookie_from_header_list(obj.requestHeaders and obj.requestHeaders.headers)
							or cookie_from_header_list(headers)
						if not from_json and headers then
							from_json = headers.Cookie or headers.cookie
						end
						from_json = from_json or obj.Cookie or obj.cookie
						if type(from_json) == "string" and from_json ~= "" then
							return from_json:match("^%s*(.-)%s*$")
						end
					end
				end

				local header_line = str:match("[Cc]ookie:%s*([^\n]+)")
				if header_line and header_line:find("LEETCODE_SESSION=", 1, true) then
					return header_line:match("^%s*(.-)%s*$")
				end

				if str:find("\n", 1, true) and str:find("LEETCODE_SESSION=", 1, true) then
					local best
					for line in str:gmatch("[^\n]+") do
						if line:find("LEETCODE_SESSION=", 1, true) and (not best or #line > #best) then
							best = line
						end
					end
					if best then
						best = best:gsub("^%s*[Cc]ookie:%s*", "")
						return best:match("^%s*(.-)%s*$")
					end
				end

				return str
			end

			local Cookie = require("leetcode.cache.cookie")
			local parse = Cookie.parse
			function Cookie.parse(str)
				return parse(extract_cookie(str))
			end

			local set = Cookie.set
			function Cookie.set(str)
				return set(extract_cookie(str))
			end

			-- Cloudflare blocks curl's HTTP/2 fingerprint on run/submit and the
			-- plugin reports that as an expired cookie.
			local api = require("leetcode.api.utils")
			local curl = api.curl
			function api.curl(method, params)
				params = params or {}
				params.http_version = params.http_version or "HTTP/1.1"
				return curl(method, params)
			end
		end

		local cfg = require("leetcode.config")
		local setup = cfg.setup
		local patched = false
		function cfg.setup(...)
			local result = setup(...)
			if not patched then
				patched = true
				install_leetcode_patches()
			end
			return result
		end
	end,
}
