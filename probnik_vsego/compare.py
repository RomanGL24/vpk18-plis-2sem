"""
Читает sim_output.txt (1 строка: k, y_real, y_imag) и сравнивает с:
  - np.fft.fft()[k]                      (настоящий бин)
  - моделью архитектуры железа           (W * sum(x[n]-x[n-D]))
Запуск: python compare.py
"""
import numpy as np
import matplotlib.pyplot as plt

N = 256
with open("sim_output.txt") as f:
    parts = f.readline().split()
k_sim, y_re, y_im = int(parts[0]), int(parts[1]), int(parts[2])
y_hw = y_re + 1j*y_im

# stimulus (тот же, что был в RAM)
with open("stimulus.mem") as f:
    x_hex = [int(l.strip(), 16) for l in f if l.strip()]
x_q = np.array([v - 0x10000 if v >= 0x8000 else v for v in x_hex], dtype=np.int64)

# эталон FFT
X_ref = np.fft.fft(x_q.astype(np.float64))
Xk    = X_ref[k_sim]

# архитектурная модель текущего железа: D = 2^delay_tap + 1
# (delay_tap берём из config.mem — не хардкодим)
with open("config.mem") as f:
    cfg = [int(l.strip(), 16) for l in f if l.strip()]
DELAY_TP = cfg[0]
D = (1 << DELAY_TP) + 1

# твидл, который был в железе
tw_re_q = cfg[1] - 0x10000 if cfg[1] >= 0x8000 else cfg[1]
tw_im_q = cfg[2] - 0x10000 if cfg[2] >= 0x8000 else cfg[2]
W_hw = (tw_re_q + 1j*tw_im_q) / 32767.0

# ожидаемое по архитектуре: W * sum(x[n] - x[n-D]), n=0..N-1
acc_model = 0j
for n in range(N):
    xn    = x_q[n]
    xdel  = x_q[n-D] if n >= D else 0
    acc_model += (xn - xdel) * W_hw

print(f"=== Точка k = {k_sim} ===")
print(f"|X_ref[k]|   (np.fft)            = {abs(Xk):12.3f}")
print(f"|y_hw|       (из ModelSim)       = {abs(y_hw):12.3f}")
print(f"|acc_model|  (архитектурная)     = {abs(acc_model):12.3f}")
print()
print(f"|y_hw - acc_model| = {abs(y_hw - acc_model):.3f}   <- должно быть ≈ 0 (в пределах LSB)")
print(f"|y_hw - X_ref[k]| = {abs(y_hw - Xk):.3f}          <- НЕ ноль, железо не считает FFT")
print()

tol = 2.0
if abs(y_hw - acc_model) < tol:
    print(f"✅ ModelSim совпадает с архитектурной моделью (tol={tol})")
    print(f"   Значит HDL-описание правильно реализует W·sliding_sum.")
else:
    print(f"❌ ModelSim НЕ совпадает с моделью — ищите баг в HDL.")

# Наглядный спектр: прогоним модель по всем k
hw_spec = np.array([
    abs(sum((x_q[n] - (x_q[n-D] if n >= D else 0)) *
            np.exp(-2j*np.pi*kk*n/N) / 32767.0
            for n in range(N)))
    for kk in range(N//2)
])

plt.figure(figsize=(10, 4))
plt.plot(np.abs(X_ref[:N//2]), label="np.fft.fft (эталон)")
plt.plot(hw_spec, '--', label="модель текущего железа")
plt.axvline(k_sim, color='r', ls=':', label=f"k={k_sim}")
plt.xlabel("бин"); plt.ylabel("|X|"); plt.legend()
plt.title("Что железо реально считает vs настоящий FFT")
plt.tight_layout(); plt.savefig("fft_vs_hw.png", dpi=130); plt.show()