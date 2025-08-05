def hex_to_montgomery(hex_input, Q=12289, R=65536):
    """將單一 hex 整數轉為 Montgomery form"""
    a = int(hex_input, 16)
    return (a * R) % Q

def convert_file_to_montgomery(input_file, output_file, Q=12289, R=65536):
    with open(input_file, 'r') as infile, open(output_file, 'w') as outfile:
        for line in infile:
            line = line.strip()
            if not line:
                continue  # 跳過空行
            try:
                # 確保格式為0xXXXX或XXXX皆可
                hex_val = line if line.startswith("0x") else "0x" + line
                mont_val = hex_to_montgomery(hex_val, Q, R)
                outfile.write(f"{mont_val:04x}\n")  # 輸出為4位十六進位
            except ValueError:
                print(f"無法處理的輸入: {line}")

# 🧪 使用範例
input_filename = "input_hex.txt"     # 輸入檔案，每行一個16bit hex數字
output_filename = "output_mont.txt"  # 輸出檔案，每行一個16bit Montgomery轉換後的hex

convert_file_to_montgomery(input_filename, output_filename)
