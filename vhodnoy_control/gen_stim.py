"""
Готовит:
  stimulus.mem  — N=256 16-битных signed hex-значений для $readmemh в RAM
  config.mem    — 4 hex-слова: delay_tap, tw_re_q15, tw_im_q15, bin_k
  ref_fft.csv   — эталонное FFT (bin, real, imag, mag)
Запуск: python gen_stim.py
"""
import numpy as np

N        = 256
BIN_K    = 15
DELAY_TP = 8               # delay_tap=8 -> D = 2^8+1 = 257 > N
rng      = np.random.default_rng(0)

# --- сигнал: 2 тона + шум ---
t  = np.arange(N)
x  = (0.5*np.sin(2*np.pi*15*t/N)
    + 0.3*np.sin(2*np.pi*50*t/N)
    + 0.01*rng.standard_normal(N))

# --- квантование в int16 (как в железе) ---
x_q = np.clip(np.round(x * 32767), -32768, 32767).astype(np.int16)

# --- эталонное FFT от квантованного сигнала ---
X = np.fft.fft(x_q.astype(np.float64))

# --- stimulus.mem (signed 16-bit, hex) ---
with open("stimulus.mem", "w") as f:
    for v in x_q:
        f.write(f"{v & 0xFFFF:04x}\n")

# --- твидл для bin k (Q15), как его запишет софт ---
angle = -2*np.pi*BIN_K/N
tw_re = int(round(np.cos(angle) * 32767))
tw_im = int(round(np.sin(angle) * 32767))
with open("config.mem", "w") as f:
    f.write(f"{DELAY_TP:08x}\n")
    f.write(f"{tw_re & 0xFFFF:04x}\n")
    f.write(f"{tw_im & 0xFFFF:04x}\n")
    f.write(f"{BIN_K:08x}\n")

# --- ref_fft.csv ---
with open("ref_fft.csv", "w") as f:
    f.write("bin,real,imag,mag\n")
    for k in range(N):
        f.write(f"{k},{X[k].real:.6f},{X[k].imag:.6f},{abs(X[k]):.6f}\n")

print(f"stimulus.mem: {N} samples, x_q[0..3] = {x_q[:4]}")
print(f"config.mem:   delay_tap={DELAY_TP}, tw=({tw_re},{tw_im}), k={BIN_K}")
print(f"FFT bin {BIN_K}: {X[BIN_K]:.3f}  (|X| = {abs(X[BIN_K]):.3f})")