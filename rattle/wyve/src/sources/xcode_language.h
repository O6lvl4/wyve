// Made by `wyvec xcode`. Lets Xcode's editor read Wyve as Objective-C; nothing is compiled with it.
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef unsigned char WYVByte;
typedef int64_t WYVInt64;
typedef uint64_t WYVUInt64;
typedef int WYVInt32;
typedef WYVInt64 WYVInteger;
typedef WYVUInt64 WYVUInteger;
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
#define peak(...) WYV_CONTRACT
#define profile(...) WYV_CONTRACT
#define outer(...) WYV_CONTRACT
#define transpose(...) WYV_CONTRACT
#define product(...) WYV_CONTRACT
#define scan(...) WYV_CONTRACT
#define layout(...) class WYVStruct;

__attribute__((objc_root_class)) @interface WYVStruct
@end
@interface WYVString : WYVStruct
@property(readonly) WYVUInteger length;
- (BOOL)isEqualToString:(WYVString *)other;
- (BOOL)hasPrefix:(WYVString *)start;
- (BOOL)hasSuffix:(WYVString *)end;
- (WYVUInteger)indexOf:(WYVByte)byte;
- (WYVUInteger)indexOfString:(WYVString *)part;
- (int)compare:(WYVString *)other;
- (int)intValue;
- (double)doubleValue;
- (WYVString *)substringFrom:(WYVUInteger)start length:(WYVUInteger)length;
- (WYVString *)stringByAppendingString:(WYVString *)other;
+ (WYVString *)stringWithFormat:(WYVString *)format, ...;
+ (WYVString *)stringWithContentsOfFile:(WYVString *)path;
- (BOOL)writeToFile:(WYVString *)path;
- (BOOL)appendToFile:(WYVString *)path;
@end
@interface NSConstantString : WYVString { char *bytes; unsigned int count; }
@end
@interface WYVArray<T> : WYVStruct
@property(readonly) WYVUInteger length;
+ (WYVArray<T> *)arrayWithLength:(WYVUInteger)length;
@end
@interface WYVMutableArray<T> : WYVArray<T>
@property(readonly) WYVUInteger count;
+ (WYVMutableArray<T> *)array;
+ (WYVMutableArray<T> *)arrayWithCapacity:(WYVUInteger)capacity;
- (void)addObject:(T)object;
- (void)removeLastObject;
- (void)removeAllObjects;
@end
@interface WYVFile : WYVStruct
+ (BOOL)isReadableFileAtPath:(WYVString *)path;
@end
@interface WYVInput : WYVStruct
+ (WYVString *)readToEnd;
+ (WYVString *)readLine;
@end
@interface WYVProcessInfo : WYVStruct
+ (WYVUInteger)argumentCount;
+ (WYVString *)argumentAtIndex:(WYVUInteger)index;
@end
void WYVLog(id format, ...);
void WYVPrint(id format, ...);
float fma(float a, float b, float c);


// Two errors on purpose. With a limit of one, clang reads on after them but keeps quiet about what
// is Wyve and not Objective-C. (A missing file would not do: the editor goes on after fatal errors.)
#error Nothing is wrong here
#error Nothing is wrong here
