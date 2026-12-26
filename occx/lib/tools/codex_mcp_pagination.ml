(* codex-mcp/src/pagination.rs semantic 1:1 (unit-test
   round 12, tools line).  Before this round the collector
   existed only as verbatim text in body registries: no
   production body enforced the page/item/cursor/timeout
   bounds, so a hostile or buggy MCP server could page
   without limit (fail-open).  The fetch future and the
   tokio clock enter through seams (mock IO): [fetch]
   receives exactly the cursor upstream sends (None first,
   then Some cursor, empty string included) and returns
   the page items plus next cursor or the page error
   verbatim; [now] is the monotonic clock the overall
   timeout is measured against, so one deadline covers
   every page exactly as tokio::time::timeout wrapping
   the whole collect future. *)

let max_mcp_catalog_pages = 100
let max_mcp_catalog_items = 2_048
let max_codex_apps_tool_catalog_items = 8_192
let max_mcp_pagination_cursor_bytes = 64 * 1024
let default_mcp_pagination_timeout_secs = 30.0

(* Rust Duration Debug shape for the timeout wording:
   whole seconds print as [30s], sub-second values in the
   largest exact unit, fractional seconds trimmed. *)
let format_duration_debug secs =
  if secs >= 1.0 then
    if Float.is_integer secs then Printf.sprintf "%ds" (int_of_float secs)
    else
      let text = Printf.sprintf "%.9f" secs in
      let rec trim i =
        if i > 0 && text.[i - 1] = '0' then trim (i - 1) else i
      in
      let stop = trim (String.length text) in
      let stop =
        if stop > 0 && text.[stop - 1] = '.' then stop - 1 else stop
      in
      String.sub text 0 stop ^ "s"
  else if secs >= 0.001 then
    let ms = secs *. 1000.0 in
    if Float.is_integer ms then Printf.sprintf "%dms" (int_of_float ms)
    else Printf.sprintf "%gms" ms
  else if secs >= 0.000_001 then
    let us = secs *. 1_000_000.0 in
    if Float.is_integer us then
      Printf.sprintf "%d\xc2\xb5s" (int_of_float us)
    else Printf.sprintf "%g\xc2\xb5s" us
  else
    let ns = secs *. 1_000_000_000.0 in
    Printf.sprintf "%dns" (int_of_float (Float.round ns))

let collect_paginated_with_limit ~method_name ~overall_timeout_secs
    ~max_items ~now fetch =
  let timeout =
    match overall_timeout_secs with
    | Some secs -> secs
    | None -> default_mcp_pagination_timeout_secs
  in
  let start = now () in
  let timed_out () = now () -. start >= timeout in
  let timeout_error =
    Printf.sprintf "%s pagination timed out after %s" method_name
      (format_duration_debug timeout)
  in
  let rec loop collected collected_len cursor seen_cursors page_count =
    if page_count = max_mcp_catalog_pages then
      Error
        (Printf.sprintf
           "%s exceeded the pagination limit of %d pages" method_name
           max_mcp_catalog_pages)
    else
      (* The deadline fires while a page is in flight: a
         fetch that only completes after it never delivers
         its items or its error upstream. *)
      let page = fetch cursor in
      if timed_out () then Error timeout_error
      else
        match page with
        | Error message -> Error message
        | Ok (items, next_cursor) ->
            let item_count = List.length items in
            if item_count > max 0 (max_items - collected_len) then
              Error
                (Printf.sprintf
                   "%s exceeded the catalog limit of %d items"
                   method_name max_items)
            else
              let collected = collected @ items in
              let collected_len = collected_len + item_count in
              (match next_cursor with
              | None -> Ok collected
              | Some next ->
                  if String.length next > max_mcp_pagination_cursor_bytes
                  then
                    Error
                      (Printf.sprintf
                         "%s returned a pagination cursor exceeding \
                          %d bytes"
                         method_name max_mcp_pagination_cursor_bytes)
                  else if List.mem next seen_cursors then
                    Error
                      (Printf.sprintf
                         "%s returned a repeated pagination cursor"
                         method_name)
                  else
                    loop collected collected_len (Some next)
                      (next :: seen_cursors) (page_count + 1))
  in
  loop [] 0 None [] 0

let collect_paginated ~method_name ~overall_timeout_secs ~now fetch =
  collect_paginated_with_limit ~method_name ~overall_timeout_secs
    ~max_items:max_mcp_catalog_items ~now fetch
