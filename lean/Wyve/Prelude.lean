import Wyve.Parse
/-
  What `WYVString` can do and how `WYVLog` spells numbers, in Wyve. It is compiled,
  checked and covered by the theorems like any program; a module gets the functions
  it uses. Only `print:` is not written here: it is `Def.print`.
-/
namespace Wyve


def prelude : String := "
@interface WYVString
- (BOOL)isEqualToString:(WYVString)other;
- (BOOL)hasPrefix:(WYVString)start;
- (BOOL)hasSuffix:(WYVString)end;
- (WYVUInt64)indexOf:(WYVByte)byte;
- (WYVUInt64)indexOfString:(WYVString)part;
- (int)compare:(WYVString)other;
- (int)intValue;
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

- (BOOL)isEqualToString:(WYVString)other
{
    if (self.length != other.length) { return NO; }
    return [WYVBytes differenceOf:self.bytes and:other.bytes count:self.length] == self.length;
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
- (int)compare:(WYVString)other
{
    WYVUInt64 both = self.length;
    if (other.length < both) { both = other.length; }
    WYVUInt64 i = [WYVBytes differenceOf:self.bytes and:other.bytes count:both];
    if (i < both) {
        if (self[i] < other[i]) { return -1; }
        return 1;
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

// The number at the start; 0 if there is none. One too large for an `int` traps.
- (int)intValue
{
    WYVUInt64 i = 0;
    int value = 0;
    BOOL minus = NO;
    if (self.length > 0 && (self[0] == '-' || self[0] == '+')) {
        if (self[0] == '-') { minus = YES; }
        i = 1;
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
+ (void)digits:(WYVUInt64)value minus:(BOOL)minus;
+ (void)byte:(WYVByte)value;
+ (void)number:(double)value places:(WYVUInt64)places;
@bounds(limbs: size)
+ (WYVUInt64)multiply:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)factor;
@bounds(limbs: size)
+ (WYVUInt64)shift:(WYVUInt64 *)limbs size:(WYVUInt64)size used:(WYVUInt64)used by:(WYVUInt64)bits;
@end

@implementation WYVOutput

// Two digits at a time, as dividing is what takes long.
+ (void)digits:(WYVUInt64)value minus:(BOOL)minus
{
    WYVByte text[24];
    WYVString pairs = @\"00010203040506070809101112131415161718192021222324252627282930313233343536373839404142434445464748495051525354555657585960616263646566676869707172737475767778798081828384858687888990919293949596979899\";
    WYVUInt64 at = 24;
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
    WYVString whole = [WYVString stringWithBytes:text + at length:24 - at];
    [WYVOutput print:whole];
}

+ (void)size:(WYVUInt64)value { [WYVOutput digits:value minus:NO]; }

+ (void)integer:(WYVInt64)value
{
    // the opposite of the lowest number does not fit, that of the next one does
    if (value < 0) { [WYVOutput digits:(WYVUInt64)(-(value + 1)) + 1 minus:YES]; } else { [WYVOutput digits:(WYVUInt64)value minus:NO]; }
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
+ (void)number:(double)value places:(WYVUInt64)places
{
    WYVByte text[360];
    WYVUInt64 limbs[48];
    if (value != value) { [WYVOutput print:@\"nan\"]; return; }
    BOOL minus = NO;
    double a = value;
    if (value < 0.0 || 1.0 / value < 0.0) { minus = YES; a = -value; }
    if (a > 1.7976931348623157e308) {
        if (minus) { [WYVOutput print:@\"-inf\"]; } else { [WYVOutput print:@\"inf\"]; }
        return;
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

    WYVUInt64 at = 360;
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
    WYVString all = [WYVString stringWithBytes:text + at length:360 - at];
    [WYVOutput print:all];
}

@end
"

end Wyve
