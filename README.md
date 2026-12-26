# Điều khiển tốc độ động cơ DC bằng xung PWM trên FPGA (cấu hình VIO)

> **Học phần:** Thực tập cơ sở 2 (TTCS2) — Bộ môn Điện tử máy tính, Học viện Kỹ thuật Mật mã  
> **Sinh viên thực hiện:** Nguyễn Trọng Thi — **Mã SV:** `DT070244` — **Lớp:** `C8D7`  
> **Phần cứng & Phần mềm:** Digilent Arty A7-35T (`xc7a35ticsg324-1L`) | Vivado 2022.2 | Mạch cầu H L298N | Động cơ DC 12V

Dự án thiết kế mạch tạo xung PWM thuần phần cứng bằng ngôn ngữ VHDL (tần số cố định **1 kHz** từ xung nhịp hệ thống **100 MHz**), điều chỉnh hệ số chu kỳ làm việc (**Duty Cycle `0`–`100%`**, bước `1%`) theo thời gian thực qua giao tiếp USB/JTAG bằng lõi IP **VIO**, giám sát tín hiệu nội bộ bằng **ILA**, và xuất xung ra chân `G13` (Pmod JA) để điều khiển tốc độ động cơ DC qua mạch cầu H **L298N**.

---

## Mục lục

1. [Sơ đồ liên kết các khối](#sơ-đồ-liên-kết-các-khối)
2. [Chức năng các khối chính](#chức-năng-các-khối-chính)
3. [Cấu trúc thư mục](#cấu-trúc-thư-mục)
4. [Ánh xạ chân và đấu nối phần cứng](#ánh-xạ-chân-và-đấu-nối-phần-cứng)
5. [Kết quả mô phỏng, Timing và thực nghiệm](#kết-quả-mô-phỏng-timing-và-thực-nghiệm)
6. [So sánh kiến trúc với `pwm_core` (Lab 9)](#so-sánh-kiến-trúc-với-pwm_core-lab-9)
7. [Hướng dẫn chạy nhanh trên kit Arty A7-35T](#hướng-dẫn-chạy-nhanh-trên-kit-arty-a7-35t)
8. [Báo cáo PDF & Video demo](#báo-cáo-pdf--video-demo)

---

## Sơ đồ liên kết các khối

```mermaid
flowchart LR
    PC["Vivado Hardware Manager<br/>(Máy tính)"]
    subgraph FPGA["FPGA Digilent Arty A7-35T (xc7a35ticsg324-1L)"]
        VIO["vio_0<br/>(Virtual I/O)"]
        PWM["pwm_generator.vhd<br/>100 MHz -> PWM 1 kHz"]
        ILA["ila_0<br/>(Logic Analyzer)"]
    end
    L298N["Mạch cầu H L298N<br/>+ Nguồn ngoài 12V"]
    MOTOR["Động cơ DC"]

    PC <-->|"USB / JTAG"| VIO
    PC <-->|"USB / JTAG"| ILA
    VIO -->|"probe_out0[7:0]<br/>(duty: 0-100)"| PWM
    VIO -.->|"probe0[7:0]"| ILA
    PWM -->|"pwm_out<br/>(G13 / Pmod JA)"| L298N
    PWM -.->|"probe1[0:0]"| ILA
    L298N -->|"OUT1, OUT2"| MOTOR
```

---

## Chức năng các khối chính

- **`pwm_generator.vhd` (tự viết bằng VHDL):** Sử dụng bộ đếm modulo từ `0` đến `99999` chia xung nhịp `100 MHz` xuống xung PWM cố định `1 kHz` ($T_{\text{PWM}} = 1\text{ ms}$). Chuyển đổi `duty[7:0]` (chuẩn `NUMERIC_STD`, cạnh lên `rising_edge`) sang ngưỡng so sánh `duty_val = duty * 1000`. Khi `duty = 0`, ngõ ra giữ mức `'0'` tuyệt đối không sinh xung gai; với `duty` từ `101`–`255` tự bão hòa ở mức cao `100%`.
- **`vio_0` (Xilinx Virtual Input/Output):** 0 kênh ngõ vào, 1 kênh ngõ ra `probe_out0[7:0]` gửi trực tiếp giá trị phần trăm tốc độ từ máy tính xuống chip FPGA theo thời gian thực qua JTAG.
- **`ila_0` (Xilinx Integrated Logic Analyzer):** 2 kênh đo (`probe0[7:0]` nối vào `duty`, `probe1[0:0]` nối vào `pwm_out`) để chụp và xác thực tín hiệu nội bộ bên trong FPGA.
- **`design_1_wrapper.vhd`:** File HDL wrapper do Vivado sinh tự động từ Block Design `design_1`, đưa 2 cổng ngoài cùng `clk` và `pwm_out` ra nối với `pinout.xdc`.

---

## Cấu trúc thư mục

```text
TTCS2_PWM_Dieu_khien_toc_do_dong_co_dc_VIO/
├── constraints/
│   └── pinout.xdc               # Ràng buộc chân E3 (clk 100 MHz), G13 (pwm_out)
├── docs/
│   ├── bao_cao_pwm_dc_fpga.pdf  # Báo cáo tổng hợp chi tiết đề tài
│   └── images/                  # Ảnh chụp Vivado, mô phỏng, Timing, VIO/ILA và mạch thật
├── rtl/
│   ├── pwm_generator.vhd        # Lõi tạo xung PWM 1 kHz viết bằng VHDL
│   └── design_1_wrapper.vhd     # Top wrapper sinh từ Block Design design_1
├── scripts/
│   └── design_1.tcl             # Script Tcl tái tạo lại toàn bộ Block Design (vio_0, ila_0)
├── sim/
│   └── tb_pwm_generator.vhd     # Testbench mô phỏng ở các mức duty 0%, 25%, 75%, 100%
├── .gitignore                   # Bỏ qua file tạm của Vivado, giữ lại .bit và .ltx
├── README.md                    # Tài liệu hướng dẫn và tổng hợp kết quả
├── design_1_wrapper.bit         # Tệp bitstream biên dịch sẵn (2.08 MB)
└── design_1_wrapper.ltx         # Tệp debug probes đi kèm cho VIO/ILA (6.95 KB)
```

---

## Ánh xạ chân và đấu nối phần cứng

### 1. Ràng buộc chân trên FPGA (`constraints/pinout.xdc`)

| Tín hiệu | Chân FPGA | Vị trí trên Arty A7-35T | Chuẩn mức logic | Ghi chú |
| :--- | :---: | :--- | :---: | :--- |
| `clk` | `E3` | Xung nhịp nội hệ thống | `LVCMOS33` | Chu kỳ `10.00 ns` (`100 MHz`) |
| `pwm_out` | `G13` | Pmod JA — Pin 1 (hàng trên, cột 1) | `LVCMOS33` | Xuất PWM `1 kHz` tới `ENA` của L298N |

### 2. Đấu nối Arty A7-35T ↔ L298N ↔ Động cơ DC

- **`G13` (Pmod JA — hàng trên, cột 1 gần nút đỏ `PROG`)** nối vào **`ENA`** của L298N *(đã rút bỏ nắp jumper đen trên `ENA`)*.
- **`GND` (Pmod JA — cột thứ 5 tính từ nút `PROG` sang)** nối chung với cọc **`GND`** trên L298N và cực âm `-` của nguồn ngoài `12V` *(không cắm nhầm vào cột thứ 6 là `VCC 3.3V`)*.
- **`IN1`** nối cố định cọc **`5V`**, **`IN2`** nối cố định cọc **`GND`** (chạy 1 chiều cố định); giữ nguyên nắp jumper **`5V Enable`**.
- Nguồn ngoài **`12V`** cấp vào cọc `12V` và `GND`; hai đầu động cơ DC đấu vào **`OUT1`** và **`OUT2`**.

---

## Kết quả mô phỏng, Timing và thực nghiệm

### 1. Tổng hợp phân tích thời gian (`timing_1` — chip `xc7a35ticsg324-1L`)

Thiết kế đạt toàn bộ ràng buộc thời gian (*All user specified timing constraints are met*, **0 lỗi**):

| Hạng mục | Chỉ số tồi nhất | Tổng độ lệch | Số điểm lỗi | Trạng thái |
| :--- | :---: | :---: | :---: | :---: |
| **Setup** | `WNS = 2.351 ns` | `TNS = 0.000 ns` | `0 / 3949` | Đạt |
| **Hold** | `WHS = 0.049 ns` | `THS = 0.000 ns` | `0 / 3933` | Đạt |
| **Pulse Width** | `WPWS = 3.750 ns` | `TPWS = 0.000 ns` | `0 / 2273` | Đạt |

Ước tính chu kỳ nhỏ nhất và tần số hoạt động cực đại ($F_{\max}$) với chu kỳ ràng buộc $T_{\text{clk}} = 10.000\text{ ns}$:

$$T_{\min} = T_{\text{clk}} - \text{WNS} = 10.000 - 2.351 = 7.649\text{ ns}$$

$$F_{\max} = \frac{1000}{T_{\min}} = \frac{1000}{7.649} \approx 130.74\text{ MHz}$$

*(Lưu ý kỹ thuật: Báo cáo tổng thể gồm 2 miền clock là clock hệ thống `100 MHz` và clock JTAG của `vio_0`/`ila_0`; để so sánh độc lập giữa các kiến trúc cần kiểm tra riêng hàng `Intra-Clock Paths` của clock `100 MHz`.)*

### 2. Kiểm chứng mô phỏng Behavioral Simulation (`sim/tb_pwm_generator.vhd`)

Chạy mô phỏng `10 ms` (Radix `Unsigned Decimal`), mỗi mức `duty` giữ `2 ms`:
- `duty = 0`: `pwm_out` giữ mức `'0'` liên tục.
- `duty = 25`: `pwm_out` mức cao `0.25 ms` / mức thấp `0.75 ms` (`25%`).
- `duty = 75`: `pwm_out` mức cao `0.75 ms` / mức thấp `0.25 ms` (`75%`).
- `duty = 100`: `pwm_out` giữ mức `'1'` liên tục.

### 3. Hình ảnh kết quả

**Sơ đồ khối Block Design (`design_1`):**
![Block Design](docs/images/block_design.png)

**Kết quả mô phỏng dạng sóng (`10 ms`):**
![Mô phỏng Behavioral Simulation](docs/images/simulation.png)

**Báo cáo Design Timing Summary:**
![Timing Summary](docs/images/timing_summary.png)

**Điều khiển trên VIO (`hw_vio_1`) và kiểm tra sóng nội bộ trên ILA (`hw_ila_1`):**
![VIO và ILA](docs/images/vio_ila.png)

**Đấu nối phần cứng thực tế (Arty A7-35T – L298N – Động cơ DC):**
![Phần cứng thực tế](docs/images/hardware_setup.jpg)

### 4. Ghi nhận gỡ lỗi thực tế

- Khi đặt `duty = 20`, động cơ chưa quay do ma sát tĩnh hộp số lớn hơn công suất trung bình ở mức `20%`; nâng mức `duty` lên `50`–`100` (đã xác thực `duty = 50`, `pwm_out = 1` trên `hw_ila_1`) động cơ quay ổn định và tăng tốc rõ rệt theo giá trị nhập.

---

## So sánh kiến trúc với `pwm_core` (Lab 9)

| Tiêu chí | `pwm_generator` (Đề tài này) | `pwm_core` (Lab 9) |
| :--- | :--- | :--- |
| **Kiến trúc bộ đếm** | Bộ đếm modulo (`0` đến `99999`) | Bộ cộng dồn pha (NCO 32-bit, tràn ở $2^{32}$) |
| **Thư viện VHDL** | `STD_LOGIC_1164` + `NUMERIC_STD` | Trộn cả `STD_LOGIC_UNSIGNED` (cũ) và `NUMERIC_STD` |
| **Cạnh xung clock** | Cạnh lên (`rising_edge(clk)`) | Cạnh xuống (`clk'event and clk = '0'`) |
| **Tần số PWM (100 MHz)** | Cố định `1 kHz` | Chỉnh động theo `period`: $f = f_{\text{clk}} \cdot \text{period} / 2^{32}$ |
| **Độ phân giải `duty`** | `0`–`100` (nhập trực tiếp phần trăm) | 32-bit ($2^{32}$ mức) |
| **Hành vi khi `duty = 0`** | Giữ `'0'` tuyệt đối (so sánh `<`) | Có thể lóe xung gai 1 nhịp clock (so sánh `<=`) |
| **Flip-Flop ước tính** | ~18 FF | ~97 FF |

---

## Hướng dẫn chạy nhanh trên kit Arty A7-35T

1. Đấu nối Arty A7-35T với L298N, động cơ DC và nguồn ngoài `12V`; cắm cáp USB từ kit vào máy tính.
2. Mở **Vivado Hardware Manager** → **Open Target** → **Auto Connect**.
3. Nhấp chuột phải vào `xc7a35t_0` → **Program Device...**, chọn đồng thời **`design_1_wrapper.bit`** và **`design_1_wrapper.ltx`**, sau đó nhấn **Program**.
4. Mở tab **`hw_vios`**, nhấn dấu **`+`** (*Add Probes*) → chọn bus `design_1_i/vio_0_probe_out0[7:0]` → chuột phải chọn **Radix** → **Unsigned Decimal**.
5. Nhập lần lượt giá trị `0`, `20`, `50`, `70`, `100` rồi nhấn **Enter** để điều khiển tốc độ động cơ. Mở tab **`hw_ila_1`** → nhấn **Run Trigger Immediate** để chụp kiểm tra tín hiệu nội bộ.

*(Để tái tạo lại Block Design từ đầu trên Vivado 2022.2: tạo project chọn chip `xc7a35ticsg324-1L`, thêm `rtl/pwm_generator.vhd`, `constraints/pinout.xdc`, `sim/tb_pwm_generator.vhd`, sau đó mở **Tcl Console** chạy lệnh `source scripts/design_1.tcl`.)*

---

## Báo cáo PDF & Video demo

- **Báo cáo chi tiết (PDF):** [`docs/bao_cao_pwm_dc_fpga.pdf`](docs/bao_cao_pwm_dc_fpga.pdf)
- **Video demo vận hành thực tế:** Chưa đính kèm — cập nhật đường dẫn Google Drive hoặc YouTube tại đây sau khi quay xong.
