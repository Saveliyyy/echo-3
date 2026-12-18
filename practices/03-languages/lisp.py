"""Small Lisp with a lexical environment and a line-oriented REPL."""
import argparse
from collections import ChainMap
import json
import operator as op
from pathlib import Path
import re


class Symbol(str):
    pass


class Incomplete(SyntaxError):
    pass


TOKEN = re.compile(r'\s+|;[^\n]*|[()]|"(?:\\.|[^"\\])*"|[^\s();" ]+')


def lisp_scan(source):
    index = 0
    while index < len(source):
        match = TOKEN.match(source, index)
        if not match:
            raise Incomplete(f"Unclosed string at position {index}")
        index = match.end()
        raw = match.group()
        if raw.isspace() or raw.startswith(";"):
            continue
        yield raw


def lisp_parse(tokens):
    stack = [[Symbol("begin")]]
    for raw in tokens:
        if raw == "(":
            stack.append([])
        elif raw == ")":
            if len(stack) == 1:
                raise SyntaxError("Unexpected ')'")
            form = stack.pop()
            stack[-1].append(form)
        elif raw.startswith('"'):
            stack[-1].append(json.loads(raw))
        elif re.fullmatch(r"[+-]?\d+", raw):
            stack[-1].append(int(raw))
        elif re.fullmatch(r"[+-]?\d+\.\d+", raw):
            stack[-1].append(float(raw))
        else:
            stack[-1].append(Symbol(raw))
    if len(stack) > 1:
        raise Incomplete("Missing ')'")
    return stack[0]


def ascii_char(number):
    if not 0 <= number < 128:
        raise ValueError("ASCII code out of range")
    print(chr(number), end="")


def assign(env, name, value):
    for frame in env.maps:
        if name in frame:
            frame[name] = value
            return
    raise NameError(name)


def checked_index(a, i):
    if not isinstance(i, int) or not 0 <= i < len(a):
        raise IndexError(i)
    return i


def environment():
    return ChainMap({
        "+": op.add, "-": op.sub, "*": op.mul, "/": op.floordiv, "%": op.mod,
        "<": op.lt, ">": op.gt, "<=": op.le, "=": op.eq,
        "xor": op.xor, "band": op.and_, "shl": op.lshift, "shr": op.rshift,
        "print": print, "number": lambda n: print(n, end=""), "ascii": ascii_char,
        "array": lambda *items: list(items), "length": len,
        "at": lambda a, i: a[checked_index(a, i)],
        "put": lambda a, i, v: op.setitem(a, checked_index(a, i), v),
        "map": lambda f, a: [f(x) for x in a],
        "filter": lambda f, a: [x for x in a if f(x)],
        "entry": lambda k, v: (k, v), "section": lambda name, *pairs: (name, dict(pairs)),
        "config": lambda *sections: dict(sections),
    })


def sequence(env, forms):
    value = None
    for form in forms:
        value = lisp_eval(env, form)
    return value


def lisp_eval(env, expr):
    if isinstance(expr, Symbol):
        if expr not in env:
            raise NameError(expr)
        return env[expr]
    if not isinstance(expr, list):
        return expr
    if not expr:
        raise SyntaxError("Empty form")
    head, *args = expr
    name = str(head) if isinstance(head, Symbol) else None
    if name == "begin":
        return sequence(env, args)
    if name in ("define", "set!"):
        key, form = args
        if not isinstance(key, Symbol):
            raise SyntaxError("Expected variable name")
        value = lisp_eval(env, form)
        if name == "define":
            env[key] = value
        else:
            assign(env, key, value)
        return None
    if name == "if":
        cond, yes, no = args
        return lisp_eval(env, yes if lisp_eval(env, cond) else no)
    if name == "for":
        counter, start, stop, *body = args
        if not isinstance(counter, Symbol):
            raise SyntaxError("Expected loop variable")
        inner = env.new_child()
        for i in range(lisp_eval(env, start), lisp_eval(env, stop)):
            inner[counter] = i
            sequence(inner, body)
        return None
    if name == "lambda":
        params, *body = args
        if not isinstance(params, list) or not all(isinstance(p, Symbol) for p in params):
            raise SyntaxError("Expected parameter list")
        if len(set(params)) != len(params) or not body:
            raise SyntaxError("Duplicate parameter or empty body")

        def closure(*values):
            local = dict(zip(params, values, strict=True))
            return sequence(env.new_child(local), body)
        return closure
    func = lisp_eval(env, head)
    return func(*(lisp_eval(env, arg) for arg in args))


def run(source, env=None):
    if env is None:
        env = environment()
    return lisp_eval(env, lisp_parse(lisp_scan(source)))


def repl():
    env, source = environment(), ""
    while True:
        try:
            line = input("... " if source else "lis> ")
        except EOFError:
            return
        if line.strip() == ":q":
            return
        source += line + "\n"
        try:
            result = run(source, env)
            if result is not None:
                print(result)
        except Incomplete:
            continue
        except (NameError, TypeError, ArithmeticError, ValueError, SyntaxError, IndexError) as exc:
            print("Error:", exc)
        source = ""


def canvas(env):
    import tkinter as tk
    root = tk.Tk()
    root.title("Полярное небо · Lisp")
    screen = tk.Canvas(root, width=720, height=400, bg="#07142d", highlightthickness=0)
    screen.pack()
    env["rect"] = lambda x, y, w, h, color: screen.create_rectangle(
        x, y, x + w, y + h, fill=color, outline="")
    root.bind("<Escape>", lambda _: root.destroy())
    return root


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("file", type=Path, nargs="?")
    cli.add_argument("--tk", action="store_true")
    cli.add_argument("--smoke", action="store_true")
    args = cli.parse_args()
    if args.file is None:
        repl()
    else:
        scope = environment()
        window = canvas(scope) if args.tk else None
        result = run(args.file.read_text(encoding="utf-8"), scope)
        if result is not None:
            print(result)
        if window:
            if args.smoke:
                window.after(100, window.destroy)
            window.mainloop()
