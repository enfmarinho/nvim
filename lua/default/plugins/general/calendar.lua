return {
  dir = "/home/enfmarinho/Code/Projects/cal",
  name = "cal.nvim",
  lazy = false,
  opts = {
    sync_cmd = { "vdirsyncer", "sync" },
    ignore_calendars = { "DEFAULT_TASK_CALENDAR_NAME" },
    date_format = "%d/%m/%Y",
    todo = {
      show_list = false,
    },
    drawer = { show_calendar = false },
    default_view = "month",
    notify = { crud = false, upcoming = true },
  },
  config = function(_, opts)
    require("cal").setup(opts)
  end,
  keys = {
    { "<leader>cc", function() require("cal").open(nil, "month") end, desc = "Open calendar" },
    { "<leader>cw", function() require("cal").open(nil, "week") end, desc = "Open weekly calendar" },
    { "<leader>ca", function() require("cal").open(nil, "agenda") end, desc = "Open agenda" },

    { "<leader>ct", "<cmd>Cal todo<cr>", desc = "Create todo" },
    { "<leader>cl", "<cmd>Cal todos<cr>", desc = "Open todo list" },

    { "<leader>cs", function() require("cal").search() end, desc = "Open calendar telescope" },

    { "<leader>cA", "<cmd>Cal add<cr>", desc = "Create calendar event" },
    { "<leader>cR", function() require("cal").refresh() end, desc = "Refresh calendar" },
    { "<leader>cS", function() require("cal").sync() end, desc = "Sync calendar" },
  },
}
