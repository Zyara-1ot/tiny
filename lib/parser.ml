open Ast

(* the next token, without using it *)
let peek p =
  match !p with
  | t :: _ -> t
  | [] -> failwith "no tokens"

(* only its kind *)
let next p = (peek p).Lexer.kind

(* use one token *)
let advance p = p := List.tl !p

let fail p what =
  let t = peek p in
  failwith (Printf.sprintf "error at %d:%d: expected %s"
              t.Lexer.line t.Lexer.col what)

let expect p k what =
  if next p = k then advance p else fail p what

(* one or more items with commas between them; item reads one of them *)
let rec comma_list p item =
  let first = item p in
  if next p = Lexer.Comma then begin
    advance p;
    first :: comma_list p item
  end
  else [first]

let rec expr p = more_terms p (term p)

and more_terms p left =
  match next p with
  | Lexer.Plus -> advance p; more_terms p (Binary ('+', left, term p))
  | Lexer.Minus -> advance p; more_terms p (Binary ('-', left, term p))
  | _ -> left

and term p = more_factors p (unary p)

and more_factors p left =
  match next p with
  | Lexer.Star -> advance p; more_factors p (Binary ('*', left, unary p))
  | Lexer.Slash -> advance p; more_factors p (Binary ('/', left, unary p))
  | Lexer.At -> advance p; more_factors p (Binary ('@', left, unary p))
  | _ -> left

and unary p =
  match next p with
  | Lexer.Minus -> advance p; Neg (unary p)
  | _ -> transposes p (primary p)

(* zero or more .T after a value; binds tighter than unary minus *)
and transposes p inner =
  match next p with
  | Lexer.Dot ->
    advance p;
    if next p <> Lexer.Name "T" then fail p "'T' after '.'";
    advance p;
    transposes p (Transpose inner)
  | _ -> inner

and primary p =
  match next p with
  | Lexer.Number v -> advance p; Number v
  | Lexer.Name s -> advance p; Name s
  | Lexer.LeftParen ->
    advance p;
    let inside = expr p in
    expect p Lexer.RightParen "')'";
    inside
  | Lexer.LeftBracket ->
    advance p;
    let rows = comma_list p row in
    expect p Lexer.RightBracket "']'";
    Matrix rows
  | _ -> fail p "a number, a name, '(' or '['"

(* one row, such as [1, 2] *)
and row p =
  expect p Lexer.LeftBracket "'['";
  let cells = comma_list p expr in
  expect p Lexer.RightBracket "']'";
  cells

let statement p =
  match next p with
  | Lexer.Var ->
    advance p;
    (match next p with
     | Lexer.Name name ->
       advance p;
       expect p Lexer.Equal "'='";
       let init = expr p in
       expect p Lexer.Semicolon "';'";
       Var (name, init)
     | _ -> fail p "a name after 'var'")
  | Lexer.Print ->
    advance p;
    let e = expr p in
    expect p Lexer.Semicolon "';'";
    Print e
  | _ ->
    let e = expr p in
    expect p Lexer.Semicolon "';'";
    ExprStmt e

let rec program p =
  if next p = Lexer.End then []
  else
    let s = statement p in
    s :: program p
