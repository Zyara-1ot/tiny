# tiny

A small matrix language written from scratch in OCaml: hand-written lexer,
recursive-descent parser, and strided matrices, so `A.T` copies no data.
Results are tested against NumPy. The first CUDA kernels, including one that
reads the same strided layout, are in `gpu/`; they are not connected to the
language yet.

```
var A = [[1, 2], [3, 4]];
var C = A @ A + A;
print C;
```

```
[[8, 12],
 [18, 26]]
```

## What the language does

- Variables: `var x = 3;`
- Printing: `print x;`
- Arithmetic: `+ - * /`, unary minus and parentheses
- Matrices: `[[1, 2], [3, 4]]`
- Matrix multiplication: `A @ B`
- Transpose: `A.T` (swaps the strides, copies nothing)
- Syntax errors show the line and column:

```
error at 1:11: unexpected character '$'
var x = 2 $ 3;
          ^
```

Every value is a 2D matrix of 64-bit floats. A plain number is a 1x1 matrix.
`+ - * /` work element by element and need both sides to have the same shape.

## How it works

    source text -> lexer -> parser -> tree -> interpreter -> result

| File | Job |
|---|---|
| `lib/lexer.ml` | turns text into tokens |
| `lib/parser.ml` | turns tokens into a tree (recursive descent) |
| `lib/ast.ml` | the tree's types |
| `lib/interp.ml` | walks the tree and computes values |
| `lib/tensor.ml` | matrices with strides; transpose and slice copy nothing |
| `bin/main.ml` | reads a program from standard input and runs it |

## Build and run

Needs OCaml 4.14 or newer, and dune.

```
dune build
echo 'var x = 3; print x * x + 1;' | dune exec bin/main.exe
```

## Tests

Needs Python 3 and NumPy. Run from the project folder, after `dune build`:

```
python3 test/test_ops.py
python3 test/test_lang.py
```

These compare the matrix operations, and programs that use `@`, `+`, `-` and
`.T`, with NumPy on random inputs.

## GPU kernels

`gpu/` has three CUDA kernels: vector add, SAXPY, and a 2D add that reads its
inputs through strides. Their results match the CPU, and `compute-sanitizer`
(memcheck and initcheck) reports 0 errors on a Colab T4.

```
cd gpu
nvcc -std=c++17 test_kernels.cu -o test_kernels
./test_kernels
```

The language does not use these kernels yet. It runs on the CPU only.

## Not supported yet

- Shapes that differ, such as `A * 2` when `A` is a matrix
- Slices in the language (`lib/tensor.ml` has them)
- Running programs on the GPU
- Loops, `if`, functions and classes
