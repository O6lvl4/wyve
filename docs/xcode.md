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

Not there yet: breakpoints in `.wyv` files, and completion and jumping to definitions in them.

To use Wyve in a project of your own, copy the build rule for `*.wyv` from one made like this,
and set `WYVEC`, `ENABLE_USER_SCRIPT_SANDBOXING = NO` and, for Swift, `SWIFT_OBJC_BRIDGING_HEADER`.
