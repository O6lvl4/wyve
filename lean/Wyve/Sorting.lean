import Wyve.Parse
/-
  Sorting, written in Wyve. `bench/sort` races it against the standard sorts of other languages.
-/
namespace Wyve.Sorting

/-- What every sort by a block has. -/
def shared : String × String := ("
@bounds(xs: n)
+ (void)TYPE:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEFew:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPETen:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, to: n)
+ (void)TYPEJoin:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, to: n)
+ (void)TYPEPlain:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(left: h, right: h, tail: h, low: h, high: h)
+ (WYVUInteger)TYPEMeet:(const TYPE *)left right:(const TYPE *)right tail:(const TYPE *)tail low:(TYPE *)low high:(TYPE *)high count:(WYVUInteger)h by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (BOOL)TYPEFalls:(const TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPESmall:(TYPE *)xs count:(WYVUInteger)n done:(WYVUInteger)done by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, to: n)
+ (void)TYPEMove:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n;
@bounds(xs: n)
+ (WYVUInteger)TYPEMiddle:(const TYPE *)xs count:(WYVUInteger)n a:(WYVUInteger)a b:(WYVUInteger)b c:(WYVUInteger)c by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, ys: n)
+ (void)TYPEMirror:(TYPE *)xs with:(TYPE *)ys count:(WYVUInteger)n;
@bounds(xs: n)
+ (WYVUInteger)TYPERun:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, ys: n)
+ (WYVUInteger)TYPEOn:(const TYPE *)xs next:(const TYPE *)ys count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, ys: n)
+ (int)TYPETurns:(const TYPE *)xs next:(const TYPE *)ys count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: room)
+ (void)TYPEMerge:(TYPE *)xs other:(TYPE *)other room:(WYVUInteger)room count:(WYVUInteger)n mid:(WYVUInteger)mid by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (BOOL)TYPENearly:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (BOOL)TYPENudged:(TYPE *)xs count:(WYVUInteger)n done:(WYVUInteger)done by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (BOOL)TYPELifted:(TYPE *)xs count:(WYVUInteger)n loose:(WYVUInteger)most by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, places: m, at: m)
+ (void)TYPEPutBack:(TYPE *)xs count:(WYVUInteger)n places:(const WYVUInteger *)places at:(WYVUInteger *)at loose:(WYVUInteger)m by:(int (^)(TYPE, TYPE))order;
@bounds(xs: m, at: m, other: m)
+ (void)TYPELine:(WYVUInteger *)at with:(WYVUInteger *)other of:(const TYPE *)xs loose:(WYVUInteger)m by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: mid)
+ (void)TYPEZip:(TYPE *)xs with:(TYPE *)other count:(WYVUInteger)n mid:(WYVUInteger)mid by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: room)
+ (void)TYPEHalves:(TYPE *)xs other:(TYPE *)other room:(WYVUInteger)room count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
", "
+ (void)TYPE:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n < 2) { return; }
    INSERT
    WYVUInteger run = [WYVOrder TYPERun:xs count:n by:order];
    if (run == n) { return; }
    if (n > 24 && n <= 64 && run < n / 4) {
        // eight pairs of neighbours tell whether it is nearly in order
        WYVUInteger step = (n - 1) / 8;
        WYVUInteger turned = 0;
        for (WYVUInteger k = 0; k < 8; k++) {
            TYPE x = xs[k * step];
            TYPE y = xs[k * step + 1];
            int which = order(y, x);
            if (which < 0) { turned += 1; }
        }
        if (turned <= 1) { run = n; }
    }
    if (n <= 256 && run >= (n <= 24 ? 4 : n / 4)) {
        if (run == n) { run = 1; }
        BOOL done = [WYVOrder TYPENudged:xs count:n done:run by:order];
        if (done) { return; }
    }
    COUNT
    if (n <= 10) { [WYVOrder TYPETen:xs count:n by:order]; return; }
    if (n <= 24) { [WYVOrder TYPEFew:xs count:n by:order]; return; }
    if (n <= 64) { [WYVOrder TYPESome:xs count:n by:order]; return; }
    BOOL near = [WYVOrder TYPENearly:xs count:n by:order];
    if (!near) { [WYVOrder TYPEMany:xs count:n by:order]; }
}
+ (void)TYPEFew:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[24];
    [WYVOrder TYPEInto:xs to:xs via:other count:n by:order];
}
+ (void)TYPETen:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[10];
    [WYVOrder TYPEInto:xs to:xs via:other count:n by:order];
}
// two halves in order, the right one with one more if n is odd
+ (void)TYPEJoin:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger h = n / 2;
    WYVUInteger odd = n - h - h;
    WYVUInteger r = [WYVOrder TYPEMeet:xs right:xs + h tail:xs + (h + odd) low:to high:to + (h + odd) count:h by:order];
    if (r <= h) { if (odd == 0) { return; } TYPE x = xs[h + r]; to[h] = x; return; }
    WYVUInteger t = r - h - 1;
    if (odd == 1 && t <= h) { TYPE x = xs[h - t]; to[h] = x; return; }
    // the order contradicts itself, and the two ends met in the wrong place
    [WYVOrder TYPEPlain:xs to:to count:n by:order];
}
+ (void)TYPEPlain:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger h = n / 2;
    WYVUInteger a = 0;
    WYVUInteger b = h;
    for (WYVUInteger k = 0; k < n; k++) {
        BOOL left = b >= n;
        if (a < h && b < n) {
            TYPE x = xs[a];
            TYPE y = xs[b];
            int which = order(x, y);
            left = which <= 0;
        }
        if (left) { TYPE z = xs[a]; to[k] = z; a += 1; } else { TYPE z = xs[b]; to[k] = z; b += 1; }
    }
}
// r of the least h are from the right, and s of the greatest h from the left. If they fit, that is
// r, or h + 1 + r if the one between them is on the left
+ (WYVUInteger)TYPEMeet:(const TYPE *)left right:(const TYPE *)right tail:(const TYPE *)tail low:(TYPE *)low high:(TYPE *)high count:(WYVUInteger)h by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger r = 0;
    WYVUInteger s = 0;
    for (WYVUInteger k = 0; k < h; k++) {
        TYPE x = left[k - r];
        TYPE y = right[r];
        int front = order(y, x);
        TYPE u = x;
        if (front < 0) { u = y; }
        low[k] = u;
        if (front < 0) { r += 1; }
        TYPE z = left[h - 1 - s];
        TYPE w = tail[h - 1 - (k - s)];
        int back = order(w, z);
        TYPE v = w;
        if (back < 0) { v = z; }
        high[h - 1 - k] = v;
        if (back < 0) { s += 1; }
    }
    if (r == s) { return r; }
    if (r == s + 1) { return h + 1 + r; }
    return h + h + 2;
}
// Does each come before the one ahead of it?
+ (BOOL)TYPEFalls:(const TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger i = 1;
    while (n - i >= 16) {
        int stays = 0;
        for (WYVUInteger k = 0; k < 16; k += 1) {
            TYPE x = xs[i + k];
            TYPE y = xs[i + k - 1];
            int which = order(x, y);
            stays |= which >= 0 ? 1 : 0;
        }
        if (stays != 0) { return NO; }
        i += 16;
    }
    while (i < n) {
        TYPE x = xs[i];
        TYPE y = xs[i - 1];
        int which = order(x, y);
        if (which >= 0) { return NO; }
        i += 1;
    }
    return YES;
}
+ (void)TYPESmall:(TYPE *)xs count:(WYVUInteger)n done:(WYVUInteger)done by:(int (^)(TYPE, TYPE))order
{
    for (WYVUInteger i = done; i < n; i += 1) {
        TYPE x = xs[i];
        TYPE before = xs[i - 1];
        int turned = order(before, x);
        if (turned <= 0) { continue; }
        xs[i] = before;
        WYVUInteger j = i - 1;
        while (j > 0) {
            TYPE y = xs[j - 1];
            int which = order(y, x);
            if (which <= 0) { break; }
            xs[j] = y;
            j -= 1;
        }
        xs[j] = x;
    }
}
+ (void)TYPEMove:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n { for (WYVUInteger i = 0; i < n; i++) { TYPE x = from[i]; to[i] = x; } }
+ (WYVUInteger)TYPEMiddle:(const TYPE *)xs count:(WYVUInteger)n a:(WYVUInteger)a b:(WYVUInteger)b c:(WYVUInteger)c by:(int (^)(TYPE, TYPE))order
{
    TYPE x = xs[a];
    TYPE y = xs[b];
    TYPE z = xs[c];
    int xy = order(x, y);
    int yz = order(y, z);
    int xz = order(x, z);
    if (xy < 0) { if (yz < 0) { return b; } if (xz < 0) { return c; } return a; }
    if (xz < 0) { return a; }
    if (yz < 0) { return c; }
    return b;
}
// how many are in order from the start; if all are the other way round, they are turned
+ (void)TYPEMirror:(TYPE *)xs with:(TYPE *)ys count:(WYVUInteger)n
{
    for (WYVUInteger k = 0; k < n; k += 1) { TYPE x = xs[k]; TYPE y = ys[n - 1 - k]; xs[k] = y; ys[n - 1 - k] = x; }
}
+ (WYVUInteger)TYPERun:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE a = xs[0];
    TYPE b = xs[1];
    int first = order(b, a);
    WYVUInteger i = 2;
    TYPE last = b;
    if (first < 0) {
        // it returns at once: with a `break`, LLVM would let each round wait for the comparison before
        WYVUInteger some = n < 8 ? n : 8;
        while (i < some) { TYPE x = xs[i]; int which = order(x, last); if (which >= 0) { return 1; } last = x; i += 1; }
        if (n > 8) {
            BOOL falls = [WYVOrder TYPEFalls:xs + 7 count:n - 7 by:order];
            if (!falls) { return 1; }
        }
        for (WYVUInteger k = 0; k < n / 2; k++) { TYPE x = xs[k]; TYPE y = xs[n - 1 - k]; xs[k] = y; xs[n - 1 - k] = x; }
        return n;
    }
    WYVUInteger near = n < 16 ? n : 16;
    while (i < near) { TYPE x = xs[i]; int which = order(x, last); if (which < 0) { return i; } last = x; i += 1; }
    if (i == n) { return n; }
    return i + [WYVOrder TYPEOn:xs + (i - 1) next:xs + i count:n - i by:order];
}
// how many more follow in order: 32 at a time, with no branch for each
+ (WYVUInteger)TYPEOn:(const TYPE *)xs next:(const TYPE *)ys count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger i = 0;
    while (n - i >= 32) {
        int turns = [WYVOrder TYPETurns:xs + i next:ys + i count:32 by:order];
        if (turns != 0) { return i; }
        i += 32;
    }
    while (i < n) {
        TYPE x = xs[i];
        TYPE y = ys[i];
        int which = order(y, x);
        if (which < 0) { return i; }
        i += 1;
    }
    return n;
}
+ (int)TYPETurns:(const TYPE *)xs next:(const TYPE *)ys count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    int turns = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = xs[i];
        TYPE y = ys[i];
        int which = order(y, x);
        turns |= which < 0 ? 1 : 0;
    }
    return turns;
}
+ (void)TYPEMerge:(TYPE *)xs other:(TYPE *)other room:(WYVUInteger)room count:(WYVUInteger)n mid:(WYVUInteger)mid by:(int (^)(TYPE, TYPE))order
{
    // what is in its place at both ends stays there
    TYPE first = xs[mid];
    WYVUInteger from = 0;
    WYVUInteger till = mid;
    while (from < till) {
        WYVUInteger k = from + (till - from) / 2;
        TYPE x = xs[k];
        int which = order(x, first);
        from = which <= 0 ? k + 1 : from;
        till = which <= 0 ? till : k;
    }
    if (from >= mid) { return; }
    TYPE last = xs[mid - 1];
    WYVUInteger end = mid;
    till = n;
    while (end < till) {
        WYVUInteger k = end + (till - end) / 2;
        TYPE x = xs[k];
        int which = order(last, x);
        end = which > 0 ? k + 1 : end;
        till = which > 0 ? till : k;
    }
    [WYVOrder TYPEZip:xs + from with:other count:end - from mid:mid - from by:order];
}
+ (BOOL)TYPENearly:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    // a look at pairs of neighbours: is it nearly in order?
    WYVUInteger step = (n - 1) / 32;
    WYVUInteger turned = 0;
    for (WYVUInteger k = 0; k < 32; k++) {
        TYPE x = xs[k * step];
        TYPE y = xs[k * step + 1];
        int which = order(y, x);
        if (which < 0) { turned += 1; }
    }
    if (turned >= 4) { return NO; }
    BOOL done = NO;
    if (n <= 256) { done = [WYVOrder TYPENudged:xs count:n done:1 by:order]; }
    if (!done) { done = [WYVOrder TYPELifted:xs count:n loose:n / 8 + 2 by:order]; }
    // short runs one after the other look the same from close by, and are not
    return done;
}
// Puts one after the other into its place, as long as that costs little.
+ (BOOL)TYPENudged:(TYPE *)xs count:(WYVUInteger)n done:(WYVUInteger)done by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger work = 0;
    for (WYVUInteger i = done; i < n; i += 1) {
        // only what is compared is read, unless it has to move
        TYPE x = xs[i];
        TYPE last = xs[i - 1];
        int turned = order(last, x);
        if (turned <= 0) { continue; }
        if (work > n * 2) { return NO; }
        xs[i] = last;
        WYVUInteger j = i - 1;
        while (j > 0) {
            TYPE y = xs[j - 1];
            int which = order(y, x);
            if (which <= 0) { break; }
            xs[j] = y;
            j -= 1;
        }
        xs[j] = x;
        work += i - j;
    }
    return YES;
}
// Lifts out what is out of order, sorts only that, and puts it back between the
// rest. Changes nothing, and says NO, if more than `most` are out of order.
+ (BOOL)TYPELifted:(TYPE *)xs count:(WYVUInteger)n loose:(WYVUInteger)most by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger places[most];
    WYVUInteger at[most];
    WYVUInteger m = 0;
    WYVUInteger work = 0;
    WYVUInteger last = 0;
    BOOL any = YES;
    TYPE top = xs[0];
    for (WYVUInteger i = 1; i < n; i += 1) {
        TYPE x = xs[i];
        int which = order(top, x);
        if (which <= 0 || !any) { top = x; last = i; any = YES; continue; }
        // both go: the one before, which may be the wrong one, and this one
        if (m + 2 > most) { return NO; }
        WYVUInteger p = m;
        while (p > 0) {
            if (places[p - 1] < last) { break; }
            places[p] = places[p - 1]; p -= 1; work += 1;
        }
        places[p] = last;
        places[m + 1] = i; m += 2;
        if (work > n) { return NO; }
        // the last one that is still there
        any = NO;
        while (last > 0) {
            last -= 1;
            BOOL gone = NO;
            if (p > 0) { gone = places[p - 1] == last; }
            if (!gone) { any = YES; break; }
            p -= 1; work += 1;
        }
        if (any) { top = xs[last]; }
    }
    if (m == 0) { return YES; }
    for (WYVUInteger j = 0; j < m; j += 1) { at[j] = j; }
    [WYVOrder TYPEPutBack:xs count:n places:places at:at loose:m by:order];
    return YES;
}
+ (void)TYPEPutBack:(TYPE *)xs count:(WYVUInteger)n places:(const WYVUInteger *)places at:(WYVUInteger *)at loose:(WYVUInteger)m by:(int (^)(TYPE, TYPE))order
{
    TYPE loose[m];
    WYVUInteger other[m];
    for (WYVUInteger j = 0; j < m; j += 1) { TYPE x = xs[places[j]]; loose[j] = x; }
    [WYVOrder TYPELine:at with:other of:loose loose:m by:order];
    // those that stay move together, to the front
    WYVUInteger k = places[0];
    for (WYVUInteger j = 0; j < m; j += 1) {
        WYVUInteger end = j + 1 < m ? places[j + 1] : n;
        for (WYVUInteger i = places[j] + 1; i < end; i += 1) {
            TYPE x = xs[i];
            xs[k] = x; k += 1;
        }
    }
    // and from the back, everything goes where it belongs
    WYVUInteger put = n;
    for (WYVUInteger j = m; j > 0; j -= 1) {
        WYVUInteger which = at[j - 1];
        TYPE x = loose[which];
        // how many of those that stayed came before it: equals keep their order
        WYVUInteger earlier = places[which] - which;
        while (k > 0) {
            TYPE y = xs[k - 1];
            int turned = order(y, x);
            int tie = k <= earlier ? 0 : -1;
            if (turned <= tie) { break; }
            put -= 1; k -= 1;
            xs[put] = y;
        }
        put -= 1;
        xs[put] = x;
    }
}
// Sorts places by what stands there: merging, from pieces of one upwards.
+ (void)TYPELine:(WYVUInteger *)at with:(WYVUInteger *)other of:(const TYPE *)xs loose:(WYVUInteger)m by:(int (^)(TYPE, TYPE))order
{
    for (WYVUInteger wide = 1; wide < m; wide = wide * 2) {
        for (WYVUInteger start = 0; start < m; start += wide * 2) {
            WYVUInteger mid = start + wide < m ? start + wide : m;
            WYVUInteger end = mid + wide < m ? mid + wide : m;
            WYVUInteger a = start;
            WYVUInteger b = mid;
            WYVUInteger k = start;
            while (a < mid && b < end) {
                WYVUInteger p = at[a];
                WYVUInteger q = at[b];
                TYPE x = xs[p];
                TYPE y = xs[q];
                int which = order(x, y);
                BOOL left = which <= 0;
                other[k] = left ? p : q;
                k += 1;
                if (left) { a += 1; }
                if (!left) { b += 1; }
            }
            while (a < mid) { other[k] = at[a]; a += 1; k += 1; }
            while (b < end) { other[k] = at[b]; b += 1; k += 1; }
        }
        for (WYVUInteger i = 0; i < m; i += 1) { at[i] = other[i]; }
    }
}
+ (void)TYPEZip:(TYPE *)xs with:(TYPE *)other count:(WYVUInteger)n mid:(WYVUInteger)mid by:(int (^)(TYPE, TYPE))order
{
    if (mid == 0 || mid >= n) { return; }
    [WYVOrder TYPEMove:xs to:other count:mid];
    WYVUInteger a = 0;
    WYVUInteger b = mid;
    WYVUInteger k = 0;
    TYPE x = other[0];
    TYPE y = xs[mid];
    while (YES) {
        int which = order(x, y);
        if (which <= 0) {
            xs[k] = x; k += 1; a += 1;
            if (a >= mid) { return; }
            x = other[a];
        } else {
            xs[k] = y; k += 1; b += 1;
            if (b >= n) { break; }
            y = xs[b];
        }
    }
    [WYVOrder TYPEMove:other + a to:xs + k count:mid - a];
}
+ (void)TYPEHalves:(TYPE *)xs other:(TYPE *)other room:(WYVUInteger)room count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n <= 128) { [WYVOrder TYPESmall:xs count:n done:1 by:order]; return; }
    [WYVOrder TYPEHalves:xs other:other room:room count:n / 2 by:order];
    [WYVOrder TYPEHalves:xs + n / 2 other:other room:room count:n - n / 2 by:order];
    TYPE x = xs[n / 2 - 1];
    TYPE y = xs[n / 2];
    int which = order(x, y);
    if (which > 0) { [WYVOrder TYPEMerge:xs other:other room:room count:n mid:n / 2 by:order]; }
}
")

/-- Dividing by value, the lesser part in place and the rest to the other array. Neither is copied back. -/
def dividing : String × String := ("
@bounds(xs: n)
+ (void)TYPESome:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEMany:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, xs: n, other: n)
+ (void)TYPEPart:(const TYPE *)from to:(TYPE *)xs other:(TYPE *)other count:(WYVUInteger)n rounds:(int)rounds here:(BOOL)here least:(TYPE)least known:(BOOL)known by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, xs: n, other: n)
+ (WYVUInteger)TYPELess:(const TYPE *)from to:(TYPE *)xs other:(TYPE *)other count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, xs: n, other: n)
+ (WYVUInteger)TYPEMost:(const TYPE *)from to:(TYPE *)xs other:(TYPE *)other count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order;
", "
+ (void)TYPESome:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[64];
    TYPE x = xs[0];
    [WYVOrder TYPEPart:xs to:xs other:other count:n rounds:16 here:YES least:x known:NO by:order];
}
+ (void)TYPEMany:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[n];
    int rounds = 16;
    WYVUInteger rest = n;
    while (rest > 1) { rest = rest / 2; rounds += 1; }
    TYPE x = xs[0];
    [WYVOrder TYPEPart:xs to:xs other:other count:n rounds:rounds here:YES least:x known:NO by:order];
}
// what is in `from`, which is xs or other, in order to xs
+ (void)TYPEPart:(const TYPE *)from to:(TYPE *)xs other:(TYPE *)other count:(WYVUInteger)n rounds:(int)rounds here:(BOOL)here least:(TYPE)least known:(BOOL)known by:(int (^)(TYPE, TYPE))order
{
    if (n <= SMALL) { [WYVOrder TYPEInto:from to:xs via:other count:n by:order]; return; }
    // bad luck, or bad intent: from here on in halves, which is never slow
    if (rounds == 0) {
        if (!here) { [WYVOrder TYPEMove:from to:xs count:n]; }
        [WYVOrder TYPEHalves:xs other:other room:n count:n by:order];
        return;
    }
    WYVUInteger e = n / 8;
    WYVUInteger m = [WYVOrder TYPEMiddle:from count:n a:e b:e * 4 c:e * 7 by:order];
    if (n > 128) {
        WYVUInteger p = [WYVOrder TYPEMiddle:from count:n a:e / 2 b:e * 2 c:e * 3 by:order];
        WYVUInteger q = [WYVOrder TYPEMiddle:from count:n a:e * 5 b:e * 6 c:n - 1 by:order];
        m = [WYVOrder TYPEMiddle:from count:n a:p b:m c:q by:order];
    }
    TYPE pivot = from[m];
    // nothing here is less than `least`. If the pivot is equal to it, so is all that is not greater
    if (known) {
        int above = order(least, pivot);
        if (above >= 0) {
            WYVUInteger t = [WYVOrder TYPEMost:from to:xs other:other count:n than:pivot by:order];
            [WYVOrder TYPEPart:other to:xs + t other:other count:n - t rounds:rounds - 1 here:NO least:pivot known:YES by:order];
            return;
        }
    }
    WYVUInteger l = [WYVOrder TYPELess:from to:xs other:other count:n than:pivot by:order];
    WYVUInteger g = n - l;
    if (l < n / 16) {
        // few are less than the pivot: perhaps many are equal to it, and those are done
        WYVUInteger t = [WYVOrder TYPEMost:other to:xs + l other:other count:g than:pivot by:order];
        [WYVOrder TYPEPart:other to:xs + (l + t) other:other count:g - t rounds:rounds - 1 here:NO least:pivot known:YES by:order];
        [WYVOrder TYPEPart:xs to:xs other:other count:l rounds:rounds - 1 here:YES least:least known:known by:order];
        return;
    }
    [WYVOrder TYPEPart:other to:xs + l other:other count:g rounds:rounds - 1 here:NO least:pivot known:YES by:order];
    [WYVOrder TYPEPart:xs to:xs other:other count:l rounds:rounds - 1 here:YES least:least known:known by:order];
}
+ (WYVUInteger)TYPELess:(const TYPE *)from to:(TYPE *)xs other:(TYPE *)other count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger l = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[i];
        int which = order(x, pivot);
        xs[l] = x;
        other[i - l] = x;
        if (which < 0) { l += 1; }
    }
    return l;
}
+ (WYVUInteger)TYPEMost:(const TYPE *)from to:(TYPE *)xs other:(TYPE *)other count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger l = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[i];
        int which = order(x, pivot);
        xs[l] = x;
        other[i - l] = x;
        if (which <= 0) { l += 1; }
    }
    return l;
}
")

/-- The same for larger structs: each round writes every element only once. -/
def dividingWide : String × String := ("
@bounds(xs: n)
+ (void)TYPESome:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEMany:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(a: n, b: n)
+ (void)TYPEPart:(TYPE *)a and:(TYPE *)b count:(WYVUInteger)n rounds:(int)rounds home:(BOOL)home back:(BOOL)back least:(TYPE)least known:(BOOL)known by:(int (^)(TYPE, TYPE))order;
@bounds(a: n, b: n)
+ (void)TYPELast:(TYPE *)a and:(TYPE *)b count:(WYVUInteger)n home:(BOOL)home back:(BOOL)back by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEFlip:(TYPE *)xs count:(WYVUInteger)n;
@bounds(from: n, to: n)
+ (WYVUInteger)TYPELess:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, to: n)
+ (WYVUInteger)TYPELessBack:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, to: n)
+ (WYVUInteger)TYPEMost:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, to: n)
+ (WYVUInteger)TYPEMostBack:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order;
", "
+ (void)TYPESome:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[64];
    TYPE x = xs[0];
    [WYVOrder TYPEPart:xs and:other count:n rounds:16 home:YES back:NO least:x known:NO by:order];
}
+ (void)TYPEMany:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[n];
    int rounds = 16;
    WYVUInteger rest = n;
    while (rest > 1) { rest = rest / 2; rounds += 1; }
    TYPE x = xs[0];
    [WYVOrder TYPEPart:xs and:other count:n rounds:rounds home:YES back:NO least:x known:NO by:order];
}
// what is in a, in order to a if that is home, else to b. With `back`, a is the wrong way round. Each
// round writes every element once: the lesser ones from the start of the other array, the rest from
// its end, backwards
+ (void)TYPEPart:(TYPE *)a and:(TYPE *)b count:(WYVUInteger)n rounds:(int)rounds home:(BOOL)home back:(BOOL)back least:(TYPE)least known:(BOOL)known by:(int (^)(TYPE, TYPE))order
{
    if (n <= SMALL || rounds == 0) { [WYVOrder TYPELast:a and:b count:n home:home back:back by:order]; return; }
    WYVUInteger e = n / 8;
    WYVUInteger m = [WYVOrder TYPEMiddle:a count:n a:e b:e * 4 c:e * 7 by:order];
    if (n > 128) {
        WYVUInteger p = [WYVOrder TYPEMiddle:a count:n a:e / 2 b:e * 2 c:e * 3 by:order];
        WYVUInteger q = [WYVOrder TYPEMiddle:a count:n a:e * 5 b:e * 6 c:n - 1 by:order];
        m = [WYVOrder TYPEMiddle:a count:n a:p b:m c:q by:order];
    }
    TYPE pivot = a[m];
    BOOL least_ = NO;
    if (known) { int above = order(least, pivot); least_ = above >= 0; }
    WYVUInteger l = 0;
    if (!least_) {
        if (back) { l = [WYVOrder TYPELessBack:a to:b count:n than:pivot by:order]; } else { l = [WYVOrder TYPELess:a to:b count:n than:pivot by:order]; }
        if (l >= n / 16) {
            [WYVOrder TYPEPart:b and:a count:l rounds:rounds - 1 home:!home back:NO least:least known:known by:order];
            [WYVOrder TYPEPart:b + l and:a + l count:n - l rounds:rounds - 1 home:!home back:YES least:pivot known:YES by:order];
            return;
        }
        // few are less than the pivot: perhaps many are equal to it
        [WYVOrder TYPELast:b and:a count:l home:!home back:NO by:order];
        WYVUInteger g = n - l;
        WYVUInteger t = [WYVOrder TYPEMostBack:b + l to:a + l count:g than:pivot by:order];
        if (!home) { [WYVOrder TYPEMove:a + l to:b + l count:t]; }
        [WYVOrder TYPEPart:a + (l + t) and:b + (l + t) count:g - t rounds:rounds - 1 home:home back:YES least:pivot known:YES by:order];
        return;
    }
    // nothing is less than the pivot, and what is equal to it is done
    if (back) { l = [WYVOrder TYPEMostBack:a to:b count:n than:pivot by:order]; } else { l = [WYVOrder TYPEMost:a to:b count:n than:pivot by:order]; }
    if (home) { [WYVOrder TYPEMove:b to:a count:l]; }
    [WYVOrder TYPEPart:b + l and:a + l count:n - l rounds:rounds - 1 home:!home back:YES least:pivot known:YES by:order];
}
+ (void)TYPELast:(TYPE *)a and:(TYPE *)b count:(WYVUInteger)n home:(BOOL)home back:(BOOL)back by:(int (^)(TYPE, TYPE))order
{
    if (n <= SMALL) {
        if (home) { if (back) { [WYVOrder TYPEFlip:a count:n]; } [WYVOrder TYPEInto:a to:a via:b count:n by:order]; return; }
        if (back) { [WYVOrder TYPEFlip:a count:n]; }
        [WYVOrder TYPEInto:a to:b via:a count:n by:order];
        return;
    }
    // bad luck, or bad intent: from here on in halves, which is never slow
    if (back) { [WYVOrder TYPEFlip:a count:n]; }
    if (home) { [WYVOrder TYPEHalves:a other:b room:n count:n by:order]; return; }
    [WYVOrder TYPEMove:a to:b count:n];
    [WYVOrder TYPEHalves:b other:a room:n count:n by:order];
}
+ (void)TYPEFlip:(TYPE *)xs count:(WYVUInteger)n
{
    for (WYVUInteger k = 0; k < n / 2; k++) { TYPE x = xs[k]; TYPE y = xs[n - 1 - k]; xs[k] = y; xs[n - 1 - k] = x; }
}
+ (WYVUInteger)TYPELess:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger l = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[i];
        int which = order(x, pivot);
        WYVUInteger low = l;
        WYVUInteger at = n - 1 - (i - l);
        if (which < 0) { at = low; }
        to[at] = x;
        if (which < 0) { l += 1; }
    }
    return l;
}
+ (WYVUInteger)TYPELessBack:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger l = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[n - 1 - i];
        int which = order(x, pivot);
        WYVUInteger low = l;
        WYVUInteger at = n - 1 - (i - l);
        if (which < 0) { at = low; }
        to[at] = x;
        if (which < 0) { l += 1; }
    }
    return l;
}
+ (WYVUInteger)TYPEMost:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger l = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[i];
        int which = order(x, pivot);
        WYVUInteger low = l;
        WYVUInteger at = n - 1 - (i - l);
        if (which <= 0) { at = low; }
        to[at] = x;
        if (which <= 0) { l += 1; }
    }
    return l;
}
+ (WYVUInteger)TYPEMostBack:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n than:(TYPE)pivot by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger l = 0;
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[n - 1 - i];
        int which = order(x, pivot);
        WYVUInteger low = l;
        WYVUInteger at = n - 1 - (i - l);
        if (which <= 0) { at = low; }
        to[at] = x;
        if (which <= 0) { l += 1; }
    }
    return l;
}
")

/-- Halves of up to 32, joined from both ends. -/
def halving : String × String := ("
@bounds(from: n, xs: n, other: n)
+ (void)TYPEInto:(const TYPE *)from to:(TYPE *)xs via:(TYPE *)other count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, to: n, via: n)
+ (void)TYPETwo:(const TYPE *)xs to:(TYPE *)to via:(TYPE *)via count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, to: n, via: n)
+ (void)TYPEQuad:(const TYPE *)xs to:(TYPE *)to via:(TYPE *)via count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, to: n, via: n)
+ (void)TYPEOct:(const TYPE *)xs to:(TYPE *)to via:(TYPE *)via count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
", "
+ (void)TYPEInto:(const TYPE *)from to:(TYPE *)xs via:(TYPE *)other count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n <= 4) { [WYVOrder TYPEBase:from to:xs count:n by:order]; return; }
    if (n <= 8) { [WYVOrder TYPETwo:from to:xs via:other count:n by:order]; return; }
    if (n <= 16) { [WYVOrder TYPEQuad:from to:xs via:other count:n by:order]; return; }
    [WYVOrder TYPEOct:from to:xs via:other count:n by:order];
}
+ (void)TYPETwo:(const TYPE *)xs to:(TYPE *)to via:(TYPE *)via count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger h = n / 2;
    [WYVOrder TYPEBase:xs to:via count:h by:order];
    [WYVOrder TYPEBase:xs + h to:via + h count:n - h by:order];
    [WYVOrder TYPEJoin:via to:to count:n by:order];
}
+ (void)TYPEQuad:(const TYPE *)xs to:(TYPE *)to via:(TYPE *)via count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger h = n / 2;
    [WYVOrder TYPETwo:xs to:via via:to count:h by:order];
    [WYVOrder TYPETwo:xs + h to:via + h via:to + h count:n - h by:order];
    [WYVOrder TYPEJoin:via to:to count:n by:order];
}
+ (void)TYPEOct:(const TYPE *)xs to:(TYPE *)to via:(TYPE *)via count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    WYVUInteger h = n / 2;
    [WYVOrder TYPEQuad:xs to:via via:to count:h by:order];
    [WYVOrder TYPEQuad:xs + h to:via + h via:to + h count:n - h by:order];
    [WYVOrder TYPEJoin:via to:to count:n by:order];
}
")

/-- Two to four, with the values at hand. -/
def smallest : String × String := ("
@bounds(xs: n, to: n)
+ (void)TYPEBase:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
", "
// two to four in order, from xs to `to`, which may be the same place
+ (void)TYPEBase:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n < 2) { if (n == 1) { TYPE x = xs[0]; to[0] = x; } return; }
    TYPE p = xs[0];
    TYPE q = xs[1];
    int qp = order(q, p);
    if (n == 2) {
        WYVUInteger i = qp < 0 ? 1 : 0;
        TYPE u = xs[i];
        TYPE v = xs[1 - i];
        to[0] = u; to[1] = v;
        return;
    }
    TYPE r = xs[2];
    if (n == 3) {
    TYPE va = p; if (qp < 0) { va = q; }
    TYPE vb = q; if (qp < 0) { vb = p; }
    int ra = order(r, va);
    int rb = order(r, vb);
    if (ra < 0) { rb = 0 - 1; }
    TYPE u = va; if (ra < 0) { u = r; }
    TYPE w = r; if (rb < 0) { w = vb; }
    TYPE v1 = vb; if (rb < 0) { v1 = r; }
    TYPE v = v1; if (ra < 0) { v = va; }
        to[0] = u; to[1] = v; to[2] = w;
        return;
    }
    if (n < 4) { return; }
    TYPE s = xs[3];
    int sr = order(s, r);
    TYPE va = p; if (qp < 0) { va = q; }
    TYPE vb = q; if (qp < 0) { vb = p; }
    TYPE vc = r; if (sr < 0) { vc = s; }
    TYPE vd = s; if (sr < 0) { vd = r; }
    int ca = order(vc, va);
    int db = order(vd, vb);
    TYPE v0 = va; if (ca < 0) { v0 = vc; }
    TYPE v3 = vd; if (db < 0) { v3 = vb; }
    TYPE l0 = vb; if (db < 0) { l0 = vc; }
    TYPE vl = l0; if (ca < 0) { vl = va; }
    TYPE r0 = vc; if (ca < 0) { r0 = vb; }
    TYPE vr = r0; if (db < 0) { vr = vd; }
    int rl = order(vr, vl);
    TYPE v1 = vl; if (rl < 0) { v1 = vr; }
    TYPE v2 = vr; if (rl < 0) { v2 = vl; }
    to[0] = v0; to[1] = v1; to[2] = v2; to[3] = v3;
}
")

/-- Two to four, by their places: a large struct is read again rather than carried along. -/
def smallestWide : String × String := ("
@bounds(xs: n, to: n)
+ (void)TYPEBase:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
", "
// two to four in order, from xs to `to`, which may be the same place
+ (void)TYPEBase:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n < 2) { if (n == 1) { TYPE x = xs[0]; to[0] = x; } return; }
    TYPE p = xs[0];
    TYPE q = xs[1];
    int qp = order(q, p);
    if (n == 2) {
        WYVUInteger i = qp < 0 ? 1 : 0;
        TYPE u = xs[i];
        TYPE v = xs[1 - i];
        to[0] = u; to[1] = v;
        return;
    }
    TYPE r = xs[2];
    if (n == 3) {
        WYVUInteger a = qp < 0 ? 1 : 0;
        WYVUInteger b = 1 - a;
        TYPE va = xs[a];
        TYPE vb = xs[b];
        int ra = order(r, va);
        int rb = order(r, vb);
        WYVUInteger i = ra < 0 ? 2 : a;
        WYVUInteger k = rb < 0 ? b : 2;
        if (ra < 0) { k = b; }
        // the three are 0, 1 and 2, whatever the order says
        WYVUInteger j = 3 - i - k;
        TYPE u = xs[i];
        TYPE v = xs[j];
        TYPE w = xs[k];
        to[0] = u; to[1] = v; to[2] = w;
        return;
    }
    if (n < 4) { return; }
    TYPE s = xs[3];
    int sr = order(s, r);
    WYVUInteger a = qp < 0 ? 1 : 0;
    WYVUInteger b = qp < 0 ? 0 : 1;
    WYVUInteger c = sr < 0 ? 3 : 2;
    WYVUInteger d = sr < 0 ? 2 : 3;
    TYPE va = xs[a];
    TYPE vb = xs[b];
    TYPE vc = xs[c];
    TYPE vd = xs[d];
    int ca = order(vc, va);
    int db = order(vd, vb);
    WYVUInteger least = ca < 0 ? c : a;
    WYVUInteger most = db < 0 ? b : d;
    WYVUInteger left = ca < 0 ? a : (db < 0 ? c : b);
    WYVUInteger right = db < 0 ? d : (ca < 0 ? b : c);
    TYPE vl = xs[left];
    TYPE vr = xs[right];
    int rl = order(vr, vl);
    WYVUInteger lo = rl < 0 ? right : left;
    WYVUInteger hi = rl < 0 ? left : right;
    TYPE v0 = xs[least];
    TYPE v1 = xs[lo];
    TYPE v2 = xs[hi];
    TYPE v3 = xs[most];
    to[0] = v0; to[1] = v1; to[2] = v2; to[3] = v3;
}
")

/-- An interface and its implementation, from parts, each of a declaration and a body. -/
def assembled (name type : String) (small : Nat) (parts : List (String × String)) (insert count : String := "") : String :=
  (((((s!"@interface WYVOrder{String.join (parts.map (·.1))}@end\n@implementation WYVOrder{String.join (parts.map (·.2))}@end\n".replace
    "SMALL" (toString small)).replace "INSERT" insert).replace "COUNT" count).replace "WYVOrder" name).replace "TYPE" type)

/-- Five, which are too few to count and too many to compare one by one. -/
def five : String × String := ("@bounds(xs: n)
+ (void)TYPEFive:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
", "// four, and the fifth goes where the number of those after it says
+ (void)TYPEFive:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n != 5) { return; }
    [WYVOrder TYPEBase:xs to:xs count:4 by:order];
    TYPE x = xs[4];
    WYVUInteger at = 4;
    for (WYVUInteger i = 0; i < 4; i += 1) {
        TYPE y = xs[i];
        int which = order(y, x);
        at -= which > 0 ? 1 : 0;
    }
    for (WYVUInteger k = 0; k < 4; k += 1) {
        WYVUInteger i = 4 - k;
        WYVUInteger from = i > at ? i - 1 : i;
        TYPE y = xs[from];
        xs[i] = y;
    }
    xs[at] = x;
}
")

/-- Few and large elements: each moves once, to a place that is counted, not guessed. -/
def counting (name : String) (most : Nat) : String × String :=
  let fill (t : String) := (t.replace "NAME" name).replace "MOST" (toString most)
  (fill "@bounds(xs: n)
+ (void)TYPENAME:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
", fill "// Counts how many come before each, which is its place. No branch depends on the data.
+ (void)TYPENAME:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    TYPE to[MOST];
    WYVUInteger at[MOST];
    if (n > MOST) { return; }
    for (WYVUInteger j = 1; j < n; j += 1) {
        TYPE x = xs[j];
        WYVUInteger after = 0;
        for (WYVUInteger i = 0; i < j; i += 1) {
            TYPE y = xs[i];
            int which = order(y, x);
            WYVUInteger more = which > 0 ? 1 : 0;
            at[i] += more;
            after += more;
        }
        at[j] = j - after;
    }
    // if the order contradicts itself, two may have one place
    WYVUInteger taken = 0;
    for (WYVUInteger i = 0; i < n; i += 1) { taken = taken | 1 << at[i]; }
    if (taken != (1 << n) - 1) { [WYVOrder TYPESmall:xs count:n done:1 by:order]; return; }
    for (WYVUInteger i = 0; i < n; i += 1) { TYPE x = xs[i]; to[at[i]] = x; }
    for (WYVUInteger i = 0; i < n; i += 1) { TYPE x = to[i]; xs[i] = x; }
}
")

/-- `[balls sortUsingComparator:^(Ball a, Ball b) { … }]`, as `Ball:count:by:`. What is equal stays in
    its order, there is no slow case, and whatever the block says, nothing is lost.

    It divides around a middle element, down to 16 or 32. Those are halved until two to four are left,
    and merged from both ends at once. None of that has a branch that depends on the data. That each
    count stays behind the loop's index is proven, so their checks are gone. What is nearly in order
    is merged instead, with branches, which are then easy to foresee. `size` is that of an element. -/
def orderFor (type : String) (size : Nat) : String :=
  if size > 12 then assembled "WYVOrder" type 16 [shared, five, counting "Count" 24, counting "CountFew" 8, dividingWide, halving, smallestWide]
    ((if size > 32 then "if (n <= 4) { [WYVOrder TYPESmall:xs count:n done:1 by:order]; return; }\n    " else "") ++ "if (n == 5) { [WYVOrder TYPEFive:xs count:n by:order]; return; }")
    ((if size > 32 then "if (n <= 8) { [WYVOrder TYPECountFew:xs count:n by:order]; return; }\n    " else "")
      ++ s!"if (n > {if size > 32 then 8 else 10} && n <= 24) \{ [WYVOrder TYPECount:xs count:n by:order]; return; }")
  else assembled "WYVOrder" type (if (typeNames.lookup type).isSome then 32 else 16) [shared, dividing, halving, smallest]

/-- By a string that each element has, as `PlayerByText:count:by:start:common:size:`: most are told apart by the first
    eight bytes after what all have in common, and those are sorted as numbers, so that the characters are looked at only where these are the same. -/
def byText (type : String) : String := "@interface WYVOrder
@bounds(xs: n)
+ (void)TYPEByText:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order start:(WYVUInteger (^)(TYPE, WYVUInteger))start common:(WYVUInteger (^)(TYPE, TYPE))common size:(WYVUInteger (^)(TYPE))size;
@end
@implementation WYVOrder
+ (void)TYPEByText:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order start:(WYVUInteger (^)(TYPE, WYVUInteger))start common:(WYVUInteger (^)(TYPE, TYPE))common size:(WYVUInteger (^)(TYPE))size
{
    if (n <= 24) { [WYVOrder TYPE:xs count:n by:order]; return; }
    // If eight of them are in order, all may be, and then the other sort is done in a moment.
    WYVUInteger step = n / 8;
    WYVUInteger up = 1;
    while (up < 8 && order(xs[(up - 1) * step], xs[up * step]) <= 0) { up++; }
    if (up == 8) { [WYVOrder TYPE:xs count:n by:order]; return; }
    // What all have in common at the start tells nothing. Is there any? Eight of them mostly tell.
    WYVUInteger skip = size(xs[0]);
    for (WYVUInteger i = 1; i < 8; i++) { WYVUInteger c = common(xs[0], xs[i * step]); if (c < skip) { skip = c; } }
    for (WYVUInteger i = 1; i < n && skip > 0; i++) { WYVUInteger c = common(xs[0], xs[i]); if (c < skip) { skip = c; } }
    // Is it worth it? Not if the strings are long, as many characters are compared at once, nor if some go on
    // in the same way.
    WYVUInteger all = 0;
    WYVUInteger same = 0;
    for (WYVUInteger i = 0; i < 8; i++) {
        all += size(xs[i * step]) - skip;
        WYVUInteger k = start(xs[i * step], skip);
        for (WYVUInteger j = 0; j < i; j++) {
            if (start(xs[j * step], skip) == k) { same += 1; }
        }
    }
    if (all >= 128 || same > 0) { [WYVOrder TYPE:xs count:n by:order]; return; }
    @autoreleasepool {
        WYVArray<WYVStart> *starts = [WYVArray<WYVStart> arrayWithLength:n];
        for (WYVUInteger i = 0; i < n; i++) { starts[i].key = start(xs[i], skip); starts[i].place = i; }
        [WYVOrder WYVStart:starts count:n by:^(WYVStart a, WYVStart b) {
            return a.key < b.key ? -1 : a.key > b.key ? 1 : order(xs[a.place], xs[b.place]);
        }];
        WYVArray<TYPE> *from = [WYVArray<TYPE> arrayWithLength:n];
        for (WYVUInteger i = 0; i < n; i++) { from[i] = xs[i]; }
        for (WYVUInteger i = 0; i < n; i++) { xs[i] = from[starts[i].place]; }
    }
}
@end
".replace "TYPE" type

/-- By a whole number that each element has, as `BallKeyed:count:by:`. That is worked out once for each, and packed
    with the element's place into one number, so what is equal stays in its order. Those are sorted,
    and then each element moves once. -/
def keyed (type : String) (size : Nat) : String :=
  -- it starts as the other sort does: what is in order, or nearly, needs no more than a look
  let start := "+ (void)TYPE:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order\n"
  let entry := (((shared.2.splitOn start).getD 1 "").splitOn "    COUNT\n").headD ""
  "@interface WYVOrder
@bounds(xs: n)
+ (void)TYPEKeyed:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order key:(int (^)(TYPE))key;
@bounds(xs: n)
+ (void)TYPEByNumber:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE))key;
@bounds(xs: n)
+ (void)TYPEKeyedMore:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE))key;
@bounds(xs: n)
+ (void)TYPEKeyedMany:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE))key;
@bounds(xs: n, from: n, keys: n)
+ (void)TYPESettle:(TYPE *)xs from:(const TYPE *)from by:(WYVUInt64 *)keys count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPEFewKeys:(TYPE *)xs count:(WYVUInteger)n least:(WYVInt64)least many:(WYVUInteger)used by:(int (^)(TYPE))key;
@bounds(xs: n, keys: n, from: n)
+ (void)TYPEKeys:(TYPE *)xs to:(WYVUInt64 *)keys copy:(TYPE *)from count:(WYVUInteger)n by:(int (^)(TYPE))key;
@bounds(xs: n, keys: n, from: n)
+ (void)TYPEPlace:(TYPE *)xs from:(const TYPE *)from by:(const WYVUInt64 *)keys count:(WYVUInteger)n;
@bounds(keys: n)
+ (void)TYPEByKey:(WYVUInt64 *)keys count:(WYVUInteger)n;
@bounds(from: n, to: n, counts: 256)
+ (void)TYPEByDigit:(const WYVUInt64 *)from to:(WYVUInt64 *)to count:(WYVUInteger)n shift:(WYVUInteger)shift counts:(WYVUInteger *)counts size:(WYVUInteger)m;
@end
@implementation WYVOrder
+ (void)TYPEKeyed:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order key:(int (^)(TYPE))key
" ++ entry.replace "INSERT" ("if (n <= 4) { [WYVOrder TYPEBase:xs to:xs count:n by:order]; return; }" ++ if size > 12 then "\n    if (n == 5) { [WYVOrder TYPEFive:xs count:n by:order]; return; }" else "") ++ "    if (n > 64) {
        BOOL near = [WYVOrder TYPENearly:xs count:n by:order];
        if (near) { return; }
    }
    [WYVOrder TYPEByNumber:xs count:n by:key];
}
+ (void)TYPEByNumber:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE))key
{
    WYVUInt64 keys[32];
    TYPE from[32];
    if (n > 32) {
        TYPE first = xs[0];
        int least = key(first);
        int greatest = least;
        for (WYVUInteger i = 0; i < n; i += 1) { TYPE x = xs[i]; int k = key(x); least = k < least ? k : least; greatest = k > greatest ? k : greatest; }
        WYVUInteger used = (WYVUInteger)((WYVInt64)greatest - (WYVInt64)least) + 1;
        if (used <= 256 && used <= n) { [WYVOrder TYPEFewKeys:xs count:n least:(WYVInt64)least many:used by:key]; return; }
        [WYVOrder TYPEKeyedMore:xs count:n by:key];
        return;
    }
    [WYVOrder TYPEKeys:xs to:keys copy:from count:n by:key];
    [WYVSort WYVUInt64:keys count:n];
    [WYVOrder TYPEPlace:xs from:from by:keys count:n];
}
+ (void)TYPEKeyedMore:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE))key
{
    WYVUInt64 keys[64];
    TYPE from[64];
    if (n > 64) { [WYVOrder TYPEKeyedMany:xs count:n by:key]; return; }
    [WYVOrder TYPEKeys:xs to:keys copy:from count:n by:key];
    [WYVOrder TYPESettle:xs from:from by:keys count:n];
}
+ (void)TYPEKeyedMany:(TYPE *)xs count:(WYVUInteger)n by:(int (^)(TYPE))key
{
    WYVUInt64 keys[n];
    TYPE from[n];
    [WYVOrder TYPEKeys:xs to:keys copy:from count:n by:key];
    [WYVOrder TYPESettle:xs from:from by:keys count:n];
}
+ (void)TYPESettle:(TYPE *)xs from:(const TYPE *)from by:(WYVUInt64 *)keys count:(WYVUInteger)n
{
    WYVUInt64 least = keys[0];
    for (WYVUInteger i = 0; i < n; i += 1) { WYVUInt64 x = keys[i]; least = x < least ? x : least; }
    least = least >> 32;
    if (n <= 256) { [WYVSort WYVUInt64:keys count:n]; } else {
        // from the least on, so that there are fewer digits
        for (WYVUInteger i = 0; i < n; i += 1) { keys[i] -= least << 32; }
        [WYVOrder TYPEByKey:keys count:n];
    }
    [WYVOrder TYPEPlace:xs from:from by:keys count:n];
}
+ (void)TYPEFewKeys:(TYPE *)xs count:(WYVUInteger)n least:(WYVInt64)least many:(WYVUInteger)used by:(int (^)(TYPE))key
{
    TYPE from[n];
    WYVUInteger heads[256];
    WYVUInteger tails[256];
    WYVUInteger half = n / 2;
    for (WYVUInteger i = 0; i < n; i += 1) { TYPE x = xs[i]; from[i] = x; }
    for (WYVUInteger i = 0; i < half; i += 1) {
        TYPE x = xs[i];
        TYPE y = xs[i + half];
        int k = key(x);
        int l = key(y);
        heads[(WYVUInteger)((WYVInt64)k - least)] += 1;
        tails[(WYVUInteger)((WYVInt64)l - least)] += 1;
    }
    if (n > half * 2) { TYPE x = xs[n - 1]; int k = key(x); tails[(WYVUInteger)((WYVInt64)k - least)] += 1; }
    WYVUInteger sum = 0;
    for (WYVUInteger i = 0; i < used; i += 1) { WYVUInteger c = heads[i] + tails[i]; heads[i] = sum; sum += c; tails[i] = sum; }
    // from both ends at once, so that one need not wait for the other
    for (WYVUInteger i = 0; i < half; i += 1) {
        TYPE x = from[i];
        TYPE y = from[n - 1 - i];
        int k = key(x);
        int l = key(y);
        WYVUInteger d = (WYVUInteger)((WYVInt64)k - least);
        WYVUInteger e = (WYVUInteger)((WYVInt64)l - least);
        WYVUInteger at = heads[d];
        xs[at] = x;
        heads[d] = at + 1;
        WYVUInteger end = tails[e] - 1;
        xs[end] = y;
        tails[e] = end;
    }
    if (n > half * 2) { TYPE x = from[half]; int k = key(x); WYVUInteger at = heads[(WYVUInteger)((WYVInt64)k - least)]; xs[at] = x; }
}
+ (void)TYPEKeys:(TYPE *)xs to:(WYVUInt64 *)keys copy:(TYPE *)from count:(WYVUInteger)n by:(int (^)(TYPE))key
{
    // a place has 32 bits
    if (n >> 32 != 0) { keys[n] = 0; }
    for (WYVUInteger i = 0; i < n; i += 1) {
        TYPE x = xs[i];
        from[i] = x;
        int k = key(x);
        keys[i] = (WYVUInt64)((WYVInt64)k + 2147483648) << 32 | i;
    }
}
+ (void)TYPEPlace:(TYPE *)xs from:(const TYPE *)from by:(const WYVUInt64 *)keys count:(WYVUInteger)n
{
    for (WYVUInteger i = 0; i < n; i += 1) { TYPE x = from[keys[i] & 0xffffffff]; xs[i] = x; }
}
// the places are in order already, so only the keys' digits count, and of those the ones that differ
+ (void)TYPEByKey:(WYVUInt64 *)keys count:(WYVUInteger)n
{
    WYVUInt64 other[n];
    WYVUInteger counts[1024];
    for (WYVUInteger i = 0; i < n; i += 1) {
        WYVUInt64 x = keys[i];
        counts[x >> 32 & 255] += 1;
        counts[256 + (x >> 40 & 255)] += 1;
        counts[512 + (x >> 48 & 255)] += 1;
        counts[768 + (x >> 56)] += 1;
    }
    BOOL there = YES;
    WYVUInt64 first = keys[0];
    for (WYVUInteger d = 0; d < 4; d += 1) {
        WYVUInteger shift = 32 + 8 * d;
        if (counts[256 * d + (first >> shift & 255)] == n) { continue; }
        WYVUInteger sum = 0;
        for (WYVUInteger i = 0; i < 256; i += 1) { WYVUInteger c = counts[256 * d + i]; counts[256 * d + i] = sum; sum += c; }
        if (there) { [WYVOrder TYPEByDigit:keys to:other count:n shift:shift counts:counts + 256 * d size:256]; }
        else { [WYVOrder TYPEByDigit:other to:keys count:n shift:shift counts:counts + 256 * d size:256]; }
        there = !there;
    }
    if (!there) { for (WYVUInteger i = 0; i < n; i += 1) { keys[i] = other[i]; } }
}
+ (void)TYPEByDigit:(const WYVUInt64 *)from to:(WYVUInt64 *)to count:(WYVUInteger)n shift:(WYVUInteger)shift counts:(WYVUInteger *)counts size:(WYVUInteger)m
{
    for (WYVUInteger i = 0; i < n; i += 1) {
        WYVUInt64 x = from[i];
        WYVUInteger d = x >> shift & 255;
        WYVUInteger at = counts[d];
        to[at] = x;
        counts[d] = at + 1;
    }
}
@end
" |>.replace "counts: 256)" "counts: m)" |>.replace "TYPE" type

/-! ## Numbers

`[xs sort]`: equal numbers are the same, so there is no order to keep among them. -/

/-- Batcher's network for 16: compare these pairs one after the other, the lesser to the first. For
    fewer elements the pairs that go past the last fall away. -/
def network : List (Nat × Nat) :=
  [1, 2, 4, 8].flatMap fun p => ([8, 4, 2, 1].filter (· ≤ p)).flatMap fun k =>
    (List.range 16).flatMap fun j => if j < k % p || (j - k % p) % (2 * k) != 0 || j + k ≥ 16 then [] else
      (List.range (min k (16 - j - k))).filterMap fun i =>
        if (i + j) / (2 * p) == (i + j + k) / (2 * p) then some (i + j, i + j + k) else none

/-- `n` numbers in order, in registers: one line after the other, with no branch. -/
def straight (n : Nat) : String :=
  let each (f : Nat → String) := String.join ((List.range n).map f)
  s!"+ (void)TYPEFixed{n}:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n\n\{\n    if (n != {n}) \{ return; }\n" ++
  each (fun i => s!"    TYPE v{i} = xs[{i}];\n") ++
  String.join ((network.filter (·.2 < n)).map fun (i, j) => s!"    if (v{j} < v{i}) \{ TYPE t = v{i}; v{i} = v{j}; v{j} = t; }\n") ++
  each (fun i => s!"    to[{i}] = v{i};\n") ++ "}\n"

def upwards : String := "^(TYPE a, TYPE b) { return a < b ? -1 : a > b ? 1 : 0; }"

def downwards : String := "^(TYPE a, TYPE b) { return a > b ? -1 : a < b ? 1 : 0; }"

/-- Up to 16 in registers, more in halves. `most` is how many are done in halves only. -/
def lines (most : Nat) : String × String :=
  let sizes := (List.range 16).map (· + 1)
  ("
@bounds(xs: n, to: n)
+ (void)TYPEFixed:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n;
@bounds(from: n, xs: n, other: n)
+ (void)TYPEInto:(const TYPE *)from to:(TYPE *)xs via:(TYPE *)other count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEHalved:(TYPE *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPEHalvedMore:(TYPE *)xs count:(WYVUInteger)n;
" ++ String.join (sizes.map fun n => s!"@bounds(xs: n, to: n)\n+ (void)TYPEFixed{n}:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n;\n"),
  "
+ (void)TYPEFixed:(const TYPE *)xs to:(TYPE *)to count:(WYVUInteger)n
{
" ++ String.join (sizes.map fun n => s!"    if (n == {n}) \{ [WYVOrder TYPEFixed{n}:xs to:to count:{n}]; return; }\n") ++ "}
" ++ String.join (sizes.map straight) ++ "
+ (void)TYPEInto:(const TYPE *)from to:(TYPE *)xs via:(TYPE *)other count:(WYVUInteger)n by:(int (^)(TYPE, TYPE))order
{
    if (n <= 16) { [WYVOrder TYPEFixed:from to:xs count:n]; return; }
    WYVUInteger h = n / 2;
    [WYVOrder TYPEInto:from to:other via:xs count:h by:order];
    [WYVOrder TYPEInto:from + h to:other + h via:xs + h count:n - h by:order];
    [WYVOrder TYPEJoin:other to:xs count:n by:order];
}
+ (void)TYPEHalved:(TYPE *)xs count:(WYVUInteger)n
{
    TYPE via[32];
    if (n > 32) { return; }
    [WYVOrder TYPEInto:xs to:xs via:via count:n by:" ++ upwards ++ "];
}
+ (void)TYPEHalvedMore:(TYPE *)xs count:(WYVUInteger)n
{
    TYPE via[" ++ toString most ++ "];
    if (n > " ++ toString most ++ ") { return; }
    [WYVOrder TYPEInto:xs to:xs via:via count:n by:" ++ upwards ++ "];
}
")

/-- `[xs sort]`, as `int:count:`; `rest` sorts what is more than `most` and not in order already. And
    `intDown:count:`, the other way round. -/
def entry (most : Nat) (rest : String) : String × String := ("
@bounds(xs: n)
+ (void)TYPE:(TYPE *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPEDown:(TYPE *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPEDownFew:(TYPE *)xs count:(WYVUInteger)n;
", "
+ (void)TYPE:(TYPE *)xs count:(WYVUInteger)n
{
    if (n <= 16) { [WYVOrder TYPEFixed:xs to:xs count:n]; return; }
    if (n <= 32) { [WYVOrder TYPEHalved:xs count:n]; return; }
    // turned round? equal numbers are the same, so they may be as well
    TYPE first = xs[0];
    TYPE middle = xs[n / 2];
    TYPE last = xs[n - 1];
    if (first > middle && middle > last) {
        WYVUInteger falls = [WYVOrder TYPEOn:xs + 1 next:xs count:n - 1 by:" ++ upwards ++ "];
        if (falls == n - 1) { [WYVOrder TYPEMirror:xs with:xs + (n - n / 2) count:n / 2]; return; }
    }
    WYVUInteger run = [WYVOrder TYPERun:xs count:n by:" ++ upwards ++ "];
    if (run == n) { return; }
    if (n <= " ++ toString most ++ ") { [WYVOrder TYPEHalvedMore:xs count:n]; return; }
    " ++ rest ++ "
}
+ (void)TYPEDownFew:(TYPE *)xs count:(WYVUInteger)n
{
    TYPE to[32];
    if (n > 32) { return; }
    [WYVOrder TYPEInto:xs to:to via:xs count:n by:" ++ upwards ++ "];
    for (WYVUInteger k = 0; k < n; k++) { TYPE x = to[n - 1 - k]; xs[k] = x; }
}
+ (void)TYPEDown:(TYPE *)xs count:(WYVUInteger)n
{
    if (n <= 32) { [WYVOrder TYPEDownFew:xs count:n]; return; }
    // turned round? equal numbers are the same, so they may be as well
    TYPE first = xs[0];
    TYPE middle = xs[n / 2];
    TYPE last = xs[n - 1];
    if (first < middle && middle < last) {
        WYVUInteger falls = [WYVOrder TYPEOn:xs + 1 next:xs count:n - 1 by:" ++ downwards ++ "];
        if (falls == n - 1) { [WYVOrder TYPEMirror:xs with:xs + (n - n / 2) count:n / 2]; return; }
    }
    WYVUInteger run = [WYVOrder TYPERun:xs count:n by:" ++ downwards ++ "];
    if (run == n) { return; }
    [WYVOrder TYPE:xs count:n];
    [WYVOrder TYPEMirror:xs with:xs + (n - n / 2) count:n / 2];
}
")

/-- Whole numbers of so many bytes, by their digits. From `many` on that is worth it for all digits. -/
def digits (bytes many : Nat) (signed : Bool) : String × String :=
  let size (e : String) := if signed then s!"(WYVUInteger)({e})" else s!"({e})"
  let flip (k : Nat) := if signed && k + 1 == bytes then 128 else 0
  let digit (k : Nat) := size (s!"x >> {8 * k} & 255" ++ if flip k == 0 then "" else " ^ 128")
  ("
@bounds(xs: n)
+ (void)TYPEDigits:(TYPE *)xs count:(WYVUInteger)n;
@bounds(from: n, to: n, counts: m)
+ (void)TYPEDigit:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n by:(TYPE)shift flip:(TYPE)flip counts:(WYVUInteger *)counts size:(WYVUInteger)m;
@bounds(xs: n)
+ (void)TYPEBoxes:(TYPE *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPEFill:(TYPE *)xs count:(WYVUInteger)n by:(TYPE)shift low:(TYPE)least high:(TYPE)greatest;
@bounds(xs: n)
+ (void)TYPERest:(TYPE *)xs count:(WYVUInteger)n;
@bounds(from: n, to: n, counts: m)
+ (void)TYPESpread:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n by:(TYPE)shift low:(TYPE)low counts:(WYVUInteger *)counts size:(WYVUInteger)m;
@bounds(xs: n)
+ (void)TYPENear:(TYPE *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPESet:(TYPE *)xs count:(WYVUInteger)n to:(TYPE)value;
", "
// by one digit of 8 bits after the other, the least first; a digit that all share is left out
+ (void)TYPEDigits:(TYPE *)xs count:(WYVUInteger)n
{
    TYPE other[n];
    WYVUInteger counts[" ++ toString (256 * bytes) ++ "];
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = xs[i];
" ++ String.join ((List.range bytes).map fun k => s!"        counts[{256 * k} + {digit k}] += 1;\n") ++ "    }
    BOOL there = YES;
    TYPE x = xs[0];
" ++ String.join ((List.range bytes).map fun k => s!"    if (counts[{256 * k} + {digit k}] != n) \{
        WYVUInteger sum = 0;
        for (WYVUInteger i = {256 * k}; i < {256 * k + 256}; i += 1) \{ WYVUInteger c = counts[i]; counts[i] = sum; sum += c; }
        if (there) \{ [WYVOrder TYPEDigit:xs to:other count:n by:{8 * k} flip:{flip k} counts:counts + {256 * k} size:256]; }
        else \{ [WYVOrder TYPEDigit:other to:xs count:n by:{8 * k} flip:{flip k} counts:counts + {256 * k} size:256]; }
        there = !there;
    }
") ++ "    if (!there) { [WYVOrder TYPEMove:other to:xs count:n]; }
}
+ (void)TYPEDigit:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n by:(TYPE)shift flip:(TYPE)flip counts:(WYVUInteger *)counts size:(WYVUInteger)m
{
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[i];
        WYVUInteger d = " ++ size "(x >> shift & 255) ^ flip" ++ ";
        WYVUInteger at = counts[d];
        to[at] = x;
        counts[d] = at + 1;
    }
}
// by where each lies between the least and the greatest, into 256 boxes in order
+ (void)TYPEBoxes:(TYPE *)xs count:(WYVUInteger)n
{
    TYPE low = xs[0];
    TYPE high = xs[0];
    for (WYVUInteger i = 0; i < n; i++) { TYPE x = xs[i]; low = x < low ? x : low; high = x > high ? x : high; }
    TYPE shift = " ++ toString (8 * bytes - 8) ++ ";
    while (shift > 0 && (high >> (shift - 1)) - (low >> (shift - 1)) < 256) {
        shift -= 1;
        if (shift >= 8 && (high >> (shift - 7)) - (low >> (shift - 7)) < 256) { shift -= 7; }
    }
    if (shift != 0 && n >= " ++ toString many ++ ") { [WYVOrder TYPEDigits:xs count:n]; return; }
    [WYVOrder TYPEFill:xs count:n by:shift low:low >> shift high:high >> shift];
}
+ (void)TYPEFill:(TYPE *)xs count:(WYVUInteger)n by:(TYPE)shift low:(TYPE)least high:(TYPE)greatest
{
    TYPE other[n];
    WYVUInteger counts[256];
    for (WYVUInteger i = 0; i < n; i++) { TYPE x = xs[i]; counts[" ++ size "(x >> shift) - least" ++ "] += 1; }
    WYVUInteger used = " ++ size "greatest - least" ++ " + 1;
    if (shift == 0) {
        // a box is one number, and how many there are is enough
        WYVUInteger at = 0;
        TYPE value = least;
        for (WYVUInteger i = 0; i < used; i += 1) {
            WYVUInteger c = counts[i];
            if (c > 0) { [WYVOrder TYPESet:xs + at count:c to:value]; at += c; }
            if (i + 1 < used) { value += 1; }
        }
        return;
    }
    WYVUInteger sum = 0;
    WYVUInteger most = 0;
    for (WYVUInteger i = 0; i < used; i += 1) { WYVUInteger c = counts[i]; counts[i] = sum; sum += c; most = c > most ? c : most; }
    if (most > 24) { [WYVOrder TYPERest:xs count:n]; return; }
    [WYVOrder TYPESpread:xs to:other count:n by:shift low:least counts:counts size:256];
    [WYVOrder TYPEMove:other to:xs count:n];
    // each is in its box, so what is out of order is close by
    [WYVOrder TYPENear:xs count:n];
}
+ (void)TYPERest:(TYPE *)xs count:(WYVUInteger)n
{
    if (n >= " ++ toString (many / 2) ++ ") { [WYVOrder TYPEDigits:xs count:n]; } else { [WYVOrder TYPE:xs count:n by:" ++ upwards ++ "]; }
}
+ (void)TYPESpread:(const TYPE *)from to:(TYPE *)to count:(WYVUInteger)n by:(TYPE)shift low:(TYPE)low counts:(WYVUInteger *)counts size:(WYVUInteger)m
{
    for (WYVUInteger i = 0; i < n; i++) {
        TYPE x = from[i];
        WYVUInteger d = " ++ size "(x >> shift) - low" ++ ";
        WYVUInteger at = counts[d];
        to[at] = x;
        counts[d] = at + 1;
    }
}
+ (void)TYPENear:(TYPE *)xs count:(WYVUInteger)n
{
    for (WYVUInteger i = 1; i < n; i += 1) {
        TYPE x = xs[i];
        WYVUInteger j = i;
        while (j > 0) {
            TYPE y = xs[j - 1];
            if (y <= x) { break; }
            xs[j] = y;
            j -= 1;
        }
        xs[j] = x;
    }
}
+ (void)TYPESet:(TYPE *)xs count:(WYVUInteger)n to:(TYPE)value { for (WYVUInteger i = 0; i < n; i++) { xs[i] = value; } }
")

/-- Bytes: how many there are of each. -/
def bytes : String × String := ("
@bounds(xs: n)
+ (void)TYPECounted:(TYPE *)xs count:(WYVUInteger)n;
@bounds(xs: n)
+ (void)TYPESet:(TYPE *)xs count:(WYVUInteger)n to:(TYPE)value;
", "
+ (void)TYPECounted:(TYPE *)xs count:(WYVUInteger)n
{
    WYVUInteger counts[256];
    for (WYVUInteger i = 0; i < n; i++) { counts[(WYVUInteger)xs[i]] += 1; }
    WYVUInteger at = 0;
    for (WYVUInteger i = 0; i < 256; i++) {
        WYVUInteger c = counts[i];
        if (c > 0) { [WYVOrder TYPESet:xs + at count:c to:(TYPE)i]; at += c; }
    }
}
+ (void)TYPESet:(TYPE *)xs count:(WYVUInteger)n to:(TYPE)value { for (WYVUInteger i = 0; i < n; i++) { xs[i] = value; } }
")

/-- What `[xs sort]` needs for an array of these. -/
def sortFor (type : String) : String :=
  let quick := s!"[WYVOrder TYPE:xs count:n by:{upwards}];"
  let with_ (most : Nat) (rest : String) (more : List (String × String)) := assembled "WYVSort" type 32 ([shared, dividing, lines most, entry most rest] ++ more)
  match type with
  | "int" => with_ 160 "[WYVOrder TYPEBoxes:xs count:n];" [digits 4 300 true]
  | "WYVInt64" => with_ 160 "[WYVOrder TYPEBoxes:xs count:n];" [digits 8 900 true]
  | "WYVUInt64" => with_ 160 "[WYVOrder TYPEBoxes:xs count:n];" [digits 8 900 false]
  | "WYVByte" => with_ 320 "[WYVOrder TYPECounted:xs count:n];" [bytes]
  | "float" => with_ 64 quick []
  | _ => with_ 128 quick []

end Wyve.Sorting
