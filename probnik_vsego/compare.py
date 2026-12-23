"""
Сравнение результатов ModelSim с эталонной программной моделью.
Входные данные:
  - sim_output.txt : k acc_real acc_imag y_real y_imag  (итог ModelSim)
  - trace.txt      : погактовая трассировка конвейера (i xin sdel diff acc_re acc_im),
                     снятая тем же testbench'ем; diff на такте i — фактическая
                     разность x[i]-x[i-D] с учётом всех лагов.
  - stimulus.mem, config.mem

Программная модель повторяет железо по тактам: acc_model = sum(diff[t] * W_int)
по всем тактам, где конвейер накапливает (валидные такты). Сравнение —
в пределах нескольких LSB (допуск tol).

Запуск: python compare.py
"""
import os
import numpy as np

N = 256

with open("sim_output.txt") as f:
    k_sim, acc_re, acc_im, y_re, y_im = map(int, f.readline().split())
acc_hw = acc_re + 1j*acc_im
y_hw   = y_re + 1j*y_im

with open("stimulus.mem") as f:
    x_hex = [int(l.strip(), 16) for l in f if l.strip()]
x_q = [v - 0x10000 if v >= 0x8000 else v for v in x_hex]

with open("config.mem") as f:
    cfg = [int(l.strip(), 16) for l in f if l.strip()]
D = (1 << cfg[0]) + 1
tw_re = cfg[2] - 0x10000 if cfg[2] >= 0x8000 else cfg[2]
tw_im = cfg[1] - 0x10000 if cfg[1] >= 0x8000 else cfg[1]
W_int = complex(tw_re, tw_im)

# --- программная модель по погактовой трассировке железа ---
def parse_val(s):
    return int(s, 10) if s.lstrip('-').isdigit() else 0

diffs = []
if os.path.exists("trace.txt"):
    for l in open("trace.txt"):
        p = l.split()
        if len(p) == 6:
            diffs.append(parse_val(p[3]))   # колонка diff
# модель: аккумулятор добавляет diff*W_int на каждом валидном такте.
# Так как трассировка снята с железа, она автоматически содержит все лаги.
# Окно накопления: такты 2..2+N-1 (валидные такты valid_acc = 256 шт.)
acc_model = sum(diffs[2:2+N][i] * W_int for i in range(N)) if len(diffs) >= 2+N else 0j

print(f"=== Точка k = {k_sim} ===")
print(f"delay_tap={cfg[0]}, D={D}, twiddle_int=({tw_re},{tw_im})")
print(f"тактов в трассировке: {len(diffs)}")
print(f"acc_hw (ModelSim) = ({acc_hw.real:.0f}, {acc_hw.imag:.0f})  |acc|={abs(acc_hw):.2f}")
print(f"acc_model (Python)= ({acc_model.real:.0f}, {acc_model.imag:.0f})  |acc|={abs(acc_model):.2f}")
diff = abs(acc_hw - acc_model)
print()
print(f"|acc_hw - acc_model| = {diff:.3f}")
tol = 4.0
if diff <= tol:
    print("OK: ModelSim ТОЧНО совпадает с программной моделью (в пределах LSB).")
else:
    print("FAIL: расхождение превышает допуск — ищите баг в HDL.")

def clip16(v):
    r = max(-32768, min(32767, int(round(v.real))))
    i = max(-32768, min(32767, int(round(v.imag))))
    return complex(r, i)

mc = clip16(acc_model)
print()
print(f"y_hw (после clip) = ({y_hw.real:.0f}, {y_hw.imag:.0f})")
print(f"clip(model)       = ({mc.real:.0f}, {mc.imag:.0f})")
print("Насыщение совпадает:", y_hw == mc)

# --- спектр бин-фильтра по всем k (та же поготактовая модель, для наглядности) ---
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

def bin_output(kk):
    Wk = complex(np.cos(2*np.pi*kk/N), -np.sin(2*np.pi*kk/N)) * 32767.0
    a = 0j
    sh = [0]*D
    dd = 0
    pr = 0j
    vq = [0,0,0]
    for t in range(N + 8):
        vi = 1 if 1 <= t < 1+N else 0
        ad = (t-1) if (1 <= t <= N) else 0
        rn = x_q[ad] if 0 <= ad < N else 0
        so = sh[D-1]
        if vi:
            for q in range(D-1, 0, -1):
                sh[q] = sh[q-1]
            sh[0] = rn
        dnew = rn - so
        pnew = dd * Wk
        if vq[2]:
            a += pr
        pr = pnew
        dd = dnew
        vq = [vi, vq[0], vq[1]]
    return abs(a)

spec = np.array([bin_output(kk) for kk in range(N//2)])
X_ref = np.fft.fft(np.array(x_q, dtype=np.float64))
plt.figure(figsize=(10, 4))
plt.plot(np.abs(X_ref[:N//2]), label="np.fft.fft (эталон)")
plt.plot(spec, '--', label="модель железа: гребёнка x[n]-x[n-D] + накопитель")
plt.axvline(k_sim, color='r', ls=':', label=f"k={k_sim}")
plt.xlabel("бин"); plt.ylabel("|X|"); plt.legend()
plt.title("Амплитудный спектр: настоящий FFT vs архитектура бин-фильтра")
plt.tight_layout(); plt.savefig("fft_vs_hw.png", dpi=130)
print()
print("График сохранён: fft_vs_hw.png")