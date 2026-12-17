return {
    'rmagatti/auto-session',
    lazy = false,

    -- "nvim" opens the last session; "nvim ." or "nvim <file_or_dir>" opens session-less
    ---@module "auto-session"
    ---@type AutoSession.Config
    opts = {
        auto_create = false,
        auto_save = true,
        auto_restore_last_session = true,   -- restore last session if no session for cwd exists
        auto_delete_empty_sessions = false, -- don't delete sessions just because no named buffers are open
        legacy_cmds = false,                -- removes duplicate "Autosession" (lowercase s) command
        cwd_change_handling = true,         -- save/restore sessions on :cd, keeps rust-toolchain.toml etc. correct
        -- session saved in a since-deleted worktree: config.worktree moves back to
        -- the main checkout, so don't let the failed tcd disable auto-save
        restore_error_handler = function(err)
            return err:find('Vim(tcd):E344', 1, true) ~= nil
                or require('auto-session').default_restore_error_handler(err)
        end,
        session_lens = {
            --     picker_opts = {
            --         initial_mode = "normal",
            --     },
        },
        post_cwd_changed_cmds = {
            function()
                require("lualine").refresh()
            end,
        },
        post_restore_cmds = {
            function()
                -- Re-init harpoon after session restore so it reads from
                -- the data file matching the restored cwd.
                local ok, harpoon = pcall(require, "harpoon")
                if not ok then return end -- harpoon disabled
                harpoon:setup()
                harpoon.lists = {}
            end,
        },
    },
    keys = { -- "s" for "session"
        {
            "<leader>ss",
            "<cmd>AutoSession search<cr>",
            desc = "Search sessions"
        } }
}
