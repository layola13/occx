(* Guardian-context preparation caps + sync image budget,
   completeness deepening round 49 (sandbox line).

   Upstream: guardian-context/src/preparation/mod.rs
   prepare_context_with_caps (the private body behind
   prepare_context / prepare_async_context /
   prepare_sync_context_with_facts) and prepare_sync_images,
   plus the prepare_sync_context_with_facts orchestration.
   These were the last two absent-by-name production bodies in
   guardian-context; earlier rounds embodied prepare_sections,
   assistant_fits / answer_fits and the section renderers.

   Semantic 1:1: every decision, error section name, ordering
   and budget arithmetic below mirrors the Rust body.  Host
   effects (transcript budgeting, section composition, image
   retention, token estimation, history measurement) enter as
   injected callbacks/records, exactly where upstream calls
   into CollectedContext / ComposedContext / profile methods.
   No review runs here; platform_verified stays false.

   ococ overlap registered only: ococ has no guardian-context
   preparation equivalent; nothing copied from ococ. *)

let platform_verified = false

(* composition.rs MAX_TEXT_PART_ESTIMATED_TOKENS. *)
let max_text_part_estimated_tokens = 9_000

(* preparation/mod.rs GUARDIAN_MAX_IMAGE_ITEM_TOKENS. *)
let guardian_max_image_item_tokens = 10_000L

(* TruncationPolicy::Tokens(n).byte_budget() = n * 4 saturating
   (APPROX_BYTES_PER_TOKEN). *)
let tokens_byte_budget n =
  if n > max_int / 4 then max_int else n * 4

type context_target = Sync | Async

type budgeting = Fixed | Elastic

(* ContextPresentation, payloads the caps body inspects only
   through the match: sync variants carry host data upstream;
   the body reads nothing from them. *)
type presentation =
  | Sync_full
  | Sync_delta
  | Async_presentation
  | Async_delta

type section_error =
  | Unsupported_delivery of string (* section *)
  | Evidence_limit_exceeded of string
  | Host_error of string

(* One transcript entry as the enclosing-call search sees it:
   only EnclosingToolCall + Text entries can match. *)
type transcript_entry = {
  enclosing_tool : string option;
  text_arguments : string option;
}

type enclosing_call = {
  tool : string;
  arguments : string;
  max_bytes : int;
  fixed_image_budget : fixed_image_budget option;
}

and fixed_image_budget = {
  max_prompt_tokens : int64;
  (* estimate_tokens fn pointer upstream; carried, not called
     by the caps body. *)
  estimate_tokens_id : string;
}

(* A collected section reduced to what prepare_context_with_caps
   branches on: conversation-transcript sections are emptied on
   the borrowed path, a nested planned action receives the
   enclosing-call evidence.  [payload] is host-owned. *)
type 'a section =
  | Conversation_transcript_section
  | Nested_planned_action of {
      payload : 'a;
      enclosing_call : enclosing_call option;
    }
  | Other_section of 'a

type 'a collected_context = { sections : 'a section list }

type 'a composed_context = {
  payload : 'a;
  frame_native_agent_actions : bool;
  enclosing_call : enclosing_call option;
  image_count : int;
}

(* Host operations prepare_context_with_caps calls, in upstream
   order: transcript_entries, prepare_transcript_for_budgeting
   (with prepare_heartbeats folded in by the host),
   retain_new_reviews, async_entries::apply,
   prepare_sections, has_native_agent_action, compose_prepared.
   [transcript_items] is the budgeted transcript item list;
   the placeholder push appends to it. *)
type ('a, 'b) caps_host = {
  transcript_entries : 'a collected_context -> transcript_entry list;
  prepare_transcript_for_budgeting :
    transcript_entry list ->
    entry_number_offset:int ->
    budgeting ->
    elastic:bool ->
    'b list;
  retain_new_reviews : 'a collected_context -> 'a collected_context;
  apply_async_entries : 'a collected_context -> 'a collected_context;
  prepare_sections :
    'a collected_context -> budgeting -> ('a collected_context, section_error) result;
  has_native_agent_action : 'a collected_context -> bool;
  compose_prepared :
    presentation -> 'a collected_context -> 'b list -> ('a composed_context, section_error) result;
  required_placeholder : string -> 'b;
}

type profile = {
  target : context_target;
  tool_tokens : int;
  frame_native_agent_actions_option : bool;
}

(* prepare_context_with_caps.  [owned] is Cow::Owned vs
   Cow::Borrowed; [elastic] is elastic.is_some(). *)
let prepare_context_with_caps host ~owned ~context ~profile
    ~entry_number_offset ~presentation ~budgeting ~elastic =
  let target, placeholder =
    match presentation with
    | Sync_full -> (Sync, Some "<no retained transcript entries>")
    | Sync_delta -> (Sync, Some "<no retained transcript delta entries>")
    | Async_presentation | Async_delta -> (Async, None)
  in
  if profile.target <> target then
    Error (Unsupported_delivery "context_preparation")
  else
    let entries = host.transcript_entries context in
    if entry_number_offset > List.length entries then
      Error (Unsupported_delivery "conversation_transcript")
    else
      (* Enclosing call: sync only, first nested planned action
         section, first enclosing-tool-call text entry whose
         arguments fit the capped byte budget. *)
      let nested_index =
        let rec find i = function
          | [] -> None
          | Nested_planned_action _ :: _ -> Some i
          | _ :: rest -> find (i + 1) rest
        in
        if target = Sync then find 0 context.sections else None
      in
      let enclosing =
        match nested_index with
        | None -> None
        | Some index ->
            let max_bytes =
              tokens_byte_budget
                (min profile.tool_tokens max_text_part_estimated_tokens)
            in
            let rec search = function
              | [] -> None
              | entry :: rest -> (
                  match (entry.enclosing_tool, entry.text_arguments) with
                  | Some tool, Some arguments
                    when String.length arguments <= max_bytes ->
                      Some
                        ( index,
                          { tool;
                            arguments;
                            max_bytes;
                            fixed_image_budget = None } )
                  | _ -> search rest)
            in
            search entries
      in
      let transcript =
        host.prepare_transcript_for_budgeting entries ~entry_number_offset
          budgeting ~elastic
      in
      let transcript =
        if List.length entries = entry_number_offset then
          match placeholder with
          | Some placeholder ->
              transcript @ [ host.required_placeholder placeholder ]
          | None -> transcript
        else transcript
      in
      let context =
        if owned then context
        else
          (* Borrowed: clone sections, emptying every
             conversation-transcript section. *)
          { sections =
              List.map
                (function
                  | Conversation_transcript_section ->
                      Conversation_transcript_section
                  | section -> section)
                context.sections }
      in
      let context =
        match enclosing with
        | None -> context
        | Some (index, evidence) ->
            { sections =
                List.mapi
                  (fun i section ->
                    if i = index then
                      match section with
                      | Nested_planned_action nested ->
                          Nested_planned_action
                            { nested with enclosing_call = Some evidence }
                      | section -> section
                    else section)
                  context.sections }
      in
      let context = host.retain_new_reviews context in
      let context =
        if target = Async && elastic then host.apply_async_entries context
        else context
      in
      match host.prepare_sections context budgeting with
      | Error e -> Error e
      | Ok context ->
          let frame =
            profile.frame_native_agent_actions_option
            && host.has_native_agent_action context
          in
          (match host.compose_prepared presentation context transcript with
           | Error e -> Error e
           | Ok composed ->
               Ok { composed with frame_native_agent_actions = frame })

(* prepare_context: owned/borrowed Cow passthrough, elastic
   None; budgeting is the caller's. *)
let prepare_context host ~owned ~context ~profile ~entry_number_offset
    ~presentation ~budgeting =
  prepare_context_with_caps host ~owned ~context ~profile
    ~entry_number_offset ~presentation ~budgeting ~elastic:false

(* prepare_async_context: borrowed, budgeting from elastic. *)
let prepare_async_context host ~context ~profile ~entry_number_offset
    ~presentation ~elastic =
  prepare_context_with_caps host ~owned:false ~context ~profile
    ~entry_number_offset ~presentation
    ~budgeting:(if elastic then Elastic else Fixed)
    ~elastic

(* ---- prepare_sync_images ---- *)

(* Host image operations: retain_new_images returns how many
   images remain; retain_images keeps by (index, image) --
   upstream closure counts down images_remaining, so only the
   last image in prompt order survives the overflow pass;
   estimate_prompt_tokens clones, frames native actions when
   flagged, then saturating-sums estimate_tokens over messages
   (framing folded into the host callback, flag passed). *)
type 'a image_host = {
  retain_new_images : 'a composed_context -> 'a composed_context * int;
  retain_images :
    'a composed_context -> (int -> bool) -> 'a composed_context;
  estimate_prompt_tokens : 'a composed_context -> int64;
}

let saturating_sub_i64 a b =
  let r = Int64.sub a b in
  if b > 0L && r > a then Int64.min_int
  else if b < 0L && r < a then Int64.max_int
  else r

(* prepare_sync_images.  Elastic: retain new images only.
   Fixed without a context window: every image is dropped and
   no budget is recorded.  Fixed with a window: prompt estimate
   must fit min(10_000, window - history_tokens saturating);
   overflow with >1 image keeps only the last and re-estimates;
   still over budget drops all images.  The enclosing call's
   fixed_image_budget is always overwritten (Some or None). *)
let prepare_sync_images host ~context ~context_window ~history_tokens
    ~budgeting ~estimate_tokens_id =
  match budgeting with
  | Elastic ->
      let context, _remaining = host.retain_new_images context in
      context
  | Fixed ->
      let context, image_budget =
        match context_window with
        | None -> (context, None)
        | Some context_window ->
            let context, images_remaining = host.retain_new_images context in
            let prompt_tokens = host.estimate_prompt_tokens context in
            let max_prompt_tokens =
              min guardian_max_image_item_tokens
                (saturating_sub_i64 context_window history_tokens)
            in
            let context, prompt_tokens =
              if prompt_tokens > max_prompt_tokens && images_remaining > 1
              then
                (* retain_images closure: decrement per image,
                   keep only when the countdown reaches zero --
                   the last image in prompt order. *)
                let remaining = ref images_remaining in
                let context =
                  host.retain_images context (fun _index ->
                      decr remaining;
                      !remaining = 0)
                in
                (context, host.estimate_prompt_tokens context)
              else (context, prompt_tokens)
            in
            if prompt_tokens <= max_prompt_tokens then
              ( context,
                Some { max_prompt_tokens; estimate_tokens_id } )
            else (context, None)
      in
      let context =
        if image_budget = None then
          host.retain_images context (fun _index -> false)
        else context
      in
      (match context.enclosing_call with
       | None -> context
       | Some enclosing ->
           { context with
             enclosing_call =
               Some { enclosing with fixed_image_budget = image_budget } })

(* ---- prepare_sync_context_with_facts ---- *)

type sync_preparation = {
  elastic : bool;
  context_window : int64 option;
  history_tokens : int64;
  supports_images : bool;
  estimate_tokens_id : string;
}

(* Orchestration: sync target gate ("sync_preparation"),
   budgeting from elastic, caps body, then image admission --
   elastic without image support drops all images; otherwise
   prepare_sync_images runs only when some section carries
   images, with the window filtered out when images are
   unsupported (which then drops them in Fixed mode). *)
let prepare_sync_context_with_facts caps_host image_host ~owned ~context
    ~profile ~entry_number_offset ~presentation ~preparation =
  if profile.target <> Sync then
    Error (Unsupported_delivery "sync_preparation")
  else
    let budgeting = if preparation.elastic then Elastic else Fixed in
    match
      prepare_context_with_caps caps_host ~owned ~context ~profile
        ~entry_number_offset ~presentation ~budgeting
        ~elastic:preparation.elastic
    with
    | Error e -> Error e
    | Ok context ->
        if preparation.elastic && not preparation.supports_images then
          Ok (image_host.retain_images context (fun _index -> false))
        else if context.image_count > 0 then
          Ok
            (prepare_sync_images image_host ~context
               ~context_window:
                 (if preparation.supports_images then
                    preparation.context_window
                  else None)
               ~history_tokens:preparation.history_tokens ~budgeting
               ~estimate_tokens_id:preparation.estimate_tokens_id)
        else Ok context

(* Constraint probes over the pure bodies: error sections and
   order, placeholder text, enclosing-call cap boundary,
   image-budget overflow keeping only the last image, and the
   no-window drop.  Hosts here are recording stubs. *)
let probes_pass =
  let order = ref [] in
  let note s = order := s :: !order in
  let caps_host =
    { transcript_entries =
        (fun _ ->
          [ { enclosing_tool = Some "shell";
              text_arguments = Some "ls" } ]);
      prepare_transcript_for_budgeting =
        (fun _ ~entry_number_offset:_ _ ~elastic:_ ->
          note "budget";
          [ "entry" ]);
      retain_new_reviews =
        (fun c ->
          note "reviews";
          c);
      apply_async_entries =
        (fun c ->
          note "async";
          c);
      prepare_sections =
        (fun c _ ->
          note "sections";
          Ok c);
      has_native_agent_action = (fun _ -> true);
      compose_prepared =
        (fun _ c items ->
          note "compose";
          let enclosing =
            List.fold_left
              (fun acc section ->
                match section with
                | Nested_planned_action { enclosing_call; _ } ->
                    enclosing_call
                | _ -> acc)
              None c.sections
          in
          Ok
            { payload = String.concat "," items;
              frame_native_agent_actions = false;
              enclosing_call = enclosing;
              image_count = 0 });
      required_placeholder = (fun s -> "required:" ^ s) }
  in
  let profile =
    { target = Sync; tool_tokens = 10;
      frame_native_agent_actions_option = true }
  in
  let context =
    { sections =
        [ Conversation_transcript_section;
          Nested_planned_action { payload = "a"; enclosing_call = None } ] }
  in
  let mismatch =
    prepare_context_with_caps caps_host ~owned:true ~context
      ~profile:{ profile with target = Async } ~entry_number_offset:0
      ~presentation:Sync_full ~budgeting:Fixed ~elastic:false
    = Error (Unsupported_delivery "context_preparation")
  in
  let offset_over =
    prepare_context_with_caps caps_host ~owned:true ~context ~profile
      ~entry_number_offset:2 ~presentation:Sync_full ~budgeting:Fixed
      ~elastic:false
    = Error (Unsupported_delivery "conversation_transcript")
  in
  let placeholder_and_enclosing =
    match
      prepare_context_with_caps caps_host ~owned:false ~context ~profile
        ~entry_number_offset:1 ~presentation:Sync_delta ~budgeting:Fixed
        ~elastic:false
    with
    | Ok composed ->
        composed.payload
        = "entry,required:<no retained transcript delta entries>"
        && composed.frame_native_agent_actions
        && (match composed.enclosing_call with
            | Some e -> e.tool = "shell" && e.max_bytes = 40
            | None -> false)
    | Error _ -> false
  in
  (* Image budget: prompt over cap with 3 images keeps last only,
     re-estimate fits, budget recorded on the enclosing call. *)
  let estimates = ref [ 20_000L; 500L ] in
  let image_host =
    { retain_new_images = (fun c -> (c, 3));
      retain_images =
        (fun c keep ->
          let kept =
            List.filter keep [ 0; 1; 2 ] |> List.length
          in
          { c with image_count = kept });
      estimate_prompt_tokens =
        (fun _ ->
          match !estimates with
          | [] -> 0L
          | x :: rest ->
              estimates := rest;
              x) }
  in
  let composed =
    { payload = "p";
      frame_native_agent_actions = false;
      enclosing_call =
        Some
          { tool = "t"; arguments = ""; max_bytes = 0;
            fixed_image_budget = None };
      image_count = 3 }
  in
  let overflow_keeps_last =
    let result =
      prepare_sync_images image_host ~context:composed
        ~context_window:(Some 100_000L) ~history_tokens:0L
        ~budgeting:Fixed ~estimate_tokens_id:"est"
    in
    result.image_count = 1
    && (match result.enclosing_call with
        | Some { fixed_image_budget = Some budget; _ } ->
            budget.max_prompt_tokens = 10_000L
        | _ -> false)
  in
  let no_window_drops_all =
    let result =
      prepare_sync_images image_host ~context:composed ~context_window:None
        ~history_tokens:0L ~budgeting:Fixed ~estimate_tokens_id:"est"
    in
    result.image_count = 0
    && (match result.enclosing_call with
        | Some { fixed_image_budget = None; _ } -> true
        | _ -> false)
  in
  mismatch && offset_over && placeholder_and_enclosing
  && overflow_keeps_last && no_window_drops_all
  && not platform_verified
