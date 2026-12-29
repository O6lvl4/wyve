// Made by `wyvec xcode`. Lets Xcode's editor read Wyve as Objective-C; nothing is compiled with it.
#if defined(WYV_PILE_3)
#pragma push_macro("in")
#define in = {0}; ; (void)
#pragma push_macro("in")
#undef in
#elif defined(WYV_PILE_2)
#define WYV_PILE_3
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#undef WYV_PILE_3
#elif defined(WYV_PILE_1)
#define WYV_PILE_2
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#undef WYV_PILE_2
#else
#define WYV_PILE_1
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#include __FILE__
#undef WYV_PILE_1

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef unsigned char Byte;
typedef int64_t Int64;
typedef uint64_t UInt64;
typedef int Int32;
typedef Int64 Integer;
typedef UInt64 UInteger;
typedef bool BOOL;
typedef struct { UInteger location; UInteger length; } Range;
static inline Range MakeRange(UInteger location, UInteger length) { return (Range){location, length}; }
typedef enum : int { NotFound = 1, NotReadable, NotANumber } Error;
typedef enum : int { OrderedAscending = -1, OrderedSame = 0, OrderedDescending = 1 } ComparisonResult;
// `auto x = 3;` is C23's, and C++'s
#if !defined(__cplusplus) && (!defined(__STDC_VERSION__) || __STDC_VERSION__ < 202311L)
#define auto __auto_type
#endif
#define YES ((BOOL)1)
#define NO ((BOOL)0)

// `@bounds(x: n)` and the like become `@property …`, which may stand in the same places.
#define WYV_JOIN2(a, b) a##b
#define WYV_JOIN(a, b) WYV_JOIN2(a, b)
#define WYV_CONTRACT property(class, readonly) int WYV_JOIN(_wyv_contract_, __COUNTER__);
#define effect(...) WYV_CONTRACT
#define bounds(...) WYV_CONTRACT
#define vectorize(...) WYV_CONTRACT
#define limit(...) WYV_CONTRACT
#define align(...) WYV_CONTRACT
#define peak(...) WYV_CONTRACT
#define profile(...) WYV_CONTRACT
#define outer(...) WYV_CONTRACT
#define transpose(...) WYV_CONTRACT
#define product(...) WYV_CONTRACT
#define scan(...) WYV_CONTRACT
#define fp(...) WYV_CONTRACT
#define layout(...) class Struct;
// the names in it are of CPUs, which clang does not know
#define available(...) available(macOS 10.0, *)

__attribute__((objc_root_class)) @interface Struct
+ (instancetype)alloc;
+ (instancetype)new;
- (instancetype)init;
@end
@class Array<T>, MutableArray<T>;
@interface String : Struct
@property(readonly) UInteger length;
- (BOOL)isEqualToString:(String *)other;
- (BOOL)hasPrefix:(String *)start;
- (BOOL)hasSuffix:(String *)end;
- (UInteger)indexOf:(Byte)byte;
- (UInteger)indexOfString:(String *)part;
- (BOOL)containsString:(String *)part;
- (Byte)characterAtIndex:(UInteger)index;
- (String *)uppercaseString;
- (String *)substringWithRange:(Range)range;
- (String *)stringByReplacingCharactersInRange:(Range)range withString:(String *)other;
- (Int64)longLongValue;
- (Integer)integerValue;
- (float)floatValue;
- (BOOL)boolValue;
- (String *)lastPathComponent;
- (String *)pathExtension;
- (String *)stringByAppendingPathComponent:(String *)part;
- (String *)stringByDeletingPathExtension;
- (String *)stringByDeletingLastPathComponent;
- (String *)lowercaseString;
- (String *)stringByReplacingOccurrencesOfString:(String *)part withString:(String *)other;
- (int)compare:(String *)other;
- (String *)substringToIndex:(UInteger)end;
- (String *)substringFromIndex:(UInteger)start;
- (String *)stringByTrimmingWhitespace;
- (Array<String *> *)componentsSeparatedByString:(String *)separator;
+ (String *)stringWithBytes:(const Byte *)bytes length:(UInteger)length;
- (int)intValue;
- (double)doubleValue;
- (String *)substringFrom:(UInteger)start length:(UInteger)length;
- (String *)stringByAppendingString:(String *)other;
+ (String *)stringWithFormat:(String *)format, ...;
+ (String *)stringWithContentsOfFile:(String *)path;
- (BOOL)writeToFile:(String *)path;
- (BOOL)appendToFile:(String *)path;
@end
@interface NSConstantString : String { char *bytes; unsigned int count; }
@end
@interface Result<T> : Struct
@property(readonly) BOOL ok;
@property(readonly) Error error;
@property(readonly) T value;
+ (Result<T> *)value:(T)value;
+ (Result<T> *)error:(Error)error;
- (T)valueOr:(T)other;
@end
@interface String (Search)
- (Result<Range> *)rangeOfString:(String *)part;
@end
@interface Array<T> : Struct
@property(readonly) UInteger length;
@property(readonly) UInteger count;
- (MutableArray<T> *)mutableCopy;
- (String *)componentsJoinedByString:(String *)separator;
- (T)objectAtIndexedSubscript:(UInteger)index;
@end
@interface MutableArray<T> : Array<T>
- (instancetype)initWithCapacity:(UInteger)capacity;
+ (MutableArray<T> *)array;
- (void)setObject:(T)object atIndexedSubscript:(UInteger)index;
+ (MutableArray<T> *)arrayWithCapacity:(UInteger)capacity;
+ (MutableArray<T> *)arrayWithLength:(UInteger)length;
- (void)addObject:(T)object;
- (void)addObjectsFromArray:(Array<T> *)others;
- (void)sort;
- (void)sortUsingComparator:(id)comparator;
- (void)removeLastObject;
- (void)removeAllObjects;
@end
@interface Dictionary<K, V> : Struct
@property(readonly) UInteger count;
- (BOOL)containsKey:(K)key;
- (V)objectForKeyedSubscript:(K)key;
- (K)keyAtIndex:(UInteger)index;
- (V)valueAtIndex:(UInteger)index;
- (Array<UInt64> *)indexesSortedByKey;
- (Array<UInt64> *)indexesSortedByValue;
@end
@interface MutableDictionary<K, V> : Dictionary<K, V>
+ (instancetype)dictionary;
- (void)setObject:(V)value forKeyedSubscript:(K)key;
- (void)removeAllObjects;
@end
// what `@[…]` and `@{…}` are
@interface NSArray<T> : MutableArray<T>
+ (instancetype)arrayWithObjects:(const T[])objects count:(UInteger)count;
@end
@interface NSDictionary<K, V> : MutableDictionary<K, V>
+ (instancetype)dictionaryWithObjects:(const V[])values forKeys:(const K[])keys count:(UInteger)count;
@end
@interface File : Struct
+ (BOOL)isReadableFileAtPath:(String *)path;
@end
@interface Input : Struct
+ (String *)readToEnd;
+ (String *)readLine;
@end
@interface ProcessInfo : Struct
+ (UInteger)argumentCount;
+ (String *)argumentAtIndex:(UInteger)index;
@end
@interface Bits : Struct
+ (UInt64)ofDouble:(double)x;
+ (UInt64)ofFloat:(float)x;
+ (double)toDouble:(UInt64)bits;
+ (float)toFloat:(UInt64)bits;
@end
@interface Math : Struct
+ (float)exp:(float)x;
@end
void Log(id format, ...);
void Print(id format, ...);
float fma(float a, float b, float c);

// Objective-C goes through objects only, and drops a loop over numbers or structs with all that is
// in it. So `for (int x in xs)` is read as `for (int x = {0}; ; (void)xs)`. `in` means this only
// between the round brackets of a `for`, as it may be a label too: each `for` takes the meaning from
// a pile, and then the plain word again. The pile, made at the top, is enough for 4096 loops.
#define for(...) _Pragma("pop_macro(\"in\")") for (__VA_ARGS__) _Pragma("pop_macro(\"in\")")

// Two errors on purpose. With a limit of one, clang reads on after them but keeps quiet about what
// is Wyve and not Objective-C. (A missing file would not do: the editor goes on after fatal errors.)
#error Nothing is wrong here
#error Nothing is wrong here
#endif
