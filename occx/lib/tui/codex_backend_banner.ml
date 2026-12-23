(* Backend banner presentation semantics, round 13.

   Upstream: codex-rs/tui at 52baeae, src/backend_banners.rs
   (BackendBanner payload, bounded parse), render.rs
   (actionable_banner: reset-time substitution, control-char
   scrub, CTA filtering, dismissal), actions.rs
   (resolve_action CTA mapping).  The backend owns
   eligibility, copy, actions and ordered model fallback;
   the TUI only bounds, scrubs and maps to existing CLI
   actions / browser destinations.  Semantics only: JSON is
   modelled as a value, URLs go through the transcribed
   WHATWG parser, nothing opens a browser, per hard rule.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ has no backend banners; the inline
   banner/picker surface is lib/tui_dialog.ml at wiring.
   Reused in code: Codex_url_whatwg parse/serialize/host_str
   (round 10), Codex_fuzzy_match codepoints for control-char
   classification.  Estimate: 0 lines moved. *)

module U = Codex_url_whatwg

let luna_reserve_banner = "luna_reserve"
let luna_reserve_recovery_view_id = "luna-reserve-recovery"

let usage_url = "https://chatgpt.com/settings/usage"
let workspace_usage_url = "https://chatgpt.com/admin/usage-limits/workspace"

(* ---- payload ---- *)

type presentation = Inline | Dismissible
(* serde snake_case, default Inline; unknown values fail the
   whole deserialize (parse returns None). *)

type cta = { action : string; label : string }

type banner = {
  banner_type : string;
  title : string;
  description : string;
  ctas : cta list;
  reset_at : int option; (* epoch seconds *)
  model_slug : string option;
  blocked_model_slug : string option;
  fallback_model_slugs : string list; (* serde default [] *)
  presentation : presentation; (* serde default Inline *)
  request_url : string option;
  account_id : string; (* serde skip: filled locally, never wire *)
  plan_is_workspace : bool; (* PlanType::is_workspace_account *)
  plan_is_plus_or_pro_lite : bool;
  plan_is_pro_lite : bool;
  has_plan : bool;
}

(* Rust str::lines().count(): splits on \n, strips a trailing
   \r per line, final newline does not add a line, empty
   string counts 0. *)
let lines_count s =
  if s = "" then 0
  else
    let n = ref 1 in
    String.iter (fun c -> if c = '\n' then incr n) s;
    if s.[String.length s - 1] = '\n' then !n - 1 else !n

let is_control_cp cp = cp < 0x20 || (cp >= 0x7f && cp <= 0x9f)

let has_control s =
  List.exists is_control_cp (Codex_fuzzy_match.codepoints s)

let trim s =
  let is_ws = function ' ' | '\t' | '\n' | '\r' | '\x0c' -> true | _ -> false in
  let i = ref 0 and j = ref (String.length s) in
  while !i < !j && is_ws s.[!i] do incr i done;
  while !j > !i && is_ws s.[!j - 1] do decr j done;
  String.sub s !i (!j - !i)

(* valid_slug: non-blank after trim, <= 256 BYTES (len() is
   bytes), no control chars anywhere. *)
let valid_slug slug =
  trim slug <> "" && String.length slug <= 256 && not (has_control slug)

(* parse(): deserialize, then bound.  Bounds are byte lengths
   and line counts; title must be non-blank.  Note what is
   NOT bounded here: banner_type, model_slug, request_url,
   CTA label/action (label bounds apply at render), reset_at
   range (invalid timestamps just drop the reset time). *)
let parse_bounds_ok b =
  String.length b.title <= 1024
  && String.length b.description <= 4096
  && List.length b.ctas <= 8
  && trim b.title <> ""
  && lines_count b.title <= 3
  && lines_count b.description <= 12
  && (match b.blocked_model_slug with
      | None -> true
      | Some slug -> valid_slug slug)
  && List.length b.fallback_model_slugs <= 16
  && List.for_all valid_slug b.fallback_model_slugs

let parse = function
  | None -> None (* deserialize failure *)
  | Some b -> if parse_bounds_ok b then Some b else None

(* ---- CTA action resolution (actions.rs) ---- *)

type banner_action =
  | Open_url of string
  | Notify_owner of [ `Credits | `Usage_limit ]
  | Reset_usage

(* request_increase with a request_url: parse, require
   http/https, a host, empty username and no password; the
   RESERIALIZED url is opened (normalisation applies).  Any
   failure drops the CTA entirely (None), it does not fall
   back to notify-owner -- that fallback is only for a
   missing request_url. *)
let resolve_request_increase banner =
  match banner.request_url with
  | None -> Some (Notify_owner `Usage_limit)
  | Some destination -> (
      match U.parse destination with
      | Error _ -> None
      | Ok url ->
          if
            (url.U.scheme <> "https" && url.U.scheme <> "http")
            || U.host_str url = None || url.U.username <> ""
            || url.U.password <> None
          then None
          else Some (Open_url (U.serialize url)))

(* open_pricing_dialog destination construction: base
   https://chatgpt.com/ with cta_tab=personal,
   highlight_plan=pro for Plus/ProLite else plus,
   pro_variant=2x additionally for ProLite, fragment
   pricing.  Query pair order is insertion order. *)
let pricing_dialog_url banner =
  let target = if banner.plan_is_plus_or_pro_lite then "pro" else "plus" in
  "https://chatgpt.com/?cta_tab=personal&highlight_plan=" ^ target
  ^ (if banner.plan_is_pro_lite then "&pro_variant=2x" else "")
  ^ "#pricing"

(* resolve_action, exact match order:
   1. notify_owner/contact_owner -> NotifyOwner(Credits)
   2. request_increase -> request_url gate or
      NotifyOwner(UsageLimit)
   3. reset_usage -> ResetUsage (picker + explicit
      confirmation stay in front of consuming a reset)
   4. destination table; add_credits/buy_credits route to
      admin billing for workspace accounts, else usage page
      with credits_modal; view_usage/request_increase_usage_
      settings suppressed when member usage is hidden;
      unknown actions (incl. desktop-only referral/premium
      dialogs) -> None.
   5. any destination whose path starts /admin/ gets
      account_id appended as a query pair, and is dropped
      entirely when account_id is empty. *)
let resolve_action ~member_usage_hidden banner action =
  match action with
  | "notify_owner" | "contact_owner" -> Some (Notify_owner `Credits)
  | "request_increase" -> resolve_request_increase banner
  | "reset_usage" -> Some Reset_usage
  | _ -> (
      let destination =
        match action with
        | ("add_credits" | "buy_credits") when banner.plan_is_workspace ->
            Some "https://chatgpt.com/admin/billing?codex_credit_action=add_credits"
        | "add_credits" | "buy_credits" ->
            Some (usage_url ^ "?credits_modal=true")
        | "buy_reset" -> Some "https://chatgpt.com/codex/purchase/reset"
        | ("view_usage" | "request_increase_usage_settings")
          when not member_usage_hidden ->
            Some usage_url
        | "view_workspace_usage" | "increase_spend_cap" ->
            Some workspace_usage_url
        | "open_plus_pricing_web" -> Some "https://chatgpt.com/explore/plus"
        | "open_pro_pricing_web" -> Some "https://chatgpt.com/explore/pro"
        | "open_pricing_dialog" -> Some (pricing_dialog_url banner)
        | _ -> None
      in
      match destination with
      | None -> None
      | Some dest -> (
          match U.parse dest with
          | Error _ -> None
          | Ok url ->
              let path = "/" ^ String.concat "/" url.U.path in
              if String.length path >= 7 && String.sub path 0 7 = "/admin/"
              then
                if banner.account_id = "" then None
                else
                  let sep = if url.U.query = None then "?" else "&" in
                  let base = U.serialize url in
                  (* fragment, if any, stays last: destinations in
                     the table carry none on /admin/ paths *)
                  Some
                    (Open_url
                       (base ^ sep ^ "account_id=" ^ banner.account_id))
              else Some (Open_url (U.serialize url))))

(* AppEvent each action sends on select. *)
let action_event = function
  | Open_url url -> "OpenUrlInBrowser(" ^ url ^ ")"
  | Notify_owner `Credits -> "SendAddCreditsNudgeEmail(Credits)"
  | Notify_owner `Usage_limit -> "SendAddCreditsNudgeEmail(UsageLimit)"
  | Reset_usage -> "OpenRateLimitResetCredits"

(* ---- render (render.rs) ---- *)

type actionable_banner = {
  title : string;
  description : string;
  actions : (string * string) list; (* label, AppEvent *)
  dismissal : [ `Dismissible | `Persistent ];
}

(* Copy scrub: control chars removed except '\n' (tabs and
   \r go too), then every "{time}" placeholder replaced by
   the formatted reset time when reset_at is a valid
   timestamp; without one the placeholder stays literal.
   Replacement is plain string replace-all, after scrubbing,
   in both title and description. *)
let scrub_copy ~reset_time text =
  let buf = Buffer.create (String.length text) in
  List.iter
    (fun cp ->
      if (not (is_control_cp cp)) || cp = 0x0a then
        Codex_fuzzy_match.encode_cp buf cp)
    (Codex_fuzzy_match.codepoints text);
  let text = Buffer.contents buf in
  match reset_time with
  | None -> text
  | Some reset ->
      let needle = "{time}" in
      let nl = String.length needle in
      let buf = Buffer.create (String.length text) in
      let i = ref 0 in
      while !i < String.length text do
        if
          !i + nl <= String.length text
          && String.sub text !i nl = needle
        then begin
          Buffer.add_string buf reset;
          i := !i + nl
        end
        else begin
          Buffer.add_char buf text.[!i];
          incr i
        end
      done;
      Buffer.contents buf

(* CTA render filter: label non-blank, <= 256 bytes, no
   control chars, and action resolves.  Order preserved,
   duplicates kept.  dismiss_on_select is false for banner
   actions (the banner stays until dismissed/acted through
   its own flow). *)
let cta_renderable ~member_usage_hidden banner cta =
  trim cta.label <> ""
  && String.length cta.label <= 256
  && not (has_control cta.label)
  && resolve_action ~member_usage_hidden banner cta.action <> None

let actionable_banner ~member_usage_hidden ~reset_time (banner : banner) =
  { title = scrub_copy ~reset_time banner.title;
    description = scrub_copy ~reset_time banner.description;
    actions =
      List.filter_map
        (fun cta ->
          if
            trim cta.label = "" || String.length cta.label > 256
            || has_control cta.label
          then None
          else
            Option.map
              (fun a -> (cta.label, action_event a))
              (resolve_action ~member_usage_hidden banner cta.action))
        banner.ctas;
    dismissal =
      (match banner.presentation with
       | Dismissible -> `Dismissible
       | Inline -> `Persistent) }

(* reset_at -> reset_time: DateTime::from_timestamp(secs, 0)
   must succeed (out-of-range drops to None, placeholder
   stays), then format_reset_timestamp in local time with
   the configured clock format.  Formatting itself is the
   status surface's; the gate is pinned here. *)
let reset_time_gate ~timestamp_valid ~formatted =
  if timestamp_valid then Some formatted else None

(* Ordered fallback: fallback_model_slugs order is the
   backend's instruction order and is never re-sorted;
   blocked_model_slug names the model the banner blocks. *)
let fallback_order banner = banner.fallback_model_slugs
