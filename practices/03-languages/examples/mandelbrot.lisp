; z = z*z + c, 32 iterations, 72 columns.
(define escape (lambda (x y a b n)
    (if (> (+ (* a a) (* b b)) 4) n
        (if (= n 32) n
            (escape x y (+ (- (* a a) (* b b)) x)
                         (+ (* 2 (* a b)) y) (+ n 1))))))
(for row 0 31
    (for col 0 72
        (define n (escape (+ -2.1 (* col 0.045)) (+ -1.2 (* row 0.08)) 0 0 0))
        (if (= n 32) (ascii 64) (if (> n 12) (ascii 35)
            (if (> n 5) (ascii 42) (if (> n 2) (ascii 46) (ascii 32))))))
    (ascii 10))
