# 05 · Ассемблеры и интерпретаторы УВМ

[Исходные спецификации преподавателя](https://github.com/true-grue/kisport/blob/32d4da453e6170291ce66e151a1ed9a66b5df903/pract/pract5.md) · Python 3.10+ без сторонних модулей. Рабочий каталог для всех команд — practices/05-uvm.

## Вариант 1 · reg

[Образец](examples/reg/spec.asm) содержит четыре команды. Регистр обозначается r0…r127, числа записываются десятичными или с префиксом 0x. Разделитель операндов — запятая, комментарий начинается с точки с запятой.

| Команда | Действие |
|---|---|
| ldi rB, C | R[B] ← C |
| read rB, rC | R[B] ← M[R[C]] |
| store B, rC, rD | M[B + R[C]] ← R[D] |
| abs rB, rC | M[R[B]] ← модуль R[C] |

~~~sh
python3 assembler.py reg examples/reg/spec.asm reg.bin --test --ir
~~~
