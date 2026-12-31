# Xcode

```console
$ wyvec xcode saxpy.wyv -o Saxpy.xcodeproj
$ open Saxpy.xcodeproj        # and press ⌘R
```

A file with `int main(void)` becomes a program by itself. For any other, `Saxpy/main.swift` is made
too, and calls the first function that takes only plain values and arrays. It is yours to change:
`wyvec` never writes over it.

The `.wyv` file stays where it is, and the project refers to it. Each build makes its object and its
C header anew, and Swift sees the header. Errors appear at their line in the `.wyv` file. A change to
an imported file builds again too, also of one that is imported since. The editor finds the definitions in
a new file once the first command above has run again: it adds and removes files in the project, and leaves the rest as it is.

The project runs the `wyvec` that made it. If that moves, change `WYVEC` in the build settings.

## The editor

Completion and jumping to definitions work through Objective-C, whose syntax Wyve has: the project
has a second target, `WyveEditor`, that is never built and leads Xcode's index to the `.wyv` files.
They must be in no other target, or the editor asks that one how to read them and learns nothing.
What is not Objective-C it reads less well:

- a method that returns a struct where it is called, `faster` in `[ball faster]`; what is around it is found
- a field or method of what a dictionary holds, `ages[@"ann"].years`, and of an element of an array of a `typedef struct`.
  Of an array it works if the struct has an `@interface`: `balls[i].speed`, `[balls[i] moveBy:dt]`
- an array of numbers written in place and used at once, `[@[1, 2] mutableCopy]`

Xcode shows no errors while you type. They come with a build.

So new syntax has to be something clang can parse as Objective-C. A test has clang read the examples
and the tests, and fails on a syntax error.

## Breakpoints

In the Debug configuration, which ⌘R uses, the debugger stops in `.wyv` files and shows variables: [Debugging](debugging.md).
Nothing is optimized there, so measure times in Release. A project made by an older `wyvec` has to be made again for this, and to see a new `#import` when it builds.

To use Wyve in a project of your own, copy the build phase "Compile Wyve" from one made like this,
link the object it makes, and set `WYVEC`, `ENABLE_USER_SCRIPT_SANDBOXING = NO` and, for Swift, `SWIFT_OBJC_BRIDGING_HEADER`.
