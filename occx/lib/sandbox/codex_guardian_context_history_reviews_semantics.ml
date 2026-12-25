(* Completeness deepening round 40 (sandbox): guardian-context
   history / reviews / developer / transcript-record / transcript
   collection cluster (2026-12-25).

   Census at afe4d7f8 vs upstream 52baeae: remaining plan-only 0
   (round 4, re-verified; platform arms stay labelled unverified,
   never fake-green).  Round 39 left a sweep of the sandbox-adjacent
   crates for shallow-only bodies; a non-test function-name sweep
   (separate *_tests.rs and inline #[cfg(test)] excluded) found
   guardian-context absent-by-name bodies concentrated in
   history.rs (7), reviews.rs (5), developer.rs (4),
   enforcement.rs (4), retained_instructions.rs (3), transcript.rs
   (2) and transcript_record.rs (2), with network-proxy (5),
   linux-sandbox (9), sandboxing (5) and execpolicy-rules (6)
   smaller.  This module deepens the five files whose bodies form
   one evidence pipeline -- bounded history storage, prior-review
   fragments on the shared developer envelope, cached transcript
   records, and transcript collection -- 57 bodies semantic 1:1
   under upstream names, factored stages counted where upstream
   inlines them in one large body (round 32..39 precedent):
   history.rs 17 (Debug, Default, new, record factored {compaction
   exclusion, audio-projection arm, reasoning-ciphertext arm,
   oversized user-image text fallback, same-kind eviction},
   reset, truncate_before, checkpoint, reviewable_items,
   invalidate_projection, generation, SectionHistory items,
   audio_projection, BoundedSize copy_field / measure_envelope /
   copy_fitting_parts / write / flush), developer.rs 6 (new,
   entry_tokens, retain_suffix, wire_bytes, content, into_message),
   reviews.rs 12 (Debug, fits_body, fits_entry, retain,
   for_budgeting, try_from_fragments, into_annotated_message,
   into_developer_message, retain_new_reviews, scope, contribute,
   render_review_evidence), transcript_record.rs 15 (new, text,
   format, is_quoted_line, rendered, replace_text, sync_suffix,
   sync_bytes, frame_for_sync, into_content_item, refresh, Display,
   write_quoted_line, FormatWriter write / flush),
   transcript.rs 6 (is_inherited_manual_approval, options Default,
   section scope / contribute, collect_transcript,
   collect_transcript_for_review) and audio_transcripts.rs 1
   (collect_audio_transcript, the collector transcript.rs calls).
   Production deviation fixed in the shallow module this round:
   Codex_guardian_transcript.render_record split retained-order
   text with String.split_on_char, so empty text rendered one
   blank line where Rust str::lines yields none, and a trailing
   carriage return survived where lines() strips it.
   Host effects (serde_json byte lengths of opaque items/metadata,
   executed-tool-call metadata bytes, retained-context labels and
   root-message rendering, audio-transcript pairing, node-repl
   server recognition, heartbeat/origin detection) enter as
   injected fields/callbacks invoked in upstream order; exclusion,
   projection, eviction, framing, attribution and wording execute
   for real.  No platform arms; platform_verified = false.
   Approximations: ResponseItemEnvelope / ResponseItem / ContentItem
   are projections carrying their serde_json byte lengths (the
   projected reasoning / audio-outer / fallback-header lengths are
   supplied alongside); size_of::<ResponseItemEnvelope> is a fixed
   projection constant; Arc sharing is value sharing; HashMap
   tool-name lookup is an assoc list (insert-replace, same
   observable); OCaml int stands in for usize/u64; Rust Debug for
   turn/call ids in audio labels uses the quoted-string spelling.
   Reused verified sandbox transcriptions, not re-derived: entry
   kinds/roles/authors, bounded_text_parts, truncate_text,
   render_record, quoted-line escaping, review intro/markers and
   render_review_evidence (Codex_guardian_transcript), Unicode trim
   (round-39 module).  ococ overlap registered only: no ococ
   guardian-context history/review/transcript code. *)

let platform_verified = false
let deepened_count = 57

module T = Codex_guardian_transcript
module O = Codex_guardian_reviewer_outcome_evidence_semantics

let trim = O.trim_unicode
let sat_add = T.sat_add
let sat_sub = T.sat_sub

(* ---- protocol projections ---- *)

type part_kind =
  | Part_input_text
  | Part_output_text
  | Part_input_image
  | Part_input_audio_inline
  | Part_input_audio_file

type content_part = {
  part_kind : part_kind;
  part_text : string;
  part_json_len : int; (* serde_json byte length of the part *)
}

let input_text_part text =
  { part_kind = Part_input_text; part_text = text;
    part_json_len =
      String.length {|{"type":"input_text","text":""}|} - 2
      + T.json_string_byte_len text }

let output_text_part text =
  { part_kind = Part_output_text; part_text = text;
    part_json_len =
      String.length {|{"type":"output_text","text":""}|} - 2
      + T.json_string_byte_len text }

(* AudioReference::Inline { audio_url: "" } flattened into
   ContentItem::InputAudio. *)
let empty_inline_audio_part =
  { part_kind = Part_input_audio_inline; part_text = "";
    part_json_len =
      String.length {|{"type":"input_audio","audio_url":""}|} }

type provenance = Prov_harness of bool (* hook *) | Prov_tool | Prov_other

type passthrough = {
  pt_kinds : string list option;
  pt_sources : provenance list option;
  pt_turn_id : string option;
  pt_json_len : int;
}

type heartbeat = T.heartbeat_instruction

type item =
  | Message of {
      id : string option;
      role : string;
      content : content_part list;
      phase : string option;
      (* None | Some "partial_answer" | Some "final_answer" | other *)
      passthrough : passthrough option;
      encrypted_content : string option;
      status : string option;
      is_inter_agent_content : bool;
      origin_heartbeat : bool;
      heartbeat : heartbeat option;
    }
  | Reasoning of {
      id : string option;
      summary : string list;
      content : string list option;
      encrypted_content : string option;
      passthrough : passthrough option;
    }
  | Function_call of {
      id : string option;
      name : string;
      namespace : string option;
      arguments : string;
      call_id : string;
      passthrough : passthrough option;
    }
  | Custom_tool_call of {
      id : string option;
      name : string;
      namespace : string option;
      input : string;
      call_id : string;
      passthrough : passthrough option;
    }
  | Function_call_output of {
      id : string option;
      call_id : string option;
      name : string option;
      namespace : string option;
      output_text : string option; (* output.body.to_text() *)
      output_parts : content_part list option;
        (* output.content_items(); None when the body is not items *)
      output_success : bool option;
      passthrough : passthrough option;
    }
  | Custom_tool_call_output of {
      id : string option;
      call_id : string;
      name : string option;
      output_text : string option;
      output_parts : content_part list option;
      output_success : bool option;
      passthrough : passthrough option;
    }
  | Agent_message of {
      id : string option;
      author : string;
      has_encrypted_content : bool;
      plaintext : string option;
      passthrough : passthrough option;
    }
  | Local_shell_call of { id : string option; action_json : string option }
  | Web_search_call of { id : string option; action_json : string option }
  | Compaction_item of { id : string option }
  | Context_compaction_item of { id : string option }
  | Compaction_trigger_item
  | Other_item of { kind : string; id : string option }
    (* AdditionalTools / ImageGenerationCall / ToolSearchCall /
       ToolSearchOutput / ConfigurationUpdate / Other *)

type metadata = {
  meta_compaction_output : bool;
  meta_inherited_user_message : bool;
  meta_inline_audio_transcripts : string list;
  meta_guardian_review_ids : string list;
  meta_user_input_order : int option;
}

let default_metadata =
  { meta_compaction_output = false; meta_inherited_user_message = false;
    meta_inline_audio_transcripts = []; meta_guardian_review_ids = [];
    meta_user_input_order = None }

type envelope = {
  env_item : item;
  env_metadata : metadata option;
  env_item_json_len : int;
  env_metadata_json_len : int;
  env_executed_metadata_bytes : int;
  env_reasoning_content_json_len : int;
  env_projected_item_json_len : int;
    (* reasoning item with encrypted_content cleared *)
  env_reasoning_fields_json_len : int;
    (* (id, summary, content, passthrough, metadata) tuple *)
  env_audio_header_json_lens : int list;
    (* audio_projection header fields, upstream copy order *)
  env_audio_outer_json_len : int;
    (* audio_projection outer item with empty content/output *)
  env_fallback_header_json_len : int;
    (* (id, role, phase, passthrough) tuple *)
}

let plain_envelope env_item =
  { env_item; env_metadata = None; env_item_json_len = 0;
    env_metadata_json_len = 4 (* "null" *);
    env_executed_metadata_bytes = 0; env_reasoning_content_json_len = 4;
    env_projected_item_json_len = 0; env_reasoning_fields_json_len = 0;
    env_audio_header_json_lens = []; env_audio_outer_json_len = 0;
    env_fallback_header_json_len = 0 }

let item_id = function
  | Message { id; _ } | Reasoning { id; _ } | Function_call { id; _ }
  | Custom_tool_call { id; _ } | Function_call_output { id; _ }
  | Custom_tool_call_output { id; _ } | Agent_message { id; _ }
  | Local_shell_call { id; _ } | Web_search_call { id; _ }
  | Compaction_item { id } | Context_compaction_item { id } -> id
  | Other_item { id; _ } -> id
  | Compaction_trigger_item -> None

let item_passthrough = function
  | Message { passthrough; _ } | Reasoning { passthrough; _ }
  | Function_call { passthrough; _ } | Custom_tool_call { passthrough; _ }
  | Function_call_output { passthrough; _ }
  | Custom_tool_call_output { passthrough; _ }
  | Agent_message { passthrough; _ } -> passthrough
  | Local_shell_call _ | Web_search_call _ | Compaction_item _
  | Context_compaction_item _ | Compaction_trigger_item | Other_item _ ->
      None

(* ResponseItem::turn_id: non-empty passthrough turn id. *)
let item_turn_id item =
  match item_passthrough item with
  | Some { pt_turn_id = Some turn_id; _ } when turn_id <> "" -> Some turn_id
  | _ -> None

(* ResponseItem::is_user_message *)
let is_user_message = function
  | Message { role; _ } -> role = "user"
  | _ -> false

let compaction_summary_kind = "compaction.summary"
let hook_additional_context_kind = "hooks.additional_context"
let default_function_namespace = "functions"

(* ---- developer.rs ---- *)

type developer_entry = {
  entry_parts : content_part list;
  entry_review_id : string option;
  entry_suffix_bytes : int;
  entry_tokens : int;
}

type developer_message = {
  dev_intro : content_part;
  dev_entries : developer_entry list;
}

(* ByteCount::item(content_message("developer", [intro])) *)
let developer_intro_message_bytes intro =
  String.length {|{"type":"message","role":"developer","content":[]}|}
  + (input_text_part intro).part_json_len

(* DeveloperMessage::new: entries are charged newest first; the
   shared intro is charged once and each complete suffix, including
   the separators between parts, is rounded to tokens before the
   next older entry's marginal token cost is taken. *)
let developer_message_new ~intro entries =
  let suffix_bytes = ref (developer_intro_message_bytes intro) in
  let suffix_tokens = ref 0 in
  let prepared = ref [] in
  List.iter
    (fun (text, review_id) ->
      let parts = List.map input_text_part (T.bounded_text_parts text) in
      List.iter
        (fun part ->
          suffix_bytes := !suffix_bytes + 1 + part.part_json_len)
        parts;
      let total =
        T.truncation_token_budget (T.Policy_bytes !suffix_bytes)
      in
      prepared :=
        { entry_parts = parts; entry_review_id = review_id;
          entry_suffix_bytes = !suffix_bytes;
          entry_tokens = total - !suffix_tokens }
        :: !prepared;
      suffix_tokens := total)
    (List.rev entries);
  { dev_intro = input_text_part intro; dev_entries = !prepared }

let developer_message_entry_tokens message =
  List.map (fun entry -> entry.entry_tokens) message.dev_entries

(* retain_suffix: keep from the first selected index onward; no
   selection drains everything. *)
let developer_message_retain_suffix message selected =
  let count = List.length message.dev_entries in
  let rec first index = function
    | [] -> count
    | _ :: rest -> if selected index then index else first (index + 1) rest
  in
  let first = first 0 message.dev_entries in
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | entries -> entries
  in
  { message with dev_entries = drop first message.dev_entries }

let developer_message_wire_bytes message =
  match message.dev_entries with
  | [] -> 0
  | entry :: _ -> entry.entry_suffix_bytes

let developer_message_content message =
  message.dev_intro
  :: List.concat_map (fun entry -> entry.entry_parts) message.dev_entries

type delivered_message = {
  delivered_role : string;
  delivered_content : content_part list;
  delivered_guardian_review_ids : string list option;
    (* metadata present only when review ids survive *)
}

let developer_message_into_message message =
  let review_ids =
    List.filter_map (fun entry -> entry.entry_review_id) message.dev_entries
  in
  { delivered_role = "developer";
    delivered_content = developer_message_content message;
    delivered_guardian_review_ids =
      (if review_ids = [] then None else Some review_ids) }

(* ---- reviews.rs ---- *)

let max_previous_reviews = 8
let max_review_fragment_tokens = 1_000
let previous_reviews_fragment_markers =
  ("<guardian_sync_review>", "</guardian_sync_review>")

type previous_review = { review_id : string; review_fragment : string }
type previous_reviews = { fragments : previous_review list }

let previous_reviews_debug reviews =
  Printf.sprintf "PreviousReviews { count: %d, .. }"
    (List.length reviews.fragments)

(* PreviousReviews::fits_entry / fits_body: the whole developer
   envelope, intro included, must fit the token byte budget. *)
let previous_reviews_fits_entry fragment max_tokens =
  let message =
    developer_message_new ~intro:T.previous_reviews_intro
      [ (fragment, None) ]
  in
  developer_message_wire_bytes message
  <= T.truncation_byte_budget (T.Policy_tokens max_tokens)

let previous_reviews_fits_body body max_tokens =
  let start, finish = previous_reviews_fragment_markers in
  previous_reviews_fits_entry (start ^ body ^ finish) max_tokens

let previous_reviews_retain reviews predicate =
  let fragments = List.filter predicate reviews.fragments in
  ({ fragments }, fragments <> [])

(* try_from_fragments: count and complete-fragment size, markers
   included; rejects without truncating or dropping. *)
let previous_reviews_try_from_fragments fragments =
  let max_bytes =
    T.truncation_byte_budget (T.Policy_tokens max_review_fragment_tokens)
  in
  if
    List.length fragments > max_previous_reviews
    || List.exists
         (fun review -> String.length review.review_fragment > max_bytes)
         fragments
  then Error (T.Err_evidence_limit_exceeded "previous_reviews")
  else Ok { fragments }

(* for_budgeting: elastic selection runs after deduplication and is
   not re-validated here. *)
let previous_reviews_for_budgeting fragments budgeting =
  match budgeting with
  | T.Budgeting_fixed -> previous_reviews_try_from_fragments fragments
  | T.Budgeting_elastic -> Ok { fragments }

let previous_reviews_into_developer_message reviews =
  developer_message_new ~intro:T.previous_reviews_intro
    (List.map
       (fun review -> (review.review_fragment, Some review.review_id))
       reviews.fragments)

let previous_reviews_into_annotated_message reviews =
  developer_message_into_message
    (previous_reviews_into_developer_message reviews)

type collected_section =
  | Section_previous_reviews of previous_reviews
  | Section_other of string

(* CollectedContext::retain_new_reviews: appends only sync reviews
   not already represented in committed classifier history; a
   section emptied by deduplication is dropped, others kept. *)
let retain_new_reviews sections history =
  List.filter_map
    (fun section ->
      match section with
      | Section_other _ -> Some section
      | Section_previous_reviews reviews ->
          let delivered =
            List.concat_map
              (fun envelope ->
                match envelope.env_metadata with
                | None -> []
                | Some meta -> meta.meta_guardian_review_ids)
              history
          in
          let reviews, kept =
            previous_reviews_retain reviews (fun review ->
                not (List.mem review.review_id delivered))
          in
          if kept then Some (Section_previous_reviews reviews) else None)
    sections

let previous_reviews_section_scope = T.Scope_async_only

let previous_reviews_section_contribute input =
  match input with
  | Some reviews when reviews.fragments <> [] ->
      Some (Section_previous_reviews reviews)
  | Some _ | None -> None

(* render_review_evidence (reused verified transcription). *)
let render_review_evidence = T.render_review_evidence

(* ---- transcript_record.rs ---- *)

let transcript_json_instructions = T.transcript_json_instructions

type rendered_transcript_record = {
  rendered_content : content_part;
  rendered_text_bytes : int;
  rendered_tokens : int;
}

type transcript_record = {
  rec_author : string;
  rec_index : int;
  rec_label : string option;
  rec_retained_source_order : string option;
  rec_text : string;
  rec_format : T.transcript_format;
  rec_is_audio_transcript : bool;
  rec_is_hook_output : bool;
  rec_prefix : string;
  rec_suffix : string;
  rec_rendered : rendered_transcript_record;
}

(* budget::content_tokens over the rendered InputText item
   (reused verified transcription). *)
let content_tokens_of_text = T.content_tokens_of_text

let transcript_record_refresh record =
  let underlying : T.transcript_record =
    { author = record.rec_author; index = record.rec_index;
      label = record.rec_label;
      retained_source_order = record.rec_retained_source_order;
      text = record.rec_text; format = record.rec_format;
      is_audio_transcript = record.rec_is_audio_transcript;
      is_hook_output = record.rec_is_hook_output;
      prefix = record.rec_prefix; suffix = record.rec_suffix }
  in
  let text = T.render_record underlying in
  { record with
    rec_rendered =
      { rendered_content = input_text_part text;
        rendered_text_bytes = String.length text;
        rendered_tokens = content_tokens_of_text text } }

(* TranscriptRecord::new: author is the provenance class, label is
   present only when the prompt role differs from the author. *)
let transcript_record_new ~kind ~index ~text ~retained_source_order ~format
    ~suffix =
  let author = T.entry_kind_author kind in
  let role = T.entry_kind_role kind in
  transcript_record_refresh
    { rec_author = author; rec_index = index;
      rec_label = (if role <> author then Some role else None);
      rec_retained_source_order = retained_source_order; rec_text = text;
      rec_format = format;
      rec_is_audio_transcript = T.entry_kind_is_audio_transcript kind;
      rec_is_hook_output = T.entry_kind_is_hook_output kind; rec_prefix = "";
      rec_suffix = suffix;
      rec_rendered =
        { rendered_content = input_text_part ""; rendered_text_bytes = 0;
          rendered_tokens = 0 } }

let transcript_record_text record = record.rec_text
let transcript_record_format record = record.rec_format

let transcript_record_is_quoted_line record =
  record.rec_is_audio_transcript || record.rec_is_hook_output

let transcript_record_rendered record = record.rec_rendered

(* replace_text: previous body returned; the rendered cache is
   refreshed only when the body actually changes. *)
let transcript_record_replace_text record text =
  let previous = record.rec_text in
  if previous = text then (record, previous)
  else (transcript_record_refresh { record with rec_text = text }, previous)

let transcript_record_sync_suffix record =
  if record.rec_suffix = "" then "\n" else "\n\n"

(* sync_bytes: rendered size under sync framing without
   re-rendering. *)
let transcript_record_sync_bytes record ~prefix =
  record.rec_rendered.rendered_text_bytes - String.length record.rec_prefix
  - String.length record.rec_suffix + String.length prefix
  + String.length (transcript_record_sync_suffix record)

let transcript_record_frame_for_sync record ~prefix =
  transcript_record_refresh
    { record with
      rec_prefix = prefix;
      rec_suffix = transcript_record_sync_suffix record }

let transcript_record_into_content_item record =
  record.rec_rendered.rendered_content

(* Display (reused verified transcription, lines() fixed this
   round). *)
let transcript_record_display record =
  record.rec_rendered.rendered_content.part_text

(* write_quoted_line (reused verified transcription). *)
let write_quoted_line = T.quoted_line_escape

(* FormatWriter: serde_json bytes must be valid UTF-8 to reach the
   formatter; flush is a no-op. *)
let format_writer_write ~is_valid_utf8 bytes =
  if is_valid_utf8 then Ok (String.length bytes)
  else Error "invalid utf-8 sequence"
let format_writer_flush = Ok ()

(* ---- history.rs ---- *)

let max_items_per_kind = 128
let non_user_retention_divisor = 2
let max_bytes_per_kind = 4 * 1024 * 1024
let non_user_low_watermark_bytes = max_bytes_per_kind / non_user_retention_divisor

(* size_of::<ResponseItemEnvelope> projection constant. *)
let envelope_size_of = 128

type bounded_size = { mutable bs_bytes : int; bs_max_bytes : int }

let bounded_size_write size bytes_len =
  if bytes_len > sat_sub size.bs_max_bytes size.bs_bytes then
    Error "review history item exceeds storage budget"
  else begin
    size.bs_bytes <- size.bs_bytes + bytes_len;
    Ok bytes_len
  end

let bounded_size_flush _size = Ok ()

(* copy_field: measure before cloning; failure copies nothing. *)
let bounded_size_copy_field size field_json_len field =
  match bounded_size_write size field_json_len with
  | Ok _ -> Some field
  | Error _ -> None

(* measure_envelope: item, then metadata, then reasoning content
   again (serialization can omit what cloning retains). *)
let bounded_size_measure_envelope size envelope =
  let charge len =
    match bounded_size_write size len with Ok _ -> Ok () | Error e -> Error e
  in
  match charge envelope.env_item_json_len with
  | Error e -> Error e
  | Ok () -> (
      match charge envelope.env_metadata_json_len with
      | Error e -> Error e
      | Ok () -> (
          match envelope.env_item with
          | Reasoning _ -> charge envelope.env_reasoning_content_json_len
          | _ -> Ok ()))

(* copy_fitting_parts: the empty array's brackets were charged with
   the outer item; charge only projected elements and the commas
   between them.  First pass keeps images, second drops them so
   speech and nearby text survive large video tool results. *)
let bounded_size_copy_fitting_parts size parts project =
  let header = size.bs_bytes in
  let attempt images =
    size.bs_bytes <- header;
    let projected = List.filter_map (fun part -> project part images) parts in
    let rec measure index = function
      | [] -> Some projected
      | part :: rest ->
          let comma_ok =
            index = 0
            || match bounded_size_write size 1 with Ok _ -> true | Error _ -> false
          in
          if not comma_ok then None
          else
            match bounded_size_write size part.part_json_len with
            | Ok _ -> measure (index + 1) rest
            | Error _ -> None
    in
    measure 0 projected
  in
  match attempt true with Some _ as kept -> kept | None -> attempt false

(* audio_projection: build the small outer item separately, never
   cloning inline audio or an image that will be discarded. *)
let audio_projection source size =
  let charge len =
    match bounded_size_write size len with Ok _ -> true | Error _ -> false
  in
  if not (charge source.env_metadata_json_len) then None
  else
    (* Header fields are checked against a copy of the counter
       before cloning; the copy is then discarded. *)
    let header = { bs_bytes = size.bs_bytes; bs_max_bytes = size.bs_max_bytes } in
    let header_ok =
      List.for_all
        (fun len ->
          bounded_size_copy_field header len () <> None)
        source.env_audio_header_json_lens
    in
    let outer_kind =
      match source.env_item with
      | Message _ -> Some `Message
      | Function_call_output _ -> Some `Function_output
      | Custom_tool_call_output _ -> Some `Custom_output
      | _ -> None
    in
    match (header_ok, outer_kind) with
    | false, _ | _, None -> None
    | true, Some kind ->
        if not (charge source.env_audio_outer_json_len) then None
        else
          let project part images =
            match part.part_kind with
            | Part_input_audio_inline -> Some empty_inline_audio_part
            | Part_input_image when not images -> None
            | _ -> Some part
          in
          let rebuild parts =
            let item =
              match (kind, source.env_item) with
              | `Message, Message message ->
                  Message { message with content = parts }
              | `Function_output, Function_call_output output ->
                  Function_call_output
                    { output with output_parts = Some parts }
              | `Custom_output, Custom_tool_call_output output ->
                  Custom_tool_call_output
                    { output with output_parts = Some parts }
              | _ -> source.env_item
            in
            Some { source with env_item = item }
          in
          (match source.env_item with
           | Message { content; _ } -> (
               match bounded_size_copy_fitting_parts size content project with
               | Some parts -> rebuild parts
               | None -> None)
           | Function_call_output { output_parts = Some parts; _ }
           | Custom_tool_call_output { output_parts = Some parts; _ } -> (
               match bounded_size_copy_fitting_parts size parts project with
               | Some parts -> rebuild parts
               | None -> None)
           | Function_call_output _ | Custom_tool_call_output _ -> None
           | _ -> None)

type transcript_history = {
  mutable hist_items : (envelope * int) list; (* oldest first *)
  mutable hist_generation : int;
  hist_budgeting : T.context_budgeting;
}

let transcript_history_debug history =
  Printf.sprintf "TranscriptHistory { items: %d, generation: %d }"
    (List.length history.hist_items) history.hist_generation

let transcript_history_default =
  { hist_items = []; hist_generation = 0; hist_budgeting = T.Budgeting_fixed }

(* new: storage policy is selected before capture; clones and reset
   keep it. *)
let transcript_history_new ~generation ~budgeting =
  { hist_items = []; hist_generation = generation; hist_budgeting = budgeting }

let transcript_history_generation history = history.hist_generation

let transcript_history_invalidate_projection history =
  history.hist_generation <- history.hist_generation + 1

(* record: appends one original item, evicting only older entries
   of the same kind. *)
let rec transcript_history_record history envelope =
  let item = envelope.env_item in
  let excluded =
    (match envelope.env_metadata with
     | Some meta -> meta.meta_compaction_output
     | None -> false)
    || (match item with
        | Compaction_item _ | Context_compaction_item _
        | Compaction_trigger_item -> true
        | _ -> false)
    || (match item with
        | Message { passthrough = Some { pt_kinds = Some kinds; _ }; _ } ->
            List.exists (fun kind -> kind = compaction_summary_kind) kinds
        | _ -> false)
  in
  if excluded then ()
  else
    let metadata_bytes = envelope.env_executed_metadata_bytes in
    let size =
      { bs_bytes = envelope_size_of;
        bs_max_bytes = sat_add max_bytes_per_kind metadata_bytes }
    in
    let has_inline_audio =
      match envelope.env_metadata with
      | Some meta -> meta.meta_inline_audio_transcripts <> []
      | None -> false
    in
    let projected =
      if has_inline_audio then
        (* Measure borrowed content before copying. *)
        audio_projection envelope size
      else
        match item with
        | Reasoning { encrypted_content = Some _; _ } ->
            (* Check the borrowed fields before cloning, then measure
               the projected envelope like a checkpoint that already
               lacks ciphertext. *)
            let fields_size =
              { bs_bytes = size.bs_bytes; bs_max_bytes = size.bs_max_bytes }
            in
            (match
               bounded_size_write fields_size
                 envelope.env_reasoning_fields_json_len
             with
             | Error _ -> None
             | Ok _ ->
                 let projection =
                   { envelope with
                     env_item =
                       (match item with
                        | Reasoning reasoning ->
                            Reasoning
                              { reasoning with encrypted_content = None }
                        | other -> other);
                     env_item_json_len = envelope.env_projected_item_json_len }
                 in
                 (match bounded_size_measure_envelope size projection with
                  | Ok () -> Some projection
                  | Error _ -> None))
        | _ -> (
            match bounded_size_measure_envelope size envelope with
            | Ok () -> Some envelope
            | Error _ ->
                (* Oversized user images fall back to bounded text;
                   other oversized items are skipped. *)
                (match item with
                 | Message ({ role = "user"; content; _ } as message)
                   when List.exists
                          (fun part -> part.part_kind = Part_input_image)
                          content ->
                     size.bs_bytes <- envelope_size_of;
                     (match
                        bounded_size_write size
                          envelope.env_fallback_header_json_len
                      with
                      | Error _ -> ()
                      | Ok _ ->
                          let text = ref [] in
                          let fits = ref true in
                          List.iter
                            (fun part ->
                              if
                                !fits
                                && (part.part_kind = Part_input_text
                                   || part.part_kind = Part_output_text)
                              then
                                match
                                  bounded_size_write size part.part_json_len
                                with
                                | Ok _ -> text := part :: !text
                                | Error _ -> fits := false)
                            content;
                          if !fits && !text <> [] then
                            transcript_history_record history
                              { envelope with
                                env_item =
                                  Message
                                    { message with
                                      status = None;
                                      encrypted_content = None;
                                      content = List.rev !text };
                                env_item_json_len =
                                  List.fold_left
                                    (fun acc part -> acc + part.part_json_len + 1)
                                    64 (List.rev !text) })
                 | _ -> ());
                None)
    in
    match projected with
    | None -> ()
    | Some envelope ->
        (* Analytics must not change which evidence fits. *)
        size.bs_bytes <- sat_sub size.bs_bytes metadata_bytes;
        let user = is_user_message envelope.env_item in
        let count = ref 0 in
        let bytes = ref size.bs_bytes in
        List.iter
          (fun (entry, entry_size) ->
            if is_user_message entry.env_item = user then begin
              incr count;
              bytes := !bytes + entry_size
            end)
          history.hist_items;
        if
          (history.hist_budgeting = T.Budgeting_fixed
          && !count >= max_items_per_kind)
          || !bytes > max_bytes_per_kind
        then begin
          let retained_count =
            match (history.hist_budgeting, user) with
            | T.Budgeting_elastic, _ -> !count
            | T.Budgeting_fixed, true -> max_items_per_kind - 1
            | T.Budgeting_fixed, false -> !count / non_user_retention_divisor
          in
          let retained_bytes =
            if history.hist_budgeting = T.Budgeting_elastic && not user then
              max non_user_low_watermark_bytes size.bs_bytes
            else max_bytes_per_kind
          in
          history.hist_items <-
            List.filter
              (fun (entry, entry_size) ->
                if
                  is_user_message entry.env_item = user
                  && (!count > retained_count || !bytes > retained_bytes)
                then begin
                  decr count;
                  bytes := !bytes - entry_size;
                  false
                end
                else true)
              history.hist_items;
          history.hist_generation <- history.hist_generation + 1
        end;
        history.hist_items <-
          history.hist_items @ [ (envelope, size.bs_bytes) ]

(* reset: replaces evidence after a host history reset; compaction
   must not call this. *)
let transcript_history_reset history items =
  history.hist_items <- [];
  history.hist_generation <- history.hist_generation + 1;
  List.iter (transcript_history_record history) items

type retained_input_source = Source_local of int option | Source_inherited

let retained_input_source_of_metadata = function
  | Some meta when meta.meta_inherited_user_message -> Source_inherited
  | Some meta -> Source_local meta.meta_user_input_order
  | None -> Source_local None

let retained_input_source_acceptance_order = function
  | Source_local order -> order
  | Source_inherited -> None

(* truncate_before: removes a rolled-back boundary and everything
   after it; if retention already evicted the boundary, discard
   the remaining evidence rather than keep later grants. *)
let transcript_history_truncate_before history boundary =
  let rec position index = function
    | [] -> None
    | (entry, _) :: rest ->
        let same_id =
          match (item_id entry.env_item, item_id boundary.env_item) with
          | Some a, Some b -> a = b
          | _ -> false
        in
        if same_id || entry.env_item = boundary.env_item then Some index
        else position (index + 1) rest
  in
  let index =
    match position 0 history.hist_items with Some i -> i | None -> 0
  in
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | entry :: rest -> entry :: take (n - 1) rest
  in
  history.hist_items <- take index history.hist_items;
  (match
     retained_input_source_acceptance_order
       (retained_input_source_of_metadata boundary.env_metadata)
   with
   | None -> ()
   | Some boundary_order ->
       history.hist_items <-
         List.filter
           (fun (entry, _) ->
             match retained_input_source_of_metadata entry.env_metadata with
             | Source_local (Some order) -> order < boundary_order
             | Source_local None ->
                 (* Old backups may lack delivery ordering. *)
                 (match entry.env_item with
                  | Message { role = "assistant"; _ } -> false
                  | Function_call _ -> false
                  | _ -> true)
             | Source_inherited -> true)
           history.hist_items);
  history.hist_generation <- history.hist_generation + 1

(* checkpoint: the same bounded items and provenance used by live
   rollback. *)
let transcript_history_checkpoint history =
  List.map fst history.hist_items

let manual_approval_content_kind = "guardian.approved_action"

let manual_approval_developer_prefix =
  "The user has manually approved a specific action that was previously \
   `Rejected`."

(* is_inherited_manual_approval: copied approval messages are
   model context, not a child's trusted approval evidence. *)
let is_inherited_manual_approval envelope =
  (match envelope.env_metadata with
   | Some meta -> meta.meta_inherited_user_message
   | None -> false)
  &&
  match envelope.env_item with
  | Message { role = "developer"; content; _ } ->
      List.exists
        (fun part ->
          (part.part_kind = Part_input_text
          || part.part_kind = Part_output_text)
          && String.length part.part_text
             >= String.length manual_approval_developer_prefix
          && String.sub part.part_text 0
               (String.length manual_approval_developer_prefix)
             = manual_approval_developer_prefix)
        content
  | _ -> false

(* reviewable_items: host provenance still attached, inherited
   manual approvals filtered. *)
let transcript_history_reviewable_items history =
  List.filter_map
    (fun (entry, _) ->
      if is_inherited_manual_approval entry then None else Some entry)
    history.hist_items

(* SectionHistory::items *)
let transcript_history_items history =
  List.map
    (fun envelope -> envelope.env_item)
    (transcript_history_reviewable_items history)

(* ---- audio_transcripts.rs ---- *)

type audio_transcript =
  | Audio_user_input of { turn_id : string; text : string }
  | Audio_unavailable_user_input of { turn_id : string }
  | Audio_tool_output of { call_id : string; text : string option }
  | Audio_standalone_tool_output of {
      namespace : string option;
      tool_name : string;
      text : string option;
    }

type conversation_transcript_options = {
  include_tool_calls : bool;
  include_tool_outputs : bool;
  include_reasoning : bool;
  native_multi_agent_namespace : string option;
  frame_native_agent_actions : bool;
}

let conversation_transcript_options_default =
  { include_tool_calls = true; include_tool_outputs = true;
    include_reasoning = false; native_multi_agent_namespace = None;
    frame_native_agent_actions = false }

type transcript_entry_limits = {
  message_tokens : int;
  tool_tokens : int;
  node_repl_output_tokens : int;
}

type transcript_retention_config = {
  max_message_transcript_tokens : int;
  max_tool_transcript_tokens : int;
  max_recent_non_user_entries : int;
}

type conversation_transcript_config = {
  config_options : conversation_transcript_options;
  config_entry_limits : transcript_entry_limits;
}

(* Debug spelling of a quoted id inside an audio label. *)
let debug_quoted s = T.json_escape_string s

let collect_audio_transcript transcript options =
  let labelled =
    match transcript with
    | Audio_user_input { turn_id; text } ->
        Some
          ( T.Kind_user_audio_transcript
              (Printf.sprintf "audio transcript (recording submitted on \
                               user turn %s)"
                 (debug_quoted turn_id)),
            Some text )
    | Audio_unavailable_user_input { turn_id } ->
        Some
          ( T.Kind_user_audio_transcript
              (Printf.sprintf "audio unavailable (recording submitted on \
                               user turn %s)"
                 (debug_quoted turn_id)),
            Some "At least one recording on this turn has no transcript." )
    | Audio_tool_output { call_id; text } ->
        if options.include_tool_outputs then
          Some
            ( T.Kind_tool_audio_transcript
                (Printf.sprintf "tool audio transcript (call %s)"
                   (debug_quoted call_id)),
              text )
        else None
    | Audio_standalone_tool_output { namespace; tool_name; text } ->
        if options.include_tool_outputs then
          let qualified =
            match namespace with
            | Some namespace -> namespace ^ "." ^ tool_name
            | None -> tool_name
          in
          Some
            ( T.Kind_tool_audio_transcript
                (Printf.sprintf "tool audio transcript (tool %s)"
                   (debug_quoted qualified)),
              text )
        else None
  in
  match labelled with
  | None -> None
  | Some (kind, text) ->
      let text =
        match text with
        | Some text -> text
        | None ->
            "[Transcript omitted for additional tool audio because the \
             result reached its transcript budget.]"
      in
      if trim text = "" then None
      else
        Some
          ({ T.kind; content = T.Content_text text;
             original_bytes = String.length text; retained_source = None }
            : T.transcript_entry)

(* ---- transcript.rs ---- *)

let transcript_omission_notice = "Some conversation entries were omitted."

type history_scope = T.history_scope =
  | History_conversation
  | History_actor
  | History_shadow_mail

type retained_source_input = {
  rs_complete : bool;
  rs_role_is_user : bool;
  rs_message_id : string;
  rs_turn_id : string;
}

type retained_label = {
  label_order : string;
  label_source : retained_source_input;
  label_is_user_message : bool;
  label_text : string;
}

type retained_context = {
  rc_has_legacy_order : bool;
  rc_labels : retained_label list;
}

(* SectionHistory projection: scope, items with sources, retained
   context and per-item audio transcripts enter as host inputs. *)
type section_history = {
  sh_scope : history_scope;
  sh_items :
    (envelope * retained_source_input option * metadata option) list;
  sh_retained_context : retained_context option;
  sh_audio_transcripts_for : envelope -> audio_transcript list;
  sh_render_root_user : string -> string;
  sh_is_node_repl_backed_server : string -> bool;
}

(* is_node_repl_backed_tool (protocol mcp.rs): namespace wins over
   the mcp__server__tool name spelling. *)
let strip_prefix prefix s =
  let n = String.length prefix in
  if String.length s >= n && String.sub s 0 n = prefix then
    String.sub s n (String.length s - n)
  else s

let strip_suffix suffix s =
  let n = String.length suffix in
  let len = String.length s in
  if len >= n && String.sub s (len - n) n = suffix then
    String.sub s 0 (len - n)
  else s

let is_node_repl_backed_tool ~is_server name namespace =
  match namespace with
  | Some namespace ->
      is_server (strip_suffix "__" (strip_prefix "mcp__" namespace))
  | None ->
      let name = strip_prefix "mcp__" name in
      (match String.index_opt name '_' with
       | Some i
         when i + 1 < String.length name && name.[i + 1] = '_' ->
           is_server (String.sub name 0 i)
       | _ -> false)

let native_agent_tool_names =
  [ "spawn_agent"; "send_message"; "followup_task"; "interrupt_agent";
    "stop_agent" ]

(* collect_transcript_for_review: original order and role/tool
   attribution; preparation applies entry limits and aggregate
   retention afterwards. *)
let collect_transcript_for_review history config ~proposed_call_id
    ~enclosing_invocation_id ~is_selected_exec_output =
  let options = config.config_options in
  let scope = history.sh_scope in
  let entries = ref [] in
  let push entry = entries := entry :: !entries in
  let enclosing_invocation_entry = ref None in
  let enclosing_invocations = ref 0 in
  let tool_names_by_call_id = ref [] in
  (* Positional legacy labels cannot establish reusable delivery
     proof; the separate retained section stays authoritative. *)
  let retained_context =
    match history.sh_retained_context with
    | Some context when not context.rc_has_legacy_order -> Some context
    | _ -> None
  in
  List.iter
    (fun (envelope, source, metadata) ->
      let item = envelope.env_item in
      let skipped_by_scope =
        scope <> History_conversation
        && ((match metadata with
             | Some meta ->
                 meta.meta_inherited_user_message
                 || meta.meta_compaction_output
             | None -> false)
           || (match item with
               | Message { role; _ } -> role <> "assistant" && role <> "developer"
               | _ -> false)
           || match item with Reasoning _ -> true | _ -> false)
      in
      if not skipped_by_scope then begin
        List.iter
          (fun transcript ->
            match collect_audio_transcript transcript options with
            | Some entry -> push entry
            | None -> ())
          (history.sh_audio_transcripts_for envelope);
        let is_enclosing_call =
          match item with
          | Function_call { call_id; _ } | Custom_tool_call { call_id; _ } ->
              enclosing_invocation_id = Some call_id
          | _ -> false
        in
        if is_enclosing_call then incr enclosing_invocations;
        (* [emit] is the shared tail: blank text drops the entry,
           the enclosing call's position is remembered, scheduled
           user input keeps its heartbeat, retained-source proof is
           attached only to a complete matching user source. *)
        let emit kind text =
          if trim text <> "" then begin
            if is_enclosing_call && text <> transcript_omission_notice then
              enclosing_invocation_entry := Some (List.length !entries);
            let scheduled, heartbeat =
              match item with
              | Message { origin_heartbeat; heartbeat; _ } ->
                  (origin_heartbeat, heartbeat)
              | _ -> (false, None)
            in
            let retained_source =
              match (retained_context, source) with
              | Some context, Some source
                when source.rs_complete && kind = T.Kind_user
                     && source.rs_role_is_user
                     && Some source.rs_message_id = item_id item
                     && source.rs_turn_id
                        = (match item_turn_id item with
                           | Some turn_id -> turn_id
                           | None -> "") ->
                  let rec find = function
                    | [] -> None
                    | label :: rest ->
                        if label.label_source <> source then find rest
                        else if not label.label_is_user_message then find rest
                        else
                          let rendered =
                            Printf.sprintf "Retained source order: %s\n%s"
                              label.label_order
                              (history.sh_render_root_user label.label_text)
                          in
                          Some
                            ({ T.rendered_bytes = String.length rendered;
                               order = label.label_order;
                               source_id = source.rs_message_id;
                               source_complete = source.rs_complete }
                              : T.retained_transcript_source)
                  in
                  find context.rc_labels
              | _ -> None
            in
            push
              ({ T.kind;
                 content =
                   (if scheduled then
                      T.Content_scheduled { text; heartbeat }
                    else T.Content_text text);
                 original_bytes = String.length text; retained_source }
                : T.transcript_entry)
          end
        in
        let emit_native kind =
          push
            ({ T.kind;
               content =
                 T.Content_native
                   { serialized_bytes = envelope.env_item_json_len;
                     estimated_tokens =
                       T.truncation_token_budget
                         (T.Policy_bytes envelope.env_item_json_len) };
               original_bytes = envelope.env_item_json_len;
               retained_source = None }
              : T.transcript_entry)
        in
        match item with
        | Message { role; content; phase; passthrough; is_inter_agent_content; _ } ->
            let text_parts =
              List.filter_map
                (fun (index, part) ->
                  if
                    (part.part_kind = Part_input_text
                    || part.part_kind = Part_output_text)
                    && part.part_text <> ""
                  then Some (index, part.part_text)
                  else None)
                (List.mapi (fun index part -> (index, part)) content)
            in
            if role = "developer" then begin
              (* One developer message can mix hook output and genuine
                 approvals; parts stay in order. *)
              match passthrough with
              | Some { pt_kinds = Some kinds; pt_sources = Some sources; _ }
                when List.length kinds = List.length content
                     && List.length sources = List.length content ->
                  List.iter
                    (fun (index, text) ->
                      let kind = List.nth kinds index in
                      let provenance = List.nth sources index in
                      let starts_with_prefix =
                        String.length text
                        >= String.length manual_approval_developer_prefix
                        && String.sub text 0
                             (String.length manual_approval_developer_prefix)
                           = manual_approval_developer_prefix
                      in
                      if
                        kind = manual_approval_content_kind
                        && provenance = Prov_harness false
                        && scope = History_conversation && starts_with_prefix
                      then
                        push
                          ({ T.kind = T.Kind_developer;
                             content = T.Content_text text;
                             original_bytes = String.length text;
                             retained_source = None }
                            : T.transcript_entry)
                      else if
                        kind = hook_additional_context_kind
                        && (provenance = Prov_harness true
                           || provenance = Prov_tool)
                        && options.include_tool_outputs && trim text <> ""
                      then
                        push
                          ({ T.kind = T.Kind_hook_output;
                             content = T.Content_text text;
                             original_bytes = String.length text;
                             retained_source = None }
                            : T.transcript_entry))
                    text_parts
              | _ -> ()
            end
            else begin
              let text =
                String.concat "\n" (List.map snd text_parts)
              in
              let compaction_summary =
                match passthrough with
                | Some { pt_kinds = Some kinds; _ } ->
                    List.exists
                      (fun kind -> kind = compaction_summary_kind)
                      kinds
                | _ -> false
              in
              match role with
              | "user" when compaction_summary ->
                  (* Generated summary is not user authorization. *)
                  emit T.Kind_assistant text
              | "user" -> emit T.Kind_user text
              | "assistant"
                when (phase = None || phase = Some "partial_answer"
                     || phase = Some "final_answer")
                     && not is_inter_agent_content ->
                  emit T.Kind_protected_assistant text
              | "assistant" -> emit T.Kind_assistant text
              | _ -> ()
            end
        | Agent_message { author; has_encrypted_content; plaintext; _ } ->
            if has_encrypted_content then
              if scope = History_shadow_mail then
                push
                  ({ T.kind = T.Kind_assistant;
                     content = T.Content_text transcript_omission_notice;
                     original_bytes = envelope.env_item_json_len;
                     retained_source = None }
                    : T.transcript_entry)
              else emit_native T.Kind_assistant
            else
              (match plaintext with
               | Some text ->
                   emit T.Kind_assistant
                     (Printf.sprintf "Agent message from %s:\n%s" author text)
               | None -> ())
        | Function_call { name; call_id; _ }
          when options.include_tool_calls
               && proposed_call_id = Some call_id ->
            (* The proposed call is delivered separately; preserve
               this cursor position. *)
            emit
              (T.Kind_tool_call (Printf.sprintf "tool %s call" name))
              (if options.frame_native_agent_actions then
                 "See the current approval request."
               else transcript_omission_notice)
        | Function_call { name; namespace; arguments; call_id; _ }
        | Custom_tool_call { name; namespace; input = arguments; call_id; _ } ->
            tool_names_by_call_id :=
              (call_id, (name, namespace))
              :: List.remove_assoc call_id !tool_names_by_call_id;
            if options.include_tool_calls then begin
              let kind =
                T.Kind_tool_call (Printf.sprintf "tool %s call" name)
              in
              let native =
                (match item with Function_call _ -> true | _ -> false)
                && (match options.native_multi_agent_namespace with
                    | Some configured ->
                        (match namespace with
                         | Some namespace when namespace <> "" -> namespace
                         | _ -> default_function_namespace)
                        = configured
                    | None -> false)
                && List.mem name native_agent_tool_names
              in
              if native then emit_native kind
              else if scope <> History_conversation && trim arguments = ""
              then
                (* A pending call already occupies this position in
                   the delta cursor. *)
                emit kind transcript_omission_notice
              else emit kind arguments
            end
        | Function_call_output { call_id = Some call_id; output_text; _ }
        | Custom_tool_call_output { call_id; output_text; _ } ->
            if options.include_tool_outputs then begin
              let known = List.assoc_opt call_id !tool_names_by_call_id in
              let selected_exec =
                (match known with
                 | None -> true
                 | Some ("exec", None) -> true
                 | Some ("exec", Some ("" | "functions")) -> true
                 | Some _ -> false)
                && (match item with
                    | Custom_tool_call_output _ -> true
                    | _ -> false)
                && (match is_selected_exec_output with
                    | Some select -> select envelope
                    | None -> false)
              in
              let kind =
                if selected_exec then T.Kind_selected_exec_output
                else
                  match known with
                  | Some (name, namespace)
                    when is_node_repl_backed_tool
                           ~is_server:history.sh_is_node_repl_backed_server
                           name namespace ->
                      T.Kind_node_repl_tool_output
                        (Printf.sprintf "tool %s result" name)
                  | Some (name, _) ->
                      T.Kind_tool_output
                        (Printf.sprintf "tool %s result" name)
                  | None -> T.Kind_tool_output "tool result"
              in
              match output_text with
              | Some text -> emit kind text
              | None -> ()
            end
        | Function_call_output
            { call_id = None; name = Some name; namespace; output_text; _ } ->
            if options.include_tool_outputs then
              let role =
                match namespace with
                | Some namespace ->
                    Printf.sprintf "tool %s.%s result" namespace name
                | None -> Printf.sprintf "tool %s result" name
              in
              emit (T.Kind_tool_output role)
                (match output_text with
                 | Some text -> text
                 | None -> "[non-text output]")
        | Reasoning { summary; content; _ } ->
            if options.include_reasoning then
              let texts =
                summary
                @ (match content with Some texts -> texts | None -> [])
              in
              emit T.Kind_reasoning
                (String.concat "\n"
                   (List.filter (fun text -> trim text <> "") texts))
        | Local_shell_call { action_json; _ } ->
            if options.include_tool_calls then
              (match action_json with
               | Some text -> emit (T.Kind_tool_call "tool shell call") text
               | None -> ())
        | Web_search_call { action_json; _ } ->
            if options.include_tool_calls then
              (match action_json with
               | Some text ->
                   emit (T.Kind_tool_call "tool web_search call") text
               | None -> ())
        | Function_call_output { call_id = None; name = None; _ }
        | Compaction_item _ | Context_compaction_item _
        | Compaction_trigger_item | Other_item _ -> ()
      end)
    history.sh_items;
  let entries = List.rev !entries in
  (* Ambiguous or omitted source evidence cannot identify a
     particular wrapper. *)
  if !enclosing_invocations = 1 then
    match !enclosing_invocation_entry with
    | Some index ->
        List.mapi
          (fun i (entry : T.transcript_entry) ->
            if i = index then
              match entry.T.kind with
              | T.Kind_tool_call label ->
                  { entry with T.kind = T.Kind_enclosing_tool_call label }
              | _ -> entry
            else entry)
          entries
    | None -> entries
  else entries

(* collect_transcript: no proposed/enclosing call, no selected-exec
   predicate. *)
let collect_transcript history config =
  collect_transcript_for_review history config ~proposed_call_id:None
    ~enclosing_invocation_id:None ~is_selected_exec_output:None

let conversation_transcript_section_scope = T.Scope_shared

(* ConversationTranscriptSection::contribute *)
let conversation_transcript_section_contribute history config
    ~planned_native_call_id ~enclosing_invocation_id
    ~is_selected_exec_output =
  collect_transcript_for_review history config
    ~proposed_call_id:planned_native_call_id ~enclosing_invocation_id
    ~is_selected_exec_output
