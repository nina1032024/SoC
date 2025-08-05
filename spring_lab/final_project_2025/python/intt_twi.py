def bit_reverse(n, bits):
    """對 n 做 bits 位元的 bit reverse"""
    reversed_n = 0
    for i in range(bits):
        if (n >> i) & 1:
            reversed_n |= 1 << (bits - 1 - i)
    return reversed_n

def bit_reverse_groups(hex_list):
    """對每個 2^k 大小的 group 做 bit reverse"""
    result = hex_list[:]  # 複製一份
    start = 0
    group_size = 512
    while group_size >= 1:
        group = result[start:start + group_size]
        bits = group_size.bit_length() - 1  # 例如512 -> 9 bits
        reordered = [None] * group_size
        for i in range(group_size):
            rev_idx = bit_reverse(i, bits)
            reordered[rev_idx] = group[i]
        result[start:start + group_size] = reordered
        start += group_size
        group_size //= 2
    return result

def read_hex_file(filename):
    """讀入檔案，每行一個 16 進位數字"""
    with open(filename, 'r') as f:
        lines = f.readlines()
    hex_list = [line.strip() for line in lines if line.strip()]
    assert len(hex_list) == 1023, "輸入檔案必須有 1023 行"
    return hex_list

def write_hex_file(filename, hex_list):
    """將結果寫入檔案，每行一個十六進位數字"""
    with open(filename, 'w') as f:
        for item in hex_list:
            f.write(f"{item}\n")

# 主程式
if __name__ == "__main__":
    input_file = "intt_cof.txt"     # 你輸入的檔案名
    output_file = "intt_cof_after.txt"   # 你想輸出的檔案名

    hex_data = read_hex_file(input_file)
    reordered_data = bit_reverse_groups(hex_data)
    write_hex_file(output_file, reordered_data)

    print(f"已完成寫入至 {output_file}")
