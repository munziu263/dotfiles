-- debug.lua
return {
  'mfussenegger/nvim-dap',
  dependencies = {
    -- Creates a beautiful debugger UI
    'igorlfs/nvim-dap-view',
    -- Installs the debug adapters for you
    'williamboman/mason.nvim',
    'jay-babu/mason-nvim-dap.nvim',
    -- Add your own debuggers here
    'mfussenegger/nvim-dap-python',
  },
  keys = function(_, keys)
    local dap = require 'dap'
    local dap_view = require 'dap-view'
    return {
      -- Basic debugging keymaps, feel free to change to your liking!
      { '<F5>', dap.continue, desc = 'Debug: Start/Continue' },
      { '<F1>', dap.step_into, desc = 'Debug: Step Into' },
      { '<F2>', dap.step_over, desc = 'Debug: Step Over' },
      { '<F3>', dap.step_out, desc = 'Debug: Step Out' },
      { '<leader>b', dap.toggle_breakpoint, desc = 'Debug: Toggle Breakpoint' },
      {
        '<leader>B',
        function()
          dap.set_breakpoint(vim.fn.input 'Breakpoint condition: ')
        end,
        desc = 'Debug: Set Breakpoint',
      },
      -- Toggle to see last session result. Without this, you can't see session output in case of unhandled exception.
      { '<F7>', dap_view.toggle, desc = 'Debug: See last session result.' },
      unpack(keys),
    }
  end,
  config = function()
    local dap = require 'dap'
    local dap_view = require 'dap-view'
    require('mason-nvim-dap').setup {
      automatic_installation = true,
      -- provide additional configuration to the handlers
      handlers = {},

      ensure_installed = {
        'debugpy',
        'codelldb', -- C, C++ and Zig
      },
    }
    -- Dap View setup
    dap_view.setup {}
    -- Change breakpoint icons
    vim.api.nvim_set_hl(0, 'DapBreak', { fg = '#e51400' })
    vim.api.nvim_set_hl(0, 'DapStop', { fg = '#ffcc00' })
    local breakpoint_icons = vim.g.have_nerd_font
        and { Breakpoint = '', BreakpointCondition = '', BreakpointRejected = '', LogPoint = '', Stopped = '' }
      or { Breakpoint = '●', BreakpointCondition = '⊜', BreakpointRejected = '⊘', LogPoint = '◆', Stopped = '⭔' }
    for type, icon in pairs(breakpoint_icons) do
      local tp = 'Dap' .. type
      local hl = (type == 'Stopped') and 'DapStop' or 'DapBreak'
      vim.fn.sign_define(tp, { text = icon, texthl = hl, numhl = hl })
    end

    dap.listeners.after.event_initialized['dap_view_config'] = dap_view.open
    dap.listeners.before.event_terminated['dap_view_config'] = dap_view.close
    dap.listeners.before.event_exited['dap_view_config'] = dap_view.close

    -- Install python specific config
    require('dap-python').setup()
    
    -- Add custom Python configurations
    table.insert(dap.configurations.python, {
      name = 'Launch Python Module',
      type = 'python',
      request = 'launch',
      module = function()
        return vim.fn.input('Module name: ')
      end,
      args = function()
        local args_str = vim.fn.input('Arguments: ')
        return vim.split(args_str, ' ', { trimempty = true })
      end,
      cwd = '${workspaceFolder}',
      console = 'integratedTerminal',
    })
    
    table.insert(dap.configurations.python, {
      name = 'Attach to Remote',
      type = 'python',
      request = 'attach',
      host = function()
        return vim.fn.input('Host: ', 'localhost')
      end,
      port = function()
        return tonumber(vim.fn.input('Port: ', '5678'))
      end,
      pathMappings = {
        {
          localRoot = '${workspaceFolder}',
          remoteRoot = '.',
        },
      },
    })
  end,
}
