if vim.g.loaded_dictionary_nvim then return end
vim.g.loaded_dictionary_nvim = true

vim.api.nvim_create_user_command("Dictionary", function(opts)
  require("dictionary").lookup(opts.args ~= "" and opts.args or nil)
end, { nargs = "?", desc = "Look up a word in the dictionary" })
