return { {
    "nvim-telescope/telescope.nvim",
    dependencies = { 'nvim-lua/plenary.nvim' },
    keys = { {
        "<leader>fd",
        function()
            require("telescope.builtin").find_files()
        end,
        desc = "Find files"
    }, {
        "<leader>fi",
        function()
            require("telescope.builtin").find_files({ no_ignore = true, hidden = true })
        end,
        desc = "Find files (including ignored)"
    }, {
        "<leader>rg",
        function()
            require("telescope.builtin").live_grep()
        end,
        desc = "Live grep"
    } },
    -- change some options
    opts = {
        defaults = {
            layout_strategy = "horizontal",
            layout_config = {
                prompt_position = "top"
            },
            sorting_strategy = "ascending",
            winblend = 0,
            mappings = {
                -- NOTE: if these don't work you need the following in
                -- the "actions" array of your windows terminal config
                -- {
                --     "id": "User.copy.644BA8F2",
                --     "keys": "ctrl+c"
                -- },
                -- {
                --     "id": "User.splitPane.A6751878",
                --     "keys": "alt+shift+d"
                -- }

                n = {
                    ["<leader>sv"] = "file_vsplit",
                    ["<leader>sh"] = "file_split"
                }
            }
        }
    }
}, {
    "nvim-telescope/telescope-ui-select.nvim",
    config = function()
        require("telescope").setup {
            extensions = {
                ["ui-select"] = {
                    require("telescope.themes").get_dropdown {},
                    specific_opts = {
                        -- config/worktree.lua picker: color the current worktree
                        worktree = {
                            make_display = function()
                                return function(e)
                                    local wt = e.value.text
                                    return wt.label, wt.current and { { { 0, #wt.label }, "WorktreeCurrent" } } or nil
                                end
                            end,
                        },
                    },
                }
            }
        }
        require("telescope").load_extension("ui-select")
    end
} }
