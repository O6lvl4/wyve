# Debugging

```console
$ wyvec exe ball.wyv --debug -o ball
$ lldb ball
(lldb) b ball.wyv:9
(lldb) run
(lldb) p self.x
```

In [Xcode](xcode.md), the Debug configuration does the same.

`--debug` leaves out all optimization, so such a program is much slower, but it computes the same and has the same checks.
Without `--debug` nothing changes in what is compiled.

- Breakpoints, steps and backtraces go by the lines of the `.wyv` files, in methods, kernels and `main`.
- A check that fails stops the program in `wyve_stop`. The frame above it, one `up`, is the line with the check.
- `p` takes expressions of C: `p b.x`, `p xs[0]`, `p self.hits + 1`. Messages, as `[b moveBy:1]`, it cannot send.

What it shows otherwise than Wyve has it:

- An array is a pointer to its first element, and how much is in it is a variable of its own, `xs.count`.
- A string has `bytes` and `length`. The bytes end at `length`, though the debugger may show more. Of a string that is a
  literal, there may be only the length, and a string within a struct is a number.
- A variable is there from the start of its method, and 0 until it gets its value.
- Methods with `@outer`, `@product`, `@transpose` or `@scan`, and the language's own, have no lines.
