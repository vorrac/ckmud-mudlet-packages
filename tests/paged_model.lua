-- For the tests: the game with `pager on`. Wraps a model's respond(command): the lists named come in two
-- pages with only the heading on the first, and until the second is out every other command is refused
-- (the lines are the game's, from Vorricer's log of 20 December 2026).
-- inbox: the model's queue of lines. Returns the new respond and a table that counts refused commands.
return function(respond, inbox, lists)
  local PROMPT = "[ Return to continue, (q)uit, (r)efresh, (b)ack, or page number (1/2) ]"
  local held
  local seen = { refused = 0, paged = 0 }
  local function say(l) inbox[#inbox + 1] = l end
  return function(c)
    if held then
      if c == "2" or c == "" then for _, l in ipairs(held) do say(l) end; held = nil
      elseif c == "q" then held = nil
      else
        seen.refused = seen.refused + 1
        say("Valid commands while paging are RETURN, Q, R, B, or a numeric value."); say(PROMPT)
      end
      return
    end
    local before = #inbox
    respond(c)
    if lists[c] then
      local rest = {}
      while #inbox > before + 1 do table.insert(rest, 1, table.remove(inbox)) end
      seen.paged = seen.paged + 1
      say(PROMPT); say("[OOC: Tester] hello"); say(PROMPT)   -- printed again after chat
      held = rest
    end
  end, seen
end
