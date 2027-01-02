# Debugging

## Why it was stopped

A program made by `wyvec exe` or `wyvec run` says it by itself when a check stops it, with `--debug` and without:

```
balls.wyv:14: the program was stopped: there is nothing at this place of the array or string
```

The line is where the statement begins: [more about it](language.md#when-a-check-stops-the-program). What it cannot say:

- In a method of the language, such as `substringFromIndex:`, it names that method, and not the line of yours that called it. A debugger shows that.
- Where two checks on one line ask different things, it gives both reasons. One for each would make short loops a third slower.
- On a thread of a parallel loop it does not see that the stack is used up. The program ends there with a memory fault.

## With a debugger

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
- A check that fails says why, and stops the program on its line. In a method of the language, one or more `up` lead to the line of yours that called it.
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
