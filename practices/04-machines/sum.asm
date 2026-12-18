    ld zero
    st sum
loop get
    jz done
    add sum
    st sum
    j loop
done ld sum
    put
    halt
zero const 0
sum const
