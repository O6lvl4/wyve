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
- (usize)indexOf:(WYVByte)byte;
- (usize)indexOfString:(WYVString)part;
- (int)compare:(WYVString)other;
- (int)intValue;
- (WYVString)stringByAppendingString:(WYVString)other;
@end

// Loops over bytes that run on whole vectors. All return `n` if there is no such place.
@interface WYVBytes
@bounds(a: n, b: n) @scan(require)
+ (usize)differenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(usize)n;
@bounds(a: n) @scan(require)
+ (usize)find:(WYVByte)c in:(const WYVByte *)a count:(usize)n;
@bounds(a: n, b: n) @scan(require)
+ (usize)findBoth:(WYVByte)c in:(const WYVByte *)a and:(WYVByte)d in:(const WYVByte *)b count:(usize)n;
@end

@implementation WYVBytes

+ (usize)differenceOf:(const WYVByte *)a and:(const WYVByte *)b count:(usize)n
{
    for (usize i = 0; i < n; i++) { if (a[i] != b[i]) { return i; } }
    return n;
}

+ (usize)find:(WYVByte)c in:(const WYVByte *)a count:(usize)n
{
    for (usize i = 0; i < n; i++) { if (a[i] == c) { return i; } }
    return n;
}

+ (usize)findBoth:(WYVByte)c in:(const WYVByte *)a and:(WYVByte)d in:(const WYVByte *)b count:(usize)n
{
    for (usize i = 0; i < n; i++) { if (a[i] == c && b[i] == d) { return i; } }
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
    usize from = self.length - end.length;
    return [WYVBytes differenceOf:self.bytes + from and:end.bytes count:end.length] == end.length;
}

// `length` if it is not there, like the next one.
- (usize)indexOf:(WYVByte)byte
{
    return [WYVBytes find:byte in:self.bytes count:self.length];
}

- (usize)indexOfString:(WYVString)part
{
    if (part.length == 0) { return 0; }
    if (part.length > self.length) { return self.length; }
    // where the first and the last byte are right, look at the others
    usize last = part.length - 1;
    usize count = self.length - last;
    WYVByte c = part[0];
    WYVByte d = part[last];
    usize at = 0;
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
    usize both = self.length;
    if (other.length < both) { both = other.length; }
    usize i = [WYVBytes differenceOf:self.bytes and:other.bytes count:both];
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
    usize i = 0;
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

@end

@interface WYVOutput
+ (void)print:(WYVString)text;
+ (void)integer:(WYVInt64)value;
+ (void)size:(usize)value;
+ (void)digits:(usize)value minus:(BOOL)minus;
+ (void)byte:(WYVByte)value;
+ (void)number:(double)value places:(usize)places;
@bounds(limbs: size)
+ (usize)multiply:(usize *)limbs size:(usize)size used:(usize)used by:(usize)factor;
@bounds(limbs: size)
+ (usize)shift:(usize *)limbs size:(usize)size used:(usize)used by:(usize)bits;
@end

@implementation WYVOutput

// Two digits at a time, as dividing is what takes long.
+ (void)digits:(usize)value minus:(BOOL)minus
{
    WYVByte text[24];
    WYVString pairs = @\"00010203040506070809101112131415161718192021222324252627282930313233343536373839404142434445464748495051525354555657585960616263646566676869707172737475767778798081828384858687888990919293949596979899\";
    usize at = 24;
    usize rest = value;
    while (rest >= 100) {
        usize two = rest % 100 * 2;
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

+ (void)size:(usize)value { [WYVOutput digits:value minus:NO]; }

+ (void)integer:(WYVInt64)value
{
    // the opposite of the lowest number does not fit, that of the next one does
    if (value < 0) { [WYVOutput digits:(usize)(-(value + 1)) + 1 minus:YES]; } else { [WYVOutput digits:(usize)value minus:NO]; }
}

+ (void)byte:(WYVByte)value
{
    WYVByte text[1];
    text[0] = value;
    WYVString whole = [WYVString stringWithBytes:text length:1];
    [WYVOutput print:whole];
}

// `limbs` is one large number, nine digits to a limb, the lowest first.
+ (usize)multiply:(usize *)limbs size:(usize)size used:(usize)used by:(usize)factor
{
    usize carry = 0;
    for (usize i = 0; i < used; i++) {
        usize x = limbs[i] * factor + carry;
        limbs[i] = x % 1000000000;
        carry = x / 1000000000;
    }
    if (carry == 0) { return used; }
    limbs[used] = carry;
    return used + 1;
}

// Divide by 2 to the `bits`, at most 29, and return what is left over.
+ (usize)shift:(usize *)limbs size:(usize)size used:(usize)used by:(usize)bits
{
    usize over = 0;
    usize i = used;
    while (i > 0) {
        i = i - 1;
        usize x = over * 1000000000 + limbs[i];
        limbs[i] = x >> bits;
        over = x & ((1 << bits) - 1);
    }
    return over;
}

// Exact: the value times 10 to the `places` as a whole number, rounded once, to
// the nearest and from halfway to the even one, as C does.
+ (void)number:(double)value places:(usize)places
{
    WYVByte text[360];
    usize limbs[48];
    if (value != value) { [WYVOutput print:@\"nan\"]; return; }
    BOOL minus = NO;
    double a = value;
    if (value < 0.0 || 1.0 / value < 0.0) { minus = YES; a = -value; }
    if (a > 1.7976931348623157e308) {
        if (minus) { [WYVOutput print:@\"-inf\"]; } else { [WYVOutput print:@\"inf\"]; }
        return;
    }

    // a whole number below 2 to the 53, times 2 to the `up`, over 2 to the `down`
    usize up = 0;
    usize down = 0;
    if (a > 0.0) {
        while (a >= 19342813113834066795298816.0) { a = a / 4294967296.0; up += 32; }
        while (a >= 9007199254740992.0) { a = a / 2.0; up += 1; }
        while (a < 1048576.0) { a = a * 4294967296.0; down += 32; }
        while (a < 4503599627370496.0) { a = a * 2.0; down += 1; }
    }
    usize whole = (usize)a;
    limbs[0] = whole % 1000000000;
    limbs[1] = whole / 1000000000;
    usize used = 2;
    for (usize i = 0; i < places; i++) {
        used = [WYVOutput multiply:limbs size:48 used:used by:10];
    }
    while (up > 0) {
        usize step = up;
        if (step > 20) { step = 20; }
        used = [WYVOutput multiply:limbs size:48 used:used by:1 << step];
        up = up - step;
    }
    BOOL more = NO;
    while (down > 1) {
        usize step = down - 1;
        if (step > 29) { step = 29; }
        usize over = [WYVOutput shift:limbs size:48 used:used by:step];
        if (over > 0) { more = YES; }
        down = down - step;
    }
    if (down == 1) {
        usize half = [WYVOutput shift:limbs size:48 used:used by:1];
        if (half == 1 && (more || (limbs[0] & 1) == 1)) {
            usize i = 0;
            while (limbs[i] == 999999999) { limbs[i] = 0; i += 1; }
            limbs[i] = limbs[i] + 1;
            if (i == used) { used += 1; }
        }
    }
    while (used > 0 && limbs[used - 1] == 0) { used = used - 1; }

    usize at = 360;
    usize digits = 0;
    usize next = 0;
    usize limb = 0;
    usize left = 0;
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
