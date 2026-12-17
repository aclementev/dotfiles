-- Rex draws its own cursor trail shader, which also animates when nvim briefly moves
-- the cursor to redraw the statusline (even inside synchronized updates)
local in_rex = vim.env.TERM_PROGRAM == "rex"

return {
  -- Pretty Icons, used by plugins
  { "nvim-mini/mini.icons", version = "*" },
  { "nvim-tree/nvim-web-devicons", opts = {} },
  -- Vertical markers for indentation level
  {
    "nvim-mini/mini.indentscope",
    version = "*",
    opts = {
      symbol = "│",
    },
  },
  -- Cursor "smear" animation (neovide style)
  {
    "sphamba/smear-cursor.nvim",
    cond = not in_rex,
    opts = {
      cursor_color = "none",
      vertical_bar_cursor_insert_mode = true,
      legacy_computing_symbols_support = true,
    },
  },
  -- statusline
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      -- dap-ui sidebars are too narrow for the default sections, which squeeze out the
      -- window name; the extension gives them a name-only statusline
      extensions = { "nvim-dap-ui" },
      -- "location" (line:col) changes on every keystroke, so drop it where it triggers the trail
      sections = in_rex and { lualine_z = {} } or nil,
    },
  },
  -- bufferline
  {
    "akinsho/bufferline.nvim",
    version = "*",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        diagnostics = "nvim_lsp",
        diagnostics_update_in_insert = false,
        show_close_icon = false,
        show_buffer_close_icons = false,
        separator_style = "padded_slant",
        hover = {
          enabled = true,
          delay = 200,
          reveal = { "close" },
        },
      },
    },
  },
}
