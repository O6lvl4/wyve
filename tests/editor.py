"""What Xcode's editor makes of a file: it reads with libclang, which goes on after fatal errors.
editor.py <libclang> <file> <flags…> prints the errors; <file>@<text> where the first <text> in it is defined."""
import ctypes as C, sys

class Str(C.Structure): _fields_ = [("data", C.c_void_p), ("flags", C.c_uint)]
class Place(C.Structure): _fields_ = [("data", C.c_void_p * 2), ("int_data", C.c_uint)]
class Cursor(C.Structure): _fields_ = [("kind", C.c_int), ("xdata", C.c_int), ("data", C.c_void_p * 3)]
P, U = C.c_void_p, C.c_uint
L = C.CDLL(sys.argv[1])
for name, gives, takes in [("createIndex", P, [C.c_int, C.c_int]), ("parseTranslationUnit", P, [P, C.c_char_p, C.POINTER(C.c_char_p), C.c_int, P, U, U]),
        ("reparseTranslationUnit", C.c_int, [P, U, P, U]), ("getNumDiagnostics", U, [P]), ("getDiagnostic", P, [P, U]), ("formatDiagnostic", Str, [P, U]), ("getCString", C.c_char_p, [Str]),
        ("getFile", P, [P, C.c_char_p]), ("getLocationForOffset", Place, [P, P, U]), ("getCursor", Cursor, [P, Place]), ("getCursorReferenced", Cursor, [Cursor]),
        ("getCursorLocation", Place, [Cursor]), ("getFileName", Str, [P]), ("getSpellingLocation", None, [Place, C.POINTER(P), C.POINTER(U), C.POINTER(U), C.POINTER(U)])]:
    f = getattr(L, "clang_" + name); f.restype, f.argtypes = gives, takes
file, _, text = sys.argv[2].partition("@"); flags = [x.encode() for x in sys.argv[3:]]
KEEP_GOING, PREAMBLE = 0x200, 0x4
tu = L.clang_parseTranslationUnit(L.clang_createIndex(0, 0), file.encode(), (C.c_char_p * len(flags))(*flags), len(flags), None, 0, KEEP_GOING | PREAMBLE)
if not tu: sys.exit("nothing read")
# as after a key is pressed: then it takes the `#import`s at the top from what it kept
for _ in range(3):
    if L.clang_reparseTranslationUnit(tu, 0, None, KEEP_GOING | PREAMBLE): sys.exit("not read again")
if text:
    at = L.clang_getLocationForOffset(tu, L.clang_getFile(tu, file.encode()), open(file, "rb").read().index(text.encode()))
    there, line, x, y = P(), U(), U(), U()
    L.clang_getSpellingLocation(L.clang_getCursorLocation(L.clang_getCursorReferenced(L.clang_getCursor(tu, at))), C.byref(there), C.byref(line), C.byref(x), C.byref(y))
    print(L.clang_getCString(L.clang_getFileName(there)).decode() if there else "nowhere", line.value)
else:
    for i in range(L.clang_getNumDiagnostics(tu)): print(L.clang_getCString(L.clang_formatDiagnostic(L.clang_getDiagnostic(tu, i), 1)).decode())
