// Made by `wyvec xcode`. Lets Xcode's editor read Wyve as Objective-C; nothing is compiled with it.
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
@end
@interface String : Struct
@property(readonly) UInteger length;
- (BOOL)isEqualToString:(String *)other;
- (BOOL)hasPrefix:(String *)start;
- (BOOL)hasSuffix:(String *)end;
- (UInteger)indexOf:(Byte)byte;
- (UInteger)indexOfString:(String *)part;
- (int)compare:(String *)other;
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
@interface Array<T> : Struct
@property(readonly) UInteger length;
@end
@interface MutableArray<T> : Array<T>
@property(readonly) UInteger count;
+ (MutableArray<T> *)array;
+ (MutableArray<T> *)arrayWithCapacity:(UInteger)capacity;
+ (MutableArray<T> *)arrayWithLength:(UInteger)length;
- (void)addObject:(T)object;
- (void)removeLastObject;
- (void)removeAllObjects;
@end
@interface Dictionary<K, V> : Struct
@property(readonly) UInteger count;
- (BOOL)containsKey:(K)key;
- (K)keyAtIndex:(UInteger)index;
- (V)valueAtIndex:(UInteger)index;
- (Array<UInt64> *)indexesSortedByKey;
- (Array<UInt64> *)indexesSortedByValue;
@end
@interface MutableDictionary<K, V> : Dictionary<K, V>
+ (instancetype)dictionary;
- (void)removeAllObjects;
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


// Two errors on purpose. With a limit of one, clang reads on after them but keeps quiet about what
// is Wyve and not Objective-C. (A missing file would not do: the editor goes on after fatal errors.)
#error Nothing is wrong here
#error Nothing is wrong here
