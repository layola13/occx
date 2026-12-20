(* Minimal JSON for ocmini (no core library link). *)
type t =
  | Null
  | Bool of bool
  | Num of float
  | Str of string
  | Arr of t list
  | Obj of (string * t) list

exception Parse_error of string

let parse s =
  let n = String.length s in
  let pos = ref 0 in
  let peek () = if !pos < n then s.[!pos] else '\000' in
  let skip () =
    while
      !pos < n
      && (s.[!pos] = ' ' || s.[!pos] = '\t' || s.[!pos] = '\n'
         || s.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect c =
    skip ();
    if peek () <> c then raise (Parse_error ("expected " ^ String.make 1 c));
    incr pos
  in
  let utf8 buf cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else if cp < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
    end
  in
  let parse_string () =
    expect '"';
    let buf = Buffer.create 64 in
    let rec go () =
      if !pos >= n then raise (Parse_error "unterminated string");
      match s.[!pos] with
      | '"' -> incr pos
      | '\\' ->
          incr pos;
          if !pos >= n then raise (Parse_error "bad escape");
          (match s.[!pos] with
           | '"' -> Buffer.add_char buf '"'
           | '\\' -> Buffer.add_char buf '\\'
           | '/' -> Buffer.add_char buf '/'
           | 'b' -> Buffer.add_char buf '\b'
           | 'f' -> Buffer.add_char buf '\012'
           | 'n' -> Buffer.add_char buf '\n'
           | 'r' -> Buffer.add_char buf '\r'
           | 't' -> Buffer.add_char buf '\t'
           | 'u' ->
               let hex () =
                 if !pos + 4 >= n then raise (Parse_error "bad \\u");
                 let v =
                   int_of_string ("0x" ^ String.sub s (!pos + 1) 4)
                 in
                 pos := !pos + 4;
                 v
               in
               let cp = hex () in
               if cp >= 0xd800 && cp < 0xdc00 then begin
                 (* surrogate pair *)
                 if
                   !pos + 2 < n && s.[!pos + 1] = '\\' && s.[!pos + 2] = 'u'
                 then begin
                   pos := !pos + 2;
                   let lo = hex () in
                   utf8 buf
                     (0x10000 + ((cp - 0xd800) lsl 10) + (lo - 0xdc00))
                 end
                 else utf8 buf 0xfffd
               end
               else utf8 buf cp
           | _ -> raise (Parse_error "bad escape"));
          incr pos;
          go ()
      | c ->
          Buffer.add_char buf c;
          incr pos;
          go ()
    in
    go ();
    Buffer.contents buf
  in
  let rec value () =
    skip ();
    match peek () with
    | '{' ->
        incr pos;
        skip ();
        if peek () = '}' then begin
          incr pos;
          Obj []
        end
        else
          let rec items acc =
            skip ();
            let k = parse_string () in
            expect ':';
            let v = value () in
            skip ();
            match peek () with
            | ',' ->
                incr pos;
                items ((k, v) :: acc)
            | '}' ->
                incr pos;
                Obj (List.rev ((k, v) :: acc))
            | _ -> raise (Parse_error "expected , or }")
          in
          items []
    | '[' ->
        incr pos;
        skip ();
        if peek () = ']' then begin
          incr pos;
          Arr []
        end
        else
          let rec items acc =
            let v = value () in
            skip ();
            match peek () with
            | ',' ->
                incr pos;
                items (v :: acc)
            | ']' ->
                incr pos;
                Arr (List.rev (v :: acc))
            | _ -> raise (Parse_error "expected , or ]")
          in
          items []
    | '"' -> Str (parse_string ())
    | 't' ->
        if String.sub s !pos 4 = "true" then begin
          pos := !pos + 4;
          Bool true
        end
        else raise (Parse_error "bad literal")
    | 'f' ->
        if String.sub s !pos 5 = "false" then begin
          pos := !pos + 5;
          Bool false
        end
        else raise (Parse_error "bad literal")
    | 'n' ->
        if String.sub s !pos 4 = "null" then begin
          pos := !pos + 4;
          Null
        end
        else raise (Parse_error "bad literal")
    | _ ->
        let start = !pos in
        while
          !pos < n
          &&
          (let c = s.[!pos] in
           (c >= '0' && c <= '9')
           || c = '-' || c = '+' || c = '.' || c = 'e' || c = 'E')
        do
          incr pos
        done;
        if start = !pos then raise (Parse_error "bad value");
        Num (float_of_string (String.sub s start (!pos - start)))
  in
  let v = value () in
  skip ();
  v

let parse_opt s = try Some (parse s) with _ -> None

let escape buf s =
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"'

let to_string t =
  let buf = Buffer.create 256 in
  let rec go = function
    | Null -> Buffer.add_string buf "null"
    | Bool b -> Buffer.add_string buf (if b then "true" else "false")
    | Num f ->
        if f = Float.floor f && Float.abs f < 1e15 then
          Buffer.add_string buf (Printf.sprintf "%.0f" f)
        else Buffer.add_string buf (Printf.sprintf "%g" f)
    | Str s -> escape buf s
    | Arr xs ->
        Buffer.add_char buf '[';
        List.iteri
          (fun i x ->
            if i > 0 then Buffer.add_char buf ',';
            go x)
          xs;
        Buffer.add_char buf ']'
    | Obj kvs ->
        Buffer.add_char buf '{';
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_char buf ',';
            escape buf k;
            Buffer.add_char buf ':';
            go v)
          kvs;
        Buffer.add_char buf '}'
  in
  go t;
  Buffer.contents buf

let field name = function
  | Obj kvs -> List.assoc_opt name kvs
  | _ -> None

let as_string = function Str s -> Some s | _ -> None
let as_list = function Arr xs -> xs | _ -> []
