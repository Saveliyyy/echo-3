"""A small case-insensitive 1C subset, parsed without Python eval."""
import datetime
import operator
from pathlib import Path
import re
import sys
from collections import ChainMap

LEX = re.compile(r'''//[^\n]*|\s+|"(?:""|[^"])*"|'(?:''|[^'])*'|[^\W\d]\w*|\d+|<=|>=|<>|[-+*/%<>=(),;.\[\]]''')
OPS = {"=": (1, operator.eq), "<>": (1, operator.ne), "<": (1, operator.lt),
       ">": (1, operator.gt), "<=": (1, operator.le), ">=": (1, operator.ge),
       "+": (2, operator.add), "-": (2, operator.sub), "*": (3, operator.mul),
       "/": (3, operator.truediv), "%": (3, operator.mod)}


def tokens(source):
    line = 1
    pos = 0
    while pos < len(source):
        m = LEX.match(source, pos)
        if not m:
            raise SyntaxError(f"line {line}: unexpected {source[pos]!r}")
        word = m.group()
        if not word.isspace() and not word.startswith("//"):
            yield (word.casefold() if word.isidentifier() else word, line)
        line += word.count("\n")
        pos = m.end()
    yield ("", line)


class Parser:
    def __init__(self, source):
        self.items = tokens(source)
        self.word, self.line = next(self.items)

    def take(self, expected=None):
        word = self.word
        if not word or (expected is not None and word != expected):
            raise SyntaxError(f"line {self.line}: expected {expected}, found {word!r}")
        self.word, self.line = next(self.items)
        return word

    def accept(self, word):
        if self.word != word:
            return False
        self.take()
        return True

    def name(self):
        if not self.word.isidentifier():
            raise SyntaxError(f"line {self.line}: expected identifier")
        return self.take()

    def arguments(self, item):
        self.take("(")
        result = []
        if not self.accept(")"):
            result.append(item())
            while self.accept(","):
                result.append(item())
            self.take(")")
        return result

    def expr(self, minimum=1):
        if self.accept("-"):
            node = ("neg", self.expr(4))
        elif self.accept("("):
            node = self.expr()
            self.take(")")
        elif self.word.isdecimal():
            node = ("literal", int(self.take()))
        elif self.word.startswith(('"', "'")):
            s = self.take()
            node = ("literal", s[1:-1].replace(s[0]*2, s[0]))
        elif self.accept("новый"):
            self.take("массив")
            node = ("new", self.arguments(self.expr))
        else:
            name = self.name()
            node = (("call", name, self.arguments(self.expr))
                    if self.word == "(" else ("var", name))
        while True:
            if self.accept("["):
                node = ("index", node, self.expr())
                self.take("]")
            elif self.accept("."):
                node = ("method", node, self.name(), self.arguments(self.expr))
            elif self.word in OPS and OPS[self.word][0] >= minimum:
                operation = self.take()
                node = ("binary", operation, node, self.expr(OPS[operation][0]+1))
            else:
                return node

    def block(self, *stops):
        body = []
        while self.word and self.word not in stops:
            body.append(self.statement())
        return body

    def statement(self):
        if self.word in ("процедура", "функция"):
            end = "конецпроцедуры" if self.take() == "процедура" else "конецфункции"
            name, params = self.name(), self.arguments(self.name)
            if len(set(params)) != len(params):
                raise SyntaxError("duplicate parameter")
            statement = ("def", name, params, self.block(end))
        elif self.accept("если"):
            end = "конецесли"
            branches = []
            while True:
                cond = self.expr()
                self.take("тогда")
                branches.append((cond, self.block("иначеесли", "иначе", end)))
                if not self.accept("иначеесли"):
                    break
            otherwise = self.block(end) if self.accept("иначе") else []
            statement = ("if", branches, otherwise)
        elif self.accept("для"):
            end = "конеццикла"
            counter = self.name()
            self.take("=")
            start = self.expr()
            self.take("по")
            stop = self.expr()
            self.take("цикл")
            statement = ("for", counter, start, stop, self.block(end))
        elif self.accept("пока"):
            end = "конеццикла"
            cond = self.expr()
            self.take("цикл")
            statement = ("while", cond, self.block(end))
        else:
            if self.accept("возврат"):
                statement = ("return", self.expr())
            else:
                left = self.expr(4)
                if self.accept("="):
                    if left[0] not in ("var", "index"):
                        raise SyntaxError("expected assignable variable")
                    statement = ("set", left, self.expr())
                else:
                    statement = ("do", left)
            self.take(";")
            return statement
        self.take(end)
        self.accept(";")
        return statement


class Return(Exception):
    pass


def index(a, i):
    if not isinstance(i, int) or i < 0 or i >= len(a):
        raise IndexError(i)
    return i


def array(size=0):
    if not isinstance(size, int) or size < 0:
        raise ValueError("invalid array size")
    return [None] * size


def value(node, env):
    kind, *args = node
    if kind == "literal":
        return args[0]
    if kind == "var":
        return env[args[0]]
    if kind == "neg":
        return -value(args[0], env)
    if kind == "binary":
        op, left, right = args
        return OPS[op][1](value(left, env), value(right, env))
    if kind == "new":
        return array(*(value(x, env) for x in args[0]))
    if kind == "index":
        a, i = (value(x, env) for x in args)
        return a[index(a, i)]
    if kind == "method":
        obj, name, actual = args
        a = value(obj, env)
        if name == "добавить" and len(actual) == 1:
            return a.append(value(actual[0], env))
        if name == "количество" and not actual:
            return len(a)
        raise ValueError(f"unknown method or arity: {name}")
    if kind == "call":
        name, actual = args
        target = env[name]
        inputs = [value(x, env) for x in actual]
        if callable(target):
            return target(*inputs)
        params, body, closure = target
        local = closure.new_child(dict(zip(params, inputs, strict=True)))
        try:
            interpret(body, local)
        except Return as r:
            return r.args[0]
        return None
    raise ValueError(kind)


def interpret(body, env):
    for kind, *args in body:
        if kind == "def":
            name, params, statements = args
            env[name] = (params, statements, env)
        elif kind == "set":
            left, right = args
            result = value(right, env)
            if left[0] == "var":
                env[left[1]] = result
            else:
                a, i = (value(expr, env) for expr in left[1:])
                a[index(a, i)] = result
        elif kind == "do":
            value(args[0], env)
        elif kind == "return":
            raise Return(value(args[0], env))
        elif kind == "if":
            branches, other = args
            for cond, statements in branches:
                if value(cond, env):
                    interpret(statements, env)
                    break
            else:
                interpret(other, env)
        elif kind == "for":
            name, start, stop, statements = args
            for i in range(value(start, env), value(stop, env)+1):
                env[name] = i
                interpret(statements, env)
        elif kind == "while":
            cond, statements = args
            while value(cond, env):
                interpret(statements, env)


def run(code, output=print, now=datetime.datetime.now):
    env = ChainMap({"сообщить": output, "текущаядата": now, "деньнедели": lambda d: d.isoweekday(),
                    "истина": True, "ложь": False})
    interpret(Parser(code).block(), env)
    return env


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("python3 mini1c.py program.bsl")
    run(Path(sys.argv[1]).read_text(encoding="utf-8-sig"))
