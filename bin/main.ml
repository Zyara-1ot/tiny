let () =
  let src = In_channel.input_all stdin in
  try
    let p = ref (Lang.Lexer.tokenize src) in
    let program = Lang.Parser.program p in
    let env = Hashtbl.create 16 in
    List.iter (fun s -> Lang.Interp.run env s) program
  with Failure msg ->
    prerr_endline msg;
    exit 1
