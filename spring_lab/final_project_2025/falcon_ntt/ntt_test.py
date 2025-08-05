import numpy as np
from common import q

n = 1024
R = 1 << 16  # 65536
R_mod_q = R % q
R2_mod_q = (R * R) % q
q_inv_neg = -pow(q, -1, R) % R  # For Montgomery reduction

# -------------------- Montgomery Operations --------------------

def montgomery_reduce(T):
    m = (T * q_inv_neg) & (R - 1)
    t = (T + m * q) >> 16
    if t >= q:
        t -= q
    return t

def to_montgomery(x):
    return montgomery_reduce(x * R2_mod_q)

def from_montgomery(x):
    return montgomery_reduce(x)

def montgomery_mul(a, b):
    return montgomery_reduce(a * b)

# -------------------- Utility --------------------

def bit_rev(data):
    n = len(data)
    bits = n.bit_length() - 1
    result = [0] * n
    for i in range(n):
        rev = 0
        x = i
        for _ in range(bits):
            rev = (rev << 1) | (x & 1)
            x >>= 1
        result[rev] = data[i]
    return result

def inv_mod(a, q):
    return pow(a, -1, q)

def write_stage_result_raw(stage_num, data):
    with open('stage_output.hex', 'a') as f:
        f.write(f"--- Stage {stage_num} (Montgomery Form) ---\n")
        for idx, val in enumerate(data):
            f.write(f"[Stage {stage_num:02}] [{idx:03}] {val:04X}\n")
        f.write("\n")


# 原本版本（會 from_montgomery 再輸出）
def write_stage_result(stage_num, data):
    with open('stage_output.hex', 'a') as f:
        f.write(f"--- Stage {stage_num} ---\n")
        for val in data:
            f.write(f"{val:04X}\n")
        f.write("\n")

# -------------------- Butterfly Operation --------------------

def butterfly_dif(result, m, q, twiddles):
    half_m = m // 2
    for k in range(0, n, m):
        for j in range(half_m):
            idx1 = k + j
            idx2 = k + j + half_m
            u = result[idx1]
            v = result[idx2]
            w = twiddles[j]
            t = (u + v) % q
            diff = (u - v + q) % q
            result[idx1] = t
            result[idx2] = montgomery_mul(diff, w)
    return result

# -------------------- Stage Wrappers --------------------

def stage1_dif(data, q, tw): return butterfly_dif(data, 1024, q, tw[0:512])
def stage2_dif(data, q, tw): return butterfly_dif(data, 512, q, tw[512:768])
def stage3_dif(data, q, tw): return butterfly_dif(data, 256, q, tw[768:896])
def stage4_dif(data, q, tw): return butterfly_dif(data, 128, q, tw[896:960])
def stage5_dif(data, q, tw): return butterfly_dif(data, 64, q, tw[960:992])
def stage6_dif(data, q, tw): return butterfly_dif(data, 32, q, tw[992:1008])
def stage7_dif(data, q, tw): return butterfly_dif(data, 16, q, tw[1008:1016])
def stage8_dif(data, q, tw): return butterfly_dif(data, 8, q, tw[1016:1020])
def stage9_dif(data, q, tw): return butterfly_dif(data, 4, q, tw[1020:1022])
def stage10_dif(data, q, tw): return butterfly_dif(data, 2, q, tw[1022:1023])

# -------------------- Main --------------------

if __name__ == '__main__':
    # 讀取輸入資料與 twiddle
    with open('test_ntt.hex', 'r') as file:
        data = [int(line.strip(), 16) for line in file.readlines()]
    with open('twiddle_intt.hex', 'r') as file:
        twiddles = [int(line.strip(), 16) for line in file.readlines()]

    # 清空 stage 輸出檔案
    open('stage_output.hex', 'w').close()

    # Bit reverse 輸入資料
    result = bit_rev(data)

    # 轉為 Montgomery form
    result = [to_montgomery(x) for x in result]

    # ✅ 輸出 Stage 0 的資料（原始 Montgomery form）
    write_stage_result_raw(0, result)

    # ✅ 同時也輸出轉回來的 normal form（方便檢查）
    write_stage_result(0, [from_montgomery(x) for x in result])

    # INTT 過程 + 輸出每個 stage（直接輸出 Montgomery form）
    stages = [
        stage1_dif, stage2_dif, stage3_dif, stage4_dif, stage5_dif,
        stage6_dif, stage7_dif, stage8_dif, stage9_dif, stage10_dif
    ]

    for i, stage in enumerate(stages):
        result = stage(result, q, twiddles)
        write_stage_result_raw(i + 1, result)

    # for i, stage in enumerate(stages):
    #     result = stage(result, q, twiddles)
    #     write_stage_result(i + 1, [from_montgomery(x) for x in result])

    # 乘上 n 的反元素
    n_inv = inv_mod(n, q)
    n_inv_mont = to_montgomery(n_inv)
    result = [montgomery_mul(x, n_inv_mont) for x in result]

    # 回到 normal form
    result = [from_montgomery(x) for x in result]

    # Bit reverse 輸出順序
    result = bit_rev(result)

    # 輸出最終結果
    with open('data_output.hex', 'w') as fout:
        for val in result:
            fout.write(f"{val:04X}\n")

    # 驗證與 test_intt 比對
    with open('test_intt.hex', 'r') as file:
        expected = [int(line.strip(), 16) for line in file.readlines()]

    if result == expected:
        print("PASS: Output matches the expected result.")
    else:
        print("FAIL: Output does not match the expected result.")
        for i, (res, exp) in enumerate(zip(result, expected)):
            if res != exp:
                print(f"Mismatch at index {i}: result={res:04X}, expected={exp:04X}")
