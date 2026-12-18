from contextlib import redirect_stdout
import datetime
import io
from pathlib import Path
import unittest
from unittest.mock import patch
import lisp
import mini1c


def example(name):
    return (Path(__file__).parent / "examples" / name).read_text(encoding="utf-8")


class Lisp(unittest.TestCase):
    def test_examples(self):
        out = io.StringIO()
        with redirect_stdout(out):
            lisp.run(example("factorial.lisp"))
        self.assertEqual(out.getvalue(), "720 720\n")
        self.assertEqual(lisp.run(example("arrays.lisp")), [4, 16, 64])
        self.assertEqual(lisp.run(example("config.lisp"))["станция"]["имя"], "Шельф; сектор 03")

    def test_closure_and_lazy_branch(self):
        self.assertEqual(lisp.run("(define add (lambda (x) (lambda (y) (+ x y)))) ((add 3) 2)"), 5)
        self.assertEqual(lisp.run("(if 1 4 (/ 1 0))"), 4)
        with self.assertRaises(lisp.Incomplete):
            lisp.run("(+ 4")
        with self.assertRaises(IndexError):
            lisp.run("(at (array 1) -1)")

    def test_stars(self):
        env, draws = lisp.environment(), []
        env["rect"] = lambda *a: draws.append(a)
        lisp.run(example("stars.lisp"), env)
        self.assertEqual(len(draws), 350 + 19 + 120 + 1)
        env["seed"] = 1
        self.assertEqual(lisp.run("(rnd)", env), 270369)

    def test_repl(self):
        out = io.StringIO()
        with patch("builtins.input", side_effect=["(define x", " 7)", "(+ x 4)", ":q"]), redirect_stdout(out):
            lisp.repl()
        self.assertEqual(out.getvalue(), "11\n")

    def test_set(self):
        out = io.StringIO()
        with redirect_stdout(out):
            lisp.run(example("mandelbrot.lisp"))
        lines = out.getvalue().splitlines()
        self.assertEqual((len(lines), set(map(len, lines))), (31, {72}))
        self.assertEqual(lines[15][47], "@")
        self.assertEqual(lines[0][0], " ")


class Mini(unittest.TestCase):
    def test_all_days(self):
        for day, expected in [(6, "суббота"), (7, "воскресенье"), (8, "рабочий день")]:
            out = []
            mini1c.run(example("date.bsl"), out.append, lambda: datetime.date(2026, 6, day))
            self.assertEqual(out, [f"Сегодня {expected}."])

    def test_series(self):
        out = []
        mini1c.run(example("series.bsl"), out.append)
        self.assertEqual(out, [1, 1, 2, 6, 24, 120])

    def test_precedence_and_errors(self):
        self.assertEqual(mini1c.run("Ёж = 8 - 3 * 2;")["ёж"], 2)
        with self.assertRaises(IndexError):
            mini1c.run("А = Новый Массив(2); А[-1] = 3;")
        with self.assertRaises(SyntaxError):
            mini1c.run("Если 1 Тогда Сообщить(2);")


if __name__ == "__main__":
    unittest.main()
