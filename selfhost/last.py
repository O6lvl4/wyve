"""Holds the last check of functions, `Proved.wyv`, against `verify.rt`. `dump proved` writes down each program as it is when it is checked, and 60 of its
functions with one thing changed: a name for another one, a type, or something left out. For each both have to say the same three times: is every array used as what
it holds, do the fields of structs go to a call together, and is every access and every call allowed.

And it holds what is done after the check, `Unused.wyv`, `Alone.wyv`, `Threads.wyv` and `Wide.wyv`, against their counterparts: `dump after` writes down each
program, and three more with a few functions changed like that, and what each of these steps makes of it. Of the program itself also what `Facts.wyv`, the first step
of the optimizer, makes of each function, and `Rounds.wyv`, all of it but the sweeps, with
`Halves.wyv` and `Freed.wyv`.

    wyvec exe selfhost/last.wyv -o last        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/last.py last dump
"""
import random, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAST, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
EACH = 50

def parallel(seed):
    """A program with one parallel loop, whose rounds read and write at places that may be their own or not"""
    r = random.Random(seed); often = lambda x, *more: x if r.random() < .75 else r.choice(more); names, lines = [], []
    def place(j):
        k = r.choice(["2", "3", "4", "8"]); c = r.choice(["0", "1", "2", "3", "7"]); one = r.choice(["i", "i", f"(UInteger)(UInt32)i", *names]); q = r.random()
        if j and q < .6: return r.choice([f"{one} * w + {j}", f"{one} * w + {j}", f"{j} + w * {one}", f"{one} * {k} + {j}", f"{one} * h + {j}", f"{one} * w + {j} + {c}", f"{j} * w + {one}"])
        return often(r.choice([one, one, f"{one} + {c}", f"{one} * {k}", f"{one} * {k} + {c}", f"{c} + {k} * {one}", f"({one} + {c}) * {k}", f"{k} * {one} + {k} - {c}", f"({one} * {k} + 1) * 2"]),
                     f"{one} - {c}", c, "w", f"{one} * w", f"{one} * {one}", f"{one} * {k} + {one}", f"w - {one}", f"(UInteger)xs[{one}]", f"{one} % 4", f"{one} * 0", f"(UInteger)(int){one}", f"{one} * 1000003")
    def put(j=None):
        a = often(r.choice(["out", "out", "more"]), "xs"); return f"{a}[{place(j)}] {often('=', '+=')} {often(f'xs[{place(j)}]', '1', f'out[{place(j)}]', f'more[{place(j)}]', '[Calm twice:3]', '[Calm slow:4]')};"
    def some(deep):
        q = r.random()
        if q < .45 or deep == 0: return put()
        if q < .6: names.append(f"k{len(names)}"); return f"UInteger {names[-1]} = {place(None)};"
        if q < .7 and names: x = r.choice(names); return f"{often(f'if (xs[i] > 2) {{ {x} = {place(None)}; }}', f'if (xs[i] > 2) {{ {x} = {place(None)}; }} else {{ {x} = {place(None)}; }}', f'{x} += 1;')}"
        if q < .9: return f"for (UInteger j = {often('0', '1')}; j < {r.choice(['w', 'w', '3', '4', 'h', 'w + 1', 'i'])}; j++) {{ {put('j')} {put('j') if r.random() < .4 else ''} }}"
        return often(put(), "@autoreleasepool { " + put() + " }", 'Log(@"%zu", i);', "String *s = [NSString stringWithFormat:@\"%zu\", i]; out[i] = (int)s.length;", "[Calm fill:out count:n];", "int one[2]; one[0] = 1; out[i] = one[0];",
                     "MutableArray<int> *made = [MutableArray array]; [made addObject:1]; out[i] = made[0];", "return;", "[Parallel forCount:2 body:^(UInteger z) { }];")
    body = " ".join(some(2) for _ in range(r.randint(1, 3)))
    loop = f"[Parallel forCount:n body:^(UInteger i) {{ {body} }}];" if r.random() < .85 else f"out[0] = (int)[Parallel sumInt64Count:n body:^Int64(UInteger i) {{ {body} return (Int64)xs[{place(None)}]; }}];"
    return f"""@interface Calm
+ (int)twice:(int)a;
+ (int)slow:(int)a;
@bounds(a: n)
+ (void)fill:(int *)a count:(UInteger)n;
@end
@implementation Calm
+ (int)twice:(int)a {{ return a * 2; }}
+ (int)slow:(int)a {{ int s = 0; for (int i = 0; i < a; i++) {{ s += [Calm twice:i]; }} return s; }}
+ (void)fill:(int *)a count:(UInteger)n {{ for (UInteger i = 0; i < n; i++) {{ a[i] = 1; }} }}
@end
@interface T
@bounds(xs: n, out: n, more: n)
+ (void)go:(int *)xs out:(int *)out more:(int *)more w:(UInteger)w h:(UInteger)h count:(UInteger)n;
@end
@implementation T
+ (void)go:(int *)xs out:(int *)out more:(int *)more w:(UInteger)w h:(UInteger)h count:(UInteger)n {{ {loop} }}
@end
int main(void) {{ return 0; }}
"""

def loops(seed):
    """A program with loops as the optimizer looks for them: counters that follow each other, sums of small numbers, `i * i`, numbers in a text, bits that are counted, answers, searches in the middle, places in rows, grids, sums of rows, and the largest number, each of them now and then not quite"""
    r = random.Random(seed); often = lambda x, *more: x if r.random() < .8 else r.choice(more); counters = ["i", "k", "m", "n", "w"]
    def at(): x = r.choice(counters); return often(x, f"{x} + 1", f"{x} - 1", f"{x} * 2", f"(UInteger)xs[{x}]")
    def line(deep, i):
        q = r.random(); k = r.choice(["k", "m"])
        if q < .2: return f"xs[{at()}] = {often(f'xs[{at()}]', f'ys[{at()}] + 1', 'xs[k] + ys[m]')};"
        if q < .4: return f"if (xs[{at()}] {r.choice(['>', '==', '<'])} {r.choice(['0', f'ys[{at()}]'])}) {{ {k} {often('+=', '-=')} {often('1', '2', 'w')}; {line(deep, i) if r.random() < .3 else ''} }}" + (f" else {{ {line(deep, i)} }}" if r.random() < .3 else "")
        if q < .5: return f"{k} {often('+= 1', '-= 1', '+= 4294967296', '= 0', '= i', '= n', '= k', '= m')};"
        if q < .58: return f"s += {often('(Int64)', '(Int64)ys[k] * (Int64)')}xs[{at()}];"
        if q < .63: return f"UInteger v{r.randrange(9999999)} = {often(i, 'k', '0', 'm + 1')};"
        if q < .67: return f"xs[{i}] = [T one:xs[{at()}]];"
        if deep == 0: return f"xs[{i}] += 1;"
        return loop(deep - 1)
    def reads():
        # a list of numbers in a text, one byte after the other
        i = f"i{r.randrange(9999999)}"; v = r.choice(["t", "t", "t", "q"]); c = r.choice([f"xs[{i}]", f"bs[{i}]", "c"]); ten = often("10", "8", "100", "-3"); of = "Int64" if v == "t" else "int"
        digit = often(f"{v} = {v} * {ten} + {f'({of})' if of == 'Int64' else ''}{c} - 48;", f"{v} = {v} * {ten} + ({of})({c} - 48);", f"{v} = ({v} + {c}) * 2 + {v};", f"{v} = {v} * {ten} + {v} - 1;", f"{v} = {v} + 1;")
        ends = often(f"s += {v}; {v} = 0;", f"s += {v}; {v} = 0; k += 1;", f"{v} = 0;", f"s -= {v}; {v} = 5;", f"s = s + {v} * 2; {v} = 0;", f"s = s + {v} * 2 - 1; s = s + {v}; {v} = 0;")
        body = often(f"if ({c} == 44) {{ {ends} }} else {{ {digit} }}", f"{digit}", f"if ({c} >= 48 && {c} <= 57) {{ {digit} }} else if ({c} == 45) {{ q = 1; }} else {{ {ends} }}", f"if ({c} == 44) {{ {ends} {digit} }}")
        name = f"int c = {r.choice(['xs', 'bs'])}[{i}]; " if c == "c" else ""; more = r.choice(["", "", "", "xs[0] = 1; ", "q = q * 3 + 1 - q; "])
        return f"{often(f'{v} = 0;', '', f'{v} = 7;')} for (UInteger {i} = {often('0', 'k')}; {i} {often('<', '<', '<=')} {often('n', 'w')}; {i} += {often('1', '1', '2')}) {{ {name}{body} {more}}}"
    def bits():
        x, sum = r.choice([("u", "k"), ("u", "s"), ("u", "q"), ("y", "q"), ("y", "s"), ("y", "k"), ("u", "u")]); up = f"{sum} += {often('1', '2')};"; odd = r.choice([f"{x} & 1", f"1 & {x}", f"{x} % 2"]); cast = "" if sum == x else {"k": "(UInteger)", "s": "(Int64)", "q": "(int)", "u": ""}[sum]
        less = often(f"{x} = {x} & ({x} - 1);", f"{x} = ({x} - 1) & {x};", f"{x} &= {x} - 2;"); half = often(f"{x} = {x} >> 1;", f"{x} = {x} / 2;", f"{x} = {x} >> 2;")
        body = r.choice([f"{less} {up}", f"{up} {less}", f"{sum} += {cast}({odd}); {half}", f"if (({odd}) == 1) {{ {up} }} {half}", f"if (({odd}) != 0) {{ {up} }} {half}", f"if (({odd}) != 0) {{ {up} }} else {{ t = 1; }} {half}", f"{half} {up}"])
        return f"{x} = ({'UInteger' if x == 'u' else 'UInt32'})xs[k]; while ({x} {often('!= 0', '> 0', '!= 1')}) {{ {body} }}"
    def answers():
        i = f"i{r.randrange(9999999)}"; call = f"[T is:xs[{i}]]"; to = often("q += 1;", "k += 3;", "s += 2;", "m += 1; k += 1;", "q -= 1;", "xs[0] += 1;"); els = f" else {{ {r.choice(['q = 0;', 'k += 1;'])} }}" if r.random() < .15 else ""
        ask = often(f"if ({call}) {{ {to} }}{els}", f"BOOL b = {call}; if (b) {{ {to} }}{els}", f"if (!{call}) {{ {to} }}", f"if ([T one:xs[{i}]] {r.choice(['==', '>'])} 3) {{ {to} }}", f"BOOL b = {call}; q = 2; if (b) {{ {to} }}", f"int a = [T one:xs[{i}]]; if (a > 2) {{ {to} }}")
        return f"for (UInteger {i} = 0; {i} < n; {i}++) {{ {ask} }}"
    def halves():
        # a search in the middle, of `UInteger`s or `int`s
        n = r.randrange(9999999); lo, hi, mid = f"lo{n}", f"hi{n}", f"mid{n}"; word = r.random() < .65; t, one = ("UInteger", "n") if word else ("int", "(int)n"); at = lambda x: x if word else f"(UInteger){x}"
        half = often(f"{lo} + ({hi} - {lo}) / 2", f"({lo} + {hi}) / 2", f"{lo} + (({hi} - {lo}) >> 1)", f"({hi} + {lo}) >> 1", f"{hi} - ({hi} - {lo}) / 2", f"{lo} + ({hi} - {lo}) / 3"); a = r.choice(["xs", "ys", "ls"])
        low = f"{lo} = {often(f'{mid} + 1', mid, f'{mid} + 2', f'{lo} + 1')};"; high = f"{hi} = {often(mid, f'{mid} - 1', f'{hi} - 1')};"; more = r.choice(["", "", "", "k += 1; ", f"s += (Int64)ys[{at(mid)}]; ", f"xs[0] = 1; ", f"q = xs[{at(mid + ' - 1')}]; "])
        key = "(Int64)w" if a == "ls" else "q"; body = r.choice([f"if ({a}[{at(mid)}] < {key}) {{ {low} }} else {{ {high} }}", f"if ({a}[{at(mid)}] == {key}) {{ {often('return s;', f'k = {at(mid)};', 'break;')} }} if ({a}[{at(mid)}] < {key}) {{ {low} }} else {{ {high} }}",
                                                               f"BOOL b = xs[{at(mid)}] < ys[{at(mid)}]; if (b) {{ {low} }} else {{ {high} }}", f"if (k > w) {{ {low} }} else {{ {high} }}"])
        return f"{t} {lo} = {often('0', '1')}; {t} {hi} = {often(one, f'{one} - 1')}; while ({lo} {often('<', '<=')} {hi}) {{ {t} {mid} = {half}; {more}{body} }} m = {at(lo)};"
    def nests():
        # places that are sums of products of the counters
        n = r.randrange(9999999); y, x, z = f"y{n}", f"x{n}", f"z{n}"; ends = [often("w", "n", "m", "8", "w - 1", "w * 2") for _ in range(3)]; ends[1] = often(ends[1], f"p{n}", f"p{n}")
        def place(): return often(f"{y} * w + {x}", f"{x} * w + {y}", f"{y} * w + {x} + 1", f"({y} + 1) * w + {x}", f"{y} * w + {x} - 1", f"{y} * k + {x}", f"{y} * {x}", f"({y} - 1) * w + ({x} - 1)", x, f"{y} * 8 + {x} * 2", f"p{n} + {x}", f"{y} * w + {y}", "m")
        def one(): return often(f"xs[{place()}] = ys[{place()}];", f"s += (Int64)ys[{place()}] * (Int64)xs[{place()}];", f"xs[{place()}] += ys[{place()}] * 2;", f"xs[{place()}] = (int)({y} * w + {x});", f"if (ys[{place()}] > 0) {{ xs[{place()}] = 1; }}", f"k += {x};", "m += 1;", "m = w;", f"{x} += 1;", f"p{n} += 1;", f"q = ys[{place()}]; xs[{place()}] = q + (int){x};")
        deep = f"for (UInteger {z} = {often('0', x)}; {z} < {ends[2]}; {z}++) {{ xs[{often(f'{y} * w + {z}', f'{z} * w + {x}', f'{y} * w + {x}')}] += ys[{often(f'{z} * w + {x}', f'{y} * w + {z}')}]; }}" if r.random() < .3 else ""
        inner = f"for (UInteger {x} = {often('0', '1', 'k', y)}; {x} {often('<', '+ 1 <', '<=')} {ends[1]}; {x} += {often('1', '1', '2')}) {{ {one()} {one() if r.random() < .4 else ''} {deep} {line(0, x) if r.random() < .1 else ''} }}"
        return f"for (UInteger {y} = {often('0', '1', 'k')}; {y} {often('<', '+ 1 <', '<=')} {ends[0]}; {y}++) {{ UInteger p{n} = {y} * w; {inner} }}"
    def grids():
        # numbers that are read several times, as those of a grid and of a product of matrices
        n = r.randrange(9999999); y, x, z, t = f"y{n}", f"x{n}", f"z{n}", f"t{n}"; long = r.random() < .3; a = "ls" if long else "ys"; to = "Int64" if long else "int"
        def at(): return often(f"{a}[{often(y, f'({y} + 1)', f'({y} + 2)')} * w + {x}{often('', ' + 1', ' + 2')}]", f"{a}[{y} * w + {z}]", f"{a}[{x} * w + {y}]")
        def e(deep):
            q = r.random()
            if q < .35 or deep == 0: return r.choice([at(), at(), at(), "3", "-7", t, "1000"])
            if q < .8: return f"({e(deep - 1)} {r.choice(['+', '-', '*', '+'])} {e(deep - 1)})"
            return r.choice([f"({e(deep - 1)} / {r.choice(['2', '9', '-3'])})", f"MAX({e(deep - 1)}, {e(deep - 1)})", f"MIN({e(deep - 1)}, {at()})", f"abs({at()})" if not long else at(), f"({e(deep - 1)} % 10)", f"({to})bs[{x}]"])
        store = "" if long else often(f"xs[{y} * w + {x}] = {t};", f"xs[{x}] = {t};", f"xs[{y} * w + {x}] += {t};", "s += (Int64)" + t + ";"); long_sum = f"s += {'' if long else '(Int64)'}{t};"
        ask = f"if ({t} {r.choice(['>', '<', '=='])} {e(1)}) {{ {t} = {e(1)}; }}{r.choice(['', f' else {{ {t} += 1; }}'])}" if r.random() < .35 else ""
        if r.random() < .15:
            body = f"Int64 {t} = 0; for (UInteger {z} = 0; {z} < w; {z}++) {{ {t} += {often(f'(Int64)ys[{y} * w + {z}] * (Int64)ys[{z} * w + {x}]', f'(Int64)(ys[{y} * w + {z}] + ys[{z} * w + {x}])', f'(Int64)ys[{y} * w + {z}]')}; }} if ({t} > 100) {{ q = {r.choice(['1', '2'])}; }}"
        elif r.random() < .4:
            body = f"{to} {t} = {often('0', '5', at().replace(z, x))}; for (UInteger {z} = 0; {z} < {often('w', '8', 'm')}; {z}++) {{ {t} {often('+=', '-=')} {often(f'{a}[{y} * w + {z}] * {a}[{z} * w + {x}]', e(1), f'{a}[{y} * w + {z}]')}; {ask if r.random() < .3 else ''} }} {store or long_sum}"
        else: body = f"{to} {t} = {e(0).replace(t, '1').replace(z, x)}; {t} = {e(3).replace(z, x)}; {ask.replace(z, x)} {store or long_sum}"
        return f"for (UInteger {y} = 0; {y} < {often('m', 'w', '9')}; {y}++) {{ for (UInteger {x} = 0; {x} < {often('w', '16', 'm')}; {x}++) {{ {body} }} }}"
    def sums():
        # short rows that are added up, and rows that are nothing but one long one
        n = r.randrange(9999999); y, x, t = f"y{n}", f"x{n}", f"t{n}"; wide = often("w", "4", "k"); high = often("m", "9", "n")
        def at(): return often(f"{y} * {wide} + {x}", x, f"{y} + {x}", f"{x} * {wide} + {y}")
        def e(deep):
            q = r.random()
            if q < .5 or deep == 0: return r.choice([f"ys[{at()}]", f"ys[{at()}]", f"(int)bs[{at()}]", "3", "-7", "70000"])
            return r.choice([f"({e(deep - 1)} {r.choice('+-*')} {e(deep - 1)})", f"abs({e(deep - 1)})", f"MAX({e(deep - 1)}, {e(0)})", f"MIN({e(0)}, {e(deep - 1)})", f"({e(deep - 1)} / 2)"])
        if r.random() < .4:
            one = often(f"xs[{at()}] = {e(2)};", f"s += (Int64)ys[{at()}];", f"if (ys[{at()}] > {r.choice(['0', '9'])}) {{ {often('k += 1;', f'xs[{at()}] = 0;')} }}", f"xs[{at()}] += {e(1)};")
            return f"for (UInteger {y} = {often('0', 'k')}; {y} < {high}; {y}++) {{ for (UInteger {x} = {often('0', '1')}; {x} < {wide}; {x}++) {{ {one} {line(0, x) if r.random() < .1 else ''} }} }}"
        two = f"int o{t} = {often('0', '5', '999999999')};" if r.random() < .3 else ""; more = often(f"o{t} += {e(1)};", f"o{t} += {t};", f"o{t} += {e(0)}; k += 1;") if two else ""
        put = often(f"xs[{often(y, '0', 'k')}] = {often(t, f'{t} / 3', f'{t} / -1', f'{t} + 1', f'{t} % 7')};", f"s += (Int64){t};", f"xs[{y}] = {t}; xs[{y} + 1] = {f'o{t}' if two else t};")
        return f"for (UInteger {y} = {often('0', '1', 'k')}; {y} < {high}; {y}++) {{ int {t} = {often('0', '1', '-9', 'xs[0]', '999999999')}; {two} for (UInteger {x} = {often('0', '1')}; {x} < {wide}; {x}++) {{ {t} {often('+=', '-=')} {e(2)}; {more} }} {put} }}"
    def largest():
        # where the largest number is, or the least
        n = r.randrange(9999999); i, b, p = f"i{n}", f"b{n}", f"p{n}"; a = r.choice(["xs", "ys", "ls"]); of = "Int64" if a == "ls" else "int"; op = r.choice("><")
        here = often(f"{a}[{i}]", f"{a}[{i} + 1]", "xs[k]"); to = r.choice(["UInteger", "UInteger", "int"]); at = f"(int){i}" if to == "int" else i; name = r.random() < .3; e = often(f"v{n}", here) if name else here
        first = f"{of} v{n} = {often(here, f'{a}[k]')};" if name else ""; there = f"{a}[{p}]" if to != "int" else f"{a}[(UInteger){p}]"; rest = r.random() < .5
        ask = f"{e} {op} {b if rest else there}" if r.random() < .6 else f"{b if rest else there} {op} {e}"
        then = f"{b} = {often(e, '0')}; {p} = {often(at, '0')};" if rest else f"{p} = {often(at, '1')};"
        return f"{f'{of} {b} = {a}[0];' if rest else ''} {to} {p} = 0; for (UInteger {i} = {often('0', '1', 'k')}; {i} < {often('n', 'm')}; {i}++) {{ {first} if ({ask}) {{ {then} {'k += 1;' if r.random() < .08 else ''} }} }} s += (Int64){p}{f' + (Int64){b}' if rest else ''};"
    def loop(deep):
        if r.random() < .12: return grids()
        if r.random() < .25: return r.choice([sums, sums, largest])()
        if r.random() < .5: return r.choice([reads, reads, bits, answers, halves, halves, nests, nests, nests])()
        q = r.random(); i = f"i{r.randrange(9999999)}"; end = often("n", "w", "m", "10")
        if q < .3:
            byte = r.random() < .2; one = often(f"(Int64)xs[{i}]", f"(Int64)ys[{i}]", f"(Int64)(xs[{i}] + 1)", f"(Int64)bs[{i}]", f"ls[{i}]"); step = often(f"{i}++", f"{i} += 2")
            if r.random() < .4: return f"for ({'Byte' if byte else 'int'} x{i} in {'bs' if byte else r.choice(['xs', 'ys'])}) {{ {often('s', 't')} {often('+=', '-=')} (Int64)x{i}; {line(0, 'k') if r.random() < .15 else ''} }}"
            return f"for (UInteger {i} = {often('0', 'k', '1')}; {i} < {end}; {step}) {{ s += {one}; {line(0, i) if r.random() < .15 else ''} }}"
        if q < .5:
            end = r.choice([end, "m", "k"]); shift = lambda p: r.choice([f"{end} += 1;", "k = 7;", "m -= 1;"]) if end in "mk" and r.random() < p else ""
            j = "j" + i; twice = often(f"{i} * {i}", f"{i} * 2", f"{i} * k"); extra = lambda p: line(0, i) if r.random() < p else ""
            inner = f"while ({j} {often('<', '<=')} {often(end, 'w')}) {{ {often(f'xs[{j}] = 1;', extra(1))} {j} += {often(i, '1')}; {extra(.1)} }}"
            named = f"UInteger h{i} = {twice}; UInteger {j} = {often(f'h{i}', '0')};" if r.random() < .3 else f"UInteger {j} = {twice};"
            return f"for (UInteger {i} = 2; {i} < {end}; {i}++) {{ {extra(.1)} {shift(.15)} if (xs[{i}] == 0) {{ {extra(.2)} {shift(.15)} {named} {extra(.1)} {shift(.15)} {inner} {extra(.1)} }} {f'else {{ {extra(1)} }}' if r.random() < .2 else ''} {extra(.2)} }}"
        if q < .6:
            many = [f"a{x}{i}" for x in range(r.randint(3, 6))]; starts = " ".join(f"UInteger {x} = {often('0', '0', 'k')};" for x in many)
            return f"{starts} for (UInteger {i} = 0; {i} < {end}; {i}++) {{ {' '.join(often(f'if (xs[{i}] > {x}) {{ xs[{a}] = ys[{i}]; {a}++; }}', f'xs[{a}] = 1; {a}++;', f'{a}++;') for x, a in enumerate(many))} }}"
        start = " ".join(f"{x} = {often('0', '1', 'm', 'k')};" for x in ("k", "m") if r.random() < .4)
        return f"{start} for (UInteger {i} = {often('0', 'k', '1')}; {i} {often('<', '<=', '!=')} {end}; {i} += {often('1', '2')}) {{ {' '.join(line(deep, i) for _ in range(r.randint(1, 4)))} }}"
    body = " ".join(loop(2) for _ in range(r.randint(1, 3)))
    return f"""@interface T
+ (int)one:(int)a;
+ (BOOL)is:(int)a;
@bounds(ls: n)
+ (Int64)go:(MutableArray<int> *)xs and:(Array<int> *)ys bytes:(Array<Byte> *)bs longs:(const Int64 *)ls w:(UInteger)w count:(UInteger)n;
@end
@implementation T
+ (int)one:(int)a {{ return a + 1; }}
+ (BOOL)is:(int)a {{ return a > 3; }}
+ (Int64)go:(MutableArray<int> *)xs and:(Array<int> *)ys bytes:(Array<Byte> *)bs longs:(const Int64 *)ls w:(UInteger)w count:(UInteger)n
{{
    Int64 s = 0; Int64 t = 0; UInteger k = 0; UInteger m = 0; UInteger i = 0; int q = 0; UInteger u = 0; UInt32 y = 0;
    {body}
    return s + t + (Int64)(k + m + i + u) + (Int64)q + (Int64)y;
}}
@end
int main(void) {{ return 0; }}
"""

def steps(n, files, d):
    """What is different after the check, and how many programs there are, with those where threads are refused"""
    folder = Path(d) / f"after{n}"; folder.mkdir(); programs = refused = 0
    subprocess.run([DUMP, "after", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.after.before", folder / f"{i}.after.after"
        if not before.exists(): continue
        got = subprocess.run([LAST, str(before)], capture_output=True, timeout=600); mine, there = got.stdout.rstrip(b"\n").split(b"\n"), after.read_bytes().rstrip(b"\n").split(b"\n")
        if mine != there:
            at = next((k for k in range(min(len(mine), len(there))) if mine[k] != there[k]), min(len(mine), len(there)))
            part = next((l.decode() for l in reversed(there[:at + 1]) if l.startswith(b"== ")), ""); shown = lambda x: b" / ".join(x[max(0, at - 5):at + 4]).decode()[:500]
            return f"{part}, line {at + 1} for {f}\n  Wyve:   {shown(mine)}\n  Rattle: {shown(there)}\n{got.stderr.decode()[-300:]}", (0, 0)
        programs += there.count(b"== threads"); refused += sum(l.startswith(b"wrong ") for l in there)
        before.unlink(); after.unlink()
    return None, (programs, refused)

def held(n, files, d):
    """What is different, and how many programs, functions, and answers that are a no there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); total = [0] * 5
    subprocess.run([DUMP, "proved", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.proved.before", folder / f"{i}.proved.after"
        if not before.exists(): continue
        got = subprocess.run([LAST, str(before)], capture_output=True, timeout=600); mine, there = got.stdout.decode().splitlines(), after.read_text().splitlines()
        if mine != there:
            at = next((k for k in range(min(len(mine), len(there))) if mine[k] != there[k]), min(len(mine), len(there)))
            return f"answer {at + 1} for {f}\n  Wyve:   {mine[at:at + 1]}\n  Rattle: {there[at:at + 1]}\n{got.stderr.decode()[-300:]}", total
        said = [l.split()[-3:] for l in there]
        total = [a + b for a, b in zip(total, [1, len(there), *(sum(s[k] == "0" for s in said) for k in range(3))])]
        before.unlink(); after.unlink()
    return None, total

with tempfile.TemporaryDirectory() as d:
    files = sorted(p for x in ("tests", "examples", "bench") for p in (ROOT / x).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    for i, t in enumerate(small):
        f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    total, parts = [0] * 5, len(files) // EACH + 1
    with ThreadPoolExecutor(4) as pool:
        for other, seen in pool.map(lambda n: held(n, files[n::parts], d), range(parts)):
            if other: sys.exit(other)
            total = [a + b for a, b in zip(total, seen)]
        print(f"{total[0]} programs with {total[1]} functions, the same. A no: {total[2]} for what arrays hold, {total[3]} for fields together, {total[4]} for accesses and calls")
        # those with threads or objects, one in six of the others, and loops at random
        some = [f for i, f in enumerate(files) if i % 6 == 0 or "Parallel" in f.read_text() or ": Object" in f.read_text() and i % 2 == 0]
        for i in range(1500):
            f = Path(d) / f"parallel{i}.wyv"; f.write_text(parallel(i)); some.append(f)
        for i in range(1000):
            f = Path(d) / f"loops{i}.wyv"; f.write_text(loops(i)); some.append(f)
        programs = refused = 0; parts = len(some) // EACH + 1
        for other, seen in pool.map(lambda n: steps(n, some[n::parts], d), range(parts)):
            if other: sys.exit(other)
            programs += seen[0]; refused += seen[1]
    print(f"{programs} programs after the steps that come after the check, the same; {refused} with a loop that threads may not share")
