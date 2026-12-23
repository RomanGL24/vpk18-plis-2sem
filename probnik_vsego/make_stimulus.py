#!/usr/bin/env python3
"""
Генератор тестовых векторов для верификации СФ-блока (фильтр Герцеля).
- stimulus.mem : 256 отсчётов x[n], 16-бит знаковые, hex, по одному на строку
- config.mem   : 4 слова: [delay_tap, twiddle_imag_hex16, twiddle_real_hex16, k_bin]
Формат config.mem согласован с test_bench_prob.sv и compare.py.
"""
import numpy as np

N = 256
fs = 1000.0
# Смесь двух синусоид: f1 = 62.5 Гц (бин 16), f2 = 234.375 Гц (бин 60)
# Амплитуды подобраны так, чтобы накопление в 36-битном аккумуляторе
# не переполняло 36 бит, но при этом демонстрировало работу насыщения
# на 16-битном выходе (клиппинг). Точность ядра проверяется по accum.
f1, f2 = 62.5, 234.375
t = np.arange(N) / fs
x = 400.0 * np.sin(2 * np.pi * f1 * t) + 120.0 * np.sin(2 * np.pi * f2 * t)
xq = np.clip(np.round(x), -32768, 32767).astype(np.int64)

def to_hex(v, bits=16):
    v &= (1 << bits) - 1
    return format(v, f"0{bits // 4}X")

with open("stimulus.mem", "w") as f:
    for v in xq:
        f.write(to_hex(v) + "\n")

# Выбранный бин для сравнения: k = 16 (частота 62.5 Гц)
k = 16
twiddle_real = np.cos(2 * np.pi * k / N)
twiddle_imag = -np.sin(2 * np.pi * k / N)
q_re = int(round(twiddle_real * 32767.0))
q_im = int(round(twiddle_imag * 32767.0))

# delay_tap = 7 -> D = 2^7 + 1 = 129 (гребёнка даёт ненулевой вклад для N=256)
delay_tap = 7

with open("config.mem", "w") as f:
    f.write(to_hex(delay_tap, 12) + "\n")
    f.write(to_hex(q_im & 0xFFFF) + "\n")
    f.write(to_hex(q_re & 0xFFFF) + "\n")
    f.write(to_hex(k, 8) + "\n")

print("stimulus.mem записан:", N, "отсчётов")
print("config.mem записан: delay_tap=%d, twiddle=(%d, %d)q, k=%d" % (delay_tap, q_re, q_im, k))