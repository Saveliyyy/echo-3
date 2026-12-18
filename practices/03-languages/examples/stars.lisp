; xorshift32. Keep the low 32 bits after shifts.
(define seed 1)
(define rnd (lambda ()
  (set! seed (band (xor seed (shl seed 13)) 4294967295))
  (set! seed (xor seed (shr seed 17)))
  (set! seed (band (xor seed (shl seed 5)) 4294967295))
  seed))
(for i 0 350
  (define x (% (rnd) 720))
  (define y (% (rnd) 315))
  (if (= (% i 19) 0)
      (begin (rect (- x 2) y 5 1 "#ffda84") (rect x (- y 2) 1 5 "#ffda84"))
      (rect x y 2 2 "#c1e6ff")))
(for i 0 120
  (define h (+ 48 (% (rnd) 25)))
  (rect (* i 6) (- 400 h) 6 h "#25517c"))
(rect 0 363 720 37 "#0f2841")
