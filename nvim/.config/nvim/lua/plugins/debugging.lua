return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      { "mfussenegger/nvim-dap-python" },
      { "leoluz/nvim-dap-go" },
      {
        "rcarriga/nvim-dap-ui",
        dependencies = { "nvim-neotest/nvim-nio" },
      },
      { "theHamsta/nvim-dap-virtual-text" },
    },
    config = function()
      local dap = require("dap")

      -- Nerd Font codicons written as escapes because private-use glyphs render as
      -- blanks or boxes in diffs and fonts without them. Diagnostic* groups make the
      -- colors follow the colorscheme; the default `debugPC` line highlight is
      -- usually undefined, hence Visual for the stopped line.
      local signs = {
        DapBreakpoint = { text = "\u{ea71}", texthl = "DiagnosticError" }, -- circle_filled
        DapBreakpointCondition = { text = "\u{eaa7}", texthl = "DiagnosticWarn" }, -- debug_breakpoint_conditional
        DapLogPoint = { text = "\u{eaab}", texthl = "DiagnosticInfo" }, -- debug_breakpoint_log
        DapBreakpointRejected = { text = "\u{eabd}", texthl = "DiagnosticHint" }, -- circle_slash
        DapStopped = { text = "\u{eb8b}", texthl = "DiagnosticOk", linehl = "Visual" }, -- debug_stackframe
      }
      for name, sign in pairs(signs) do
        vim.fn.sign_define(name, sign)
      end

      -- Python via debugpy (managed by uv)
      require("dap-python").setup("uv")

      -- Go via delve (must be in PATH)
      require("dap-go").setup()

      -- Rust via codelldb
      local codelldb_path = vim.fn.expand("~/.local/share/codelldb/extension/adapter/codelldb")
      dap.adapters.codelldb = {
        type = "executable",
        command = codelldb_path,
      }
      dap.configurations.rust = {
        {
          name = "Launch",
          type = "codelldb",
          request = "launch",
          program = function()
            return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/target/debug/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
      }

      -- DAP UI: auto open/close on debug sessions
      local dapui = require("dapui")
      dapui.setup()
      dap.listeners.before.attach.dapui_config = function() dapui.open() end
      dap.listeners.before.launch.dapui_config = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
      dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

      -- Single-key stepping, only while a session is alive. The arrows have normal-mode
      -- mappings of their own (resizing), so those are saved and put back afterwards
      -- rather than deleted. <CR> is mapped globally, so buffer-local <CR> maps
      -- (dap-ui expand, quickfix, oil) still win in their own buffers.
      local session_keys = {
        { "<Down>", function() dap.step_over() end, "DAP: Step over" },
        { "<Right>", function() dap.step_into() end, "DAP: Step into" },
        { "<Left>", function() dap.step_out() end, "DAP: Step out" },
        { "<Up>", function() dap.continue() end, "DAP: Continue" },
        { "<CR>", function() dap.run_to_cursor() end, "DAP: Run to cursor" },
      }
      -- nil when the session keys are not installed; guards against initialized/terminated
      -- firing more than once (e.g. terminated followed by exited)
      local saved_maps

      local function install_session_keys()
        if saved_maps then
          return
        end
        saved_maps = {}
        for _, key in ipairs(session_keys) do
          local lhs, rhs, desc = unpack(key)
          saved_maps[lhs] = vim.fn.maparg(lhs, "n", false, true)
          vim.keymap.set("n", lhs, rhs, { desc = desc })
        end
      end

      local function restore_session_keys()
        if not saved_maps then
          return
        end
        for lhs, previous in pairs(saved_maps) do
          vim.keymap.del("n", lhs)
          if not vim.tbl_isempty(previous) then
            vim.fn.mapset("n", false, previous)
          end
        end
        saved_maps = nil
      end

      dap.listeners.after.event_initialized.session_keys = install_session_keys
      dap.listeners.before.event_terminated.session_keys = restore_session_keys
      dap.listeners.before.event_exited.session_keys = restore_session_keys
      dap.listeners.before.disconnect.session_keys = restore_session_keys

      -- Inline virtual text showing variable values
      require("nvim-dap-virtual-text").setup({
        virt_text_pos = "inline",
      })
    end,
    keys = {
      -- Session
      { "<Leader>dc", function() require("dap").continue() end, desc = "DAP: Continue" },
      { "<Leader>dn", function() require("dap").step_over() end, desc = "DAP: Step over" },
      { "<Leader>di", function() require("dap").step_into() end, desc = "DAP: Step into" },
      { "<Leader>do", function() require("dap").step_out() end, desc = "DAP: Step out" },
      { "<Leader>dg", function() require("dap").run_to_cursor() end, desc = "DAP: Run to cursor" },
      { "<Leader>dl", function() require("dap").run_last() end, desc = "DAP: Run last" },
      { "<Leader>dq", function() require("dap").terminate() end, desc = "DAP: Terminate" },
      -- Stack navigation
      { "<Leader>dk", function() require("dap").up() end, desc = "DAP: Up in stack" },
      { "<Leader>dj", function() require("dap").down() end, desc = "DAP: Down in stack" },
      -- Breakpoints
      { "<Leader>db", function() require("dap").toggle_breakpoint() end, desc = "DAP: Toggle breakpoint" },
      { "<Leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end, desc = "DAP: Conditional breakpoint" },
      { "<Leader>dp", function() require("dap").set_breakpoint(nil, nil, vim.fn.input("Log message: ")) end, desc = "DAP: Log point" },
      { "<Leader>dC", function() require("dap").clear_breakpoints() end, desc = "DAP: Clear breakpoints" },
      -- Inspection
      { "<Leader>dr", function() require("dap").repl.toggle() end, desc = "DAP: Toggle REPL" },
      { "<Leader>dh", function() require("dap.ui.widgets").hover() end, desc = "DAP: Hover", mode = { "n", "v" } },
      {
        "<Leader>df",
        function()
          local w = require("dap.ui.widgets")
          w.centered_float(w.frames)
        end,
        desc = "DAP: Frames",
      },
      {
        "<Leader>ds",
        function()
          local w = require("dap.ui.widgets")
          w.centered_float(w.scopes)
        end,
        desc = "DAP: Scopes",
      },
      -- DAP UI
      { "<Leader>du", function() require("dapui").toggle() end, desc = "DAP: Toggle UI" },
      { "<Leader>de", function() require("dapui").eval() end, desc = "DAP: Eval", mode = { "n", "v" } },
    },
  },
}
