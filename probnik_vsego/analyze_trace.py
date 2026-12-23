import numpy as np

x_hex = [int(l.strip(), 16) for l in open('stimulus.mem') if l.strip()]
x_q = np.array([v - 0x10000 if v >= 0x8000 else v for v in x_hex], dtype=np.int64)
cfg = [int(l.strip(), 16) for l in open('config.mem') if l.strip()]
D = (1 << cfg[0]) + 1
tw = complex(cfg[1] - 0x10000 if cfg[1] >= 0x8000 else cfg[1],
             cfg[2] - 0x10000 if cfg[2] >= 0x8000 else cfg[2])

def parse_val(s):
    return int(s, 10) if s.lstrip('-').isdigit() else 0

rows = []
for l in open('trace.txt'):
    p = l.split()
    if len(p) != 6:
        continue
    rows.append((int(p[0]), parse_val(p[1]), parse_val(p[2]),
                 parse_val(p[3]), parse_val(p[4]), parse_val(p[5])))

# diff на такте i (колонка 3), acc (колонки 4,5)
diff_at = {r[0]: complex(r[3], 0) for r in rows}

# Гипотеза: accum[i] накапливает diff[i-2]*W (2 конвейерных лага), начиная с валидного момента.
# Но проще: пробуем все возможные сдвиги k (сколько тактов лага от diff до accum)
# и сравниваем финальный accum с суммой diff[i]*W по i от start до 256.
acc_final = complex(3836934, -9263538)  # из sim_output

best = None
for k in range(0, 8):
    for start in range(0, 8):
        s = 0j
        cnt = 0
        for i in range(start, 300 - k):
            if i in diff_at:
                s += diff_at[i] * tw
                cnt += 1
        err = abs(s - acc_final)
        if best is None or err < best[0]:
            best = (err, k, start, cnt, s)

print("best:", best)
print("target:", acc_final)

# Также посчитаем эталон sum_{n=0..255}(x[n]-x[n-D])*tw
ref = sum((x_q[n] - (x_q[n-D] if n >= D else 0)) * tw for n in range(256))
print("ref (n=0..255):", ref, "|ref|=", abs(ref))

# Может, железо копит 256 значений, но начиная с diff[0]..diff[255]? Со сдвигом набора
for shift in range(-4, 5):
    s = 0j
    for i in range(256):
        m = i + shift
        if 0 <= m < 300 and m in diff_at:
            s += diff_at[m] * tw
    if abs(s - acc_final) < 1e6:
        print("близко при shift=", shift, s, "err=", abs(s - acc_final))