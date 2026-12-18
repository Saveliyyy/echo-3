; Populate 1024..1026
ldi r0, 1024
ldi r1, 21
store 0, r0, r1
ldi r1, 34
store 1, r0, r1
ldi r1, 55
store 2, r0, r1
; Copy through r2 to 1032..1034
read r2, r0
store 8, r0, r2
ldi r0, 1025
read r2, r0
store 8, r0, r2
ldi r0, 1026
read r2, r0
store 8, r0, r2
