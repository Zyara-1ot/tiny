type expr =
  | Number of float
  | Name of string
  | Neg of expr
  | Transpose of expr          (* A.T *)
  | Binary of char * expr * expr
  | Matrix of expr list list   (* a list of rows *)

(* tree back to text, with ( ) around every operator *)
let rec to_source e =
  match e with
  | Number v -> Printf.sprintf "%g" v
  | Name s -> s
  | Neg inner -> "(-" ^ to_source inner ^ ")"
  | Transpose inner -> to_source inner ^ ".T"
  | Binary (op, l, r) ->
    Printf.sprintf "(%s %c %s)" (to_source l) op (to_source r)
  | Matrix rows ->
    let row cells = "[" ^ String.concat ", " (List.map to_source cells) ^ "]" in
    "[" ^ String.concat ", " (List.map row rows) ^ "]"

type stmt =
  | Var of string * expr       (* var x = 3; *)
  | Print of expr              (* print x; *)
  | ExprStmt of expr           (* x + 1; *)

let stmt_to_source s =
  match s with
  | Var (name, init) -> Printf.sprintf "var %s = %s;" name (to_source init)
  | Print e -> Printf.sprintf "print %s;" (to_source e)
  | ExprStmt e -> to_source e ^ ";"
