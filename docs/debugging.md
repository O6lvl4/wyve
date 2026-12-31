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

- An array shows what is in it, and a string its characters. Of a string these are a copy, made when the variable gets its
  value: up to 1024, and none after a character 0.
- An object shows its properties, and `p team->balls->elements[0]` goes on into one of them: to C an object is a pointer.
  An array of objects shows `elements` and `count`, and `parray 3 team->balls->elements` as many as you ask for. A string in
  an object shows its characters without an end: `(length = 3, characters = "red…")`.
- A `weak` property, and one whose type is a protocol, is not shown.
- What the compiler made for itself is not listed.
- A string within a struct shows its length, and not its characters: give it a name, `String *name = b.name;`, to see them.
- A variable is there from the start of its method, and 0 until it gets its value.
- Methods with `@outer`, `@product`, `@transpose` or `@scan`, and the language's own, have no lines.
