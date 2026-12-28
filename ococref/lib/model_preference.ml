(* model-preference.ts + context/local.tsx: state/model.json
   {recent, favorite, variant} per-model preferences. Variant
   "default" is stored explicitly so it can override an agent's
   configured variant; normalize maps it back to None.

   decodeModelPreference spreads the parsed document
   ({...root, recent, favorite, variant}) and update writes
   {...current, ...patch} with writeJsonAtomic
   (JSON.stringify, compact, no trailing newline), so unknown
   root fields survive a save, known fields keep their file
   position (missing ones append in recent/favorite/variant
   order), and object keys read in JS own-property order:
   canonical array-index keys first ascending, then insertion
   order, a duplicate key keeping its first position and its
   last value (JSON.parse). Numbers re-spell the JS way and a
   non-finite number (1e999) writes back as null. *)

type model = { provider_id : string; model_id : string }

type t = {
  recent : model list;
  favorite : model list;
  variant : (string * string) list;
  extra : (string * Json.t) list; (* unknown root fields, kept *)
  order : string list; (* root key order as written back *)
}

let empty =
  {
    recent = [];
    favorite = [];
    variant = [];
    extra = [];
    order = [ "recent"; "favorite"; "variant" ];
  }

let key model = model.provider_id ^ "/" ^ model.model_id

let normalize_variant = function Some "default" -> None | value -> value

(* JS canonical array index: "0", or a decimal without a leading
   zero below 2^32 - 1. *)
let array_index name =
  let len = String.length name in
  if len = 0 || len > 10 then None
  else if len > 1 && name.[0] = '0' then None
  else if
    not
      (String.for_all (fun c -> c >= '0' && c <= '9') name)
  then None
  else
    match Int64.of_string_opt name with
    | Some value when value < 4294967295L -> Some value
    | _ -> None

let js_order fields =
  let indexed, rest =
    List.partition (fun (name, _) -> array_index name <> None) fields
  in
  List.stable_sort
    (fun (a, _) (b, _) ->
      Int64.compare
        (Option.value (array_index a) ~default:0L)
        (Option.value (array_index b) ~default:0L))
    indexed
  @ rest

(* JSON.parse object: duplicate keys keep the first position and
   the last value. *)
let dedup fields =
  let rec go seen = function
    | [] -> []
    | (name, _) :: rest when List.mem name seen -> go seen rest
    | (name, _) :: rest ->
        let value =
          List.fold_left
            (fun acc (other, value) -> if other = name then value else acc)
            (List.assoc name fields)
            fields
        in
        (name, value) :: go (name :: seen) rest
  in
  js_order (go [] fields)

let rec normalize_json = function
  | Json.Object fields ->
      Json.Object
        (List.map (fun (name, value) -> (name, normalize_json value))
           (dedup fields))
  | Json.Array items -> Json.Array (List.map normalize_json items)
  | Json.Number raw -> (
      match float_of_string_opt raw with
      | Some value when Float.is_finite value ->
          Json.Number (Json.js_number_text value)
      | _ -> Json.Null)
  | value -> value

let decode (json : Json.t) =
  let root =
    match json with Json.Object fields -> dedup fields | _ -> []
  in
  let lookup name = List.assoc_opt name root in
  let models name =
    match lookup name with
    | Some (Json.Array items) ->
        List.filter_map
          (fun item ->
            let fields =
              match item with
              | Json.Object fields -> dedup fields
              | _ -> []
            in
            match
              ( Option.bind (List.assoc_opt "providerID" fields)
                  Json.as_string,
                Option.bind (List.assoc_opt "modelID" fields)
                  Json.as_string )
            with
            | Some provider_id, Some model_id
              when provider_id <> "" && model_id <> "" ->
                Some { provider_id; model_id }
            | _ -> None)
          items
    | _ -> []
  in
  let variant =
    match lookup "variant" with
    | Some (Json.Object fields) ->
        dedup fields
        |> List.filter_map (fun (name, value) ->
               match Json.as_string value with
               | Some value when name <> "" && value <> "" ->
                   Some (name, value)
               | _ -> None)
    | _ -> []
  in
  let known = [ "recent"; "favorite"; "variant" ] in
  {
    recent = models "recent";
    favorite = models "favorite";
    variant;
    extra =
      root
      |> List.filter (fun (name, _) -> not (List.mem name known))
      |> List.map (fun (name, value) -> (name, normalize_json value));
    order =
      List.map fst root
      @ List.filter (fun name -> not (List.mem_assoc name root)) known;
  }

let encode pref =
  let models list =
    Json.Array
      (List.map
         (fun model ->
           Json.Object
             [
               ("providerID", Json.String model.provider_id);
               ("modelID", Json.String model.model_id);
             ])
         list)
  in
  let field name =
    match name with
    | "recent" -> Some (name, models pref.recent)
    | "favorite" -> Some (name, models pref.favorite)
    | "variant" ->
        Some
          ( name,
            Json.Object
              (js_order
                 (List.map
                    (fun (name, value) -> (name, Json.String value))
                    pref.variant)) )
    | _ ->
        Option.map
          (fun value -> (name, value))
          (List.assoc_opt name pref.extra)
  in
  let names =
    pref.order
    @ List.filter
        (fun name -> not (List.mem name pref.order))
        ([ "recent"; "favorite"; "variant" ] @ List.map fst pref.extra)
  in
  Json.Object (js_order (List.filter_map field names))

let file_path () =
  Filename.concat (Platform.Paths.of_env Sys.getenv_opt).Platform.Paths.state
    "model.json"

let load ?path () =
  let path = Option.value path ~default:(file_path ()) in
  try
    let channel = open_in_bin path in
    let text =
      Fun.protect
        ~finally:(fun () -> close_in_noerr channel)
        (fun () -> really_input_string channel (in_channel_length channel))
    in
    match Json.parse text with Ok json -> decode json | Error _ -> empty
  with _ -> empty

let save ?path pref =
  let path = Option.value path ~default:(file_path ()) in
  try
    let dir = Filename.dirname path in
    (* writeText mkdirs recursively *)
    let rec mkdir_p dir =
      if dir <> "" && dir <> "." && not (Sys.file_exists dir) then begin
        mkdir_p (Filename.dirname dir);
        try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ()
      end
    in
    mkdir_p dir;
    let tmp = path ^ ".tmp" in
    let channel = open_out_bin tmp in
    Fun.protect
      ~finally:(fun () -> close_out_noerr channel)
      (fun () -> output_string channel (Json.to_string (encode pref)));
    Unix.rename tmp path
  with _ -> ()

(* context/local.tsx preferredSelection (dialogs/model.rs
   preferred): the saved per-model variant wins -- an explicit
   "default" included, which is why it is stored -- else the
   current agent's configured variant when its model is this one,
   else the config model variant on the same condition. The
   result is normalized ("default" reads as no variant); callers
   with the model's variant list filter to a real variant. *)
let preferred_variant pref ~agent_model ~config_model model =
  let configured = function
    | Some (ref : Model_ref.t)
      when ref.provider_id = model.provider_id
           && ref.model_id = model.model_id ->
        ref.variant
    | _ -> None
  in
  let raw =
    match List.assoc_opt (key model) pref.variant with
    | Some _ as saved -> saved
    | None -> (
        match configured agent_model with
        | Some _ as variant -> variant
        | None -> configured config_model)
  in
  normalize_variant raw

let resolve_variant pref model =
  preferred_variant pref ~agent_model:None ~config_model:None model

let save_variant ?path model value =
  let pref = load ?path () in
  let stored = Option.value (normalize_variant value) ~default:"default" in
  (* saveVariant spreads {...current.variant, [key]: next}: an
     existing key keeps its position, a new one appends. The
     write then goes through patch(), whose variants() drops an
     empty value (model-preference.ts patch/variants; cli-rs
     model_pref.rs update re-sanitizes the staged patch, with a
     test that saving "" leaves variant {}), so saving an empty
     variant removes the model's entry instead of writing "". *)
  let variant =
    if stored = "" then
      List.filter (fun (name, _) -> name <> key model) pref.variant
    else if List.mem_assoc (key model) pref.variant then
      List.map
        (fun (name, value) ->
          if name = key model then (name, stored) else (name, value))
        pref.variant
    else pref.variant @ [ (key model, stored) ]
  in
  save ?path { pref with variant }

let recent_models model recent =
  let seen = Hashtbl.create 16 in
  (model :: recent)
  |> List.filter (fun item ->
         let name = key item in
         if Hashtbl.mem seen name then false
         else begin
           Hashtbl.add seen name ();
           true
         end)
  |> List.filteri (fun i _ -> i < 10)

(* patch() also re-sanitizes recent/favorite through models():
   an entry with an empty provider or model id is dropped on
   write, however it got into the list (addRecent/setFavorite
   of such a model write nothing for it). *)
let sanitized_models models =
  List.filter
    (fun model -> model.provider_id <> "" && model.model_id <> "")
    models

let add_recent ?path model =
  let pref = load ?path () in
  save ?path
    { pref with recent = sanitized_models (recent_models model pref.recent) }

let favorite_models model favorite enabled =
  let current = List.filter (fun item -> key item <> key model) favorite in
  if enabled then model :: current else current

let set_favorite ?path model enabled =
  let pref = load ?path () in
  save ?path
    {
      pref with
      favorite = sanitized_models (favorite_models model pref.favorite enabled);
    }

(* local.model.toggleFavorite: existence reads the provider/model
   pair, not the joined key -- with "a/b"+"c" favorited, toggling
   its key twin "a"+"b/c" turns on (and favorite_models then
   replaces the twin, since its removal is by key) *)
let toggle_favorite ?path model =
  let pref = load ?path () in
  let enabled =
    not
      (List.exists
         (fun item ->
           item.provider_id = model.provider_id
           && item.model_id = model.model_id)
         pref.favorite)
  in
  save ?path
    {
      pref with
      favorite = sanitized_models (favorite_models model pref.favorite enabled);
    };
  enabled
