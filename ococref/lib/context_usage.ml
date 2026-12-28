(* util/session.ts contextUsage + client solid/usage.ts
   lastAssistantWithUsage, with the 2.6.4 cache fields the sidebar /
   footer still render here:

   - The usage source is the last assistant message carrying tokens
     strictly after the last completed compaction and strictly before
     the revert boundary message; a boundary id that is not in the
     history yields no usage at all.
   - tokens = input + output + reasoning + cache.read + cache.write;
     tokens <= 0 hides the usage.
   - hasCacheSupport: the last (or any) assistant message reports
     cache read/write, OR the last assistant's model prices cache in
     any cost tier ([cache_support] maps "provider/model" to that
     tier check, built from the catalog).
   - coldStart = support && promptTokens > 0 && cache.read <= 0,
     where promptTokens = input + cache.read + cache.write (each
     clamped at 0, as cacheHitPercent does). The cache percent is
     shown only with support and not on a cold start. *)

type t = {
  tokens : int; (* grouped display: the raw total rounded *)
  raw_tokens : float; (* sidebar_context.rs Usage.tokens *)
  model : Message.model_ref;
  cached_percent : string option;
  cold_start : bool;
  has_cache_support : bool;
}

let last_assistant_with_usage ?boundary messages =
  (* sidebar_context.rs usage(): an empty boundary is no boundary *)
  let boundary = match boundary with Some "" -> None | other -> other in
  let boundary_index =
    match boundary with
    | None -> None
    | Some id ->
        let rec go index = function
          | [] -> None
          | message :: rest ->
              if Message.id message = id then Some index
              else go (index + 1) rest
        in
        go 0 messages
  in
  match (boundary, boundary_index) with
  | Some _, None -> None
  | _ ->
      let end_index =
        match boundary_index with
        | Some index -> index
        | None -> List.length messages
      in
      let compaction_index =
        List.fold_left
          (fun acc (index, message) ->
            match message with
            | Message.Compaction
                { status = Message.Compaction_completed _; _ }
              when index < end_index ->
                index
            | _ -> acc)
          (-1)
          (List.mapi (fun index message -> (index, message)) messages)
      in
      List.fold_left
        (fun acc (index, message) ->
          match message with
          | Message.Assistant { tokens = Some tokens; model; _ }
            when index > compaction_index && index < end_index ->
              Some (tokens, model)
          | _ -> acc)
        None
        (List.mapi (fun index message -> (index, message)) messages)

let model_key (model : Message.model_ref) = model.providerID ^ "/" ^ model.id

(* sidebar_context.rs usage(): percent is the rounded ratio only
   when the model's context limit is positive and the ratio is
   finite (a raw total near f64::MAX over a tiny limit overflows
   to infinity and yields no percent, never a wrapped negative);
   a finite ratio past the int range saturates like Rust's
   [as i64] cast, to the widest int this type holds *)
let percent_of ~raw_tokens ~limit =
  if limit <= 0 then None
  else
    let ratio = raw_tokens /. float_of_int limit *. 100. in
    if not (Float.is_finite ratio) then None
    else if ratio >= float_of_int max_int then Some max_int
    else if ratio <= float_of_int min_int then Some min_int
    else Some (int_of_float (Float.round ratio))

(* Model cost-tier cache support: any tier prices cache read or
   write. [costs] is Models_catalog.model_info.cost. *)
let cost_tiers_price_cache (costs : Models_catalog.cost list) =
  List.exists
    (fun (cost : Models_catalog.cost) ->
      cost.cache_read > 0. || cost.cache_write > 0.)
    costs

let of_messages ?boundary ?(cache_support = []) messages =
  match last_assistant_with_usage ?boundary messages with
  | None -> None
  | Some (tokens, model) ->
      let total =
        tokens.Message.input +. tokens.output +. tokens.reasoning
        +. tokens.cache_read +. tokens.cache_write
      in
      (* sidebar_context.rs usage(): a non-finite or non-positive
         raw total hides the usage; the shown count is
         grouped(total) = round(total), not a truncation, and the
         percent ratio uses the raw total *)
      if (not (Float.is_finite total)) || total <= 0. then None
      else
        let any_cache =
          List.exists
            (function
              | Message.Assistant { tokens = Some usage; _ } ->
                  usage.cache_read > 0. || usage.cache_write > 0.
              | _ -> false)
            messages
        in
        let has_cache_support =
          any_cache
          || List.assoc_opt (model_key model) cache_support = Some true
        in
        let cached_percent =
          if not has_cache_support then None
          else
            Tui_util.cache_hit_percent ~input:tokens.input
              ~cache_read:tokens.cache_read
              ~cache_write:tokens.cache_write
        in
        (* sidebar_context.rs usage(): cold_start needs the cache
           percent itself present -- a prompt sum overflowing to
           infinity (input and cache.write near f64::MAX, the raw
           total kept finite by a negative output) has no percent
           and is not a cold start, however positive the clamped
           prompt sum reads *)
        let cold_start =
          has_cache_support && cached_percent <> None
          && tokens.cache_read <= 0.
        in
        Some
          {
            tokens =
              (if total >= float_of_int max_int then max_int
               else int_of_float (Float.round total));
            raw_tokens = total;
            model;
            cached_percent;
            cold_start;
            has_cache_support;
          }
