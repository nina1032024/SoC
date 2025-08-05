"""This file contains an implementation of the NTT.

The NTT implemented here is for polynomials in Z_q[x]/(phi), with:
- The integer modulus q = 12 * 1024 + 1 = 12289
- The polynomial modulus phi = x ** n + 1, with n a power of two, n =< 1024

The code is voluntarily very similar to the code of the FFT.
It is probably possible to use templating to merge both implementations.
"""

from common import split, merge, q  # Import split and merge
from ntt_constants import (
    roots_dict_Zq,
    inv_mod_q,
)  # Import constants useful for the FFT

from typing import Optional


"""i2 is the inverse of 2 mod q."""
i2 = 6145

R = 65536


""" sqr1 is a square root of (-1) mod q (currently, sqr1 = 1479)."""
sqr1 = roots_dict_Zq[2][0]


def split_ntt(f_ntt):
    """Split a polynomial f in two or three polynomials.

    Args:
        f_ntt: a polynomial

    Format: NTT
    """
    n = len(f_ntt)
    w = roots_dict_Zq[n]
    f0_ntt = [0] * (n // 2)
    f1_ntt = [0] * (n // 2)
    for i in range(n // 2):
        f0_ntt[i] = (i2 * (f_ntt[2 * i] + f_ntt[2 * i + 1])) % q
        f1_ntt[i] = (i2 * (f_ntt[2 * i] - f_ntt[2 * i + 1]) * inv_mod_q[w[2 * i]]) % q
    return [f0_ntt, f1_ntt]


def merge_ntt(f_list_ntt):
    """Merge two or three polynomials into a single polynomial f.

    Args:
        f_list_ntt: a list of polynomials

    Format: NTT
    """
    f0_ntt, f1_ntt = f_list_ntt
    n = 2 * len(f0_ntt)
    w = roots_dict_Zq[n]
    f_ntt = [0] * n
    for i in range(n // 2):
        f_ntt[2 * i + 0] = (f0_ntt[i] + w[2 * i] * f1_ntt[i]) % q
        f_ntt[2 * i + 1] = (f0_ntt[i] - w[2 * i] * f1_ntt[i]) % q
    return f_ntt


def ntt(f, stage=1):
    """Compute the NTT of a polynomial.

    Args:
        f: a polynomial

    Format: input as coefficients, output as NTT
    """
    n = len(f)
    if stage == 1:
        print(n, end=" ")
    if n > 2:
        f0, f1 = split(f)
        f0_ntt = ntt(f0, 0)
        f1_ntt = ntt(f1, 0)
        f_ntt = merge_ntt([f0_ntt, f1_ntt])
    elif n == 2:
        f_ntt = [0] * n
        f_ntt[0] = (f[0] + sqr1 * f[1]) % q
        f_ntt[1] = (f[0] - sqr1 * f[1]) % q
    return f_ntt


def intt(f_ntt, stage=1):
    """Compute the inverse NTT of a polynomial.

    Args:
        f_ntt: a NTT of a polynomial

    Format: input as NTT, output as coefficients
    """
    n = len(f_ntt)
    if stage == 1:
        print(n, end=" ")
    if n > 2:
        f0_ntt, f1_ntt = split_ntt(f_ntt)
        f0 = intt(f0_ntt, 0)
        f1 = intt(f1_ntt, 0)
        f = merge([f0, f1])
    elif n == 2:
        f = [0] * n
        f[0] = (i2 * (f_ntt[0] + f_ntt[1])) % q
        f[1] = (i2 * inv_mod_q[1479] * (f_ntt[0] - f_ntt[1])) % q
    return f


def load_intt_coeffs(filename):
    with open(filename, 'r') as f:
        lines = f.readlines()
    return [int(line.strip(), 16) % q for line in lines]

twiddles = load_intt_coeffs('iNTT_coef.hex')

def intt_bufferfly_with_reverse(a, twiddles):
    n = len(a)
    a_intt = a.copy()
    twiddle_ptr = 0
    m = n

    while m > 1:
        m2 = m >> 1
        tmp = a_intt.copy()
        for k in range(0, n, m):
            for j in range(m2):
                if twiddle_ptr >= len(twiddles):
                    raise IndexError(f"Twiddle index {twiddle_ptr} out of range, twiddles length={len(twiddles)}")
                u = tmp[k + j]
                v = tmp[k + j + m2]
                w = twiddles[twiddle_ptr]
                a_intt[k + j] = (u + v) % q
                a_intt[k + j + m2] = (w * (u - v)) % q
                twiddle_ptr += 1  # 改成用完後才加
        a_intt = bit_reverse(a_intt, n)
        m >>= 1

    ninv = inv_mod_q[n]
    return [(val * ninv) % q for val in a_intt]


def intt_bufferfly(a):
    """Perform INTT using DIF operator + DIF butterfly pairing"""
    n = len(a)
    a_intt = a.copy()
    for s in range(n.bit_length() - 1, 0, -1):
        m = 1 << s
        m2 = m >> 1
        w_m = roots_dict_Zq[m]  # DIT 配對的 twiddle
        tmp = a_intt.copy()
        for k in range(0, n, m):
            for j in range(m2):
                u = tmp[k + j]
                v = tmp[k + j + m2]
                a_intt[k + j] = (u + v) % q
                a_intt[k + j + m2] = (inv_mod_q[w_m[j * 2]] * (u - v)) % q
        # 加入 bit-reverse：每一層都做
        a_intt = bit_reverse(a_intt, n)

    # 最後乘上 n 的逆
    ninv = inv_mod_q[n]
    a_intt = [(val * ninv) % q for val in a_intt]
    return a_intt


def add_zq(f, g):
    """Addition of two polynomials (coefficient representation)."""
    assert len(f) == len(g)
    deg = len(f)
    return [(f[i] + g[i]) % q for i in range(deg)]


def neg_zq(f):
    """Negation of a polynomials (any representation)."""
    deg = len(f)
    return [(-f[i]) % q for i in range(deg)]


def sub_zq(f, g):
    """Substraction of two polynomials (any representation)."""
    return add_zq(f, neg_zq(g))


def mul_zq(f, g):
    """Multiplication of two polynomials (coefficient representation)."""
    return intt(mul_ntt(ntt(f), ntt(g)))


def div_zq(f, g):
    """Division of two polynomials (coefficient representation)."""
    try:
        return intt(div_ntt(ntt(f), ntt(g)))
    except ZeroDivisionError:
        raise


# def adj(f):
#     """Ajoint of a polynomial (coefficient representation)."""
#     return intt(adj_ntt(ntt(f)))


def add_ntt(f_ntt, g_ntt):
    """Addition of two polynomials (NTT representation)."""
    return add_zq(f_ntt, g_ntt)


def sub_ntt(f_ntt, g_ntt):
    """Substraction of two polynomials (NTT representation)."""
    return sub_zq(f_ntt, g_ntt)


def mul_ntt(f_ntt, g_ntt):
    """Multiplication of two polynomials (coefficient representation)."""
    assert len(f_ntt) == len(g_ntt)
    deg = len(f_ntt)
    return [(f_ntt[i] * g_ntt[i]) % q for i in range(deg)]


def div_ntt(f_ntt, g_ntt):
    """Division of two polynomials (NTT representation)."""
    assert len(f_ntt) == len(g_ntt)
    deg = len(f_ntt)
    if any(elt == 0 for elt in g_ntt):
        raise ZeroDivisionError
    return [(f_ntt[i] * inv_mod_q[g_ntt[i]]) % q for i in range(deg)]


# def adj_ntt(f_ntt):
#     """Ajoint of a polynomial (NTT representation)."""
#     deg = len(f_ntt)
#     return [f_ntt[i].conjugate() for i in range(deg)]


"""This value is the ratio between:
    - The degree n
    - The number of complex coefficients of the NTT
While here this ratio is 1, it is possible to develop a short NTT such that it is 2.
"""
ntt_ratio = 1

import numpy as np


def bit_reverse(a, n: int):
    """Bit-reverse the input array."""
    bits = n.bit_length() - 1
    return [a[int(f"{i:0{bits}b}"[::-1], 2)] for i in range(n)]


def ntt_bufferfly(a):
    """Perform a single NTT butterfly operation."""
    n = len(a)
    a_ntt = bit_reverse(a, n)
    for s in range(1, n.bit_length()):
        m = 1 << s
        m2 = m >> 1
        w_m = roots_dict_Zq[m]
        tmp = a_ntt.copy()
        for k in range(0, n, m):
            for j in range(m2):
                u = tmp[k + j]
                v = (w_m[j * 2] * tmp[k + j + m2]) % q
                a_ntt[k + 2 * j] = (u + v) % q
                a_ntt[k + 2 * j + 1] = (u - v) % q
                # u = tmp[k + j]
                # v = (w_m[j * 2] * tmp[k + j + m2]) % q
                # a_ntt[k + j] = (u + v) % q
                # a_ntt[k + j + m2] = (u - v) % q
                # if not inverse:
                #     u = tmp[k + j]
                #     v = (w_m[j * 2] * tmp[k + j + m2]) % q
                #     a_ntt[k + 2 * j] = (u + v) % q
                #     a_ntt[k + 2 * j + 1] = (u - v) % q
                # else
                #     u = tmp[k + j]
                #     v = tmp[k + j + m2]
                #     a_ntt[k + 2 * j] = (u + v) % q
                #     a_ntt[k + 2 * j + 1] = (u - v) * inv_mod_q[w_m[j * 2]] % q
    # a_ntt = bit_reverse(a_ntt, n)
    return a_ntt


def get_ntt_m(n: int):
    """Get the NTT matrix for a given n."""
    bits: int = n.bit_length() - 1
    br: np.ndarray = np.zeros((n, n), dtype=np.int64)
    for i in range(n):
        br[i][int(f"{i:0{bits}b}"[::-1], 2)] = 1

    m_list: list[np.array] = []
    for s in range(1, n.bit_length()):
        m = 1 << (n.bit_length() - s)
        m2 = m >> 1
        mat: np.ndarray = np.zeros((n, n), dtype=np.int64)
        for i in range(m2):
            mat[2 * i][i] = 1
            mat[2 * i][i + m2] = roots_dict_Zq[m][2 * i]
            mat[2 * i + 1][i] = 1
            mat[2 * i + 1][i + m2] = roots_dict_Zq[m][2 * i + 1]
            # mat[i][i] = 1
            # mat[i][i + m2] = roots_dict_Zq[m][2 * i]
            # mat[i + m2][i] = 1
            # mat[i + m2][i + m2] = roots_dict_Zq[m][2 * i + 1]
        for i in range(0, n, m):
            mat[i : i + m, i : i + m] = mat[0:m, 0:m]
        m_list.append(mat)
    m_list.append(br)

    res: np.ndarray = np.eye(n, dtype=np.int64)
    for mat in m_list:
        res = res @ mat % q

    np.set_printoptions(linewidth=200)
    with open(f"ntt_matrix_{n}.txt", "w") as f:
        for i in range(len(m_list) - 1):
            f.write(f"{m_list[i]}\n@\n")
        f.write(f"{m_list[len(m_list) - 1]}\n=\n")
        f.write(f"{res}\n")

    return res


def get_ntt_hw_m(n: int, twiddle: np.ndarray):
    """Get the NTT matrix for a given n."""
    bits: int = n.bit_length() - 1
    br: np.ndarray = np.zeros((n, n), dtype=np.int64)
    for i in range(n):
        br[i][int(f"{i:0{bits}b}"[::-1], 2)] = 1

    m_list: list[np.array] = []
    m_list.append(br)
    for s in range(1, n.bit_length()):
        m = 1 << (n.bit_length() - s)
        m2 = m >> 1
        mat: np.ndarray = np.zeros((n, n), dtype=np.int64)
        for i in range(m2):
            mat[i][i] = 1
            mat[i][i + m2] = twiddle[(1 << (s - 1)) - 1 + i]
            mat[i + m2][i] = 1
            mat[i + m2][i + m2] = (q - twiddle[(1 << (s - 1)) - 1 + i]) % q
        for i in range(0, n, m):
            mat[i : i + m, i : i + m] = mat[0:m, 0:m]
        m_list.append(mat)
    m_list.append(br)

    res: np.ndarray = np.eye(n, dtype=np.int64)
    for mat in m_list:
        res = res @ mat % q

    np.set_printoptions(linewidth=200)
    with open(f"ntt_matrix_{n}.txt", "w") as f:
        for i in range(len(m_list) - 1):
            f.write(f"{m_list[i]}\n@\n")
        f.write(f"{m_list[len(m_list) - 1]}\n=\n")
        f.write(f"{res}\n")

    return res


def get_intt_m(n: int):
    """Get the NTT matrix for a given n."""
    bits: int = n.bit_length() - 1
    br: np.ndarray = np.zeros((n, n), dtype=np.int64)
    for i in range(n):
        # br[i][int(f"{i:0{bits}b}"[::-1], 2)] = inv_mod_q[n]
        br[i][int(f"{i:0{bits}b}"[::-1], 2)] = 1

    m_list: list[np.array] = []
    m_list.append(br)
    for s in range(1, n.bit_length()):
        m = 1 << s
        m2 = m >> 1
        mat: np.ndarray = np.zeros((n, n), dtype=np.int64)
        for i in range(m2):
            mat[i][2 * i] = 1
            mat[i][2 * i + 1] = 1
            mat[i + m2][2 * i] = inv_mod_q[roots_dict_Zq[m][2 * i]]
            mat[i + m2][2 * i + 1] = inv_mod_q[roots_dict_Zq[m][2 * i + 1]]
        for i in range(0, n, m):
            mat[i : i + m, i : i + m] = mat[0:m, 0:m]
        m_list.append(mat)

    res: np.ndarray = np.eye(n, dtype=np.int64)
    for mat in m_list:
        res = res @ mat % q

    np.set_printoptions(linewidth=200)
    with open(f"intt_matrix_{n}.txt", "w") as f:
        for i in range(bits):
            f.write(f"{m_list[i]}\n@\n")
        f.write(f"{m_list[bits]}\n=\n")
        f.write(f"{res}\n")

    return res


def readHex(file_name: str):
    res : list[int] = []
    with open(file_name, "r") as f:
        res = [int(line.strip(), 16) for line in f]
    res = np.array(res, dtype=np.int64)
    return res


def inv(x: int):
    return inv_mod_q[x]


if __name__ == "__main__":
    # with open("NTT_in.hex", "r") as f:
    #     input = [int(line.strip(), 16) for line in f]
    # with open("NTT_out.hex", "r") as f:
    #     output = [int(line.strip(), 16) for line in f]
    # assert ntt(input, 0) == output, "NTT computation does not match expected output"
    # np.random.seed(1)
    # n: int = 8
    # a: np.ndarray = np.random.randint(0, q, size=(n), dtype=np.int64)
    # # a: np.ndarray = np.array([0, 1, 0, 0])
    # a_ntt: np.ndarray = ntt(a, 0)
    # a_ntt_intt: np.ndarray = intt(a_ntt, 0)
    # assert np.array_equal(a, a_ntt_intt), "NTT and inverse NTT do not match"

    # ntt_m: np.ndarray = get_ntt_m(n)
    # a_ntt_m: np.ndarray = ntt_m @ a % q
    # assert np.array_equal(a_ntt, a_ntt_m), "NTT and matrix multiplication do not match"

    # intt_m: np.ndarray = get_intt_m(n)
    # assert np.array_equal(
    #     np.eye(n, dtype=np.int64), ntt_m @ intt_m % q
    # ), "NTT and inverse NTT matrices do not form an identity matrix"

    # # vfunc = np.vectorize(inv)
    # # assert np.array_equal(
    # #     vfunc(ntt_m.T) * inv_mod_q[n] % q, intt_m
    # # ), "inverse NTT matrices do not"

    # a_ntt_bufferfly: np.ndarray = ntt_bufferfly(a)
    # # print(a_ntt)
    # # print(a_ntt_bufferfly)
    # assert np.array_equal(a_ntt, a_ntt_bufferfly), "NTT and bufferfly NTT do not match"

    # Define a sample input array for testing
    # a = np.random.randint(0, q, size=(8), dtype=np.int64)

    # a_intt_new = intt_bufferfly_with_reverse(a)
    # assert np.array_equal(a, a_intt_new), "New intt (DIF+reverse) doesn't match original!"
    # print("✅ New intt (DIF+bit-reverse) matches original intt!")

    n = 1024
    np.random.seed(0)
    a: np.ndarray = readHex("NTT_in_tb.hex")
    a_ntt_golden: np.ndarray = readHex("NTT_out_tb.hex")
    
    # ntt_m: np.ndarray = get_ntt_m(n)
    
    twiddle: np.ndarray = readHex("NTT_coef.hex") * pow(R, -1, q) % q
    ntt_hw_m: np.ndarray = get_ntt_hw_m(n, twiddle)

    a_ntt_hw: np.ndarray = ntt_hw_m @ a % q
    a_ntt: np.ndarray = ntt(a, 0)
    
    assert np.array_equal(a_ntt, a_ntt_golden), "NTT golden and NTT computation do not match!"
    assert np.array_equal(a_ntt, a_ntt_hw), "NTT hardware matrix and NTT computation do not match!"
    
    with open("ntt_in.hex", "w") as f:
        f.write("\n".join(f"{x:08x}" for x in a) + "\n")
    with open("ntt_out.hex", "w") as f:
        f.write("\n".join(f"{x:08x}" for x in a_ntt) + "\n")

    # if np.array_equal(ntt_m, ntt_hw_m):
    #     print("✅ ntt_m is the same as ntt_hw_m!")
    # else:
    #     print("❌ ntt_m is not the same as ntt_hw_m!")
    # print(twiddle[0:10])

    # result_old = intt(a_ntt)
    # result_new = intt_bufferfly_with_reverse(a_ntt, twiddles)

    # if result_old == result_new:
    #     print("✅ 結果一致！")
    # else:
    #     print("❌ 結果不一致！")
    #     for i, (r1, r2) in enumerate(zip(result_old, result_new)):
    #         if r1 != r2:
    #             print(f"Mismatch at index {i}: {r1} != {r2}")
