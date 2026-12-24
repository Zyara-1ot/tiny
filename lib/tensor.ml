type t = {
  data : float array;     (* the flat block *)
  rows : int;             (* how many rows *)
  cols : int;             (* how many columns *)
  row_stride : int;       (* how far to jump to the next row *)
  col_stride : int;       (* how far to jump to the next column *)
  offset : int;           (* where the first element is *)
}

let make data rows cols =
  if Array.length data <> rows * cols then
    failwith "data size does not match shape";
  { data = data; rows = rows; cols = cols;
    row_stride = cols; col_stride = 1; offset = 0 }

let at t i j =
  if i < 0 || i >= t.rows || j < 0 || j >= t.cols then
    failwith "index out of range";
  t.data.(t.offset + i * t.row_stride + j * t.col_stride)

let transpose t =
  { t with rows = t.cols; cols = t.rows;
           row_stride = t.col_stride; col_stride = t.row_stride }

let expand_cols t n =
  if t.cols <> 1 then failwith "expand_cols needs exactly one column";
  { t with cols = n; col_stride = 0 }

let expand_rows t n =
  if t.rows <> 1 then failwith "expand_rows needs exactly one row";
  { t with rows = n; row_stride = 0 }

(* rows r0 up to r1, columns c0 up to c1; r1 and c1 are not included *)
let slice t r0 r1 c0 c1 =
  if r0 < 0 || r0 > r1 || r1 > t.rows || c0 < 0 || c0 > c1 || c1 > t.cols then
    failwith "slice out of range";
  { t with rows = r1 - r0; cols = c1 - c0;
           offset = t.offset + r0 * t.row_stride + c0 * t.col_stride }

(* f i j gives the number for row i, column j *)
let build rows cols f =
  make (Array.init (rows * cols) (fun k -> f (k / cols) (k mod cols))) rows cols

let negate t = build t.rows t.cols (fun i j -> -. (at t i j))

let elementwise f a b =
  if a.rows <> b.rows || a.cols <> b.cols then failwith "shapes do not match";
  build a.rows a.cols (fun i j -> f (at a i j) (at b i j))

let matmul a b =
  if a.cols <> b.rows then
    failwith "matmul: columns of A must equal rows of B";
  let rec sum i j k =
    if k = a.cols then 0.
    else at a i k *. at b k j +. sum i j (k+1)
  in
  build a.rows b.cols (fun i j -> sum i j 0)


let to_string t =
  let row i =
    String.concat ", " (List.init t.cols (fun j -> Printf.sprintf "%.9g" (at t i j)))
  in
  if t.rows = 1 && t.cols = 1 then row 0
  else
    "[" ^ String.concat ",\n " (List.init t.rows (fun i -> "[" ^ row i ^ "]")) ^ "]"
