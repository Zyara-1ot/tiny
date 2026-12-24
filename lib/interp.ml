open Ast

let rec eval env e =
  match e with
  | Number v -> Tensor.make [|v|] 1 1
  | Name s ->
    (match Hashtbl.find_opt env s with
     | Some v -> v
     | None -> failwith ("undefined variable '" ^ s ^ "'"))
  | Neg inner -> Tensor.negate (eval env inner)
  | Transpose inner -> Tensor.transpose (eval env inner)
  | Matrix rows ->
    let cols = List.length (List.hd rows) in
    if List.exists (fun r -> List.length r <> cols) rows then
      failwith "every row must have the same number of cells";
    let cell e =
      let t = eval env e in
      if t.Tensor.rows <> 1 || t.Tensor.cols <> 1 then
        failwith "each cell must be a single number";
      Tensor.at t 0 0
    in
    let numbers = List.map cell (List.concat rows) in
    Tensor.make (Array.of_list numbers) (List.length rows) cols
  | Binary (op, l, r) ->
    let a = eval env l in
    let b = eval env r in
    (match op with
     | '+' -> Tensor.elementwise ( +. ) a b
     | '-' -> Tensor.elementwise ( -. ) a b
     | '*' -> Tensor.elementwise ( *. ) a b
     | '/' -> Tensor.elementwise ( /. ) a b
     | '@' -> Tensor.matmul a b
     | _ -> failwith "unknown operator")

let run env s =
  match s with
  | Var (name, init) -> Hashtbl.replace env name (eval env init)
  | Print e -> print_endline (Tensor.to_string (eval env e))
  | ExprStmt e -> ignore (eval env e)
