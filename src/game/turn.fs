\ ТАКТ-16. Карта начинается с ячейки 16 и окружена непроходимой рамкой.
\ Команды 0 ждать, 1 вверх, 2 вправо, 3 вниз, 4 влево.
: pilot 0 ;   : echo 1 ;   : now 2 ;   : next 3 ;    : last 4 ;
: input 5 ;   : fuel 6 ;   : phase 7 ; : dock-p 8 ;  : dock-e 9 ;
: pitch 10 ;  : pos 11 ;   : gate 12 ; : dest 13 ;   : sea 16 ;

\ ( command -- signed-offset )  mod 65536
: offset
    dup 1 = if drop 0 pitch @ - else
    dup 2 = if drop 1 else
    dup 3 = if drop pitch @ else
    4 = if 0 1 - else 0 then then then then ;

\ ( position command allowed-gate -- position' )
: swim
    gate ! offset swap pos !
    pos @ + dest !
    dest @ sea + @ dup 0 = swap gate @ = or
    if dest @ else pos @ then ;

: move-pair
    pilot @ input @ 2 swim pilot !
    echo @ now @ 3 swim echo ! ;

: transmit
    next @ now ! last @ next ! input @ last ! ;

: docked
    pilot @ dock-p @ = echo @ dock-e @ = and ;

\ Последняя единица заряда тоже годится для стыковки.
: turn
    move-pair transmit
    fuel @ 1 - fuel !
    docked if 1 phase ! else
        fuel @ 0 = if 2 phase ! then
    then ;
