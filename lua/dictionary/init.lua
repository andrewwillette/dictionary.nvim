local M = {}

local function parse_response(body)
  local ok, data = pcall(vim.json.decode, body)
  if not ok or type(data) ~= "table" then
    return nil, "Failed to parse response"
  end
  if data.title == "No Definitions Found" then
    return nil, "No definitions found"
  end
  return data, nil
end

local function format_content(data)
  local lines = {}
  local entry = data[1]
  if not entry then return lines end

  table.insert(lines, "  " .. entry.word)
  table.insert(lines, "")

  for _, meaning in ipairs(entry.meanings or {}) do
    table.insert(lines, "  [" .. (meaning.partOfSpeech or "unknown") .. "]")
    for i, def in ipairs(meaning.definitions or {}) do
      local wrapped = vim.split(
        vim.fn.wordwrap and def.definition or def.definition, "\n", { plain = true }
      )
      table.insert(lines, "  " .. i .. ". " .. (wrapped[1] or ""))
      for j = 2, #wrapped do
        table.insert(lines, "     " .. wrapped[j])
      end
      if def.example then
        table.insert(lines, '     ex: "' .. def.example .. '"')
      end
    end
    table.insert(lines, "")
  end

  return lines
end

local function open_popup(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false

  local max_width = 0
  for _, line in ipairs(lines) do
    max_width = math.max(max_width, #line)
  end
  local width = math.min(math.max(max_width, 40), 80)
  local height = math.min(#lines, 30)

  local ui = vim.api.nvim_list_uis()[1]
  local col = math.floor((ui.width - width) / 2)
  local row = math.floor((ui.height - height) / 2)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = col,
    row = row,
    style = "minimal",
    border = "rounded",
    title = " dictionary.nvim ",
    title_pos = "center",
  })

  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = buf, silent = true })

  return win
end

function M.lookup(word)
  word = word or vim.fn.expand("<cword>")
  if word == "" then
    vim.notify("dictionary.nvim: no word under cursor", vim.log.levels.WARN)
    return
  end

  local url = "https://api.dictionaryapi.dev/api/v2/entries/en/" .. word

  vim.system({ "curl", "-s", url }, { text = true }, function(result)
    vim.schedule(function()
      if result.code ~= 0 then
        vim.notify("dictionary.nvim: request failed", vim.log.levels.ERROR)
        return
      end

      local data, err = parse_response(result.stdout)
      if err then
        vim.notify("dictionary.nvim: " .. err, vim.log.levels.WARN)
        return
      end

      local lines = format_content(data)
      if #lines == 0 then
        vim.notify("dictionary.nvim: no content to display", vim.log.levels.WARN)
        return
      end

      open_popup(lines)
    end)
  end)
end

return M
