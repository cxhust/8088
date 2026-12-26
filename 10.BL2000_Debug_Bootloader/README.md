# BL2000 调试监控程序 (BDM) V1.0

BL2000 8088 单板机的 ROM 驻留程序：**Bootloader + 调试监控程序**。
在原 `boot2022.asm`（只能串口下载后跳转）的基础上，增加寄存器/内存查看修改、
断点、单步、端口读写、数据块操作、Intel HEX 装载、硬件自检等功能，上电后进入
`BDM>` 命令提示符。

- 硬件：8088 CPU / 32KB RAM（0000-7FFF）/ 64KB ROM（F0000-FFFFF）/ PC16550 串口
- 通信：9600 bps，8N1（18.432MHz，分频 120）
- 镜像：`bdm.bin` 65525 字节，代码 0x0000-0x154A，0xFFF0 处 `EA 00 00 00 F0`
- 命令：`? R D E F M S H G T P L B I O V`（16 条）+ 板上 NMI 键紧急停机

## 快速开始

```bat
make.bat            :: 或 python build.py
                    :: bdm_utf8.asm(UTF-8) -> bdm.asm(GBK) -> bdm.bin + bdm.lst
```

把 `bdm.bin` 按原 bootloader 的方式烧进 64KB ROM，串口 9600-8N1 连接后复位，
即可看到 `BDM>` 提示符。

典型用法：

```
BDM>B                    ; 接收 .bin 到 2000H, 以连续 4 个 55H 结束
BDM>L                    ; 或接收 Intel HEX
BDM>D 2000 20            ; 检查装载结果
BDM>G 2007               ; 从 2000H 运行, 在 2007H 下断点
BDM>T                    ; 单步
BDM>P =2007              ; 越过 CALL
（运行中按板上 NMI 键）  ; 随时停机, 现场保留
```

老工程（`org 2000h` 但按 01F0 段编址）运行前先还原环境：

```
R DS 01F0 / R ES 01F0 / R SS 01F0 / R SP 5FFF
G =01F0:0100 01F0:010A
```

## 文件说明

| 文件 | 说明 |
|---|---|
| `bdm_utf8.asm` | 源码母本（UTF-8，便于编辑器阅读修改） |
| `bdm.asm` | 由母本转出的 GBK 源码，供 NASM 汇编（串口中文不乱码） |
| `bdm.bin` | 64KB ROM 镜像，直接烧写 |
| `bdm.lst` | NASM 汇编列表，可查任意地址对应的指令 |
| `build.py` / `make.bat` | 一键构建 |
| `bin2hex.py` | bin → Intel HEX（16 字节/行，供 L 命令使用） |
| `BL2000_调试监控程序使用说明_V1.0.pdf` | **完整说明书**：命令参考、实现原理、烧写、bring-up 12 步、限制与 FAQ |
| `demo/` | 演示程序 `demo_g.asm/.bin/.hex`（断点/单步用）、`led_flow.asm/.bin/.hex`（8 位 LED 流水灯，端口 0000H）+ 调试会话实录 `session.txt` |
| `tools/` | Unicorn 8088 仿真环境 `emu.py`、回归脚本 `test_all.py`、流水灯验证 `test_led.py`、兼容性验证 `test_compat.py`、文档生成 `make_manual.py` |

## 注意

- 源码头部 `CPU 8086` 不能删：否则 NASM 会生成 386 的 `0F 8x` 远条件跳转，8088 上执行错乱。
  远处的条件跳转一律用自定义宏 `JG 条件, 目标`。
- 中文提示必须 GBK 编码进 ROM，否则串口终端乱码；改代码请改 `bdm_utf8.asm` 再跑 `build.py`。
- 用户程序不要占用 `0000:0400-05FF`（变量区）与 `0600-1FFE`（监控栈），
  也不要改写 INT1/INT2/INT3 向量，否则断点、单步、NMI 停机失效。
- 监控程序只能按 0000H-FFFFH 线性地址访问内存，ROM 区（F0000H 以上）无法用 D/E/G 直接读写，
  原因见说明书 5.6 节。
