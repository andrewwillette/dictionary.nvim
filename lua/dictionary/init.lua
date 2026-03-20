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

local POPUP_WIDTH = 70

local function wrap_text(text, indent, max_width)
  local result = {}
  local limit = max_width - #indent
  while #text > limit do
    local break_at = limit
    -- walk back to find a space
    while break_at > 1 and text:sub(break_at, break_at) ~= " " do
      break_at = break_at - 1
    end
    if break_at == 1 then break_at = limit end -- no space found, hard break
    table.insert(result, indent .. text:sub(1, break_at):gsub("%s+$", ""))
    text = text:sub(break_at + 1)
  end
  if #text > 0 then
    table.insert(result, indent .. text)
  end
  return result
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
      local prefix = "  " .. i .. ". "
      local continuation = string.rep(" ", #prefix)
      local first_line = prefix .. (def.definition or "")
      if #first_line <= POPUP_WIDTH then
        table.insert(lines, first_line)
      else
        local wrapped = wrap_text(def.definition or "", continuation, POPUP_WIDTH)
        table.insert(lines, prefix .. table.remove(wrapped, 1):gsub("^%s+", ""))
        for _, l in ipairs(wrapped) do
          table.insert(lines, l)
        end
      end
      if def.example then
        local ex_prefix = "     ex: \""
        local ex_text = ex_prefix .. def.example .. "\""
        if #ex_text <= POPUP_WIDTH then
          table.insert(lines, ex_text)
        else
          local wrapped = wrap_text(def.example .. "\"", string.rep(" ", #ex_prefix), POPUP_WIDTH)
          table.insert(lines, ex_prefix .. table.remove(wrapped, 1):gsub("^%s+", ""))
          for _, l in ipairs(wrapped) do
            table.insert(lines, l)
          end
        end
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

  local width = POPUP_WIDTH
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
