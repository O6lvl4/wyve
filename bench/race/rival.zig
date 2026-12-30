// The programs in Zig, as one writes them there: slices, and the standard library where it has the thing.
const std = @import("std");
const Ball = extern struct { x: f32, speed: f32, hits: i32 };

export fn z_scale(a: f32, x: [*]const f32, y: [*]f32, n: usize) void {
    for (y[0..n], x[0..n]) |*o, v| o.* = a * v + o.*;
}
export fn z_move(b: [*]Ball, n: usize, dt: f32) void {
    for (b[0..n]) |*o| o.x += o.speed * dt;
}
export fn z_total(x: [*]const i32, n: usize) i64 {
    var sum: i64 = 0;
    for (x[0..n]) |v| sum += v;
    return sum;
}
fn quick(xs: []i32) void {
    if (xs.len < 2) return;
    const last = xs.len - 1;
    const mid = last / 2;
    const pivot = xs[mid];
    xs[mid] = xs[last];
    var at: usize = 0;
    for (0..last) |i| {
        const v = xs[i];
        if (v < pivot) {
            xs[i] = xs[at];
            xs[at] = v;
            at += 1;
        }
    }
    xs[last] = xs[at];
    xs[at] = pivot;
    quick(xs[0..at]);
    quick(xs[at + 1 ..]);
}
export fn z_sort(x: [*]i32, n: usize) void {
    quick(x[0..n]);
}
export fn z_primes(n: usize) u64 {
    const composite = std.heap.c_allocator.alloc(bool, n) catch return 0;
    defer std.heap.c_allocator.free(composite);
    @memset(composite, false);
    var count: u64 = 0;
    for (2..n) |i| {
        if (composite[i]) continue;
        count += 1;
        var j = i * i;
        while (j < n) : (j += i) composite[j] = true;
    }
    return count;
}
export fn z_sum(s: [*]const u8, n: usize) i64 {
    var sum: i64 = 0;
    var value: i64 = 0;
    for (s[0..n]) |c| {
        if (c == ',') {
            sum += value;
            value = 0;
        } else value = value * 10 + c - '0';
    }
    return sum + value;
}
export fn z_largest(s: [*]const u8, n: usize) i32 {
    var most: i32 = 0;
    var value: i32 = 0;
    for (s[0..n]) |c| {
        if (c == ',') {
            most = @max(most, value);
            value = 0;
        } else value = value * 10 + c - '0';
    }
    return @max(most, value);
}
export fn z_find(part: [*]const u8, m: usize, text: [*]const u8, n: usize) u64 {
    return std.mem.find(u8, text[0..n], part[0..m]) orelse n;
}
export fn z_hash(s: [*]const u8, n: usize) u64 {
    var h: u64 = 2166136261;
    for (s[0..n]) |c| h = ((h ^ c) *% 16777619) & 0xffffffff;
    return h;
}
export fn z_fib(n: i32) i64 {
    return fib(n);
}
fn fib(n: i32) i64 {
    return if (n < 2) n else fib(n - 1) + fib(n - 2);
}
export fn z_collatz(n: u64) u64 {
    var best: u64 = 0;
    for (1..n) |i| {
        var steps: u64 = 0;
        var x: u64 = i;
        while (x != 1) : (steps += 1) x = if (x % 2 == 0) x / 2 else 3 * x + 1;
        best = @max(best, steps);
    }
    return best;
}
export fn z_multiply(a: [*]const f32, b: [*]const f32, c: [*]f32, n: usize) void {
    for (0..n) |i| {
        const out = c[i * n ..][0..n];
        for (0..n) |k| {
            const f = a[i * n + k];
            for (out, b[k * n ..][0..n]) |*o, v| o.* += f * v;
        }
    }
}
export fn z_equal(a: [*]const u8, b: [*]const u8, starts: [*]const u64, lengths: [*]const u64, n: usize) u64 {
    var same: u64 = 0;
    for (starts[0..n], lengths[0..n]) |s, l| same += @intFromBool(std.mem.eql(u8, a[s..][0..l], b[s..][0..l]));
    return same;
}
export fn z_order(a: [*]const u8, b: [*]const u8, starts: [*]const u64, lengths: [*]const u64, n: usize) i64 {
    var sum: i64 = 0;
    for (starts[0..n], lengths[0..n]) |s, l| sum += switch (std.mem.order(u8, a[s..][0..l], b[s..][0..l])) {
        .lt => -1,
        .eq => 0,
        .gt => 1,
    };
    return sum;
}

// numbers.wyv
fn One(comptime T: type, comptime f: fn (T, T) callconv(.@"inline") T) type {
    return struct {
        fn all(x: [*]const T, y: [*]const T, out: [*]T, n: usize) callconv(.c) void {
            for (out[0..n], x[0..n], y[0..n]) |*o, a, b| o.* = f(a, b);
        }
        fn chain(x: [*]const T, y: [*]const T, n: usize) callconv(.c) T {
            var last: T = 0;
            for (x[0..n], y[0..n]) |a, b| last = f(a + last * 1e-30, b);
            return last;
        }
    };
}
fn Math(comptime T: type) type {
    return struct {
        inline fn sin(a: T, _: T) T { return @sin(a); }
        inline fn cos(a: T, _: T) T { return @cos(a); }
        inline fn tan(a: T, _: T) T { return @tan(a); }
        inline fn exp(a: T, _: T) T { return @exp(a); }
        inline fn log(a: T, _: T) T { return @log(a); }
        inline fn atan(a: T, _: T) T { return std.math.atan(a); }
        inline fn tanh(a: T, _: T) T { return std.math.tanh(a); }
        inline fn pow(a: T, b: T) T { return std.math.pow(T, a, b); }
        inline fn atan2(a: T, b: T) T { return std.math.atan2(a, b); }
        inline fn asin(a: T, _: T) T { return std.math.asin(a); }
        inline fn acos(a: T, _: T) T { return std.math.acos(a); }
        inline fn sinh(a: T, _: T) T { return std.math.sinh(a); }
        inline fn cosh(a: T, _: T) T { return std.math.cosh(a); }
        inline fn log2(a: T, _: T) T { return @log2(a); }
        inline fn log10(a: T, _: T) T { return @log10(a); }
        inline fn exp2(a: T, _: T) T { return @exp2(a); }
        inline fn cbrt(a: T, _: T) T { return std.math.cbrt(a); }
        inline fn hypot(a: T, b: T) T { return std.math.hypot(a, b); }
        inline fn fmod(a: T, b: T) T { return @rem(a, b); }
    };
}
fn put(comptime T: type, comptime name: []const u8, comptime f: fn (T, T) callconv(.@"inline") T) void {
    @export(&One(T, f).all, .{ .name = "z_" ++ name });
    @export(&One(T, f).chain, .{ .name = "z_" ++ name ++ "_chain" });
}
comptime {
    for (.{ "sin", "cos", "tan", "exp", "log", "atan", "tanh", "pow", "atan2", "asin", "acos", "sinh", "cosh", "log2", "log10", "exp2", "cbrt", "hypot", "fmod" }) |n| put(f64, n, @field(Math(f64), n));
    for (.{ "sin", "exp", "pow" }) |n| put(f32, n ++ "f", @field(Math(f32), n));
}
