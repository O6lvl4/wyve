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
typedef unsigned int UInt32;
typedef Int64 Integer;
typedef UInt64 UInteger;
typedef bool BOOL;
typedef struct { UInteger location; UInteger length; } Range;
static inline Range MakeRange(UInteger location, UInteger length) { return (Range){location, length}; }
UInteger MaxRange(Range range);
BOOL LocationInRange(UInteger location, Range range);
BOOL EqualRanges(Range one, Range other);
Range UnionRange(Range one, Range other);
Range IntersectionRange(Range one, Range other);
// `Number<double>` is a number in an array, a dictionary or a task. Only an object can be there for clang, so `Double` is a type, and a protocol with a
// `value` of that type as well, and `double` is read as `Double`. Its methods have names of their own, or `[r value]` of any `id` would mean all of them.
typedef double Double;
typedef float Float;
typedef int Int;
#define double Double
#define float Float
#define int Int
typedef enum : int { NotFound = 1, NotReadable, NotANumber, NotValid, WrongType, TooComplex } Error;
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
#define context(...) WYV_CONTRACT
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
#define offset(...) WYV_CONTRACT
#define interrupt(...) WYV_CONTRACT
#define symbol(...) WYV_CONTRACT
#define link(...) WYV_CONTRACT
#define async WYV_CONTRACT
#ifndef WYV_AWAIT_AFTER
// clang takes `await x` for `x`, and so may complain about its type. With `[x await]` instead there is nothing to take away.
#define await
#endif
#define layout(...) class Struct;
// the names in it are of CPUs, which clang does not know
#define available(...) available(macOS 10.0, *)

__attribute__((objc_root_class)) @interface Struct
+ (instancetype)alloc;
+ (instancetype)new;
- (instancetype)init;
@end
#define WYV_NUMBER(T) \
    @protocol T \
    @property(getter=wyv_##T, setter=wyv_set##T:) T value; \
    @end
WYV_NUMBER(Double)
WYV_NUMBER(Float)
WYV_NUMBER(Int)
WYV_NUMBER(Int64)
WYV_NUMBER(UInt64)
WYV_NUMBER(UInt32)
WYV_NUMBER(Integer)
WYV_NUMBER(UInteger)
WYV_NUMBER(Byte)
WYV_NUMBER(BOOL)
WYV_NUMBER(Range)
/// A number where an object is asked for: `Array<Number<double> *> *`. It lies there as the number alone, and `value` is that.
@interface Number : Struct
@end
// what `@3` and `@(x)` are
@interface NSNumber : Number <Int, Double, Float, UInteger, Integer, UInt64, Int64, UInt32, Byte, BOOL>
+ (NSNumber *)numberWithInt:(int)value;
+ (NSNumber *)numberWithUnsignedInt:(UInt32)value;
+ (NSNumber *)numberWithLong:(long)value;
+ (NSNumber *)numberWithUnsignedLong:(unsigned long)value;
+ (NSNumber *)numberWithLongLong:(long long)value;
+ (NSNumber *)numberWithUnsignedLongLong:(unsigned long long)value;
+ (NSNumber *)numberWithDouble:(double)value;
+ (NSNumber *)numberWithFloat:(float)value;
+ (NSNumber *)numberWithBool:(BOOL)value;
+ (NSNumber *)numberWithUnsignedChar:(Byte)value;
@end
/// The rounds of a loop, by several threads if it is long enough
@interface Parallel : Struct
+ (void)forCount:(UInteger)count body:(void (^)(UInteger i))body;
/// The same to the last bit with any number of threads
+ (double)sumFloat64Count:(UInteger)count body:(double (^)(UInteger i))body;
+ (Int64)sumInt64Count:(UInteger)count body:(Int64 (^)(UInteger i))body;
@end
/// What an `@async` method gives: `await` it
@interface Async<T> : Struct
#ifdef WYV_AWAIT_AFTER
/// What the work gives, once it is done. Others go on meanwhile.
- (T)await;
#endif
/// Others go on meanwhile
+ (void)sleepForTimeInterval:(double)seconds;
@end
/// Lives at an address: its properties are the registers there, and each use of one is one access.
@interface CLibrary : Struct
@end
/// Something that only C knows: it is closed by its `dealloc` where its scope ends
@interface CObject : Struct
@end
/// Lives on its own, and is had by the `strong` properties that have it
@interface Object : Struct
@end
@interface Device : Struct
/// The device of this type at an address
+ (instancetype)at:(unsigned long long)address;
@end
/// There is one of it for the whole program, interrupts included, and its properties are atomic.
@interface Shared : Struct
+ (instancetype)shared;
@end
@interface Processor : Struct
/// Sleeps until the next interrupt has been seen to. It may come back earlier, so ask again for what is waited for.
+ (void)waitForInterrupt;
@end
@class Array<T>, MutableArray<T>, Turned<T>, Dictionary<K, V>;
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
- (id)mutableCopy;
+ (String *)stringWithFormat:(String *)format, ...;
- (BOOL)writeToFile:(String *)path;
- (BOOL)appendToFile:(String *)path;
@end
// what `@"…"` is
@compatibility_alias NSString String;
@interface NSConstantString : String { char *bytes; UInt32 count; }
@end
@interface CharacterSet : Struct
+ (CharacterSet *)whitespaceCharacterSet;
+ (CharacterSet *)newlineCharacterSet;
+ (CharacterSet *)whitespaceAndNewlineCharacterSet;
+ (CharacterSet *)decimalDigitCharacterSet;
+ (CharacterSet *)letterCharacterSet;
+ (CharacterSet *)alphanumericCharacterSet;
+ (CharacterSet *)characterSetWithCharactersInString:(String *)characters;
- (CharacterSet *)invertedSet;
- (BOOL)characterIsMember:(Byte)c;
@end
@interface Result<T> : Struct
@property(readonly) BOOL ok;
@property(readonly) Error error;
// no property, as `Result<double>` has the `value` of `Double`
- (T)value;
+ (Result<T> *)value:(T)value;
+ (Result<T> *)error:(Error)error;
- (T)valueOr:(T)other;
@end
@interface String (Search)
- (Result<Range> *)rangeOfString:(String *)part;
- (String *)capitalizedString;
- (void)enumerateLinesUsingBlock:(void (^)(String *line, BOOL *stop))block;
- (ComparisonResult)caseInsensitiveCompare:(String *)other;
- (String *)stringByPaddingToLength:(UInteger)length withString:(String *)pad startingAtIndex:(UInteger)start;
- (String *)stringByAppendingFormat:(String *)format, ...;
- (String *)stringByTrimmingCharactersInSet:(CharacterSet *)set;
- (Array<String *> *)componentsSeparatedByCharactersInSet:(CharacterSet *)set;
+ (Result<String *> *)stringWithContentsOfFile:(String *)path;
- (Result<Integer> *)parseInteger;
- (Result<double> *)parseDouble;
@end
@interface MutableString : String
+ (instancetype)string;
+ (instancetype)stringWithCapacity:(UInteger)capacity;
+ (instancetype)stringWithString:(String *)other;
- (instancetype)initWithCapacity:(UInteger)capacity;
- (instancetype)initWithString:(String *)other;
- (void)appendString:(String *)other;
- (void)appendFormat:(String *)format, ...;
- (void)insertString:(String *)other atIndex:(UInteger)index;
- (void)deleteCharactersInRange:(Range)range;
- (void)replaceCharactersInRange:(Range)range withString:(String *)other;
- (void)setString:(String *)other;
@end
// what `filteredArrayUsingPredicate:` takes: a block that says which elements stay
@interface Predicate : Struct
+ (Predicate *)predicateWithBlock:(id)block;
@end
@interface Array<T> : Struct
+ (instancetype)arrayWithObject:(T)object;
+ (instancetype)arrayWithObjects:(T)first, ...;
@property(readonly) String *description;
@property(readonly) UInteger length;
@property(readonly) T firstObject;
@property(readonly) T lastObject;
- (T)objectAtIndex:(UInteger)index;
- (BOOL)containsObject:(T)object;
- (Result<UInteger> *)indexOfObject:(T)object;
- (BOOL)isEqualToArray:(Array<T> *)other;
- (Array<T> *)subarrayWithRange:(Range)range;
@property(readonly) UInteger count;
- (MutableArray<T> *)mutableCopy;
- (String *)componentsJoinedByString:(String *)separator;
- (Array<T> *)sortedArrayUsingComparator:(id)comparator;
- (Array<T> *)arrayByAddingObject:(T)object;
- (Array<T> *)arrayByAddingObjectsFromArray:(Array<T> *)others;
- (Turned<T> *)reverseObjectEnumerator;
- (Array<T> *)filteredArrayUsingPredicate:(Predicate *)predicate;
- (Array<T> *)sortedArrayUsingSelector:(SEL)comparator;
- (void)enumerateObjectsUsingBlock:(void (^)(T object, UInteger index, BOOL *stop))block;
- (T)objectAtIndexedSubscript:(UInteger)index;
@end
// an array from its end
@interface Turned<T> : Array<T>
@property(readonly) Array<T> *allObjects;
@end
@interface MutableArray<T> : Array<T>
- (instancetype)initWithCapacity:(UInteger)capacity;
+ (MutableArray<T> *)array;
- (void)setObject:(T)object atIndexedSubscript:(UInteger)index;
+ (instancetype)arrayWithArray:(Array<T> *)others;
+ (MutableArray<T> *)arrayWithCapacity:(UInteger)capacity;
+ (MutableArray<T> *)arrayWithLength:(UInteger)length;
- (void)addObject:(T)object;
- (void)insertObject:(T)object atIndex:(UInteger)index;
- (void)removeObjectAtIndex:(UInteger)index;
- (void)replaceObjectAtIndex:(UInteger)index withObject:(T)object;
- (void)removeObject:(T)object;
- (void)exchangeObjectAtIndex:(UInteger)first withObjectAtIndex:(UInteger)second;
- (void)addObjectsFromArray:(Array<T> *)others;
- (void)setArray:(Array<T> *)others;
- (void)removeObjectsInArray:(Array<T> *)others;
- (void)removeObjectsInRange:(Range)range;
- (void)sort;
- (void)sortUsingComparator:(id)comparator;
- (void)sortUsingSelector:(SEL)comparator;
- (void)removeLastObject;
- (void)removeAllObjects;
@end
@interface Dictionary<K, V> : Struct
@property(readonly) String *description;
@property(readonly) UInteger count;
- (BOOL)containsKey:(K)key;
- (V)objectForKeyedSubscript:(K)key;
- (V)objectForKey:(K)key;
@property(readonly) Array<K> *allKeys;
- (Array<K> *)keysSortedByValueUsingComparator:(id)comparator;
- (Array<K> *)keysSortedByValueUsingSelector:(SEL)comparator;
- (void)enumerateKeysAndObjectsUsingBlock:(void (^)(K key, V value, BOOL *stop))block;
@property(readonly) Array<V> *allValues;
- (K)keyAtIndex:(UInteger)index;
- (V)valueAtIndex:(UInteger)index;
- (Array<UInt64> *)indexesSortedByKey;
- (Array<UInt64> *)indexesSortedByValue;
@end
@interface MutableDictionary<K, V> : Dictionary<K, V>
+ (instancetype)dictionary;
- (void)setObject:(V)value forKeyedSubscript:(K)key;
- (void)setObject:(V)value forKey:(K)key;
- (void)removeObjectForKey:(K)key;
- (void)addEntriesFromDictionary:(Dictionary<K, V> *)others;
- (void)removeAllObjects;
@end
@class MutableSet<T>;
@interface Set<T> : Struct
@property(readonly) String *description;
+ (instancetype)set;
+ (instancetype)setWithArray:(Array<T> *)objects;
+ (instancetype)setWithObject:(T)object;
+ (instancetype)setWithObjects:(T)first, ...;
+ (instancetype)setWithSet:(Set<T> *)other;
- (instancetype)initWithArray:(Array<T> *)objects;
- (instancetype)initWithSet:(Set<T> *)other;
@property(readonly) UInteger count;
@property(readonly) Array<T> *allObjects;
- (BOOL)containsObject:(T)object;
- (BOOL)isSubsetOfSet:(Set<T> *)other;
- (BOOL)isEqualToSet:(Set<T> *)other;
- (BOOL)intersectsSet:(Set<T> *)other;
- (MutableSet<T> *)mutableCopy;
@end
@interface MutableSet<T> : Set<T>
- (void)addObject:(T)object;
- (void)addObjectsFromArray:(Array<T> *)objects;
- (void)removeObject:(T)object;
- (void)removeAllObjects;
- (void)unionSet:(Set<T> *)other;
- (void)minusSet:(Set<T> *)other;
- (void)intersectSet:(Set<T> *)other;
@end
@interface PriorityQueue<T> : Struct
+ (instancetype)priorityQueueWithComparator:(id)comparator;
- (void)addObject:(T)object;
- (T)removeFirstObject;
@property(readonly) T firstObject;
@property(readonly) UInteger count;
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
+ (BOOL)fileExistsAtPath:(String *)path;
+ (BOOL)removeItemAtPath:(String *)path;
+ (BOOL)createDirectoryAtPath:(String *)path;
+ (Result<Array<String *> *> *)contentsOfDirectoryAtPath:(String *)path;
@end
@interface Environment : Struct
+ (Result<String *> *)valueForName:(String *)name;
@end
@interface Input : Struct
+ (String *)readToEnd;
+ (String *)readLine;
@end
@interface ProcessInfo : Struct
+ (UInteger)argumentCount;
+ (Array<String *> *)arguments;
+ (String *)argumentAtIndex:(UInteger)index;
@property(class, readonly) double systemUptime;
@end
typedef enum : int { RegularExpressionCaseInsensitive = 1, RegularExpressionDotMatchesLineSeparators = 8, RegularExpressionAnchorsMatchLines = 16 } RegularExpressionOptions;
@interface RegularExpressionMatch : Object
@property(copy) String *string;
@property UInteger numberOfRanges;
- (Range)range;
- (Result<Range> *)rangeAtIndex:(UInteger)i;
- (String *)substringAtIndex:(UInteger)i;
@end
@interface RegularExpressionMatches : Object
@property(strong) MutableArray<RegularExpressionMatch *> *matches;
@property UInteger count;
@end
@interface RegularExpression : Object
@property(copy) String *pattern;
@property int options;
@property UInteger numberOfCaptureGroups;
+ (Result<RegularExpression *> *)regularExpressionWithPattern:(String *)pattern;
+ (Result<RegularExpression *> *)regularExpressionWithPattern:(String *)pattern options:(int)options;
+ (String *)mistakeInPattern:(String *)pattern;
+ (String *)escapedPatternForString:(String *)text;
- (Result<RegularExpressionMatch *> *)firstMatchInString:(String *)string;
- (Result<RegularExpressionMatches *> *)matchesInString:(String *)string;
- (Result<UInteger> *)numberOfMatchesInString:(String *)string;
- (Result<String *> *)stringByReplacingMatchesInString:(String *)string withTemplate:(String *)templ;
- (String *)replacementStringForResult:(RegularExpressionMatch *)match template:(String *)templ;
@end
typedef double TimeInterval;
@interface Date : Struct
@property(readonly) TimeInterval timeIntervalSinceReferenceDate;
@property(readonly) TimeInterval timeIntervalSinceNow;
@property(readonly) TimeInterval timeIntervalSince1970;
@property(readonly) String *description;
+ (Date *)date;
+ (Date *)dateWithTimeIntervalSinceNow:(TimeInterval)seconds;
+ (Date *)dateWithTimeIntervalSince1970:(TimeInterval)seconds;
+ (Date *)dateWithTimeIntervalSinceReferenceDate:(TimeInterval)seconds;
- (TimeInterval)timeIntervalSinceDate:(Date *)other;
- (Date *)dateByAddingTimeInterval:(TimeInterval)seconds;
- (ComparisonResult)compare:(Date *)other;
- (BOOL)isEqualToDate:(Date *)other;
- (Date *)earlierDate:(Date *)other;
- (Date *)laterDate:(Date *)other;
@end
@interface TimeZone : Struct
+ (TimeZone *)timeZoneForSecondsFromGMT:(Integer)seconds;
+ (TimeZone *)localTimeZone;
- (Integer)secondsFromGMT;
- (Integer)secondsFromGMTForDate:(Date *)date;
@end
@interface DateComponents : Struct
@property Integer year, month, day, hour, minute, second, nanosecond, weekday;
@end
@interface Date (Components)
- (DateComponents *)componentsInTimeZone:(TimeZone *)zone;
+ (Result<Date *> *)dateWithComponents:(DateComponents *)components timeZone:(TimeZone *)zone;
@end
@interface DateFormatter : Struct
@property(copy) String *dateFormat;
@property(copy) TimeZone *timeZone;
- (String *)stringFromDate:(Date *)date;
- (Result<Date *> *)dateFromString:(String *)text;
@end
typedef enum : int { ISO8601DateFormatWithFractionalSeconds = 2048, ISO8601DateFormatWithInternetDateTime = 1907 } ISO8601DateFormatOptions;
@interface ISO8601DateFormatter : Struct
@property(copy) TimeZone *timeZone;
@property int formatOptions;
- (String *)stringFromDate:(Date *)date;
- (Result<Date *> *)dateFromString:(String *)text;
@end
enum { UTF8StringEncoding = 4 };
@interface Data : Struct
@property(readonly) UInteger length;
@property(readonly) Array<Byte> *bytes;
+ (Data *)data;
+ (Data *)dataWithBytes:(const Byte *)bytes length:(UInteger)length;
+ (Data *)dataWithData:(Data *)data;
+ (Result<Data *> *)dataWithContentsOfFile:(String *)path;
+ (Result<Data *> *)dataWithBase64EncodedString:(String *)text;
+ (Result<Data *> *)dataWithHexString:(String *)text;
- (BOOL)isEqualToData:(Data *)other;
- (Data *)subdataWithRange:(Range)range;
- (BOOL)writeToFile:(String *)path;
- (String *)base64EncodedString;
- (String *)hexString;
@end
@interface String (Data)
- (Data *)dataUsingEncoding:(int)encoding;
+ (Result<String *> *)stringWithData:(Data *)data encoding:(int)encoding;
@end
typedef enum : int { JSONTypeNull, JSONTypeBool, JSONTypeNumber, JSONTypeString, JSONTypeArray, JSONTypeObject } JSONType;
typedef enum : int { JSONWritingPrettyPrinted = 1, JSONWritingSortedKeys = 2 } JSONWritingOptions;
@interface JSONError : Struct
@property UInteger line;
@property UInteger column;
@property(copy) String *reason;
@end
@interface JSON : Object
@property JSONType type;
+ (Result<JSON *> *)JSONWithString:(String *)text;
+ (JSONError *)errorInString:(String *)text;
+ (JSON *)null;
+ (JSON *)array;
+ (JSON *)object;
+ (JSON *)valueWithString:(String *)s;
+ (JSON *)valueWithInteger:(Integer)n;
+ (JSON *)valueWithDouble:(double)x;
+ (JSON *)valueWithBool:(BOOL)b;
- (Result<String *> *)asString;
- (Result<Integer> *)asInteger;
- (Result<double> *)asDouble;
- (Result<BOOL> *)asBool;
- (UInteger)count;
- (Array<JSON *> *)allValues;
- (Array<String *> *)allKeys;
- (Result<JSON *> *)valueAtIndex:(UInteger)i;
- (Result<JSON *> *)valueForKey:(String *)key;
- (Result<JSON *> *)valueForKeyPath:(String *)path;
- (Result<String *> *)stringForKey:(String *)key;
- (Result<Integer> *)integerForKey:(String *)key;
- (Result<double> *)doubleForKey:(String *)key;
- (Result<BOOL> *)boolForKey:(String *)key;
- (BOOL)addValue:(JSON *)value;
- (BOOL)setValue:(JSON *)value forKey:(String *)key;
- (BOOL)setString:(String *)s forKey:(String *)key;
- (BOOL)setInteger:(Integer)n forKey:(String *)key;
- (BOOL)setDouble:(double)x forKey:(String *)key;
- (BOOL)setBool:(BOOL)b forKey:(String *)key;
- (BOOL)removeValueForKey:(String *)key;
- (String *)JSONString;
- (String *)stringWithOptions:(int)options;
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
__attribute__((overloadable)) float fma(float a, float b, float c);
__attribute__((overloadable)) double fma(double a, double b, double c);
float fmaf(float a, float b, float c);
double exp(double x);
float expf(float x);
double log(double x);
float logf(float x);
double sin(double x);
float sinf(float x);
double cos(double x);
float cosf(float x);
double tan(double x);
float tanf(float x);
double atan(double x);
float atanf(float x);
double tanh(double x);
float tanhf(float x);
double copysign(double x, double y);
float copysignf(float x, float y);
double pow(double x, double y);
float powf(float x, float y);
double atan2(double y, double x);
float atan2f(float y, float x);
double fmod(double x, double y);
float fmodf(float x, float y);
double asin(double x);
float asinf(float x);
double acos(double x);
float acosf(float x);
double sinh(double x);
float sinhf(float x);
double cosh(double x);
float coshf(float x);
double log2(double x);
float log2f(float x);
double log10(double x);
float log10f(float x);
double exp2(double x);
float exp2f(float x);
double cbrt(double x);
float cbrtf(float x);
double hypot(double x, double y);
float hypotf(float x, float y);
double fmin(double x, double y);
float fminf(float x, float y);
double fmax(double x, double y);
float fmaxf(float x, float y);
void exit(int code) __attribute__((noreturn));
UInteger arc4random(void);
UInteger arc4random_uniform(UInteger n);
double sqrt(double x);
float sqrtf(float x);
double floor(double x);
float floorf(float x);
double ceil(double x);
float ceilf(float x);
double trunc(double x);
float truncf(float x);
double round(double x);
float roundf(float x);
double fabs(double x);
float fabsf(float x);
__attribute__((overloadable)) int abs(int x);
__attribute__((overloadable)) Int64 abs(Int64 x);
// Only read here, never run: so they can be in a constant, too
#define MIN(a, b) ((a) < (b) ? (a) : (b))
#define MAX(a, b) ((a) < (b) ? (b) : (a))
#define M_E 2.71828182845904523536
#define M_LOG2E 1.44269504088896340736
#define M_LOG10E 0.434294481903251827651
#define M_LN2 0.693147180559945309417
#define M_LN10 2.30258509299404568402
#define M_PI 3.14159265358979323846
#define M_PI_2 1.57079632679489661923
#define M_PI_4 0.785398163397448309616
#define M_1_PI 0.318309886183790671538
#define M_2_PI 0.636619772367581343076
#define M_2_SQRTPI 1.12837916709551257390
#define M_SQRT2 1.41421356237309504880
#define M_SQRT1_2 0.707106781186547524401
#define INT_MAX __INT_MAX__
#define INT_MIN (-__INT_MAX__ - 1)
#define IntegerMax __INT64_MAX__
#define IntegerMin (-__INT64_MAX__ - 1)
#define UIntegerMax __UINT64_MAX__
#define UINT_MAX UINT32_MAX
#define INFINITY __builtin_huge_valf()
#define NAN __builtin_nanf("")
#define FLT_MAX __FLT_MAX__
#define FLT_MIN __FLT_MIN__
#define FLT_EPSILON __FLT_EPSILON__
#define DBL_MAX __DBL_MAX__
#define DBL_MIN __DBL_MIN__
#define DBL_EPSILON __DBL_EPSILON__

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
