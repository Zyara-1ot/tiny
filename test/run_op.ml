open Lang.Tensor

let read_tensor rows cols =
  make (Array.init (rows * cols) (fun _ -> Scanf.scanf " %f" (fun x -> x)))
    rows cols

let compute op a b =
  match op with
  | '+' -> elementwise ( +. ) a b
  | '-' -> elementwise ( -. ) a b
  | '*' -> elementwise ( *. ) a b
  | '/' -> elementwise ( /. ) a b
  | 'T' -> transpose a
  | 'S' -> slice a 1 a.rows 1 a.cols
  | 'E' -> expand_rows (slice a 0 1 0 a.cols) a.rows
  | 'V' -> elementwise ( +. ) (slice a 1 a.rows 1 a.cols)
                              (slice b 1 b.rows 1 b.cols)
  | 'N' -> negate a
  | '@' -> matmul a (transpose b)
    | 'W' -> let s = slice a 1 a.rows 0 a.cols in    (* drop the first row *)
           slice s 0 s.rows 1 s.cols               (* then drop the first column *)

  | _ -> failwith "unknown op"

let () =
  let op, rows, cols = Scanf.scanf " %c %d %d" (fun o r c -> (o, r, c)) in
  let a = read_tensor rows cols in
  let b = read_tensor rows cols in
  let c = compute op a b in
  Printf.printf "%d %d\n" c.rows c.cols;
  for i = 0 to c.rows - 1 do
    for j = 0 to c.cols - 1 do
      Printf.printf "%.17g\n" (at c i j)
    done
  done
