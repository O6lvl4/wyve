import Wyve.Parse
import Wyve.Scan
/-
  What `WYVString` can do and how `WYVLog` and `stringWithFormat:` spell numbers, in Wyve. It is compiled,
  checked and covered by the theorems like any program; a module gets the functions
  it uses. Only `print:` is not written here: it is `Def.print`.
-/
namespace Wyve


def preludeText : String := "
@interface WYVString
- (BOOL)isEqualToString:(WYVString *)other;
- (BOOL)hasPrefix:(WYVString *)start;
- (BOOL)hasSuffix:(WYVString *)end;
- (WYVUInteger)length;
- (WYVUInteger)indexOf:(WYVByte)byte;
- (WYVUInteger)indexOfString:(WYVString *)part;
- (int)compare:(WYVString *)other;
- (int)orderBefore:(WYVString *)other;
- (int)orderShort:(WYVString *)other;
- (int)orderUneven:(WYVString *)other;
- (WYVUInt64)firstEight;
- (WYVUInt64)eight;
- (WYVUInt64)eightInOrder;
- (WYVUInt64)fourInOrder;
- (WYVUInt64)firstEightFrom:(WYVUInteger)start;
- (WYVUInteger)commonStart:(WYVString *)other;
- (WYVString *)substringToIndex:(WYVUInteger)end;
- (WYVString *)substringFromIndex:(WYVUInteger)start;
- (WYVString *)stringByTrimmingWhitespace;
- (WYVUInteger)spaces;
- (double)longDoubleValue;
- (int)intValue;
- (double)doubleValue;
- (WYVString *)stringByAppendingString:(WYVString *)other;
+ (WYVString *)stringWithContentsOfFile:(WYVString *)path;
- (BOOL)writeToFile:(WYVString *)path;
- (BOOL)appendToFile:(WYVString *)path;
@end

// What the system is asked for. An answer below 0 says that it could not be done.
@interface WYVSystem
+ (void)complain:(WYVString *)text;
+ (WYVInt64)openToRead:(WYVString *)text;
+ (WYVInt64)create:(WYVString *)text;
+ (WYVInt64)openToAppend:(WYVString *)text;
@bounds(into: count)
+ (WYVInt64)read:(WYVInt64)file into:(WYVByte *)into count:(WYVUInteger)count;
+ (WYVInt64)write:(WYVInt64)file from:(WYVString *)text;
+ (WYVInt64)leftIn:(WYVInt64)file;
+ (WYVInt64)close:(WYVInt64)file;
@bounds(into: count)
+ (WYVInt64)input:(WYVByte *)into count:(WYVUInteger)count;
+ (WYVInt64)argumentCount;
+ (WYVInt64)argumentLength:(WYVUInteger)index;
@bounds(into: count)
+ (WYVInt64)argument:(WYVUInteger)index into:(WYVByte *)into count:(WYVUInteger)count;
@end

@interface WYVFile
+ (BOOL)isReadableFileAtPath:(WYVString *)path;
@bounds(had: used)
+ (WYVString *)restOf:(WYVInt64)file after:(const WYVByte *)had used:(WYVUInteger)used room:(WYVUInteger)room;
+ (void)cannot:(WYVString *)what path:(WYVString *)path;
@end

@interface WYVInput
+ (WYVString *)readToEnd;
+ (WYVString *)readLine;
@bounds(had: used)
+ (WYVString *)restAfter:(const WYVByte *)had used:(WYVUInteger)used room:(WYVUInteger)room;
@bounds(had: used)
+ (WYVString *)lineAfter:(const WYVByte *)had used:(WYVUInteger)used room:(WYVUInteger)room;
@end

@interface WYVProcessInfo
+ (WYVUInteger)argumentCount;
+ (WYVString *)argumentAtIndex:(WYVUInteger)index;
@end

@interface WYVMath
+ (float)exp:(float)x;
@end

@implementation WYVMath

// see Exp.lean: the same steps as in a kernel
+ (float)exp:(float)x
{
    if (x != x) { return x; }
    float y = x;
    if (y < -104.0f) { y = -104.0f; }
    if (y > 89.0f) { y = 89.0f; }
    float k = fma(y, 1.44269502f, 12582912.0f) - 12582912.0f;
    float r = fma(k, -1.42860677e-06f, fma(k, -0.693145752f, y));
    float p = fma(r, 0.00138490053f, 0.00836894847f);
    p = fma(p, r, 0.0416700207f);
    p = fma(p, r, 0.166665196f);
    p = fma(p, r, 0.49999997f);
    p = fma(p, r, 1.0f);
    p = fma(p, r, 1.0f);
    int n = (int)k;
    int h = (n - (n & 1)) / 2;
    float a = [WYVBits toFloat:(WYVUInt64)(h + 127) << 23];
    float b = [WYVBits toFloat:(WYVUInt64)(n - h + 127) << 23];
    return p * a * b;
}

@end

// Loops over bytes that run on whole vectors. All but the first return `n` if there is no such place.
@interface WYVBytes
+ (WYVUInt64)turned:(WYVUInt64)v;
@bounds(a: n, b: n)
+ (BOOL)same:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n;
@bounds(a: n, b: n)
+ (BOOL)longSame:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n;
@bounds(a: n, b: n) @scan(require)
+ (WYVUInteger)differenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n;
// the same for two that mostly differ soon
@bounds(a: n, b: n) @scan(require, near)
+ (WYVUInteger)nearDifferenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n;
// the same for the order of more than 32 bytes on x86
@bounds(a: n, b: n) @scan(require, order)
+ (WYVUInteger)orderDifferenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n;
@bounds(a: n) @scan(require)
+ (WYVUInteger)find:(WYVByte)c in:(const WYVByte *)a count:(WYVUInteger)n;
@bounds(a: n, b: n) @scan(require)
+ (WYVUInteger)findBoth:(WYVByte)c in:(const WYVByte *)a and:(WYVByte)d in:(const WYVByte *)b count:(WYVUInteger)n;
@end

@implementation WYVBytes

// the last byte first
+ (WYVUInt64)turned:(WYVUInt64)v
{
    return v << 56 | (v & 0xff00) << 40 | (v & 0xff0000) << 24 | (v & 0xff000000) << 8
        | (v >> 8 & 0xff000000) | (v >> 24 & 0xff0000) | (v >> 40 & 0xff00) | v >> 56;
}

// Are they the same? One length for both, so that nothing is asked twice.
+ (BOOL)same:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n
{
    WYVString *x = [WYVString stringWithBytes:a length:n];
    WYVString *y = [WYVString stringWithBytes:b length:n];
    if (n > 64) { return [WYVBytes longSame:a and:b count:n]; }
    if (n > 32) {
        return (([x eight] ^ [y eight]) | ([[x substringFromIndex:8] eight] ^ [[y substringFromIndex:8] eight]) | ([[x substringFromIndex:16] eight] ^ [[y substringFromIndex:16] eight]) | ([[x substringFromIndex:24] eight] ^ [[y substringFromIndex:24] eight]) | ([[x substringFromIndex:n - 32] eight] ^ [[y substringFromIndex:n - 32] eight]) | ([[x substringFromIndex:n - 24] eight] ^ [[y substringFromIndex:n - 24] eight]) | ([[x substringFromIndex:n - 16] eight] ^ [[y substringFromIndex:n - 16] eight]) | ([[x substringFromIndex:n - 8] eight] ^ [[y substringFromIndex:n - 8] eight])) == 0;
    }
    for (WYVUInteger i = 0; i < n; i++) { if (a[i] != b[i]) { return NO; } }
    return YES;
}

// The same for more than 64, by itself: together, the shorter ones had to make room for what only this one needs.
+ (BOOL)longSame:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n
{
    if (n <= 64) { return [WYVBytes differenceOf:a and:b count:n] == n; }
    WYVString *x = [WYVString stringWithBytes:a length:n];
    WYVString *y = [WYVString stringWithBytes:b length:n];
    if (n > 128) {
        // Most long ones that differ do so early. Where in the first 128 is not asked: no processor foresees it.
        if ((([x eight] ^ [y eight]) | ([[x substringFromIndex:8] eight] ^ [[y substringFromIndex:8] eight]) | ([[x substringFromIndex:16] eight] ^ [[y substringFromIndex:16] eight]) | ([[x substringFromIndex:24] eight] ^ [[y substringFromIndex:24] eight])
            | ([[x substringFromIndex:32] eight] ^ [[y substringFromIndex:32] eight]) | ([[x substringFromIndex:40] eight] ^ [[y substringFromIndex:40] eight]) | ([[x substringFromIndex:48] eight] ^ [[y substringFromIndex:48] eight]) | ([[x substringFromIndex:56] eight] ^ [[y substringFromIndex:56] eight])
            | ([[x substringFromIndex:64] eight] ^ [[y substringFromIndex:64] eight]) | ([[x substringFromIndex:72] eight] ^ [[y substringFromIndex:72] eight]) | ([[x substringFromIndex:80] eight] ^ [[y substringFromIndex:80] eight]) | ([[x substringFromIndex:88] eight] ^ [[y substringFromIndex:88] eight])
            | ([[x substringFromIndex:96] eight] ^ [[y substringFromIndex:96] eight]) | ([[x substringFromIndex:104] eight] ^ [[y substringFromIndex:104] eight]) | ([[x substringFromIndex:112] eight] ^ [[y substringFromIndex:112] eight]) | ([[x substringFromIndex:120] eight] ^ [[y substringFromIndex:120] eight])) != 0) { return NO; }
        return [WYVBytes nearDifferenceOf:a + 128 and:b + 128 count:n - 128] == n - 128;
    }
    return (([x eight] ^ [y eight]) | ([[x substringFromIndex:8] eight] ^ [[y substringFromIndex:8] eight]) | ([[x substringFromIndex:16] eight] ^ [[y substringFromIndex:16] eight]) | ([[x substringFromIndex:24] eight] ^ [[y substringFromIndex:24] eight])
            | ([[x substringFromIndex:32] eight] ^ [[y substringFromIndex:32] eight]) | ([[x substringFromIndex:40] eight] ^ [[y substringFromIndex:40] eight]) | ([[x substringFromIndex:48] eight] ^ [[y substringFromIndex:48] eight]) | ([[x substringFromIndex:56] eight] ^ [[y substringFromIndex:56] eight])
            | ([[x substringFromIndex:n - 64] eight] ^ [[y substringFromIndex:n - 64] eight]) | ([[x substringFromIndex:n - 56] eight] ^ [[y substringFromIndex:n - 56] eight]) | ([[x substringFromIndex:n - 48] eight] ^ [[y substringFromIndex:n - 48] eight]) | ([[x substringFromIndex:n - 40] eight] ^ [[y substringFromIndex:n - 40] eight])
            | ([[x substringFromIndex:n - 32] eight] ^ [[y substringFromIndex:n - 32] eight]) | ([[x substringFromIndex:n - 24] eight] ^ [[y substringFromIndex:n - 24] eight]) | ([[x substringFromIndex:n - 16] eight] ^ [[y substringFromIndex:n - 16] eight]) | ([[x substringFromIndex:n - 8] eight] ^ [[y substringFromIndex:n - 8] eight])) == 0;
}

+ (WYVUInteger)differenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n; i++) { if (a[i] != b[i]) { return i; } }
    return n;
}

+ (WYVUInteger)nearDifferenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n; i++) { if (a[i] != b[i]) { return i; } }
    return n;
}
+ (WYVUInteger)orderDifferenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n; i++) { if (a[i] != b[i]) { return i; } }
    return n;
}

+ (WYVUInteger)find:(WYVByte)c in:(const WYVByte *)a count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n; i++) { if (a[i] == c) { return i; } }
    return n;
}

+ (WYVUInteger)findBoth:(WYVByte)c in:(const WYVByte *)a and:(WYVByte)d in:(const WYVByte *)b count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n; i++) { if (a[i] == c && b[i] == d) { return i; } }
    return n;
}

@end

@implementation WYVString

- (WYVUInteger)length { return self.length; }

// Up to 32 bytes, as most names are, are compared where this is called; the others in `same:and:count:`.
- (BOOL)isEqualToString:(WYVString *)other
{
    WYVUInteger n = self.length;
    if (n != other.length) { return NO; }
    // as numbers that overlap: no loop, and no branch on where they differ. The two in the middle are the first
    // and the last eight of the `most` bytes at the end and at the start: said like this, LLVM sees that all of
    // them are there. x86 does this from 8 bytes on: it is slow to find out that it took the wrong one of two ways
    if (n > 16) {
        if (n > 64) { return [WYVBytes longSame:self.bytes and:other.bytes count:n]; }
        if (n > 32) { return [WYVBytes same:self.bytes and:other.bytes count:n]; }
        WYVUInteger last = n - 8;
        WYVUInteger most = last < 8 ? 8 : last;
        return (([self eight] ^ [other eight]) | ([[self substringFromIndex:n - most] eight] ^ [[other substringFromIndex:n - most] eight]) | ([[[self substringToIndex:most] substringFromIndex:most - 8] eight] ^ [[[other substringToIndex:most] substringFromIndex:most - 8] eight]) | ([[self substringFromIndex:last] eight] ^ [[other substringFromIndex:last] eight])) == 0;
    }
    if (n >= 8) { return (([self eight] ^ [other eight]) | ([[self substringFromIndex:n - 8] eight] ^ [[other substringFromIndex:n - 8] eight])) == 0; }
    if (n >= 4) { return (([self fourInOrder] ^ [other fourInOrder]) | ([[self substringFromIndex:n - 4] fourInOrder] ^ [[other substringFromIndex:n - 4] fourInOrder])) == 0; }
    return [WYVBytes same:self.bytes and:other.bytes count:n];
}

- (BOOL)hasPrefix:(WYVString *)start
{
    if (start.length > self.length) { return NO; }
    return [WYVBytes differenceOf:self.bytes and:start.bytes count:start.length] == start.length;
}

- (BOOL)hasSuffix:(WYVString *)end
{
    if (end.length > self.length) { return NO; }
    WYVUInteger from = self.length - end.length;
    return [WYVBytes differenceOf:self.bytes + from and:end.bytes count:end.length] == end.length;
}

// `length` if it is not there, like the next one.
- (WYVUInteger)indexOf:(WYVByte)byte
{
    return [WYVBytes find:byte in:self.bytes count:self.length];
}

- (WYVUInteger)indexOfString:(WYVString *)part
{
    if (part.length == 0) { return 0; }
    if (part.length > self.length) { return self.length; }
    // where the first and the last byte are right, look at the others
    WYVUInteger last = part.length - 1;
    WYVUInteger count = self.length - last;
    WYVByte c = part[0];
    WYVByte d = part[last];
    WYVUInteger at = 0;
    while (at < count) {
        at += [WYVBytes findBoth:c in:self.bytes + at and:d in:self.bytes + (at + last) count:count - at];
        if (at == count) { return self.length; }
        if ([WYVBytes differenceOf:self.bytes + at and:part.bytes count:part.length] == part.length) { return at; }
        at += 1;
    }
    return self.length;
}

// -1, 0 or 1, by bytes
- (WYVString *)substringToIndex:(WYVUInteger)end { return [WYVString stringWithBytes:self.bytes length:end]; }
- (WYVString *)substringFromIndex:(WYVUInteger)start { return [WYVString stringWithBytes:self.bytes + start length:self.length - start]; }

// how many spaces, tabs and line breaks it starts with
- (WYVUInteger)spaces
{
    WYVUInteger i = 0;
    while (i < self.length && (self[i] == ' ' || self[i] >= 9 && self[i] <= 13)) { i++; }
    return i;
}

// without those at both ends
- (WYVString *)stringByTrimmingWhitespace
{
    WYVUInteger start = [self spaces];
    WYVUInteger end = self.length;
    while (end > start && (self[end - 1] == ' ' || self[end - 1] >= 9 && self[end - 1] <= 13)) { end--; }
    return [WYVString stringWithBytes:self.bytes + start length:end - start];
}

// the first eight bytes, or what there is and then zeros, as a number: if those of two strings
// differ, they are in the order of the strings
// the first eight bytes, as they lie in memory; there have to be as many
- (WYVUInt64)eight
{
    return (WYVUInt64)self[0] | (WYVUInt64)self[1] << 8 | (WYVUInt64)self[2] << 16 | (WYVUInt64)self[3] << 24
        | (WYVUInt64)self[4] << 32 | (WYVUInt64)self[5] << 40 | (WYVUInt64)self[6] << 48 | (WYVUInt64)self[7] << 56;
}

// the same with the first byte as the highest, so that numbers are in the order of the texts
- (WYVUInt64)eightInOrder
{
    return (WYVUInt64)self[0] << 56 | (WYVUInt64)self[1] << 48 | (WYVUInt64)self[2] << 40 | (WYVUInt64)self[3] << 32
        | (WYVUInt64)self[4] << 24 | (WYVUInt64)self[5] << 16 | (WYVUInt64)self[6] << 8 | (WYVUInt64)self[7];
}

- (WYVUInt64)fourInOrder { return (WYVUInt64)self[0] << 24 | (WYVUInt64)self[1] << 16 | (WYVUInt64)self[2] << 8 | (WYVUInt64)self[3]; }

- (WYVUInt64)firstEight
{
    if (self.length >= 8) {
        return [self eightInOrder];
    }
    WYVUInteger v = 0;
    for (WYVUInteger i = 0; i < 8; i++) { v = v << 8; if (i < self.length) { v = v | (WYVUInteger)self[i]; } }
    return v;
}

- (WYVUInt64)firstEightFrom:(WYVUInteger)start { return [[self substringFromIndex:start] firstEight]; }

// how many bytes the two have in common at the start
- (WYVUInteger)commonStart:(WYVString *)other
{
    WYVUInteger both = self.length;
    if (other.length < both) { both = other.length; }
    return [WYVBytes differenceOf:self.bytes and:other.bytes count:both];
}

// -1, 0 or 1, for two of the same length: so what is asked of one is never asked again of the other.
// Eight or four bytes at a time, and the first that differ are picked without a branch, as where
// that is cannot be foretold. The last ones overlap those before, which are the same by then.
- (int)orderBefore:(WYVString *)other
{
    WYVUInteger n = self.length;
    if (n != other.length) { return 0; }
    // the long ones first: for them every question on the way counts, as the first bytes mostly decide
    if (n > 16) {
        WYVUInteger i = [WYVBytes nearDifferenceOf:self.bytes and:other.bytes count:n];
        if (i < n) { return self[i] < other[i] ? -1 : 1; }
        return 0;
    }
    if (n >= 8) {
        WYVUInt64 a = [[self substringFromIndex:n - 8] eightInOrder];
        WYVUInt64 b = [[other substringFromIndex:n - 8] eightInOrder];
        WYVUInt64 a0 = [self eightInOrder];
        WYVUInt64 b0 = [other eightInOrder];
        if (a0 != b0) { a = a0; b = b0; }
        if (a != b) { return a < b ? -1 : 1; }
        return 0;
    }
    if (n >= 4) {
        WYVUInt64 a = [[self substringFromIndex:n - 4] fourInOrder];
        WYVUInt64 b = [[other substringFromIndex:n - 4] fourInOrder];
        WYVUInt64 a0 = [self fourInOrder];
        WYVUInt64 b0 = [other fourInOrder];
        if (a0 != b0) { a = a0; b = b0; }
        if (a != b) { return a < b ? -1 : 1; }
        return 0;
    }
    for (WYVUInteger i = 0; i < n; i++) {
        if (self[i] != other[i]) { return self[i] < other[i] ? -1 : 1; }
    }
    return 0;
}

- (int)compare:(WYVString *)other
{
    if (self.length == other.length) { return [self orderBefore:other]; }
    return [self orderUneven:other];
}

// Apart from the above, which so has nothing to save for later.
// The same for 8 to 32 bytes on x86, where a wrong guess of the length costs more than to look at four numbers.
// The first pair that differs decides. The third lies at most at 16, and at most at the second or right behind the
// first two: all that is before it has been compared then.
- (int)orderShort:(WYVString *)other
{
    WYVUInteger n = self.length;
    if (n != other.length || n < 8) { return 0; }
    WYVUInteger last = n - 8;
    WYVUInteger most = last < 8 ? 8 : last;
    WYVUInt64 a = [[self substringFromIndex:last] eight];
    WYVUInt64 b = [[other substringFromIndex:last] eight];
    WYVUInt64 a2 = [[[self substringToIndex:most] substringFromIndex:most - 8] eight];
    WYVUInt64 b2 = [[[other substringToIndex:most] substringFromIndex:most - 8] eight];
    WYVUInt64 a1 = [[self substringFromIndex:n - most] eight];
    WYVUInt64 b1 = [[other substringFromIndex:n - most] eight];
    WYVUInt64 a0 = [self eight];
    WYVUInt64 b0 = [other eight];
    if (((a ^ b) | (a1 ^ b1) | (a2 ^ b2) | (a0 ^ b0)) == 0) { return 0; }
    if (a2 != b2) { a = a2; b = b2; }
    if (a1 != b1) { a = a1; b = b1; }
    if (a0 != b0) { a = a0; b = b0; }
    return [WYVBytes turned:a] < [WYVBytes turned:b] ? -1 : 1;
}
- (int)orderUneven:(WYVString *)other
{
    WYVUInteger both = self.length;
    if (other.length < both) { both = other.length; }
    int order = [[self substringToIndex:both] orderBefore:[other substringToIndex:both]];
    if (order != 0) { return order; }
    if (self.length < other.length) { return -1; }
    if (self.length > other.length) { return 1; }
    return 0;
}

// A new string, in the pool that is open where this is called.
- (WYVString *)stringByAppendingString:(WYVString *)other
{
    WYVByte *text = [WYVByte join:self and:other];
    return [WYVString stringWithBytes:text length:text.length];
}

// The number at the start, the nearest there is, as in C; 0 if there is none.
- (double)doubleValue
{
    WYVUInteger i = [self spaces];
    BOOL minus = NO;
    if (i < self.length && (self[i] == '-' || self[i] == '+')) { minus = self[i] == '-'; i += 1; }
    // up to 15 digits and no exponent, as nearly all are: then both parts are exact, and it is rounded once
    WYVUInt64 whole = 0;
    WYVUInteger digits = 0;
    double ten = 1.0;
    while (i < self.length && self[i] >= '0' && self[i] <= '9') {
        if (digits < 16) { whole = whole * 10 + ((WYVUInt64)self[i] - 48); }
        digits += 1;
        i += 1;
    }
    if (i < self.length && self[i] == '.') {
        i += 1;
        while (i < self.length && self[i] >= '0' && self[i] <= '9') {
            if (digits < 16) { whole = whole * 10 + ((WYVUInt64)self[i] - 48); ten = ten * 10.0; }
            digits += 1;
            i += 1;
        }
    }
    if (digits > 15 || i < self.length && (self[i] == 'e' || self[i] == 'E')) { return [self longDoubleValue]; }
    double r = (double)whole / ten;
    return minus ? -r : r;
}

- (double)longDoubleValue
{
    WYVUInt64 limbs[140];
    WYVUInteger i = [self spaces];
    BOOL minus = NO;
    if (i < self.length && (self[i] == '-' || self[i] == '+')) { minus = self[i] == '-'; i += 1; }
    // `whole` times 10 to the `up`, over 10 to the `down`; `digits` counts from the first that is not 0
    WYVUInt64 whole = 0;
    WYVUInteger digits = 0;
    WYVUInteger up = 0;
    WYVUInteger down = 0;
    WYVUInteger used = 0;
    BOOL point = NO;
    BOOL more = NO;
    WYVUInt64 pending = 0;
    WYVUInteger count = 0;
    while (i < self.length) {
        WYVByte c = self[i];
        if (c == '.' && !point) { point = YES; }
        else if (c >= '0' && c <= '9') {
            WYVUInt64 d = (WYVUInt64)c - 48;
            if (digits > 0 || d > 0) {
                if (digits < 780) {
                    digits += 1;
                    if (digits <= 18) { whole = whole * 10 + d; }
                    pending = pending * 10 + d;
                    count += 1;
                    if (count == 9) { used = [WYVOutput push:pending to:limbs size:140 used:used by:1000000000]; pending = 0; count = 0; }
                    if (point) { down += 1; }
                } else { if (d > 0) { more = YES; } if (!point) { up += 1; } }
            } else if (point) { down += 1; }
        } else { break; }
        i += 1;
    }
    if (digits == 0) { if (minus) { return -0.0; } return 0.0; }
    if (i + 1 < self.length && (self[i] == 'e' || self[i] == 'E')) {
        WYVUInteger j = i + 1;
        BOOL below = NO;
        if (self[j] == '-' || self[j] == '+') { below = self[j] == '-'; j += 1; }
        WYVUInteger e = 0;
        while (j < self.length && self[j] >= '0' && self[j] <= '9') { if (e < 100000000) { e = e * 10 + ((WYVUInteger)self[j] - 48); } j += 1; }
        if (below) { down += e; } else { up += e; }
    }
    if (up >= down) { up = up - down; down = 0; } else { down = down - up; up = 0; }
    double r = 0.0;
    if (digits <= 15 && up <= 22 && down <= 22) {
        // both are exact, so this is rounded once
        double ten = 1.0;
        for (WYVUInteger k = 0; k < up + down; k++) { ten = ten * 10.0; }
        if (down > 0) { r = (double)whole / ten; } else { r = (double)whole * ten; }
    } else {
        WYVUInt64 last = 1;
        for (WYVUInteger k = 0; k < count; k++) { last = last * 10; }
        used = [WYVOutput push:pending to:limbs size:140 used:used by:last];
        r = [WYVOutput nearest:limbs size:140 used:used digits:digits more:more up:up down:down];
    }
    if (minus) { return -r; }
    return r;
}

// The number at the start; 0 if there is none. One too large for an `int` traps.
- (int)intValue
{
    WYVUInteger i = [self spaces];
    int value = 0;
    BOOL minus = NO;
    if (i < self.length && (self[i] == '-' || self[i] == '+')) {
        if (self[i] == '-') { minus = YES; }
        i += 1;
    }
    while (i < self.length && self[i] >= '0' && self[i] <= '9') {
        int digit = (int)self[i] - '0';
        if (minus) { value = value * 10 - digit; } else { value = value * 10 + digit; }
        i += 1;
    }
    return value;
}

// The whole file. It ends the program if that cannot be read: see `isReadableFileAtPath:`.
+ (WYVString *)stringWithContentsOfFile:(WYVString *)path
{
    WYVArray<WYVByte> *none = [WYVArray<WYVByte> arrayWithLength:0];
    WYVInt64 file = [WYVSystem openToRead:path];
    if (file < 0) { [WYVFile cannot:@\"read\" path:path]; }
    // room for all of it, and for one byte more, so that the end shows
    WYVUInteger room = 65536;
    WYVInt64 left = [WYVSystem leftIn:file];
    if (left > 0 && left < 0x10000000000) { room = (WYVUInteger)left + 1; }
    WYVString *all = [WYVFile restOf:file after:none used:0 room:room];
    [WYVSystem close:file];
    return all;
}

// NO if not all of it could be written.
- (BOOL)writeToFile:(WYVString *)path
{
    WYVInt64 file = [WYVSystem create:path];
    if (file < 0) { return NO; }
    WYVInt64 wrote = [WYVSystem write:file from:self];
    WYVInt64 closed = [WYVSystem close:file];
    return wrote >= 0 && closed >= 0;
}

- (BOOL)appendToFile:(WYVString *)path
{
    WYVInt64 file = [WYVSystem openToAppend:path];
    if (file < 0) { return NO; }
    WYVInt64 wrote = [WYVSystem write:file from:self];
    WYVInt64 closed = [WYVSystem close:file];
    return wrote >= 0 && closed >= 0;
}

@end

// Reading goes on in twice the room when it is full, by a call for the rest.
@implementation WYVFile

+ (BOOL)isReadableFileAtPath:(WYVString *)path
{
    WYVByte one[1];
    WYVInt64 file = [WYVSystem openToRead:path];
    if (file < 0) { return NO; }
    // a folder can be opened, and not read
    WYVInt64 got = [WYVSystem read:file into:one count:1];
    [WYVSystem close:file];
    return got >= 0;
}

+ (WYVString *)restOf:(WYVInt64)file after:(const WYVByte *)had used:(WYVUInteger)used room:(WYVUInteger)room
{
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:room];
    for (WYVUInteger i = 0; i < used; i++) { all[i] = had[i]; }
    WYVUInteger n = used;
    while (n < room) {
        WYVInt64 got = [WYVSystem read:file into:all + n count:room - n];
        if (got < 0) { [WYVFile cannot:@\"read\" path:@\"to its end\"]; }
        if (got == 0) { return [WYVString stringWithBytes:all length:n]; }
        n += (WYVUInteger)got;
    }
    return [WYVFile restOf:file after:all used:n room:room * 2];
}

// Say so on standard error, and end the program.
+ (void)cannot:(WYVString *)what path:(WYVString *)path
{
    [WYVSystem complain:@\"wyve: cannot \"];
    [WYVSystem complain:what];
    [WYVSystem complain:@\" \"];
    [WYVSystem complain:path];
    [WYVSystem complain:@\"\\n\"];
    WYVUInteger none = 0;
    none = none - 1;
}

@end

@implementation WYVInput

+ (WYVString *)readToEnd
{
    WYVArray<WYVByte> *none = [WYVArray<WYVByte> arrayWithLength:0];
    return [WYVInput restAfter:none used:0 room:65536];
}

+ (WYVString *)restAfter:(const WYVByte *)had used:(WYVUInteger)used room:(WYVUInteger)room
{
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:room];
    for (WYVUInteger i = 0; i < used; i++) { all[i] = had[i]; }
    WYVUInteger n = used;
    while (n < room) {
        WYVInt64 got = [WYVSystem input:all + n count:room - n];
        if (got < 0) { [WYVFile cannot:@\"read\" path:@\"standard input\"]; }
        if (got == 0) { return [WYVString stringWithBytes:all length:n]; }
        n += (WYVUInteger)got;
    }
    return [WYVInput restAfter:all used:n room:room * 2];
}

// The next line, with the line break at its end; empty when there are no more. It takes one
// byte at a time from the system, so that nothing is lost to whoever reads next.
+ (WYVString *)readLine
{
    WYVArray<WYVByte> *none = [WYVArray<WYVByte> arrayWithLength:0];
    return [WYVInput lineAfter:none used:0 room:128];
}

+ (WYVString *)lineAfter:(const WYVByte *)had used:(WYVUInteger)used room:(WYVUInteger)room
{
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:room];
    for (WYVUInteger i = 0; i < used; i++) { all[i] = had[i]; }
    WYVUInteger n = used;
    while (n < room) {
        WYVInt64 got = [WYVSystem input:all + n count:1];
        if (got < 0) { [WYVFile cannot:@\"read\" path:@\"standard input\"]; }
        if (got == 0) { return [WYVString stringWithBytes:all length:n]; }
        n += 1;
        if (all[n - 1] == 10) { return [WYVString stringWithBytes:all length:n]; }
    }
    return [WYVInput lineAfter:all used:n room:room * 2];
}

@end

@implementation WYVProcessInfo

// The first is the program itself, as in Objective-C.
+ (WYVUInteger)argumentCount { return (WYVUInteger)[WYVSystem argumentCount]; }

// It ends the program if there is no such argument.
+ (WYVString *)argumentAtIndex:(WYVUInteger)index
{
    WYVInt64 length = [WYVSystem argumentLength:index];
    if (length < 0) { [WYVFile cannot:@\"find\" path:@\"that argument of the program\"]; }
    WYVArray<WYVByte> *text = [WYVArray<WYVByte> arrayWithLength:(WYVUInteger)length];
    WYVInt64 got = [WYVSystem argument:index into:text count:text.length];
    return [WYVString stringWithBytes:text length:(WYVUInteger)got];
}

@end

@interface WYVOutput
+ (void)print:(WYVString *)text;
+ (void)integer:(WYVInt64)value;
+ (void)size:(WYVUInt64)value;
@bounds(to: room)
+ (WYVUInteger)put:(WYVString *)part to:(WYVByte *)to room:(WYVUInteger)room;
@bounds(text: size)
+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size digits:(WYVUInt64)value minus:(BOOL)minus;
@bounds(text: size)
+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size integer:(WYVInt64)value;
@bounds(text: size)
+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size number:(double)value places:(WYVUInteger)places;
+ (void)byte:(WYVByte)value;
+ (void)number:(double)value places:(WYVUInteger)places;
@bounds(text: size)
+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size hex:(WYVUInt64)value upper:(BOOL)upper;
+ (void)hex:(WYVUInt64)value upper:(BOOL)upper;
+ (BOOL)signs:(WYVString *)text flags:(int)flags;
+ (WYVUInteger)widthOf:(WYVString *)text width:(WYVUInteger)width flags:(int)flags;
@bounds(to: room)
+ (WYVUInteger)pad:(WYVString *)text to:(WYVByte *)to room:(WYVUInteger)room width:(WYVUInteger)width flags:(int)flags;
+ (void)pad:(WYVString *)text width:(WYVUInteger)width flags:(int)flags;
+ (void)integer:(WYVInt64)value width:(WYVUInteger)width flags:(int)flags;
+ (void)size:(WYVUInt64)value width:(WYVUInteger)width flags:(int)flags;
+ (void)hex:(WYVUInt64)value upper:(BOOL)upper width:(WYVUInteger)width flags:(int)flags;
+ (void)byte:(WYVByte)value width:(WYVUInteger)width flags:(int)flags;
+ (void)number:(double)value places:(WYVUInteger)places width:(WYVUInteger)width flags:(int)flags;
@bounds(limbs: size)
+ (WYVUInteger)multiply:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used by:(WYVUInt64)factor;
@bounds(limbs: size)
+ (WYVUInteger)push:(WYVUInt64)digits to:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used by:(WYVUInt64)factor;
@bounds(limbs: size)
+ (double)nearest:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used digits:(WYVUInteger)digits more:(BOOL)more up:(WYVUInteger)up down:(WYVUInteger)down;
@bounds(limbs: size)
+ (WYVUInteger)shift:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used by:(WYVUInteger)bits;
@end

@implementation WYVOutput

// Copies `part` to the start of `to`. How many bytes that were.
+ (WYVUInteger)put:(WYVString *)part to:(WYVByte *)to room:(WYVUInteger)room
{
    if (part.length > room) { return 0; }
    for (WYVUInteger i = 0; i < part.length; i++) { to[i] = part[i]; }
    return part.length;
}

// These write a number to the end of `text`, and return where it starts.
// Two digits at a time, as dividing is what takes long.
+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size digits:(WYVUInt64)value minus:(BOOL)minus
{
    WYVString *pairs = @\"00010203040506070809101112131415161718192021222324252627282930313233343536373839404142434445464748495051525354555657585960616263646566676869707172737475767778798081828384858687888990919293949596979899\";
    WYVUInteger at = size;
    WYVUInteger rest = value;
    while (rest >= 100) {
        WYVUInteger two = rest % 100 * 2;
        at = at - 2;
        text[at] = pairs[two];
        text[at + 1] = pairs[two + 1];
        rest = rest / 100;
    }
    if (rest >= 10) {
        at = at - 2;
        text[at] = pairs[rest * 2];
        text[at + 1] = pairs[rest * 2 + 1];
    } else { at = at - 1; text[at] = (WYVByte)(rest + 48); }
    if (minus) { at = at - 1; text[at] = '-'; }
    return at;
}

+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size integer:(WYVInt64)value
{
    // the opposite of the lowest number does not fit, that of the next one does
    if (value < 0) { return [WYVOutput spell:text size:size digits:(WYVUInt64)(-(value + 1)) + 1 minus:YES]; }
    return [WYVOutput spell:text size:size digits:(WYVUInt64)value minus:NO];
}

+ (void)size:(WYVUInt64)value
{
    WYVByte text[24];
    WYVUInteger at = [WYVOutput spell:text size:24 digits:value minus:NO];
    WYVString *whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput print:whole];
}

+ (void)integer:(WYVInt64)value
{
    WYVByte text[24];
    WYVUInteger at = [WYVOutput spell:text size:24 integer:value];
    WYVString *whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput print:whole];
}

+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size hex:(WYVUInt64)value upper:(BOOL)upper
{
    WYVString *lower = @\"0123456789abcdef\";
    WYVString *capital = @\"0123456789ABCDEF\";
    WYVUInteger at = size;
    WYVUInteger rest = value;
    do {
        at -= 1;
        if (upper) { text[at] = capital[rest & 15]; } else { text[at] = lower[rest & 15]; }
        rest = rest >> 4;
    } while (rest != 0);
    return at;
}

+ (void)hex:(WYVUInt64)value upper:(BOOL)upper { [WYVOutput hex:value upper:upper width:0 flags:16]; }

// The flags of a number in `width` places: 1 to the left, 2 zeros before it, 4 a `+`, 8 a space for one,
// 16 for what has no sign. Does this get a `+` or a space? `nan` has none, as on macOS.
+ (BOOL)signs:(WYVString *)text flags:(int)flags
{
    if (flags >= 16 || (flags & 12) == 0) { return NO; }
    return text[0] != '-' && text[0] != 'n';
}

+ (WYVUInteger)widthOf:(WYVString *)text width:(WYVUInteger)width flags:(int)flags
{
    WYVUInteger size = text.length;
    if ([WYVOutput signs:text flags:flags]) { size += 1; }
    if (width > size) { return width; }
    return size;
}

// Writes it to the start of `to`. How many bytes that were.
+ (WYVUInteger)pad:(WYVString *)text to:(WYVByte *)to room:(WYVUInteger)room width:(WYVUInteger)width flags:(int)flags
{
    WYVUInteger size = [WYVOutput widthOf:text width:width flags:flags];
    if (size > room) { return 0; }
    WYVUInteger from = 0;
    if (flags < 16 && text[0] == '-') { from = 1; }
    // `inf` and `nan` get no zeros
    BOOL zeros = (flags & 3) == 2 && (flags >= 16 || text[from] <= '9');
    WYVUInteger at = 0;
    WYVUInteger left = size - text.length;
    BOOL signs = [WYVOutput signs:text flags:flags];
    if (signs) { left -= 1; }
    if ((flags & 1) == 0 && !zeros) { while (left > 0) { to[at] = ' '; at += 1; left -= 1; } }
    if (from == 1) { to[at] = '-'; at += 1; }
    if (signs) { if ((flags & 4) != 0) { to[at] = '+'; } else { to[at] = ' '; } at += 1; }
    if (zeros) { while (left > 0) { to[at] = '0'; at += 1; left -= 1; } }
    for (WYVUInteger i = from; i < text.length; i++) { to[at] = text[i]; at += 1; }
    while (left > 0) { to[at] = ' '; at += 1; left -= 1; }
    return at;
}

+ (void)pad:(WYVString *)text width:(WYVUInteger)width flags:(int)flags
{
    WYVByte to[1000];
    WYVUInteger many = [WYVOutput pad:text to:to room:1000 width:width flags:flags];
    WYVString *whole = [WYVString stringWithBytes:to length:many];
    [WYVOutput print:whole];
}

+ (void)integer:(WYVInt64)value width:(WYVUInteger)width flags:(int)flags
{
    WYVByte text[24];
    WYVUInteger at = [WYVOutput spell:text size:24 integer:value];
    WYVString *whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)size:(WYVUInt64)value width:(WYVUInteger)width flags:(int)flags
{
    WYVByte text[24];
    WYVUInteger at = [WYVOutput spell:text size:24 digits:value minus:NO];
    WYVString *whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)hex:(WYVUInt64)value upper:(BOOL)upper width:(WYVUInteger)width flags:(int)flags
{
    WYVByte text[24];
    WYVUInteger at = [WYVOutput spell:text size:24 hex:value upper:upper];
    WYVString *whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)byte:(WYVByte)value width:(WYVUInteger)width flags:(int)flags
{
    WYVByte text[1];
    text[0] = value;
    WYVString *whole = [WYVString stringWithBytes:text length:1];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)number:(double)value places:(WYVUInteger)places width:(WYVUInteger)width flags:(int)flags
{
    WYVByte text[360];
    WYVUInteger at = [WYVOutput spell:text size:360 number:value places:places];
    WYVString *all = [WYVString stringWithBytes:text + at length:360 - at];
    [WYVOutput pad:all width:width flags:flags];
}

+ (void)byte:(WYVByte)value
{
    WYVByte text[1];
    text[0] = value;
    WYVString *whole = [WYVString stringWithBytes:text length:1];
    [WYVOutput print:whole];
}

// `limbs` is one large number, nine digits to a limb, the lowest first.
+ (WYVUInteger)multiply:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used by:(WYVUInt64)factor
{
    WYVUInt64 carry = 0;
    for (WYVUInteger i = 0; i < used; i++) {
        WYVUInt64 x = limbs[i] * factor + carry;
        limbs[i] = x % 1000000000;
        carry = x / 1000000000;
    }
    if (carry == 0) { return used; }
    limbs[used] = carry;
    return used + 1;
}

// Divide by 2 to the `bits`, at most 29, and return what is left over.
// Times `factor`, plus `digits`.
+ (WYVUInteger)push:(WYVUInt64)digits to:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used by:(WYVUInt64)factor
{
    WYVUInt64 carry = digits;
    for (WYVUInteger i = 0; i < used; i++) {
        WYVUInt64 x = limbs[i] * factor + carry;
        limbs[i] = x % 1000000000;
        carry = x / 1000000000;
    }
    if (carry == 0) { return used; }
    limbs[used] = carry;
    return used + 1;
}

// The number in `limbs` times 10 to the `up`, over 10 to the `down`, as the nearest `double`.
// `more` says that a little is missing. Only one of `up` and `down` is not 0.
+ (double)nearest:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used digits:(WYVUInteger)digits more:(BOOL)more up:(WYVUInteger)up down:(WYVUInteger)down
{
    if (digits + up > 310 + down) { return 1.7976931348623157e308 * 10.0; }
    if (down > digits + 330) { return 0.0; }
    WYVUInteger n = used;
    for (WYVUInteger i = 0; i < up; i++) { n = [WYVOutput multiply:limbs size:size used:n by:10]; }
    BOOL rest = more;
    // times 2 to the `twice`, over 2 to the `half`, it is from 2 to the 55 on and below 2 to the 63
    WYVUInteger twice = 0;
    WYVUInteger half = 0;
    WYVUInteger skip = down / 9;
    WYVUInt64 ten = 1;
    for (WYVUInteger i = 0; i < down % 9; i++) { ten = ten * 10; }
    WYVUInt64 q = 0;
    while (YES) {
        // what is left without the last `down` digits, if that is below 10 to the 18
        q = 0;
        BOOL large = n > skip + 3;
        if (!large) {
            if (n > skip + 2) { q = limbs[skip + 2]; }
            if (q >= ten * 9) { large = YES; }
            else {
                q = q * 1000000000;
                if (n > skip + 1) { q += limbs[skip + 1]; }
                WYVUInt64 high = q / ten;
                WYVUInt64 low = (q % ten) * 1000000000;
                if (n > skip) { low += limbs[skip]; }
                q = high * 1000000000 + low / ten;
            }
        }
        if (large) {
            WYVUInteger over = [WYVOutput shift:limbs size:size used:n by:4];
            if (over > 0) { rest = YES; }
            half += 4;
            while (n > 0 && limbs[n - 1] == 0) { n = n - 1; }
        } else if (q < 36028797018963968) {
            WYVUInteger step = 1;
            if (q < 134217728) { step = 28; } else if (q < 2251799813685248) { step = 4; }
            n = [WYVOutput multiply:limbs size:size used:n by:1 << step];
            twice += step;
        } else { break; }
    }
    for (WYVUInteger i = 0; i < skip; i++) { if (i < n && limbs[i] > 0) { rest = YES; } }
    if (skip < n && limbs[skip] % ten > 0) { rest = YES; }

    // round to 53 bits, or to fewer where the smallest numbers are
    WYVUInteger bits = 0;
    while (q >> bits > 1) { bits += 1; }
    WYVUInteger drop = bits - 52;
    if (twice > half + bits + 1022) { drop += twice - (half + bits + 1022); }
    if (drop > 63) { return 0.0; }
    WYVUInt64 kept = q >> drop;
    WYVUInt64 lost = q & ((1 << drop) - 1);
    WYVUInt64 middle = 1 << (drop - 1);
    if (lost > middle || (lost == middle && (rest || (kept & 1) == 1))) { kept += 1; }
    double r = (double)kept;
    half += drop;
    if (half >= twice) { for (WYVUInteger i = 0; i < half - twice; i++) { r = r * 2.0; } }
    else { for (WYVUInteger i = 0; i < twice - half; i++) { r = r * 0.5; } }
    return r;
}

+ (WYVUInteger)shift:(WYVUInt64 *)limbs size:(WYVUInteger)size used:(WYVUInteger)used by:(WYVUInteger)bits
{
    WYVUInteger over = 0;
    WYVUInteger i = used;
    while (i > 0) {
        i = i - 1;
        WYVUInt64 x = over * 1000000000 + limbs[i];
        limbs[i] = x >> bits;
        over = x & ((1 << bits) - 1);
    }
    return over;
}

// Exact: the value times 10 to the `places` as a whole number, rounded once, to
// the nearest and from halfway to the even one, as C does.
+ (WYVUInteger)spell:(WYVByte *)text size:(WYVUInteger)size number:(double)value places:(WYVUInteger)places
{
    WYVUInt64 limbs[48];
    if (value != value) { return size - [WYVOutput put:@\"nan\" to:text + (size - 3) room:3]; }
    BOOL minus = NO;
    double a = value;
    if (value < 0.0 || 1.0 / value < 0.0) { minus = YES; a = -value; }
    if (a > 1.7976931348623157e308) {
        WYVUInteger three = [WYVOutput put:@\"inf\" to:text + (size - 3) room:3];
        if (minus) { text[size - 4] = '-'; return size - 1 - three; }
        return size - three;
    }

    // a whole number below 2 to the 53, times 2 to the `up`, over 2 to the `down`
    WYVUInteger up = 0;
    WYVUInteger down = 0;
    if (a > 0.0) {
        while (a >= 19342813113834066795298816.0) { a = a / 4294967296.0; up += 32; }
        while (a >= 9007199254740992.0) { a = a / 2.0; up += 1; }
        while (a < 1048576.0) { a = a * 4294967296.0; down += 32; }
        while (a < 4503599627370496.0) { a = a * 2.0; down += 1; }
    }
    WYVUInt64 whole = (WYVUInt64)a;
    limbs[0] = whole % 1000000000;
    limbs[1] = whole / 1000000000;
    WYVUInteger used = 2;
    for (WYVUInteger i = 0; i < places; i++) {
        used = [WYVOutput multiply:limbs size:48 used:used by:10];
    }
    while (up > 0) {
        WYVUInteger step = up;
        if (step > 20) { step = 20; }
        used = [WYVOutput multiply:limbs size:48 used:used by:1 << step];
        up = up - step;
    }
    BOOL more = NO;
    while (down > 1) {
        WYVUInteger step = down - 1;
        if (step > 29) { step = 29; }
        WYVUInteger over = [WYVOutput shift:limbs size:48 used:used by:step];
        if (over > 0) { more = YES; }
        down = down - step;
    }
    if (down == 1) {
        WYVUInteger half = [WYVOutput shift:limbs size:48 used:used by:1];
        if (half == 1 && (more || (limbs[0] & 1) == 1)) {
            WYVUInteger i = 0;
            while (limbs[i] == 999999999) { limbs[i] = 0; i += 1; }
            limbs[i] = limbs[i] + 1;
            if (i == used) { used += 1; }
        }
    }
    while (used > 0 && limbs[used - 1] == 0) { used = used - 1; }

    WYVUInteger at = size;
    WYVUInteger digits = 0;
    WYVUInteger next = 0;
    WYVUInt64 limb = 0;
    WYVUInteger left = 0;
    while (digits <= places || limb > 0 || next < used) {
        if (left == 0) {
            limb = 0;
            if (next < used) { limb = limbs[next]; next += 1; }
            left = 9;
        }
        if (digits == places && places > 0) { at = at - 1; text[at] = '.'; }
        at = at - 1;
        text[at] = (WYVByte)(limb % 10 + 48);
        limb = limb / 10;
        left = left - 1;
        digits += 1;
    }
    if (minus) { at = at - 1; text[at] = '-'; }
    return at;
}

+ (void)number:(double)value places:(WYVUInteger)places
{
    WYVByte text[360];
    WYVUInteger at = [WYVOutput spell:text size:360 number:value places:places];
    WYVString *all = [WYVString stringWithBytes:text + at length:360 - at];
    [WYVOutput print:all];
}

@end
"

/-- Where x86 goes one way for all of 8 to 32 bytes to tell whether two are the same. -/
def oneWay (least : String) : String := s!"    if (n {least}) \{\n        if (n > 32)"

/-- The way of longer strings to their order, on x86. Among 33 to 64 bytes there is no jump on whether they differ,
    which nothing foretells: if they do not, the first bytes are compared, which are the same then. -/
def longOrder (least : String) : String := s!"    if (n {least}) \{
        WYVUInteger i = [WYVBytes orderDifferenceOf:self.bytes and:other.bytes count:n];
        if (n > 32 && n <= 64) \{
            WYVUInteger k = i < n ? i : 0;
            int above = self[k] > other[k] ? 1 : 0;
            int below = self[k] < other[k] ? 1 : 0;
            return above - below;
        }"

/-- Up to 32 bytes, by masked loads. They come first, and leave before anything is asked that is about longer ones:
    a jump more on this way was felt. -/
def shortFirst : String := "    if (n <= 32) {
        WYVUInteger i = [WYVBytes nearDifferenceOf:self.bytes and:other.bytes count:n];
        if (i < n) { return self[i] < other[i] ? -1 : 1; }
        return 0;
    }
"

/-- With masked loads, comparing the order goes one way for all up to 32 bytes instead of asking for the length;
    on other x86 for 8 to 32. -/
def prelude : String :=
  let long := "    if (n > 16) {\n        WYVUInteger i = [WYVBytes nearDifferenceOf:self.bytes and:other.bytes count:n];"
  match near with
  | .steps => if x86 then (preludeText.replace (oneWay "> 16") (oneWay ">= 8")).replace long ("    if (n >= 8 && n <= 32) { return [self orderShort:other]; }\n" ++ longOrder "> 32") else preludeText
  | .masked => (if x86 then preludeText.replace (oneWay "> 16") (oneWay ">= 8") else preludeText).replace long (shortFirst ++ longOrder "> 32")

/-- What the dictionaries use, for the programs that have one: see `Wyve.Dictionary`. -/
def preludeTables : String :=
  let each (f : String → String → String) := String.join (([("int", "int"), ("int64", "WYVInt64"), ("uint64", "WYVUInt64"), ("float", "float"), ("double", "double"), ("byte", "WYVByte"), ("bool", "BOOL")] : List (String × String)).map fun (w, t) => f w t)
  let sorted (f : String → String → String) := String.join (([("int", "int"), ("int64", "WYVInt64"), ("uint64", "WYVUInt64"), ("float", "float"), ("double", "double"), ("byte", "WYVByte")] : List (String × String)).map fun (w, t) => f w t)
  let table := "keys:(const WYVByte *)keys used:(WYVUInteger)used ends:(const WYVUInteger *)ends count:(WYVUInteger)count"
  -- a merge sort that keeps the order of equals; `less` says whether `a` comes before `b`
  let merge (head less : String) := head ++ "
{
    WYVUInteger n = 0;
    if (count > 0) { n = count - 1; }
    WYVArray<WYVUInteger> *order = [WYVArray<WYVUInteger> arrayWithLength:n];
    WYVArray<WYVUInteger> *next = [WYVArray<WYVUInteger> arrayWithLength:n];
    for (WYVUInteger i = 0; i < n; i++) { order[i] = i; }
    WYVUInteger width = 1;
    while (width < n) {
        WYVUInteger from = 0;
        while (from < n) {
            WYVUInteger middle = n;
            if (n - from > width) { middle = from + width; }
            WYVUInteger end = n;
            if (n - middle > width) { end = middle + width; }
            WYVUInteger i = from;
            WYVUInteger j = middle;
            for (WYVUInteger k = 0; k < end - from; k++) {
                BOOL right = i == middle;
                if (i < middle && j < end) { WYVUInteger a = order[j]; WYVUInteger b = order[i]; " ++ less ++ " }
                if (right) { next[from + k] = order[j]; j += 1; } else { next[from + k] = order[i]; i += 1; }
            }
            from = end;
        }
        for (WYVUInteger i = 0; i < n; i++) { order[i] = next[i]; }
        width = width * 2;
    }
    return order;
}
"
  "
@interface WYVTable
+ (WYVUInt64)hash:(WYVString *)key;
@bounds(keys: used, ends: count, slots: room)
+ (WYVUInteger)find:(WYVString *)key " ++ table ++ " slots:(const WYVUInteger *)slots room:(WYVUInteger)room;
@bounds(keys: used, ends: count, slots: room)
+ (void)note:(WYVUInteger)k from:(WYVUInteger)first " ++ table ++ " slots:(WYVUInteger *)slots room:(WYVUInteger)room;
@bounds(keys: used, ends: count)
+ (WYVString *)keyAt:(WYVUInteger)i " ++ table ++ ";
+ (WYVUInteger)put:(WYVString *)s into:(WYVMutableArray<WYVByte> *)text;
@bounds(text: n)
+ (WYVString *)text:(WYVUInteger)v of:(const WYVByte *)text count:(WYVUInteger)n;
@bounds(text: n)
+ (WYVByte)byte:(WYVUInteger)i in:(WYVUInteger)v of:(const WYVByte *)text count:(WYVUInteger)n;
@bounds(keys: used, ends: count)
+ (void)sort:(const WYVByte *)keys used:(WYVUInteger)used ends:(WYVUInteger *)ends count:(WYVUInteger)count;
@bounds(keys: used, ends: count)
+ (WYVString *)join:(const WYVByte *)keys used:(WYVUInteger)used ends:(const WYVUInteger *)ends count:(WYVUInteger)count by:(WYVString *)by;
+ (void)split:(WYVString *)text by:(WYVString *)by to:(WYVMutableArray<WYVByte> *)keys ends:(WYVMutableArray<WYVUInteger> *)ends;
@bounds(keys: used, ends: count)
+ (WYVArray<WYVUInteger> *)sortKeys:(const WYVByte *)keys used:(WYVUInteger)used ends:(const WYVUInteger *)ends count:(WYVUInteger)count;
" ++ each (fun w t => s!"@bounds(values: count)
+ ({t}){w}At:(WYVUInteger)k in:(const {t} *)values count:(WYVUInteger)count;
") ++ sorted (fun w t => s!"@bounds(values: count)
+ (WYVArray<WYVUInteger> *){w}Order:(const {t} *)values count:(WYVUInteger)count;
") ++ "@end

@implementation WYVTable

// FNV-1a, in 32 bits
+ (WYVUInt64)hash:(WYVString *)key
{
    WYVUInt64 h = 2166136261;
    for (WYVUInteger i = 0; i < key.length; i++) { h = ((h ^ (WYVUInt64)key[i]) * 16777619) & 0xffffffff; }
    return h ^ (h >> 15);
}

// The number of the key, or 0. There always is a slot without one.
+ (WYVUInteger)find:(WYVString *)key " ++ table ++ " slots:(const WYVUInteger *)slots room:(WYVUInteger)room
{
    WYVUInt64 h = [WYVTable hash:key];
    WYVUInteger at = h & (room - 1);
    while (slots[at] != 0) {
        WYVUInteger k = slots[at];
        WYVUInteger start = ends[k] >> 28;
        WYVUInteger length = ends[k] & 268435455;
        if (length == key.length) {
            WYVUInteger same = [WYVBytes differenceOf:keys + start and:key.bytes count:length];
            if (same == length) { return k; }
        }
        at = (at + 1) & (room - 1);
    }
    return 0;
}

// Give the keys from `first` to `k` a slot. If these are all, the slots are new.
+ (void)note:(WYVUInteger)k from:(WYVUInteger)first " ++ table ++ " slots:(WYVUInteger *)slots room:(WYVUInteger)room
{
    WYVUInteger from = first;
    if (from == 1) { for (WYVUInteger i = 0; i < room; i++) { slots[i] = 0; } }
    while (from <= k) {
        WYVString *key = [WYVString stringWithBytes:keys + (ends[from] >> 28) length:ends[from] & 268435455];
        WYVUInt64 h = [WYVTable hash:key];
        WYVUInteger at = h & (room - 1);
        while (slots[at] != 0) { at = (at + 1) & (room - 1); }
        slots[at] = from;
        from += 1;
    }
}

// Only the numbers change places: what a string is made of stays where it is, as there may be other names for it.
+ (void)sort:(const WYVByte *)keys used:(WYVUInteger)used ends:(WYVUInteger *)ends count:(WYVUInteger)count
{
    @autoreleasepool {
        WYVArray<WYVUInteger> *order = [WYVTable sortKeys:keys used:used ends:ends count:count];
        WYVArray<WYVUInteger> *next = [WYVArray<WYVUInteger> arrayWithLength:count];
        for (WYVUInteger i = 0; i < order.length; i++) { next[i + 1] = ends[order[i] + 1]; }
        [WYVCopy uint64:next to:ends count:count];
    }
}

+ (WYVString *)join:(const WYVByte *)keys used:(WYVUInteger)used ends:(const WYVUInteger *)ends count:(WYVUInteger)count by:(WYVString *)by
{
    if (count < 2) { return @\"\"; }
    WYVUInteger letters = 0;
    for (WYVUInteger i = 1; i < count; i++) { letters += ends[i] & 268435455; }
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:letters + (count - 2) * by.length];
    WYVUInteger at = 0;
    for (WYVUInteger i = 0; i + 1 < count; i++) {
        if (i > 0) { [WYVCopy byte:by.bytes to:all + at count:by.length]; at += by.length; }
        WYVUInteger length = ends[i + 1] & 268435455;
        [WYVCopy byte:keys + (ends[i + 1] >> 28) to:all + at count:length];
        at += length;
    }
    return [WYVString stringWithBytes:all length:at];
}

// As in Objective-C, there is one more part than there are places to cut, and nothing cuts at \"\".
+ (void)split:(WYVString *)text by:(WYVString *)by to:(WYVMutableArray<WYVByte> *)keys ends:(WYVMutableArray<WYVUInteger> *)ends
{
    WYVUInteger at = 0;
    while (by.length > 0) {
        WYVString *rest = [text substringFrom:at length:text.length - at];
        WYVUInteger end = 0;
        if (by.length == 1) { end = [rest indexOf:by[0]]; } else { end = [rest indexOfString:by]; }
        if (end == rest.length) { break; }
        WYVString *part = [rest substringFrom:0 length:end];
        WYVUInteger placed = [WYVTable put:part into:keys];
        [ends addObject:placed];
        at += end + by.length;
    }
    WYVString *last = [text substringFrom:at length:text.length - at];
    WYVUInteger placed = [WYVTable put:last into:keys];
    [ends addObject:placed];
}

// a string in a struct, an array or a dictionary, as a number: see `Texts.lean`
+ (WYVUInteger)put:(WYVString *)s into:(WYVMutableArray<WYVByte> *)text
{
    WYVUInteger n = s.length;
    if (n == 0) { return 0; }
    WYVUInteger at = text.count;
    // these stop a program with a string, or a text, that is too long
    WYVUInteger a = 268435455 - n;
    WYVUInteger b = 68719476735 - at;
    [text addObjectsFromArray:s];
    return (at << 28) | n;
}
+ (WYVString *)text:(WYVUInteger)v of:(const WYVByte *)text count:(WYVUInteger)n
{
    return [WYVString stringWithBytes:text + (v >> 28) length:v & 268435455];
}
+ (WYVByte)byte:(WYVUInteger)i in:(WYVUInteger)v of:(const WYVByte *)text count:(WYVUInteger)n
{
    WYVUInteger left = (v & 268435455) - 1 - i;
    return text[(v >> 28) + i];
}

+ (WYVString *)keyAt:(WYVUInteger)i " ++ table ++ "
{
    return [WYVString stringWithBytes:keys + (ends[i + 1] >> 28) length:ends[i + 1] & 268435455];
}

" ++ each (fun w t => s!"+ ({t}){w}At:(WYVUInteger)k in:(const {t} *)values count:(WYVUInteger)count \{ return values[k]; }
") ++ sorted (fun w t => merge s!"+ (WYVArray<WYVUInteger> *){w}Order:(const {t} *)values count:(WYVUInteger)count" "right = values[a + 1] < values[b + 1];") ++
  merge "+ (WYVArray<WYVUInteger> *)sortKeys:(const WYVByte *)keys used:(WYVUInteger)used ends:(const WYVUInteger *)ends count:(WYVUInteger)count"
    "WYVString *x = [WYVString stringWithBytes:keys + (ends[a + 1] >> 28) length:ends[a + 1] & 268435455]; WYVString *y = [WYVString stringWithBytes:keys + (ends[b + 1] >> 28) length:ends[b + 1] & 268435455]; right = [x compare:y] < 0;" ++ "
@end
"

/-- For `addObjectsFromArray:`, and arrays of strings. -/
def preludeCopy : String :=
  let each (f : String → String → String) := String.join (([("int", "int"), ("int64", "WYVInt64"), ("uint64", "WYVUInt64"), ("float", "float"), ("double", "double"), ("byte", "WYVByte"), ("bool", "BOOL")] : List (String × String)).map fun (w, t) => f w t)
  "
@interface WYVCopy
" ++ each (fun w t => s!"@bounds(from: count, to: count)
+ (void){w}:(const {t} *)from to:({t} *)to count:(WYVUInteger)count;
") ++ "@end

@implementation WYVCopy
" ++ each (fun w t => s!"+ (void){w}:(const {t} *)from to:({t} *)to count:(WYVUInteger)count \{ for (WYVUInteger i = 0; i < count; i++) \{ to[i] = from[i]; } }
") ++ "@end
"

end Wyve
