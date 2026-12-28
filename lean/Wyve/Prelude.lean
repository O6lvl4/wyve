import Wyve.Parse
/-
  What `WYVString` can do and how `WYVLog` and `stringWithFormat:` spell numbers, in Wyve. It is compiled,
  checked and covered by the theorems like any program; a module gets the functions
  it uses. Only `print:` is not written here: it is `Def.print`.
-/
namespace Wyve


def prelude : String := "
@interface WYVString
- (BOOL)isEqualToString:(WYVString)other;
- (BOOL)hasPrefix:(WYVString)start;
- (BOOL)hasSuffix:(WYVString)end;
- (WYVUInt64)length;
- (WYVUInt64)indexOf:(WYVByte)byte;
- (WYVUInt64)indexOfString:(WYVString)part;
- (int)compare:(WYVString)other;
- (WYVUInt64)firstEight;
- (WYVUInt64)eight;
- (WYVUInt64)eightInOrder;
- (WYVUInt64)firstEightFrom:(WYVUInt64)start;
- (WYVUInt64)commonStart:(WYVString)other;
- (WYVString)substringToIndex:(WYVUInt64)end;
- (WYVString)substringFromIndex:(WYVUInt64)start;
- (WYVString)stringByTrimmingWhitespace;
- (WYVUInt64)spaces;
- (double)longDoubleValue;
- (int)intValue;
- (double)doubleValue;
- (WYVString)stringByAppendingString:(WYVString)other;
+ (WYVString)stringWithContentsOfFile:(WYVString)path;
- (BOOL)writeToFile:(WYVString)path;
- (BOOL)appendToFile:(WYVString)path;
@end

// What the system is asked for. An answer below 0 says that it could not be done.
@interface WYVSystem
+ (void)complain:(WYVString)text;
+ (WYVInt64)openToRead:(WYVString)text;
+ (WYVInt64)create:(WYVString)text;
+ (WYVInt64)openToAppend:(WYVString)text;
@bounds(into: count)
+ (WYVInt64)read:(WYVInt64)file into:(WYVByte *)into count:(WYVUInt64)count;
+ (WYVInt64)write:(WYVInt64)file from:(WYVString)text;
+ (WYVInt64)leftIn:(WYVInt64)file;
+ (WYVInt64)close:(WYVInt64)file;
@bounds(into: count)
+ (WYVInt64)input:(WYVByte *)into count:(WYVUInt64)count;
+ (WYVInt64)argumentCount;
+ (WYVInt64)argumentLength:(WYVUInt64)index;
@bounds(into: count)
+ (WYVInt64)argument:(WYVUInt64)index into:(WYVByte *)into count:(WYVUInt64)count;
@end

@interface WYVFile
+ (BOOL)isReadableFileAtPath:(WYVString)path;
@bounds(had: used)
+ (WYVString)restOf:(WYVInt64)file after:(const WYVByte *)had used:(WYVUInt64)used room:(WYVUInt64)room;
+ (void)cannot:(WYVString)what path:(WYVString)path;
@end

@interface WYVInput
+ (WYVString)readToEnd;
+ (WYVString)readLine;
@bounds(had: used)
+ (WYVString)restAfter:(const WYVByte *)had used:(WYVUInt64)used room:(WYVUInt64)room;
@bounds(had: used)
+ (WYVString)lineAfter:(const WYVByte *)had used:(WYVUInt64)used room:(WYVUInt64)room;
@end

@interface WYVProcessInfo
+ (WYVUInt64)argumentCount;
+ (WYVString)argumentAtIndex:(WYVUInt64)index;
@end

// Loops over bytes that run on whole vectors. All return `n` if there is no such place.
@interface WYVBytes
@bounds(a: n, b: n) @scan(require)
+ (WYVUInt64)differenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInt64)n;
@bounds(a: n) @scan(require)
+ (WYVUInt64)find:(WYVByte)c in:(const WYVByte *)a count:(WYVUInt64)n;
@bounds(a: n, b: n) @scan(require)
+ (WYVUInt64)findBoth:(WYVByte)c in:(const WYVByte *)a and:(WYVByte)d in:(const WYVByte *)b count:(WYVUInt64)n;
@end

@implementation WYVBytes

+ (WYVUInt64)differenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(WYVUInt64)n
{
    for (WYVUInt64 i = 0; i < n; i++) { if (a[i] != b[i]) { return i; } }
    return n;
}

+ (WYVUInt64)find:(WYVByte)c in:(const WYVByte *)a count:(WYVUInt64)n
{
    for (WYVUInt64 i = 0; i < n; i++) { if (a[i] == c) { return i; } }
    return n;
}

+ (WYVUInt64)findBoth:(WYVByte)c in:(const WYVByte *)a and:(WYVByte)d in:(const WYVByte *)b count:(WYVUInt64)n
{
    for (WYVUInt64 i = 0; i < n; i++) { if (a[i] == c && b[i] == d) { return i; } }
    return n;
}

@end

@implementation WYVString

- (WYVUInt64)length { return self.length; }

- (BOOL)isEqualToString:(WYVString)other
{
    WYVUInt64 n = self.length;
    if (n != other.length) { return NO; }
    // short ones as two, four or eight numbers, which overlap: no loop, and no branch on where they differ
    if (n >= 8 && n <= 64) {
        WYVUInt64 d = ([self eight] ^ [other eight]) | ([[self substringFromIndex:n - 8] eight] ^ [[other substringFromIndex:n - 8] eight]);
        if (n <= 16) { return d == 0; }
        d = d | ([[self substringFromIndex:8] eight] ^ [[other substringFromIndex:8] eight]) | ([[self substringFromIndex:n - 16] eight] ^ [[other substringFromIndex:n - 16] eight]);
        if (n <= 32) { return d == 0; }
        return (d | ([[self substringFromIndex:16] eight] ^ [[other substringFromIndex:16] eight]) | ([[self substringFromIndex:24] eight] ^ [[other substringFromIndex:24] eight])
            | ([[self substringFromIndex:n - 24] eight] ^ [[other substringFromIndex:n - 24] eight]) | ([[self substringFromIndex:n - 32] eight] ^ [[other substringFromIndex:n - 32] eight])) == 0;
    }
    if (n < 8) { return [WYVBytes differenceOf:self.bytes and:other.bytes count:n] == n; }
    // most long ones that differ do so early
    if ((([self eight] ^ [other eight]) | ([[self substringFromIndex:8] eight] ^ [[other substringFromIndex:8] eight]) | ([[self substringFromIndex:16] eight] ^ [[other substringFromIndex:16] eight]) | ([[self substringFromIndex:24] eight] ^ [[other substringFromIndex:24] eight])
        | ([[self substringFromIndex:32] eight] ^ [[other substringFromIndex:32] eight]) | ([[self substringFromIndex:40] eight] ^ [[other substringFromIndex:40] eight]) | ([[self substringFromIndex:48] eight] ^ [[other substringFromIndex:48] eight]) | ([[self substringFromIndex:56] eight] ^ [[other substringFromIndex:56] eight])) != 0) { return NO; }
    return [WYVBytes differenceOf:self.bytes + 64 and:other.bytes + 64 count:n - 64] == n - 64;
}

- (BOOL)hasPrefix:(WYVString)start
{
    if (start.length > self.length) { return NO; }
    return [WYVBytes differenceOf:self.bytes and:start.bytes count:start.length] == start.length;
}

- (BOOL)hasSuffix:(WYVString)end
{
    if (end.length > self.length) { return NO; }
    WYVUInt64 from = self.length - end.length;
    return [WYVBytes differenceOf:self.bytes + from and:end.bytes count:end.length] == end.length;
}

// `length` if it is not there, like the next one.
- (WYVUInt64)indexOf:(WYVByte)byte
{
    return [WYVBytes find:byte in:self.bytes count:self.length];
}

- (WYVUInt64)indexOfString:(WYVString)part
{
    if (part.length == 0) { return 0; }
    if (part.length > self.length) { return self.length; }
    // where the first and the last byte are right, look at the others
    WYVUInt64 last = part.length - 1;
    WYVUInt64 count = self.length - last;
    WYVByte c = part[0];
    WYVByte d = part[last];
    WYVUInt64 at = 0;
    while (at < count) {
        at += [WYVBytes findBoth:c in:self.bytes + at and:d in:self.bytes + (at + last) count:count - at];
        if (at == count) { return self.length; }
        if ([WYVBytes differenceOf:self.bytes + at and:part.bytes count:part.length] == part.length) { return at; }
        at += 1;
    }
    return self.length;
}

// -1, 0 or 1, by bytes
- (WYVString)substringToIndex:(WYVUInt64)end { return [WYVString stringWithBytes:self.bytes length:end]; }
- (WYVString)substringFromIndex:(WYVUInt64)start { return [WYVString stringWithBytes:self.bytes + start length:self.length - start]; }

// how many spaces, tabs and line breaks it starts with
- (WYVUInt64)spaces
{
    WYVUInt64 i = 0;
    while (i < self.length && (self[i] == ' ' || self[i] >= 9 && self[i] <= 13)) { i++; }
    return i;
}

// without those at both ends
- (WYVString)stringByTrimmingWhitespace
{
    WYVUInt64 start = [self spaces];
    WYVUInt64 end = self.length;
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

- (WYVUInt64)firstEight
{
    if (self.length >= 8) {
        return [self eightInOrder];
    }
    WYVUInt64 v = 0;
    for (WYVUInt64 i = 0; i < 8; i++) { v = v << 8; if (i < self.length) { v = v | (WYVUInt64)self[i]; } }
    return v;
}

- (WYVUInt64)firstEightFrom:(WYVUInt64)start { return [[self substringFromIndex:start] firstEight]; }

// how many bytes the two have in common at the start
- (WYVUInt64)commonStart:(WYVString)other
{
    WYVUInt64 both = self.length;
    if (other.length < both) { both = other.length; }
    return [WYVBytes differenceOf:self.bytes and:other.bytes count:both];
}

- (int)compare:(WYVString)other
{
    WYVUInt64 both = self.length;
    if (other.length < both) { both = other.length; }
    // Eight bytes at a time, and the first eight that differ are picked without a branch, as where
    // that is cannot be foretold. The last ones overlap those before, which are the same by then.
    if (both >= 8 && both <= 16) {
        WYVUInt64 a = [[self substringFromIndex:both - 8] eightInOrder];
        WYVUInt64 b = [[other substringFromIndex:both - 8] eightInOrder];
        WYVUInt64 a0 = [self eightInOrder];
        WYVUInt64 b0 = [other eightInOrder];
        if (a0 != b0) { a = a0; b = b0; }
        if (a != b) { return a < b ? -1 : 1; }
    } else {
        WYVUInt64 i = [WYVBytes differenceOf:self.bytes and:other.bytes count:both];
        if (i < both) { return self[i] < other[i] ? -1 : 1; }
    }
    if (self.length < other.length) { return -1; }
    if (self.length > other.length) { return 1; }
    return 0;
}

// A new string, in the pool that is open where this is called.
- (WYVString)stringByAppendingString:(WYVString)other
{
    WYVByte *text = [WYVByte join:self and:other];
    return [WYVString stringWithBytes:text length:text.length];
}

// The number at the start, the nearest there is, as in C; 0 if there is none.
- (double)doubleValue
{
    WYVUInt64 i = [self spaces];
    BOOL minus = NO;
    if (i < self.length && (self[i] == '-' || self[i] == '+')) { minus = self[i] == '-'; i += 1; }
    // up to 15 digits and no exponent, as nearly all are: then both parts are exact, and it is rounded once
    WYVUInt64 whole = 0;
    WYVUInt64 digits = 0;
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
    WYVUInt64 i = [self spaces];
    BOOL minus = NO;
    if (i < self.length && (self[i] == '-' || self[i] == '+')) { minus = self[i] == '-'; i += 1; }
    // `whole` times 10 to the `up`, over 10 to the `down`; `digits` counts from the first that is not 0
    WYVUInt64 whole = 0;
    WYVUInt64 digits = 0;
    WYVUInt64 up = 0;
    WYVUInt64 down = 0;
    WYVUInt64 used = 0;
    BOOL point = NO;
    BOOL more = NO;
    WYVUInt64 pending = 0;
    WYVUInt64 count = 0;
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
        WYVUInt64 j = i + 1;
        BOOL below = NO;
        if (self[j] == '-' || self[j] == '+') { below = self[j] == '-'; j += 1; }
        WYVUInt64 e = 0;
        while (j < self.length && self[j] >= '0' && self[j] <= '9') { if (e < 100000000) { e = e * 10 + ((WYVUInt64)self[j] - 48); } j += 1; }
        if (below) { down += e; } else { up += e; }
    }
    if (up >= down) { up = up - down; down = 0; } else { down = down - up; up = 0; }
    double r = 0.0;
    if (digits <= 15 && up <= 22 && down <= 22) {
        // both are exact, so this is rounded once
        double ten = 1.0;
        for (WYVUInt64 k = 0; k < up + down; k++) { ten = ten * 10.0; }
        if (down > 0) { r = (double)whole / ten; } else { r = (double)whole * ten; }
    } else {
        WYVUInt64 last = 1;
        for (WYVUInt64 k = 0; k < count; k++) { last = last * 10; }
        used = [WYVOutput push:pending to:limbs size:140 used:used by:last];
        r = [WYVOutput nearest:limbs size:140 used:used digits:digits more:more up:up down:down];
    }
    if (minus) { return -r; }
    return r;
}

// The number at the start; 0 if there is none. One too large for an `int` traps.
- (int)intValue
{
    WYVUInt64 i = [self spaces];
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
+ (WYVString)stringWithContentsOfFile:(WYVString)path
{
    WYVArray<WYVByte> *none = [WYVArray<WYVByte> arrayWithLength:0];
    WYVInt64 file = [WYVSystem openToRead:path];
    if (file < 0) { [WYVFile cannot:@\"read\" path:path]; }
    // room for all of it, and for one byte more, so that the end shows
    WYVUInt64 room = 65536;
    WYVInt64 left = [WYVSystem leftIn:file];
    if (left > 0 && left < 0x10000000000) { room = (WYVUInt64)left + 1; }
    WYVString all = [WYVFile restOf:file after:none used:0 room:room];
    [WYVSystem close:file];
    return all;
}

// NO if not all of it could be written.
- (BOOL)writeToFile:(WYVString)path
{
    WYVInt64 file = [WYVSystem create:path];
    if (file < 0) { return NO; }
    WYVInt64 wrote = [WYVSystem write:file from:self];
    WYVInt64 closed = [WYVSystem close:file];
    return wrote >= 0 && closed >= 0;
}

- (BOOL)appendToFile:(WYVString)path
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

+ (BOOL)isReadableFileAtPath:(WYVString)path
{
    WYVByte one[1];
    WYVInt64 file = [WYVSystem openToRead:path];
    if (file < 0) { return NO; }
    // a folder can be opened, and not read
    WYVInt64 got = [WYVSystem read:file into:one count:1];
    [WYVSystem close:file];
    return got >= 0;
}

+ (WYVString)restOf:(WYVInt64)file after:(const WYVByte *)had used:(WYVUInt64)used room:(WYVUInt64)room
{
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:room];
    for (WYVUInt64 i = 0; i < used; i++) { all[i] = had[i]; }
    WYVUInt64 n = used;
    while (n < room) {
        WYVInt64 got = [WYVSystem read:file into:all + n count:room - n];
        if (got < 0) { [WYVFile cannot:@\"read\" path:@\"to its end\"]; }
        if (got == 0) { return [WYVString stringWithBytes:all length:n]; }
        n += (WYVUInt64)got;
    }
    return [WYVFile restOf:file after:all used:n room:room * 2];
}

// Say so on standard error, and end the program.
+ (void)cannot:(WYVString)what path:(WYVString)path
{
    [WYVSystem complain:@\"wyve: cannot \"];
    [WYVSystem complain:what];
    [WYVSystem complain:@\" \"];
    [WYVSystem complain:path];
    [WYVSystem complain:@\"\\n\"];
    WYVUInt64 none = 0;
    none = none - 1;
}

@end

@implementation WYVInput

+ (WYVString)readToEnd
{
    WYVArray<WYVByte> *none = [WYVArray<WYVByte> arrayWithLength:0];
    return [WYVInput restAfter:none used:0 room:65536];
}

+ (WYVString)restAfter:(const WYVByte *)had used:(WYVUInt64)used room:(WYVUInt64)room
{
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:room];
    for (WYVUInt64 i = 0; i < used; i++) { all[i] = had[i]; }
    WYVUInt64 n = used;
    while (n < room) {
        WYVInt64 got = [WYVSystem input:all + n count:room - n];
        if (got < 0) { [WYVFile cannot:@\"read\" path:@\"standard input\"]; }
        if (got == 0) { return [WYVString stringWithBytes:all length:n]; }
        n += (WYVUInt64)got;
    }
    return [WYVInput restAfter:all used:n room:room * 2];
}

// The next line, with the line break at its end; empty when there are no more. It takes one
// byte at a time from the system, so that nothing is lost to whoever reads next.
+ (WYVString)readLine
{
    WYVArray<WYVByte> *none = [WYVArray<WYVByte> arrayWithLength:0];
    return [WYVInput lineAfter:none used:0 room:128];
}

+ (WYVString)lineAfter:(const WYVByte *)had used:(WYVUInt64)used room:(WYVUInt64)room
{
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:room];
    for (WYVUInt64 i = 0; i < used; i++) { all[i] = had[i]; }
    WYVUInt64 n = used;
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
+ (WYVUInt64)argumentCount { return (WYVUInt64)[WYVSystem argumentCount]; }

// It ends the program if there is no such argument.
+ (WYVString)argumentAtIndex:(WYVUInt64)index
{
    WYVInt64 length = [WYVSystem argumentLength:index];
    if (length < 0) { [WYVFile cannot:@\"find\" path:@\"that argument of the program\"]; }
    WYVArray<WYVByte> *text = [WYVArray<WYVByte> arrayWithLength:(WYVUInt64)length];
    WYVInt64 got = [WYVSystem argument:index into:text count:text.length];
    return [WYVString stringWithBytes:text length:(WYVUInt64)got];
}

@end

@interface WYVOutput
+ (void)print:(WYVString)text;
+ (void)integer:(WYVInt64)value;
+ (void)size:(WYVUInt64)value;
@bounds(to: room)
+ (WYVUInt64)put:(WYVString)part to:(WYVByte *)to room:(WYVUInt64)room;
@bounds(text: size)
+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size digits:(WYVUInt64)value minus:(BOOL)minus;
@bounds(text: size)
+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size integer:(WYVInt64)value;
@bounds(text: size)
+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size number:(double)value places:(WYVUInt64)places;
+ (void)byte:(WYVByte)value;
+ (void)number:(double)value places:(WYVUInt64)places;
@bounds(text: size)
+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size hex:(WYVUInt64)value upper:(BOOL)upper;
+ (void)hex:(WYVUInt64)value upper:(BOOL)upper;
+ (BOOL)signs:(WYVString)text flags:(int)flags;
+ (WYVUInt64)widthOf:(WYVString)text width:(WYVUInt64)width flags:(int)flags;
@bounds(to: room)
+ (WYVUInt64)pad:(WYVString)text to:(WYVByte *)to room:(WYVUInt64)room width:(WYVUInt64)width flags:(int)flags;
+ (void)pad:(WYVString)text width:(WYVUInt64)width flags:(int)flags;
+ (void)integer:(WYVInt64)value width:(WYVUInt64)width flags:(int)flags;
+ (void)size:(WYVUInt64)value width:(WYVUInt64)width flags:(int)flags;
+ (void)hex:(WYVUInt64)value upper:(BOOL)upper width:(WYVUInt64)width flags:(int)flags;
+ (void)byte:(WYVByte)value width:(WYVUInt64)width flags:(int)flags;
+ (void)number:(double)value places:(WYVUInt64)places width:(WYVUInt64)width flags:(int)flags;
@bounds(limbs: size)
+ (WYVUInt64)multiply:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)factor;
@bounds(limbs: size)
+ (WYVUInt64)push:(WYVUInt64)digits to:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)factor;
@bounds(limbs: size)
+ (double)nearest:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used digits:(WYVUInt64)digits more:(BOOL)more up:(WYVUInt64)up down:(WYVUInt64)down;
@bounds(limbs: size)
+ (WYVUInt64)shift:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)bits;
@end

@implementation WYVOutput

// Copies `part` to the start of `to`. How many bytes that were.
+ (WYVUInt64)put:(WYVString)part to:(WYVByte *)to room:(WYVUInt64)room
{
    if (part.length > room) { return 0; }
    for (WYVUInt64 i = 0; i < part.length; i++) { to[i] = part[i]; }
    return part.length;
}

// These write a number to the end of `text`, and return where it starts.
// Two digits at a time, as dividing is what takes long.
+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size digits:(WYVUInt64)value minus:(BOOL)minus
{
    WYVString pairs = @\"00010203040506070809101112131415161718192021222324252627282930313233343536373839404142434445464748495051525354555657585960616263646566676869707172737475767778798081828384858687888990919293949596979899\";
    WYVUInt64 at = size;
    WYVUInt64 rest = value;
    while (rest >= 100) {
        WYVUInt64 two = rest % 100 * 2;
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

+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size integer:(WYVInt64)value
{
    // the opposite of the lowest number does not fit, that of the next one does
    if (value < 0) { return [WYVOutput spell:text size:size digits:(WYVUInt64)(-(value + 1)) + 1 minus:YES]; }
    return [WYVOutput spell:text size:size digits:(WYVUInt64)value minus:NO];
}

+ (void)size:(WYVUInt64)value
{
    WYVByte text[24];
    WYVUInt64 at = [WYVOutput spell:text size:24 digits:value minus:NO];
    WYVString whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput print:whole];
}

+ (void)integer:(WYVInt64)value
{
    WYVByte text[24];
    WYVUInt64 at = [WYVOutput spell:text size:24 integer:value];
    WYVString whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput print:whole];
}

+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size hex:(WYVUInt64)value upper:(BOOL)upper
{
    WYVString lower = @\"0123456789abcdef\";
    WYVString capital = @\"0123456789ABCDEF\";
    WYVUInt64 at = size;
    WYVUInt64 rest = value;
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
+ (BOOL)signs:(WYVString)text flags:(int)flags
{
    if (flags >= 16 || (flags & 12) == 0) { return NO; }
    return text[0] != '-' && text[0] != 'n';
}

+ (WYVUInt64)widthOf:(WYVString)text width:(WYVUInt64)width flags:(int)flags
{
    WYVUInt64 size = text.length;
    if ([WYVOutput signs:text flags:flags]) { size += 1; }
    if (width > size) { return width; }
    return size;
}

// Writes it to the start of `to`. How many bytes that were.
+ (WYVUInt64)pad:(WYVString)text to:(WYVByte *)to room:(WYVUInt64)room width:(WYVUInt64)width flags:(int)flags
{
    WYVUInt64 size = [WYVOutput widthOf:text width:width flags:flags];
    if (size > room) { return 0; }
    WYVUInt64 from = 0;
    if (flags < 16 && text[0] == '-') { from = 1; }
    // `inf` and `nan` get no zeros
    BOOL zeros = (flags & 3) == 2 && (flags >= 16 || text[from] <= '9');
    WYVUInt64 at = 0;
    WYVUInt64 left = size - text.length;
    BOOL signs = [WYVOutput signs:text flags:flags];
    if (signs) { left -= 1; }
    if ((flags & 1) == 0 && !zeros) { while (left > 0) { to[at] = ' '; at += 1; left -= 1; } }
    if (from == 1) { to[at] = '-'; at += 1; }
    if (signs) { if ((flags & 4) != 0) { to[at] = '+'; } else { to[at] = ' '; } at += 1; }
    if (zeros) { while (left > 0) { to[at] = '0'; at += 1; left -= 1; } }
    for (WYVUInt64 i = from; i < text.length; i++) { to[at] = text[i]; at += 1; }
    while (left > 0) { to[at] = ' '; at += 1; left -= 1; }
    return at;
}

+ (void)pad:(WYVString)text width:(WYVUInt64)width flags:(int)flags
{
    WYVByte to[1000];
    WYVUInt64 many = [WYVOutput pad:text to:to room:1000 width:width flags:flags];
    WYVString whole = [WYVString stringWithBytes:to length:many];
    [WYVOutput print:whole];
}

+ (void)integer:(WYVInt64)value width:(WYVUInt64)width flags:(int)flags
{
    WYVByte text[24];
    WYVUInt64 at = [WYVOutput spell:text size:24 integer:value];
    WYVString whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)size:(WYVUInt64)value width:(WYVUInt64)width flags:(int)flags
{
    WYVByte text[24];
    WYVUInt64 at = [WYVOutput spell:text size:24 digits:value minus:NO];
    WYVString whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)hex:(WYVUInt64)value upper:(BOOL)upper width:(WYVUInt64)width flags:(int)flags
{
    WYVByte text[24];
    WYVUInt64 at = [WYVOutput spell:text size:24 hex:value upper:upper];
    WYVString whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)byte:(WYVByte)value width:(WYVUInt64)width flags:(int)flags
{
    WYVByte text[1];
    text[0] = value;
    WYVString whole = [WYVString stringWithBytes:text length:1];
    [WYVOutput pad:whole width:width flags:flags];
}

+ (void)number:(double)value places:(WYVUInt64)places width:(WYVUInt64)width flags:(int)flags
{
    WYVByte text[360];
    WYVUInt64 at = [WYVOutput spell:text size:360 number:value places:places];
    WYVString all = [WYVString stringWithBytes:text + at length:360 - at];
    [WYVOutput pad:all width:width flags:flags];
}

+ (void)byte:(WYVByte)value
{
    WYVByte text[1];
    text[0] = value;
    WYVString whole = [WYVString stringWithBytes:text length:1];
    [WYVOutput print:whole];
}

// `limbs` is one large number, nine digits to a limb, the lowest first.
+ (WYVUInt64)multiply:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)factor
{
    WYVUInt64 carry = 0;
    for (WYVUInt64 i = 0; i < used; i++) {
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
+ (WYVUInt64)push:(WYVUInt64)digits to:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)factor
{
    WYVUInt64 carry = digits;
    for (WYVUInt64 i = 0; i < used; i++) {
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
+ (double)nearest:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used digits:(WYVUInt64)digits more:(BOOL)more up:(WYVUInt64)up down:(WYVUInt64)down
{
    if (digits + up > 310 + down) { return 1.7976931348623157e308 * 10.0; }
    if (down > digits + 330) { return 0.0; }
    WYVUInt64 n = used;
    for (WYVUInt64 i = 0; i < up; i++) { n = [WYVOutput multiply:limbs size:size used:n by:10]; }
    BOOL rest = more;
    // times 2 to the `twice`, over 2 to the `half`, it is from 2 to the 55 on and below 2 to the 63
    WYVUInt64 twice = 0;
    WYVUInt64 half = 0;
    WYVUInt64 skip = down / 9;
    WYVUInt64 ten = 1;
    for (WYVUInt64 i = 0; i < down % 9; i++) { ten = ten * 10; }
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
            WYVUInt64 over = [WYVOutput shift:limbs size:size used:n by:4];
            if (over > 0) { rest = YES; }
            half += 4;
            while (n > 0 && limbs[n - 1] == 0) { n = n - 1; }
        } else if (q < 36028797018963968) {
            WYVUInt64 step = 1;
            if (q < 134217728) { step = 28; } else if (q < 2251799813685248) { step = 4; }
            n = [WYVOutput multiply:limbs size:size used:n by:1 << step];
            twice += step;
        } else { break; }
    }
    for (WYVUInt64 i = 0; i < skip; i++) { if (i < n && limbs[i] > 0) { rest = YES; } }
    if (skip < n && limbs[skip] % ten > 0) { rest = YES; }

    // round to 53 bits, or to fewer where the smallest numbers are
    WYVUInt64 bits = 0;
    while (q >> bits > 1) { bits += 1; }
    WYVUInt64 drop = bits - 52;
    if (twice > half + bits + 1022) { drop += twice - (half + bits + 1022); }
    if (drop > 63) { return 0.0; }
    WYVUInt64 kept = q >> drop;
    WYVUInt64 lost = q & ((1 << drop) - 1);
    WYVUInt64 middle = 1 << (drop - 1);
    if (lost > middle || (lost == middle && (rest || (kept & 1) == 1))) { kept += 1; }
    double r = (double)kept;
    half += drop;
    if (half >= twice) { for (WYVUInt64 i = 0; i < half - twice; i++) { r = r * 2.0; } }
    else { for (WYVUInt64 i = 0; i < twice - half; i++) { r = r * 0.5; } }
    return r;
}

+ (WYVUInt64)shift:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)bits
{
    WYVUInt64 over = 0;
    WYVUInt64 i = used;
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
+ (WYVUInt64)spell:(WYVByte *)text size:(WYVUInt64)size number:(double)value places:(WYVUInt64)places
{
    WYVUInt64 limbs[48];
    if (value != value) { return size - [WYVOutput put:@\"nan\" to:text + (size - 3) room:3]; }
    BOOL minus = NO;
    double a = value;
    if (value < 0.0 || 1.0 / value < 0.0) { minus = YES; a = -value; }
    if (a > 1.7976931348623157e308) {
        WYVUInt64 three = [WYVOutput put:@\"inf\" to:text + (size - 3) room:3];
        if (minus) { text[size - 4] = '-'; return size - 1 - three; }
        return size - three;
    }

    // a whole number below 2 to the 53, times 2 to the `up`, over 2 to the `down`
    WYVUInt64 up = 0;
    WYVUInt64 down = 0;
    if (a > 0.0) {
        while (a >= 19342813113834066795298816.0) { a = a / 4294967296.0; up += 32; }
        while (a >= 9007199254740992.0) { a = a / 2.0; up += 1; }
        while (a < 1048576.0) { a = a * 4294967296.0; down += 32; }
        while (a < 4503599627370496.0) { a = a * 2.0; down += 1; }
    }
    WYVUInt64 whole = (WYVUInt64)a;
    limbs[0] = whole % 1000000000;
    limbs[1] = whole / 1000000000;
    WYVUInt64 used = 2;
    for (WYVUInt64 i = 0; i < places; i++) {
        used = [WYVOutput multiply:limbs size:48 used:used by:10];
    }
    while (up > 0) {
        WYVUInt64 step = up;
        if (step > 20) { step = 20; }
        used = [WYVOutput multiply:limbs size:48 used:used by:1 << step];
        up = up - step;
    }
    BOOL more = NO;
    while (down > 1) {
        WYVUInt64 step = down - 1;
        if (step > 29) { step = 29; }
        WYVUInt64 over = [WYVOutput shift:limbs size:48 used:used by:step];
        if (over > 0) { more = YES; }
        down = down - step;
    }
    if (down == 1) {
        WYVUInt64 half = [WYVOutput shift:limbs size:48 used:used by:1];
        if (half == 1 && (more || (limbs[0] & 1) == 1)) {
            WYVUInt64 i = 0;
            while (limbs[i] == 999999999) { limbs[i] = 0; i += 1; }
            limbs[i] = limbs[i] + 1;
            if (i == used) { used += 1; }
        }
    }
    while (used > 0 && limbs[used - 1] == 0) { used = used - 1; }

    WYVUInt64 at = size;
    WYVUInt64 digits = 0;
    WYVUInt64 next = 0;
    WYVUInt64 limb = 0;
    WYVUInt64 left = 0;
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

+ (void)number:(double)value places:(WYVUInt64)places
{
    WYVByte text[360];
    WYVUInt64 at = [WYVOutput spell:text size:360 number:value places:places];
    WYVString all = [WYVString stringWithBytes:text + at length:360 - at];
    [WYVOutput print:all];
}

@end
"

/-- What the dictionaries use, for the programs that have one: see `Wyve.Dictionary`. -/
def preludeTables : String :=
  let each (f : String → String → String) := String.join (([("int", "int"), ("int64", "WYVInt64"), ("uint64", "WYVUInt64"), ("float", "float"), ("double", "double"), ("byte", "WYVByte"), ("bool", "BOOL")] : List (String × String)).map fun (w, t) => f w t)
  let sorted (f : String → String → String) := String.join (([("int", "int"), ("int64", "WYVInt64"), ("uint64", "WYVUInt64"), ("float", "float"), ("double", "double"), ("byte", "WYVByte")] : List (String × String)).map fun (w, t) => f w t)
  let table := "keys:(const WYVByte *)keys used:(WYVUInt64)used ends:(const WYVUInt64 *)ends count:(WYVUInt64)count"
  -- a merge sort that keeps the order of equals; `less` says whether `a` comes before `b`
  let merge (head less : String) := head ++ "
{
    WYVUInt64 n = 0;
    if (count > 0) { n = count - 1; }
    WYVArray<WYVUInt64> *order = [WYVArray<WYVUInt64> arrayWithLength:n];
    WYVArray<WYVUInt64> *next = [WYVArray<WYVUInt64> arrayWithLength:n];
    for (WYVUInt64 i = 0; i < n; i++) { order[i] = i; }
    WYVUInt64 width = 1;
    while (width < n) {
        WYVUInt64 from = 0;
        while (from < n) {
            WYVUInt64 middle = n;
            if (n - from > width) { middle = from + width; }
            WYVUInt64 end = n;
            if (n - middle > width) { end = middle + width; }
            WYVUInt64 i = from;
            WYVUInt64 j = middle;
            for (WYVUInt64 k = 0; k < end - from; k++) {
                BOOL right = i == middle;
                if (i < middle && j < end) { WYVUInt64 a = order[j]; WYVUInt64 b = order[i]; " ++ less ++ " }
                if (right) { next[from + k] = order[j]; j += 1; } else { next[from + k] = order[i]; i += 1; }
            }
            from = end;
        }
        for (WYVUInt64 i = 0; i < n; i++) { order[i] = next[i]; }
        width = width * 2;
    }
    return order;
}
"
  "
@interface WYVTable
+ (WYVUInt64)hash:(WYVString)key;
@bounds(keys: used, ends: count, slots: room)
+ (WYVUInt64)find:(WYVString)key " ++ table ++ " slots:(const WYVUInt64 *)slots room:(WYVUInt64)room;
@bounds(keys: used, ends: count, slots: room)
+ (void)note:(WYVUInt64)k from:(WYVUInt64)first " ++ table ++ " slots:(WYVUInt64 *)slots room:(WYVUInt64)room;
@bounds(keys: used, ends: count)
+ (WYVString)keyAt:(WYVUInt64)i " ++ table ++ ";
+ (WYVUInt64)put:(WYVString)s into:(WYVMutableArray<WYVByte> *)text;
@bounds(text: n)
+ (WYVString)text:(WYVUInt64)v of:(const WYVByte *)text count:(WYVUInt64)n;
@bounds(text: n)
+ (WYVByte)byte:(WYVUInt64)i in:(WYVUInt64)v of:(const WYVByte *)text count:(WYVUInt64)n;
@bounds(keys: used, ends: count)
+ (void)sort:(WYVByte *)keys used:(WYVUInt64)used ends:(WYVUInt64 *)ends count:(WYVUInt64)count;
@bounds(keys: used, ends: count)
+ (WYVString)join:(const WYVByte *)keys used:(WYVUInt64)used ends:(const WYVUInt64 *)ends count:(WYVUInt64)count by:(WYVString)by;
+ (void)split:(WYVString)text by:(WYVString)by to:(WYVMutableArray<WYVByte> *)keys ends:(WYVMutableArray<WYVUInt64> *)ends;
@bounds(keys: used, ends: count)
+ (WYVArray<WYVUInt64> *)sortKeys:(const WYVByte *)keys used:(WYVUInt64)used ends:(const WYVUInt64 *)ends count:(WYVUInt64)count;
" ++ each (fun w t => s!"@bounds(values: count)
+ ({t}){w}At:(WYVUInt64)k in:(const {t} *)values count:(WYVUInt64)count;
") ++ sorted (fun w t => s!"@bounds(values: count)
+ (WYVArray<WYVUInt64> *){w}Order:(const {t} *)values count:(WYVUInt64)count;
") ++ "@end

@implementation WYVTable

// FNV-1a, in 32 bits
+ (WYVUInt64)hash:(WYVString)key
{
    WYVUInt64 h = 2166136261;
    for (WYVUInt64 i = 0; i < key.length; i++) { h = ((h ^ (WYVUInt64)key[i]) * 16777619) & 0xffffffff; }
    return h ^ (h >> 15);
}

// The number of the key, or 0. There always is a slot without one.
+ (WYVUInt64)find:(WYVString)key " ++ table ++ " slots:(const WYVUInt64 *)slots room:(WYVUInt64)room
{
    WYVUInt64 h = [WYVTable hash:key];
    WYVUInt64 at = h & (room - 1);
    while (slots[at] != 0) {
        WYVUInt64 k = slots[at];
        WYVUInt64 start = ends[k - 1];
        WYVUInt64 length = ends[k] - start;
        if (length == key.length) {
            WYVUInt64 same = [WYVBytes differenceOf:keys + start and:key.bytes count:length];
            if (same == length) { return k; }
        }
        at = (at + 1) & (room - 1);
    }
    return 0;
}

// Give the keys from `first` to `k` a slot. If these are all, the slots are new.
+ (void)note:(WYVUInt64)k from:(WYVUInt64)first " ++ table ++ " slots:(WYVUInt64 *)slots room:(WYVUInt64)room
{
    WYVUInt64 from = first;
    if (from == 1) { for (WYVUInt64 i = 0; i < room; i++) { slots[i] = 0; } }
    while (from <= k) {
        WYVUInt64 start = ends[from - 1];
        WYVString key = [WYVString stringWithBytes:keys + start length:ends[from] - start];
        WYVUInt64 h = [WYVTable hash:key];
        WYVUInt64 at = h & (room - 1);
        while (slots[at] != 0) { at = (at + 1) & (room - 1); }
        slots[at] = from;
        from += 1;
    }
}

// The strings themselves change places, by way of a copy.
+ (void)sort:(WYVByte *)keys used:(WYVUInt64)used ends:(WYVUInt64 *)ends count:(WYVUInt64)count
{
    @autoreleasepool {
        WYVArray<WYVUInt64> *order = [WYVTable sortKeys:keys used:used ends:ends count:count];
        WYVArray<WYVByte> *bytes = [WYVArray<WYVByte> arrayWithLength:used];
        WYVArray<WYVUInt64> *next = [WYVArray<WYVUInt64> arrayWithLength:count];
        WYVUInt64 at = 0;
        for (WYVUInt64 i = 0; i < order.length; i++) {
            WYVUInt64 start = ends[order[i]];
            WYVUInt64 length = ends[order[i] + 1] - start;
            [WYVCopy byte:keys + start to:bytes + at count:length];
            at += length;
            next[i + 1] = at;
        }
        [WYVCopy byte:bytes to:keys count:used];
        [WYVCopy uint64:next to:ends count:count];
    }
}

+ (WYVString)join:(const WYVByte *)keys used:(WYVUInt64)used ends:(const WYVUInt64 *)ends count:(WYVUInt64)count by:(WYVString)by
{
    if (count < 2) { return @\"\"; }
    WYVArray<WYVByte> *all = [WYVArray<WYVByte> arrayWithLength:used + (count - 2) * by.length];
    WYVUInt64 at = 0;
    for (WYVUInt64 i = 0; i + 1 < count; i++) {
        if (i > 0) { [WYVCopy byte:by.bytes to:all + at count:by.length]; at += by.length; }
        WYVUInt64 length = ends[i + 1] - ends[i];
        [WYVCopy byte:keys + ends[i] to:all + at count:length];
        at += length;
    }
    return [WYVString stringWithBytes:all length:at];
}

// As in Objective-C, there is one more part than there are places to cut, and nothing cuts at \"\".
+ (void)split:(WYVString)text by:(WYVString)by to:(WYVMutableArray<WYVByte> *)keys ends:(WYVMutableArray<WYVUInt64> *)ends
{
    WYVUInt64 at = 0;
    while (by.length > 0) {
        WYVString rest = [text substringFrom:at length:text.length - at];
        WYVUInt64 end = 0;
        if (by.length == 1) { end = [rest indexOf:by[0]]; } else { end = [rest indexOfString:by]; }
        if (end == rest.length) { break; }
        WYVString part = [rest substringFrom:0 length:end];
        [keys addObjectsFromArray:part];
        [ends addObject:keys.count];
        at += end + by.length;
    }
    WYVString last = [text substringFrom:at length:text.length - at];
    [keys addObjectsFromArray:last];
    [ends addObject:keys.count];
}

// a string in a struct: see `Texts.lean`
+ (WYVUInt64)put:(WYVString)s into:(WYVMutableArray<WYVByte> *)text
{
    WYVUInt64 n = s.length;
    if (n == 0) { return 0; }
    WYVUInt64 at = text.count;
    // these stop a program with a string, or a text, that is too long
    WYVUInt64 a = 268435455 - n;
    WYVUInt64 b = 68719476735 - at;
    [text addObjectsFromArray:s];
    return (at << 28) | n;
}
+ (WYVString)text:(WYVUInt64)v of:(const WYVByte *)text count:(WYVUInt64)n
{
    return [WYVString stringWithBytes:text + (v >> 28) length:v & 268435455];
}
+ (WYVByte)byte:(WYVUInt64)i in:(WYVUInt64)v of:(const WYVByte *)text count:(WYVUInt64)n
{
    WYVUInt64 left = (v & 268435455) - 1 - i;
    return text[(v >> 28) + i];
}

+ (WYVString)keyAt:(WYVUInt64)i " ++ table ++ "
{
    WYVUInt64 start = ends[i];
    return [WYVString stringWithBytes:keys + start length:ends[i + 1] - start];
}

" ++ each (fun w t => s!"+ ({t}){w}At:(WYVUInt64)k in:(const {t} *)values count:(WYVUInt64)count \{ return values[k]; }
") ++ sorted (fun w t => merge s!"+ (WYVArray<WYVUInt64> *){w}Order:(const {t} *)values count:(WYVUInt64)count" "right = values[a + 1] < values[b + 1];") ++
  merge "+ (WYVArray<WYVUInt64> *)sortKeys:(const WYVByte *)keys used:(WYVUInt64)used ends:(const WYVUInt64 *)ends count:(WYVUInt64)count"
    "WYVString x = [WYVString stringWithBytes:keys + ends[a] length:ends[a + 1] - ends[a]]; WYVString y = [WYVString stringWithBytes:keys + ends[b] length:ends[b + 1] - ends[b]]; right = [x compare:y] < 0;" ++ "
@end
"

/-- For `addObjectsFromArray:`, and arrays of strings. -/
def preludeCopy : String :=
  let each (f : String → String → String) := String.join (([("int", "int"), ("int64", "WYVInt64"), ("uint64", "WYVUInt64"), ("float", "float"), ("double", "double"), ("byte", "WYVByte"), ("bool", "BOOL")] : List (String × String)).map fun (w, t) => f w t)
  "
@interface WYVCopy
" ++ each (fun w t => s!"@bounds(from: count, to: count)
+ (void){w}:(const {t} *)from to:({t} *)to count:(WYVUInt64)count;
") ++ "@end

@implementation WYVCopy
" ++ each (fun w t => s!"+ (void){w}:(const {t} *)from to:({t} *)to count:(WYVUInt64)count \{ for (WYVUInt64 i = 0; i < count; i++) \{ to[i] = from[i]; } }
") ++ "@end
"

end Wyve
