#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Генерирует изображения для отчётов ЛР1-ЛР3 в чёрно-белом структурном стиле."""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle, FancyArrowPatch
import os

os.makedirs("report_images", exist_ok=True)

INK = "#000000"

# =====================================================================
# 1. Структурная схема вычислительного ядра — точная копия скриншота
#    Система координат: пиксели скриншота 1410 x 493 (y направлена вниз)
# =====================================================================
fig, ax = plt.subplots(figsize=(9.4, 3.29))
ax.set_xlim(0, 1410); ax.set_ylim(493, 0); ax.axis("off")
fig.subplots_adjust(left=0, right=1, top=1, bottom=0)

LW = 1.5  # толщина линии ~2 px

def seg(x1, y1, x2, y2, lw=LW):
    ax.plot([x1, x2], [y1, y2], color=INK, lw=lw, solid_capstyle="butt", zorder=2)

def arrow(x1, y1, x2, y2, lw=LW, ms=15):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>",
                                 mutation_scale=ms, lw=lw, color=INK, zorder=3,
                                 shrinkA=0, shrinkB=0))

def circle(cx, cy, r, sign, fs=19):
    ax.add_patch(Circle((cx, cy), r, facecolor="white", edgecolor=INK, lw=LW, zorder=3))
    ax.text(cx, cy, sign, ha="center", va="center", fontsize=fs, color=INK, zorder=4)

def rect(x, y, w, h):
    ax.add_patch(Rectangle((x, y), w, h, facecolor="white", edgecolor=INK, lw=LW, zorder=3))

# --- x(n): вход сверху слева, стрелка вправо к кругу −, ветвь вниз к регистру
ax.text(291.5, 101, "x(n)", fontsize=9.5, fontweight="bold", ha="center", va="center", color=INK)
arrow(342, 101, 520, 101)                 # горизонтальная стрелка x(n) → круг −
seg(292, 129, 292, 216)                   # вертикальная ветвь вниз
arrow(292, 216, 375, 216)                 # стрелка в блок dynamic shift reg

# --- блок dynamic shift reg
rect(375, 175, 82, 83)
ax.text(417, 217, "dynamic\nshift reg", fontsize=7, fontweight="bold",
        ha="center", va="center", color=INK, linespacing=1.4, zorder=4)
arrow(375, 237, 62, 237)                  # стрелка влево из левой стороны блока

# --- из правой стороны блока вверх к кругу −
seg(457, 216, 569, 216)
arrow(569, 216, 569, 149)

# --- круг −
circle(569.5, 102, 47, "−", fs=6)
# --- стрелка к кругу X и подпись d(n)
arrow(619, 101, 700, 101)
ax.text(671.5, 85.5, "d(n)", fontsize=11, fontweight="bold", ha="center", va="center", color=INK)

# --- круг ×
circle(748, 100, 45.5, "X", fs=10)
# --- стрелка к кругу +
arrow(790, 101, 851, 101)

# --- круг +
circle(897.5, 100, 47, "+", fs=8.5)

# --- выходная линия вправо + две встречные стрелки + x_n(0) и 16 bit output
seg(944, 101, 1348, 101)
arrow(1230, 101, 1204, 101, ms=13)
arrow(1220, 101, 1246, 101, ms=13)
ax.text(1298, 100, r"$\mathbf{x_n(0)}$", fontsize=9, ha="center", va="center", color=INK)
ax.text(1282, 172, "16 bit\noutput", fontsize=8, fontweight="bold",
        ha="center", va="center", color=INK, linespacing=1.25)

# --- W_N^{-mk} и 16 bit input: линия вправо, затем вверх к кругу ×
ax.text(77, 380.5, r"$\mathbf{W_N^{-mk}}$", fontsize=10, ha="center", va="center", color=INK)
ax.text(77.5, 448, "16 bit\ninput", fontsize=8, fontweight="bold",
        ha="center", va="center", color=INK, linespacing=1.25)
seg(128, 381.5, 748, 381.5)
arrow(748, 381.5, 748, 148)

# --- блок ff справа внизу
rect(969, 208, 82, 83)
ax.text(1010, 248, "ff", fontsize=8.5, fontweight="bold", ha="center", va="center", color=INK, zorder=4)

# --- ветвь от выходной линии вниз к ff (стрелка в правую сторону блока)
seg(1101, 101, 1101, 250)
arrow(1101, 249.5, 1051, 249.5)

# --- обратная связь из левой стороны ff вверх к кругу +
seg(969, 249.5, 898, 249.5)
arrow(898, 249.5, 898, 149)

plt.savefig("report_images/core_structure.png", dpi=150, facecolor="white")
plt.close()

# =====================================================================
# 2. Структурная схема верхнего уровня — чёрно-белая
# =====================================================================
fig, ax = plt.subplots(figsize=(12.8, 6.6))
ax.set_xlim(0, 22); ax.set_ylim(0, 10.6); ax.axis("off")

def Bbox(x, y, w, h, lines, fs=10.5, border=1.7):
    ax.add_patch(Rectangle((x, y), w, h, facecolor="white", edgecolor=INK, lw=border, zorder=3))
    ys = [y + h * (2 * i + 1) / (2 * len(lines)) for i in range(len(lines))]
    for i, ln in enumerate(lines):
        ax.text(x + w / 2, ys[i], ln, ha="center", va="center", fontsize=fs,
                fontweight="bold" if i == 0 else "normal", color=INK, zorder=4)

def S(x1, y1, x2, y2):
    ax.plot([x1, x2], [y1, y2], color=INK, lw=1.4, zorder=2)

def AR(x1, y1, x2, y2, label=None, lx=0, ly=0.42, fontsize=8.5):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>",
                                 mutation_scale=20, lw=1.4, color=INK, zorder=3))
    if label:
        ax.text((x1 + x2) / 2 + lx, (y1 + y2) / 2 + ly, label, ha="center", va="center",
                fontsize=fontsize, color=INK, zorder=4)

Bbox(0.55, 4.8, 4.35, 4.7, ["dsp_regs_wrapper", "CONTROL, STATUS", "REG_DATA / RW / ADDR", "DELAY_TAP, TWIDDLE", "Version, Reset, X_IN", "Avalon-MM", "пространство", "Регистровое"], fs=8.0)
Bbox(0.55, 0.45, 4.35, 2.6, ["ram1", "(256 слов × 48 бит)", "Входные данные"], fs=9)
Bbox(8.55, 2.75, 6.75, 5.85, ["dsp_pipeline", "Вычислительное ядро", "→ clippering1", "→ umnozitel1 → summator_ff", "shift_reg2 → minus1"], fs=9)
Bbox(8.55, 0.30, 4.55, 2.05, ["fifo1", "Результаты (256×32)"], fs=9)
Bbox(16.75, 4.8, 4.45, 3.9, ["FSM", "WAIT_PIPE / DONE", "IDLE / PROCESS /", "управления", "Подсистема"], fs=8.5)

AR(4.9, 7.5, 8.55, 7.5, "ctrl_reset/start/clear,\nhw_x_in, delay_tap, twiddle", ly=0.85, fontsize=7.5)
AR(4.9, 5.65, 8.55, 5.65, "регистры данных", ly=0.45, fontsize=8)
# стрелка RAM → регистровое пространство (вниз к FIFO выносится из-за переполнения)
ax.add_patch(FancyArrowPatch((2.72, 3.05), (2.72, 4.8), arrowstyle="-|>", mutation_scale=20, lw=1.4, color=INK, zorder=3))
# стрелка RAM → ядро (строго горизонтальная, общая для блоков полоса y 2.75..3.05)
ax.add_patch(FancyArrowPatch((4.9, 2.9), (8.55, 2.9), arrowstyle="-|>", mutation_scale=20, lw=1.4, color=INK, zorder=3))
ax.text(6.72, 2.55, "x[n] по адресу FSM", fontsize=8, ha="center", va="center", color=INK, zorder=4)
# ядро → FIFO
ax.add_patch(FancyArrowPatch((11.9, 2.75), (11.9, 2.35), arrowstyle="-|>", mutation_scale=18, lw=1.4, color=INK, zorder=3))
ax.text(13.4, 2.52, "y_real, y_imag", fontsize=8, ha="left", va="center", color=INK, zorder=4)
# ядро → FSM (busy, done)
AR(15.3, 7.05, 16.75, 7.05, "busy, done", ly=0.5, fontsize=8)
# FSM → ядро (fifo_wr_en)
AR(16.75, 5.4, 15.3, 5.4, "fifo_wr_en", ly=-0.42, fontsize=8)

plt.tight_layout()
plt.savefig("report_images/top_structure.png", dpi=150, bbox_inches="tight", facecolor="white")
plt.close()

# =====================================================================
# 3. Блок-схема алгоритма — чёрно-белая
# =====================================================================
fig, ax = plt.subplots(figsize=(8.8, 10.6))
ax.set_xlim(0, 12); ax.set_ylim(0, 18.0); ax.axis("off")

def F(x, y, w, h, text, fs=11.5):
    ax.add_patch(Rectangle((x, y), w, h, facecolor="white", edgecolor=INK, lw=1.6, zorder=3))
    lines = text.split("\n")
    top = y + h - 0.22
    bottom = y + 0.22
    ys = [top - (top - bottom) * (2 * i + 1) / (2 * len(lines)) for i in range(len(lines))]
    for i, ln in enumerate(lines):
        ax.text(x + w / 2, ys[i], ln, ha="center", va="center", fontsize=fs, color=INK, zorder=4)

def Shot(x, y, w, h, text, fs=12.5):
    ax.add_patch(Rectangle((x, y), w, h, facecolor="white", edgecolor=INK, lw=1.7, zorder=3))
    ax.add_patch(Rectangle((x + 0.14, y + 0.14), w - 0.28, h - 0.28, facecolor="white", edgecolor=INK, lw=0.9, zorder=3))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=fs, fontweight="bold", color=INK, zorder=4)

def Farrow(x1, y1, x2, y2):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>",
                                 mutation_scale=25, lw=1.5, color=INK, zorder=3))

ax.text(6.0, 17.4, "Блок-схема работы СФ-блока\n«фильтр Герцеля»", ha="center", va="center",
        fontsize=15, fontweight="bold", color=INK)
Shot(3.55, 15.75, 4.9, 1.00, "Начало")
Farrow(6.0, 15.75, 6.0, 15.05)
F(2.75, 13.75, 6.5, 1.20, "Инициализация\nдемультиплексор направления, счётчики", 10.5)
Farrow(6.0, 13.75, 6.0, 13.05)
F(2.75, 11.85, 6.5, 1.10, "Загрузка данных x[n] из RAM\n(чтение входной памяти)", 10.5)
Farrow(6.0, 11.85, 6.0, 11.15)
F(2.20, 9.85, 7.6, 1.20, "Сдвиговый регистр задержки D=2^delay_tap+1\nsample_delayed = x[n-D]", 10)
Farrow(6.0, 9.85, 6.0, 9.15)
F(2.55, 8.00, 6.9, 1.05, "Вычитатель:\ndiff = x[n] - x[n-D]", 10.5)
Farrow(6.0, 8.00, 6.0, 7.35)
F(2.05, 6.30, 7.9, 1.05, "Комплексное умножение на поворотный коэффициент\nprod = diff * (W_re + j*W_im)", 10)
Farrow(6.0, 6.30, 6.0, 5.65)
F(2.70, 4.60, 6.6, 1.00, "Накопление в аккумуляторе 36 бит:\nacc += prod", 10.5)
Farrow(6.0, 4.60, 6.0, 3.95)
F(2.70, 2.85, 6.6, 1.00, "Насыщение (клиппер) до 16 бит:\ny = clip(acc)", 10.5)
Farrow(6.0, 2.85, 6.0, 2.15)
Shot(3.35, 0.95, 5.3, 1.00, "Вывод y_real, y_imag, конец", 11.5)

plt.tight_layout()
plt.savefig("report_images/alg_flowchart.png", dpi=150, bbox_inches="tight", facecolor="white")
plt.close()

# =====================================================================
# 4. Схема интеграции ядра — чёрно-белая
# =====================================================================
fig, ax = plt.subplots(figsize=(14.0, 6.4))
ax.set_xlim(0, 24); ax.set_ylim(0, 9.6); ax.axis("off")

def W2(x, y, w, h, lines, fs=10):
    ax.add_patch(Rectangle((x, y), w, h, facecolor="white", edgecolor=INK, lw=1.6, zorder=3))
    ys = [y + h * (2 * i + 1) / (2 * len(lines)) for i in range(len(lines))]
    for i, ln in enumerate(lines):
        ax.text(x + w / 2, ys[i], ln, ha="center", va="center", fontsize=fs,
                fontweight="bold" if i == 0 else "normal", color=INK, zorder=4)

def AR2(x1, y1, x2, y2, label=None, ly=0.42, fontsize=8.5, ha="center"):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>",
                                 mutation_scale=20, lw=1.4, color=INK, zorder=3))
    if label:
        ax.text((x1 + x2) / 2, (y1 + y2) / 2 + ly, label, ha=ha, va="center",
                fontsize=fontsize, color=INK, zorder=4)

W2(0.5, 3.3, 4.2, 3.8, ["ram1", "(256 слов × 48 бит)", "входные данные"])
W2(8.0, 6.2, 4.6, 2.8, ["FSM", "WAIT_PIPE / DONE", "IDLE / PROCESS /"])
W2(7.0, 0.5, 8.2, 4.5, ["dsp_pipeline", "вычислительное ядро", "shift → minus → mul → acc → clip"])
W2(18.2, 3.3, 4.4, 3.8, ["fifo1", "(256 слов × 32 бита)", "результаты"])

AR2(4.7, 4.3, 7.0, 4.3)
ax.text(5.85, 4.85, "pipeline_x_in = x[n]", fontsize=7.5, ha="center", va="center", color=INK, zorder=4)
AR2(10.3, 6.2, 10.3, 5.0)
ax.text(10.45, 5.6, "ctrl_start_pulse", fontsize=8, ha="left", va="center", color=INK, zorder=4)
AR2(15.2, 4.45, 18.2, 4.45)
ax.text(16.7, 4.88, "valid_out, y_real, y_imag", fontsize=7.5, ha="center", va="center", color=INK, zorder=4)
AR2(15.2, 3.75, 18.2, 3.75)
ax.text(16.55, 3.35, "fifo_wr_en, {im, re}", fontsize=7.5, ha="center", va="center", color=INK, zorder=4)

plt.tight_layout()
plt.savefig("report_images/integration_scheme.png", dpi=150, bbox_inches="tight", facecolor="white")
plt.close()

print("OK: изображения сгенерированы")
for f in sorted(os.listdir("report_images")):
    print(" ", f, os.path.getsize(os.path.join("report_images", f)))
