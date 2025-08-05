def bit_reverse_index(n, bits):
    """回傳 n 的 bit reverse 結果（bits 位）"""
    r = 0
    for i in range(bits):
        if (n >> i) & 1:
            r |= 1 << (bits - 1 - i)
    return r

def bit_reverse_reorder(input_file, output_file):
    with open(input_file, "r") as f:
        lines = [line.strip() for line in f if line.strip()]
    
    N = len(lines)
    bits = N.bit_length() - 1  # 例如 1024 => 10 bits

    reordered = [None] * N
    for i in range(N):
        ri = bit_reverse_index(i, bits)
        reordered[ri] = lines[i]

    with open(output_file, "w") as f:
        f.write("\n".join(reordered))

if __name__ == "__main__":
    bit_reverse_reorder("input.txt", "output.txt")
