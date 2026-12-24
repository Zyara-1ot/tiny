let is_digit c =
  match c with
  | '0'..'9' -> true
  | _ -> false

let is_letter c =
  match c with
  | 'a'..'z' | 'A'..'Z' | '_' -> true
  | _ -> false

type kind =
  | Number of float
  | Name of string
  | Var | Print
  | Plus | Minus | Star | Slash | At | Equal
  | LeftParen | RightParen | Semicolon
  | LeftBracket | RightBracket | Comma | Dot
  | End

type token = { kind : kind; line : int; col : int }

let is_word c = is_letter c || is_digit c

let rec skip_while test src i =
  if i < String.length src && test src.[i] then skip_while test src (i + 1)
  else i

(* where does the number that begins at start end? handles 12 and 2.5 *)
let number_end src start =
  let i = skip_while is_digit src start in
  if i + 1 < String.length src && src.[i] = '.' && is_digit src.[i + 1]
  then skip_while is_digit src (i + 1)
  else i

let word_kind text =
  match text with
  | "var" -> Var
  | "print" -> Print
  | _ -> Name text

let symbol_kind c =
  match c with
  | '+' -> Some Plus
  | '-' -> Some Minus
  | '*' -> Some Star
  | '/' -> Some Slash
  | '@' -> Some At
  | '=' -> Some Equal
  | '(' -> Some LeftParen
  | ')' -> Some RightParen
  | ';' -> Some Semicolon
  | '[' -> Some LeftBracket
  | ']' -> Some RightBracket
  | ',' -> Some Comma
  | '.' -> Some Dot
  | _ -> None

(* stop with the caret error *)
let fail_at src line line_start i =
  let line_end = skip_while (fun c -> c <> '\n') src line_start in
  let text = String.sub src line_start (line_end - line_start) in
  let col = i - line_start + 1 in
  failwith
    (Printf.sprintf "error at %d:%d: unexpected character '%c'\n%s\n%s^"
       line col src.[i] text (String.make (col - 1) ' '))

let tokenize src =
  let rec go i line line_start =
    let here k = { kind = k; line = line; col = i - line_start + 1 } in
    if i >= String.length src then [here End]
    else
      match src.[i] with
      | ' ' | '\t' | '\r' -> go (i + 1) line line_start
      | '\n' -> go (i + 1) (line + 1) (i + 1)
      | c when is_digit c ->
        let stop = number_end src i in
        let text = String.sub src i (stop - i) in
        here (Number (float_of_string text)) :: go stop line line_start
      | c when is_letter c ->
        let stop = skip_while is_word src i in
        let text = String.sub src i (stop - i) in
        here (word_kind text) :: go stop line line_start
      | c ->
        (match symbol_kind c with
         | Some k -> here k :: go (i + 1) line line_start
         | None -> fail_at src line line_start i)
  in
  go 0 1 0

let kind_name k =
  match k with
  | Number v -> Printf.sprintf "Number %g" v
  | Name s -> "Name " ^ s
  | Var -> "Var"
  | Print -> "Print"
  | Plus -> "Plus"
  | Minus -> "Minus"
  | Star -> "Star"
  | Slash -> "Slash"
  | At -> "At"
  | Equal -> "Equal"
  | LeftParen -> "LeftParen"
  | RightParen -> "RightParen"
  | Semicolon -> "Semicolon"
  | LeftBracket -> "LeftBracket"
  | RightBracket -> "RightBracket"
  | Comma -> "Comma"
  | Dot -> "Dot"
  | End -> "End"

let show t = Printf.sprintf "%d:%d %s" t.line t.col (kind_name t.kind)
