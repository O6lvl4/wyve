import Wyve.Parse
/-
  What `WYVString` can do, in Wyve. It is compiled, checked and covered by the
  theorems like any program; a module gets the functions it uses.
-/
namespace Wyve

def prelude : String := "
@interface WYVString
- (int)isEqualToString:(WYVString)other;
- (int)hasPrefix:(WYVString)start;
- (int)hasSuffix:(WYVString)end;
- (usize)indexOf:(WYVByte)byte;
- (usize)indexOfString:(WYVString)part;
- (int)compare:(WYVString)other;
- (int)intValue;
@end

@implementation WYVString

- (int)isEqualToString:(WYVString)other
{
    if (self.length != other.length) { return 0; }
    for (usize i = 0; i < self.length; i++) {
        if (self[i] != other[i]) { return 0; }
    }
    return 1;
}

- (int)hasPrefix:(WYVString)start
{
    if (start.length > self.length) { return 0; }
    for (usize i = 0; i < start.length; i++) {
        if (self[i] != start[i]) { return 0; }
    }
    return 1;
}

- (int)hasSuffix:(WYVString)end
{
    if (end.length > self.length) { return 0; }
    usize from = self.length - end.length;
    for (usize i = 0; i < end.length; i++) {
        if (self[from + i] != end[i]) { return 0; }
    }
    return 1;
}

// `length` if it is not there, like the next one.
- (usize)indexOf:(WYVByte)byte
{
    for (usize i = 0; i < self.length; i++) {
        if (self[i] == byte) { return i; }
    }
    return self.length;
}

- (usize)indexOfString:(WYVString)part
{
    if (part.length > self.length) { return self.length; }
    usize last = self.length - part.length;
    usize at = 0;
    while (at <= last) {
        usize i = 0;
        while (i < part.length && self[at + i] == part[i]) { i += 1; }
        if (i == part.length) { return at; }
        at += 1;
    }
    return self.length;
}

// -1, 0 or 1, by bytes
- (int)compare:(WYVString)other
{
    usize i = 0;
    while (i < self.length && i < other.length) {
        if (self[i] < other[i]) { return -1; }
        if (self[i] > other[i]) { return 1; }
        i += 1;
    }
    if (self.length < other.length) { return -1; }
    if (self.length > other.length) { return 1; }
    return 0;
}

// The number at the start; 0 if there is none. One too large for an `int` traps.
- (int)intValue
{
    usize i = 0;
    int value = 0;
    int minus = 0;
    if (self.length > 0 && (self[0] == '-' || self[0] == '+')) {
        if (self[0] == '-') { minus = 1; }
        i = 1;
    }
    while (i < self.length && self[i] >= '0' && self[i] <= '9') {
        int digit = (int)self[i] - '0';
        if (minus == 1) { value = value * 10 - digit; } else { value = value * 10 + digit; }
        i += 1;
    }
    return value;
}

@end
"

end Wyve
