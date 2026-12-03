<!-- md checked with VS Code's extension: Markdown Preview Github Styling-->

# Work with System RDL

Описание языка SystemRDL :
https://www.accellera.org/images/downloads/standards/systemrdl/SystemRDL_2.0_Jan2018.pdf </br>

Документация по работе с PeakRDL (Python генератор HDL кода из RDL описания) :
https://peakrdl.readthedocs.io/en/latest/index.html </br>

Документация по работе с модулем regblock PeakRDL
https://peakrdl-regblock.readthedocs.io/en/latest/index.html </br>

Скачать SV файл интерфейса AXI4Lite можно тут:
https://peakrdl-regblock.readthedocs.io/en/latest/cpuif/axi4lite.html </br>

Пример скрипта для генерации SV файлов из SystemRDL описания:
https://peakrdl-regblock.readthedocs.io/en/latest/api.html </br>

## Peak RDL: instruction for install 

**Install scrypt for Linux:**

python3 -m venv ./peakrdl </br>
source peakrdl/Scripts/activate </br>
pip install peakrdl </br>

**Install scrypt for Windows:**

python3 -m venv ./peakrdl </br>
peakrdl/Scripts/activate.bat </br>
pip install peakrdl </br>

*You may use VSCode terminal or git bash console*

## Peak RDL usage 

1) Скачать пример скрипта для генерации SV файлов по приведенной выше ссылке (или использовать приложенный файл generate.py)

2) Изменить скрипт:
    - в массиве input_files указать имя файла топ уровня (обязательно должен быть файл addrmap)
    - в функции exporter.export() указать путь к папке, в которую будут помещены сгенерированные файлы

3) Запустить скрипт для генерации SV файлов и проверить, появились ли они в папке назначения. В качестве примера можно использовать файл test_design.rdl

4) Скачать SV файл интерфейса AXI4Lite по ссылке, приведенной выше

5) Использовать сгенерированные SV файлы, а также файл интерфейса в RTL коде:
    - создать wrapper, в котором будет выполняться подключение сгенерированных файлов
    - подключить wrapper в проект

    *Пример wrapper для интерфейса APB приведен в файле regmap_example_wrapper.sv*

## Configurate regmaps with System RDL  

### 1) register configuration 

1.1 **Simple register installation**  

Simple register format:

    reg {
        name = "Simple register";
        desc = "Documentation of Simple register";
        field {
            <register user parameters>
        } <FIELD_NAME> [<field_width>];
    } <REGISTER_NAME> [<number_of_registers>] @0x<register_address>;

**Use of fields *name* and *desc* is encouraged !** 

Main register user parameters:

    1. sw : < r | w | rw > - access mode from software
    2. hw : < r | w | rw > - access mode from hardware

Eexamples:

1.1.1 Three simple registers with address: 0x0, 0x100, 0x200, wich containts signal wdth [DATA_WIDTH-1:0], that writes and reads from software and reads from hardware

    reg {
        name = "Simple register";
        desc = "Documentation of Simple register";
        field {
            sw = wr;      // write and read from software
            hw = r;       // read from hardware
        } TEST[DATA_WIDTH];
    } SIMPLE_REGISTER[3] @ 0x0 += 0x100;

1.1.2 Simple register with two bit signals and one signal [DATA_WIDTH-1:0], that reads from software and writes from hardware

    reg {
        name = "Simple register";
        desc = "Documentation of Simple register";
        field {
            sw = r;      // read from software
            hw = w;      // write from hardware
        } <FIELD_1_NAME> [0:0];
        field {
            sw = r;      // read from software
            hw = w;      // write from hardware
        } <FIELD_2_NAME> [1:1];
        field {
            sw = r;      // read from software
            hw = w;      // write from hardware
        } <FIELD_3_NAME> [DATA_WIDTH];
    } <REGISTER_NAME>;

1.1.3 Ten simple registers for 32bit complex numbers (with address = [0x0, 0x4, 0x8, ... , 0x20 , 0x24], that writes and reads from software and reads from hardware

    reg {
        name = "Simple register";
        desc = "Documentation of Simple register";
        field {
            desc = "Real part of complex signal";
            sw = wr;      // write and read from software
            hw = r;       // read from hardware
        } RE_PART[15:0];
        field {
            desc = "Imag part of complex signal";
            sw = wr;      // write and read from software
            hw = r;       // read from hardware
        } IM_PART[31:16];
    } SIMPLE_REGISTER[10];

1.2 **Register with hardware control set**  

Register user parameters for configurate user set:

    1. reset : hardware default reset, that comes from APB interface. 
                This reset defines in generate_regblock.py in lines 44-45. 
                User may define <defaul_reset_value>: value for the register, 
                when defaul resetsignal is asserted. For example:
                    reset = 0x0;
    2. we    : hardware write enable, that comes from user sheme to regmap
    3. hwclr : hardware user reset, that comes from user sheme to regmap
    4. woclr : write software one and clear (details in doc of SystemRDL p.49)
    5. swmod : assert when field is modified by software (written or read with a set or clear side effect).

Examples: 

    reg {
        name = "Register with hardware control set";
        desc = "Send data from hardware to software with 
                hardware default reset, user write enable
                and user reset";
        field {
            sw = r;
            hw = w;
            reset = 0x0; // defaul reset value 
            we;          // hardware write enable signal
            hwclr;       // hardware user reser
        } <FIELD_NAME>;
    } <REGISTER_NAME>;

User may change default reset from interface to user define hardware reset.
At first, needs to declare reset signal (details in doc of SystemRDL p.91).

    signal { 
        signalwidth=1;
        activehigh; 
        sync;
        } reset_stat;

    reg {
        name = "Register with hardware reset";
        desc = "Reset parameters: synchronious, active high";
        field {
            sw = rw;
            hw = w;
            reset = 0x0;
            resetsignal = reset_stat;
        } <FIELD_NAME>;
    } <REGISTER_NAME>;

1.3 **Status counter with hardware control set**  

Register user parameters for configurate status counter:

    1. counter      : counter configurate (details in doc of SystemRDL p.53)
    2. we           : hardware counter write enable
    3. incrsaturate : upper limit of counter

Example: 

    reg {
        name = "Simple counter";
        desc = "Counting strobs from hardware";
        field {
            counter;
            we;
            sw = r;
            hw = w;
            reset = 0x0;
            incrsaturate=(2**32)-1; // upper limit: 0xFFFFFFFF
        } <FIELD_NAME> [32];
    } <COUNTER_NAME>;

1.4 **One pulse signal (strob) from register space**  

For grnrtate ine pulse signal from register space use parameter *"singlepulse"*

Example: 

    reg {
        name = "Write enable register";
        desc = "Write signal for FIFO";
        field {
            sw = r;
            hw = w;
            reset = 0x0;
            singlepulse;
        } ENABLE;
    } FIFO_WRITE;

1.5 **Softwarte reset register**  

    reg {
        name = "Reset Set";
        desc = "Assert or deassert all reset signals of this block";
        field {
            desc = "
                Block Reset.
                [list]
                [*] 0x1 - reset is active
                [*] 0x0 - reset is inactive
                [/list]
            ";
            sw = rw;
            hw = r;
            reset = 0x1;
        } KILL [0:0];
    } RESET_SET;

### 2) regmap configuration 

All registers combined into regfile.

Example:

    regfile id_regfile #(
        bit IDN = 0x0,
        bit VER = 0x0
    ) {
        name = "ID";
        desc = "Identification Registers";
        reg {
            name = "Scratch Register";
            field {
                desc = "Can be read and written for testing purposes. Have no functional effect on block";
                sw = rw;
                hw = na;
                reset = 0x0;
            } SCRATCH [31:0];
        } SCRATCH;
        reg {
            name = "ID Register";
            field {
                desc = "Unique block identifier";
                sw = r;
                hw = na;
                reset = IDN;
            } ID [31:0];
        } BLOCK_ID;
        reg {
            name = "IP Version";
            field {
                desc = "IP version in SemVer format";
                sw = r;
                hw = na;
                reset = VER;
            } IP_VER [31:0];
        } IP_VERSION;
    };

### 3) Address map configuration (top level file of regspace)

All regfiles combined into addrmap.

Example:

    `include "id_regfile.rdl"
    `include "user_regfile.rdl"

    addrmap
    top_am
    #(
        bit IDN      = 0x0,
        bit VER      = 0x0,
        bit NUM_REGS = 10
    )
    {
        name = "CIC Filter Register Space";

        id_regfile   #(.IDN(IDN), .VER(VER)) ID        @ 0x0   ; // base address = 0x0
        user_regfile #(.NUM_REGS(NUM_REGS))  USER_REGS @ 0x100 ; // base address = 0x100

        ID->sd_region_size = 0x100;        // full block size
        USER_REGS->sd_region_size = 0x100; // full block size

    };