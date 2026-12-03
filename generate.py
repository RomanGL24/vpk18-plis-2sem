import subprocess
import sys
import os

def main():
    if not os.path.exists("dsp_regs.rdl"):
        print("ОШИБКА: Файл dsp_regs.rdl не найден в текущей папке!")
        sys.exit(1)

    print("Запуск генерации SystemVerilog через PeakRDL...")
    
    command = [
        "peakrdl", "regblock", 
        "dsp_regs.rdl", 
        "-o", ".", 
        "--cpuif", "axi4-lite"
    ]

    result = subprocess.run(command, capture_output=True, text=True)

    if result.returncode == 0:
        print("=========================================")
        print("УСПЕХ! Генерация завершена.")
        print("Созданы файлы: dsp_regs.sv и dsp_regs_pkg.sv")
        print("=========================================")
    else:
        print("=========================================")
        print("ОШИБКА ПРИ ГЕНЕРАЦИИ:")
        print(result.stderr)
        print("=========================================")
        sys.exit(1)

if __name__ == "__main__":
    main()