# Xcode

```console
$ wyvec xcode saxpy.wyv -o Saxpy.xcodeproj
$ open Saxpy.xcodeproj        # and press ⌘R
```

A file with `int main(void)` becomes a program by itself. For any other, `Saxpy/main.swift` is made
too, and calls the first function that takes only plain values and arrays. It is yours to change:
`wyvec` never writes over it, nor over a project that is there already.

The `.wyv` file stays where it is, and the project refers to it. Each build makes its object and its
C header anew, and Swift sees the header. Errors appear at their line in the `.wyv` file. A change to
an imported file builds again too; after adding an `#import`, remove the project and make it again.

The project runs the `wyvec` that made it. If that moves, change `WYVEC` in the build settings.

## The editor

Completion and jumping to definitions work through Objective-C, whose syntax Wyve has: the project
has a second target, `WyveEditor`, that is never built and leads Xcode's index to the `.wyv` files.
They must be in no other target, or the editor asks that one how to read them and learns nothing.
What is not Objective-C it reads less well:

- the type of a `@noalias` parameter
- the fields and methods of an element, as in `balls[i].speed` of a `WYVArray` or `[balls[i] moveBy:dt]`
- a variable that is an array of numbers, `WYVArray<int> *xs`, where it is used
- a property by its name with a `_`, as `_balance`; `self.balance` works

Xcode shows no errors while you type. They come with a build.

So new syntax has to be something clang can parse as Objective-C. A test has clang read the examples
and the tests, and fails on a syntax error. The one exception today is `@noalias` with `@align`.

Not there yet: breakpoints in `.wyv` files.

To use Wyve in a project of your own, copy the build phase "Compile Wyve" from one made like this,
link the object it makes, and set `WYVEC`, `ENABLE_USER_SCRIPT_SANDBOXING = NO` and, for Swift, `SWIFT_OBJC_BRIDGING_HEADER`.
