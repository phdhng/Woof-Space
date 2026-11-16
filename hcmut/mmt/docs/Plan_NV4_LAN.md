# Plan NV4 (Người 4) — Mô phỏng LAN, chủ file .pkt chính

Nguồn:

- [Google Doc báo cáo chung "Mạng máy tính 2"](https://docs.google.com/document/d/1vCfclpb5YxXOJT1NiK8R5J7U4sMHX6taqOnC5LSp27k/edit?tab=t.q9i8a9jgzud4):
  phân công, quy ước đặt tên, Ch.1–4 đã viết, tab NV4 còn trống (Ch.5 viết thẳng vào đây). Đọc bản online, không dùng bản
  tải về. Bảng 2.2.2 (SSID–VLAN) và 2.6.1–2.6.3 (quy tắc IP, VLAN, link /30) là nguồn chính thức cho LAN.

Trong thư mục `HCMUT/Mạng máy tính/btl2` (symlink `hcmut/mmt/repos/btl2`):

- `HospitalNet_VLAN_IP_Plan.xlsx`: VLAN_IP, IP_Tinh, WAN_Link, **QuyetDinh** (40 quyết định đã chốt),
  **PacketTracer_AnhXa** (model PT), **TestCase**, ChinhSach, NAT_Public.
- Thư mục `MMT2 - NETWORK DESIGN ...`: `HospitalNet_WAN_TV3.pkt` + `config router/*.txt` (Người 3),
  `Phần 5.docx` (Người 5), sơ đồ Physical/Logical/WiFi/Cabling (Người 2).

Deadline nhóm: **nộp 15/11, xong nội bộ 14/11**. Từ tối 11/11 còn khoảng 3 ngày làm.

## 1. Phạm vi của NV4

| Đầu ra | Dùng cho |
|---|---|
| `HospitalNet_LAN_<tên>.pkt` (LAN Main + DBP + BHTQ) | Người 3 nối WAN, Người 5 áp ACL và test |
| `HospitalNet_v01_<ngày>.pkt` (LAN + WAN ghép), chỉ NV4 tăng số `v` | Bản nộp `Group<số>_HospitalNet.pkt` |
| Ảnh Ch.5: `show vlan brief`, ping inter-VLAN, `show standby brief`, `show etherchannel summary`, `show spanning-tree`, IP PC nhận DHCP, IP server, Wi-Fi Guest, topo DBP/BHTQ | Ch.5 |
| `<TÊN THIẾT BỊ>.txt` cho mọi switch | Phụ lục A.2 |
| Ch.5 (5.1 → 5.8) | Báo cáo |

Không thuộc NV4: router WAN/ISP/INET, OSPF giữa site, NAT, VPN (Người 3); rule firewall, ACL, SSH, port security,
chạy 6 bài test (Người 5); thiết kế camera (Người 1). NV4 chừa sẵn cổng, IP, VLAN cho các phần đó.

## 2. Những gì đã chốt trong Excel (QuyetDinh) mà LAN phải theo

| # QuyetDinh | Nội dung | Ảnh hưởng tới LAN |
|---|---|---|
| 8, 22 | Gateway VLAN 20 (SERVER) và 30 (DMZ) là VIP `.1` trên cặp MAIN-FW-01/02 (VRRP), FW-01 `.2`, FW-02 `.3`. Firewall routed, chạy OSPF với core và router | Core **không** tạo SVI 20, 30. Core nối FW bằng routed port /30 |
| 9 | Main có 2 router: RTR-01 (ISP1 + WAN DBP), RTR-02 (ISP2 + WAN BHTQ), mỗi router nối cả 2 FW | Đường ra ngoài của LAN Main: core → FW → RTR |
| 6 | Site phụ: link RTR ↔ CORE là L3 /30 `10.255.2.0/30`, `10.255.3.0/30` (RTR `.1`, CORE `.2`), không đi qua VLAN 10 | `<SITE>-CORE-01` có routed port `.2/30` tới router |
| 30 | DHCP chạy trên `MAIN-SRV-DC 10.1.20.17`, `DBP-SRV-DC 10.2.20.11`, `BHTQ-SRV-DC 10.3.20.11`; SVI dùng `ip helper-address` | Không dùng pool IOS trên core |
| 12 | AP nằm trong VLAN 10, nhận DHCP `.100–.250`, DHCP có option chỉ tới WLC | Pool VLAN 10 trên SRV-DC có trường WLC address |
| 35 | Wi-Fi chỉ có SSID `HOSPITAL-GUEST` → VLAN 40. Không có SSID nhân viên | Chỉ demo Guest |
| 4, 16, 25 | WLC, NMS cắm thẳng vào core; MAIN-NVR-01 2 link LACP lên MAIN-CORE-02 | Cổng trên core |
| 26 | Mỗi tủ tầng 2 uplink lên DS (LACP), DS → core tối thiểu 2 đường | EtherChannel AS ↔ DS và DS ↔ core |
| 37 | ACL giữa VLAN người dùng (lâm sàng tự do, ADMIN ↔ FINANCE, IT vào tất cả) | Người 5 viết, áp lên SVI của core |

Model PT (PacketTracer_AnhXa): core và DS `3650-24PS`, access `2960-24TT` (1 switch đại diện 1 stack),
switch server/DMZ `3650-24PS` hoặc `2960-24TT`, FW `ASA 5506-X`, WLC `WLC-3504/2504/WLC-PT` + `LAP-PT`, server `Server-PT`,
camera `Webcam` (tùy chọn) + NVR `Server-PT`. GPON, IPS, HA FortiGate không mô phỏng.

## 3. Lệch giữa file đã dựng và Excel — cần xử lý khi ghép

| # | File đang có | Excel / quyết định | Việc cần làm | Ai |
|---|---|---|---|---|
| L1 | `MAIN-CORE-TEST` nối thẳng RTR-01 (`10.255.1.2`) và RTR-02 (`10.255.1.6`), có SVI VLAN 30. Ch.4 mục 4.4 đã ghi rõ CORE-TEST chỉ thay tạm cho cụm core + firewall | `10.255.1.0/30` là RTR-01 ↔ **FW-01**; core nối FW chứ không nối router | Khi ghép: bỏ CORE-TEST, đặt FW-01 vào chỗ đó (`10.255.1.2`). Sau ghép, Người 3 chụp lại ảnh OSPF neighbor (Hình 4.1, 4.2, 4.9) vì láng giềng đổi từ core kiểm thử sang firewall | NV4, Người 3 |
| L2 | RTR-02 G0/2 = `10.255.1.5` | RTR-02 ↔ FW-01 là `10.255.1.28/30` (RTR `.29`), RTR-02 ↔ FW-02 `.32/30` (`.33`), RTR-01 ↔ FW-02 `.24/30` (`.25`) | Đổi IP RTR-02, thêm cổng RTR ↔ FW-02, sửa `network` OSPF | Người 3 |
| L3 | DBP/BHTQ-RTR-01 G0/0 = `10.x.10.6/24` (đi qua VLAN 10; Ch.4 ghi là "mạng kiểm thử") | `10.255.2.0/30`, `10.255.3.0/30`, RTR `.1` (QuyetDinh #6, Bảng 2.6.3) | Đổi IP G0/0, thêm `network 10.255.x.0 0.0.0.3` | Người 3 |
| L4 | — | Bảng 2.6.3 (Ch.2 đã viết) và sơ đồ logic ghi `MAIN-CORE-01 ↔ MAIN-CORE-02` là L3 `10.255.1.16/30` | Giữ đúng L3 /30 như báo cáo, không đổi chương của Người 2. HSRP và VLAN vẫn thông L2 giữa 2 core qua DS-A, DS-B (STP chặn 1 nhánh). Nếu PT cho thì làm Port-channel L3 2 cổng, không thì 1 link | NV4 |
| L5 | ACL trong `Phần 5.docx` dùng `10.1.40.0 0.0.0.255`, `10.1.50.0 0.0.0.255` | VLAN 40, 50 ở Main là **/23** | Wildcard phải là `0.0.1.255`, nếu không nửa dải `.41.x`/`.51.x` lọt ACL | Người 5 |
| L6 | Test T5 trong `Phần 5.docx`: GUEST-PC → HIS `10.1.20.11` | Sheet TestCase: GUEST-LAPTOP-01 → MAIN-PC-A101 | Thống nhất 1 kịch bản (có thể test cả 2) | Người 5 |
| L7 | Router dùng 2911 + serial | AnhXa ghi ISR 4331 / PT8200, link Gig | Không ảnh hưởng LAN, chỉ cần cùng bản PT | Người 3 |

## 4. Topo cần dựng

### 4.1 Main Site (10.1.x.x)

```
     MAIN-RTR-01 (ISP1, WAN DBP)        MAIN-RTR-02 (ISP2, WAN BHTQ)      <- Người 3
            |          \               /          |
            |           \             /           |
       MAIN-FW-01 (ASA) ──── HA ──── MAIN-FW-02 (ASA)                     <- đặt thiết bị: NV4, rule: Người 5
        |   |   \                     /   |   |
        |   |    SW-SRV-01/02 (VLAN 20) ── 10 server MAIN-SRV-*
        |   |    SW-DMZ-01/02 (VLAN 30) ── 5 server MAIN-DMZ-*
        |   |                             |
   MAIN-CORE-01 ══ L3 10.255.1.16/30 ══ MAIN-CORE-02 ── MAIN-NVR-01 (Po 2 link, VLAN 50)
     |  WLC, NMS    \\              //       |
     ║               \\            //        ║
  MAIN-DS-A  (Po lên mỗi core)    MAIN-DS-B
     ║ Po x5                          ║ Po x5
  MAIN-AS-A1..A5                   MAIN-AS-B1..B5
```

Link core ↔ FW (WAN_Link): CORE-01 `10.255.1.6` ↔ FW-01 `.5`; CORE-02 `10.255.1.10` ↔ FW-01 `.9`;
CORE-01 `10.255.1.13` ↔ FW-02 `.14`; CORE-02 `10.255.1.21` ↔ FW-02 `.22`. HA FW-01 `10.255.1.37` ↔ FW-02 `.38`.
Core ↔ core: CORE-01 `10.255.1.17` ↔ CORE-02 `10.255.1.18`.

Bố trí phòng ban theo tầng (đề xuất, khớp tên PC trong TestCase: `MAIN-PC-A101/A102` VLAN 110, `MAIN-PC-A201` VLAN 120):

| Tầng | Tòa A | Tòa B |
|---|---|---|
| 1 | DOCTOR 110 (A101, A102) | ADMIN 100, FINANCE 160 (`MAIN-PC-F101`) |
| 2 | NURSE 120 (A201) | DOCTOR 110 |
| 3 | LAB 130, RADIO 140 | NURSE 120 |
| 4 | PHARMA 150 | RADIO 140 |
| 5 | IT 170 | ADMIN 100 |

Mỗi access switch còn mang VLAN 10 (AP), 40 (Guest), 50 (camera) trên trunk. PC mỗi tầng chỉ 1–2 máy đại diện.

### 4.2 DBP và BHTQ (10.2.x.x / 10.3.x.x) — giống nhau, chỉ khác octet 2

```
   <SITE>-RTR-01 (Người 3)
        | 10.255.x.0/30 (RTR .1, CORE .2)
   <SITE>-CORE-01 (SVI .1, không HSRP) ── <SITE>-WLC-01, <SITE>-NVR-01 (VLAN 50)
        |    \── <SITE>-SW-SRV-01 ── <SITE>-SRV-DC (.20.11, DHCP), <SITE>-SRV-FILE (.20.12)
        ║ Po
   <SITE>-DS-A
     ║        ║
 <SITE>-AS-A1  <SITE>-AS-A2
```

VLAN site phụ: 10, 20, 40, 50, 100, 110, 120, 130, 150, 160. DOCTOR 110 cấp DHCP từ `.50`.
Test T3 dùng `DBP-PC-001`, `BHTQ-PC-001` ở VLAN 110.

## 5. Thông số cấu hình

- Subnet `10.<site>.<VLAN>.0`. **/23** ở Main: VLAN 40, 50, 110, 120 (mask `255.255.254.0`).
- Main: VIP HSRP `.1`, CORE-01 `.2`, CORE-02 `.3` cho VLAN 10, 40, 50, 100–170.
- DHCP dải `.100–.250` (/23 thì tới `x.<VLAN+1>.250`); pool VLAN 10 cho AP kèm WLC address `10.<site>.10.41`.
- Native VLAN 99 trên mọi trunk; VLAN 999 BLACKHOLE cho cổng thừa (shutdown).
- IP quản trị VLAN 10: CORE `.2/.3`, DS-A `.11`, DS-B `.12`, AS-A1..A5 `.21–.25`, AS-B1..B5 `.31–.35`, WLC `.41`, NMS `.51`,
  SW-SRV `.61/.62`, SW-DMZ `.71/.72`. Switch L2 dùng `ip default-gateway 10.<site>.10.1`.
- Server: MAIN-SRV-HIS `.20.11` … APP `.20.20`; DMZ WEB `.30.10`, MAIL `.11`, DNS `.12`, VPN `.13`, PORTAL `.14`;
  MAIN-NVR-01 `10.1.50.10/23`.
- Tên: hostname = nhãn PT, description `TO-<thiết bị>-<cổng>`, banner có tên thiết bị.

## 6. Các bước làm

Cấu hình CLI cho B2–B7 đã soạn sẵn ở [nv4-config/](nv4-config/README.md): 28 file switch, router tạm thay firewall,
bảng nối dây, bảng IP và pool DHCP. Các đoạn cấu hình dưới đây chỉ để hiểu ý, khi dựng thì dán file trong thư mục đó.

### B1. Khung topo
- Đặt thiết bị Main + 2 site phụ đúng tên, nối cáp; hộp màu theo vùng (LAN xanh lá, server xanh dương, DMZ cam, Guest vàng,
  WAN xám, mỗi site phụ 1 hộp).
- Chừa cổng và ghi chú cổng nối router (Người 3) để ghép không phải đi lại dây.
- 3650 trong PT phải kéo module AC-POWER-SUPPLY vào trước khi bật.

### B2. VLAN, trunk, native, blackhole
```
vtp mode transparent
vlan 10
 name MGMT
...
vlan 99
 name NATIVE
vlan 999
 name BLACKHOLE
interface range <uplink>
 switchport trunk encapsulation dot1q   ! chỉ trên 3650
 switchport mode trunk
 switchport trunk native vlan 99
 switchport trunk allowed vlan 10,40,50,99,100-170
 switchport nonegotiate
interface range <cổng thừa>
 switchport mode access
 switchport access vlan 999
 shutdown
```
Ảnh: `show vlan brief`, `show interfaces trunk`.

### B3. Inter-VLAN routing (SVI)
- MAIN-CORE-01/02: `ip routing`, SVI VLAN 10, 40, 50, 100–170 với IP thật `.2`/`.3`, `ip helper-address 10.1.20.17`.
- Routed port tới FW-01/FW-02 (`no switchport`, IP /30 như mục 4.1).
- Site phụ: SVI `.1`, `ip helper-address 10.x.20.11`; SVI VLAN 20 `.1` trên core (server site phụ không qua firewall).
- Ảnh: ping PC VLAN 110 → PC VLAN 120 (5.3).

### B4. EtherChannel, HSRP, STP
- LACP: DS ↔ mỗi core (L2 trunk), AS ↔ DS (2 cổng Gig của 2960), NVR ↔ CORE-02 (nếu Server-PT không làm LACP được thì để
  1 link, ghi chú). CORE-01 ↔ CORE-02 là routed `10.255.1.16/30` (Port-channel L3 nếu PT hỗ trợ), chạy OSPF.
- HSRP v2, cân tải theo VLAN: CORE-01 active (priority 110, preempt) cho 10, 40, 100, 120, 140, 160;
  CORE-02 active cho 50, 110, 130, 150, 170.
- STP `rapid-pvst`: root primary trùng HSRP active của từng VLAN; `portfast` + `bpduguard` ở cổng PC.
- Ảnh: `show standby brief`, `show etherchannel summary`, `show spanning-tree vlan 110`; thêm ảnh tắt CORE-01 → PC vẫn ping
  được gateway (chứng minh HA).

### B5. Server farm, DMZ, DHCP
- SW-SRV-01/02 (VLAN 20) và SW-DMZ-01/02 (VLAN 30); đặt 10 server + 5 server DMZ đúng IP, gateway `.1`.
- MAIN-SRV-DC: bật DHCP, tạo pool cho từng VLAN có DHCP (default gateway `.1`, DNS `10.1.20.17`, pool VLAN 10 điền WLC address).
  Làm tương tự trên DBP-SRV-DC, BHTQ-SRV-DC.
- Bật HTTP trên MAIN-DMZ-WEB (T4) và PORTAL.
- Firewall trong PT (chốt với Người 5 ở mục 7): ASA đặt interface, `nameif`, `security-level`, IP; định tuyến tới LAN và router.
  Để ping xuyên ASA phải `inspect icmp` trong `global_policy`. DHCP relay từ core tới SRV-DC đi qua ASA nên phải mở UDP 67/68.
- **Dự phòng nếu ASA làm DHCP relay hoặc định tuyến không chạy**: tạm đặt pool trên core để test các phần khác, ghi vào báo cáo.
- Ảnh: IP từng server (5.6), `ipconfig` PC nhận DHCP (5.5).

### B6. Wi-Fi Guest
- Main: MAIN-WLC-01 (`10.1.10.41`) cắm core; 1–2 LAP-PT trên cổng access VLAN 10 nhận DHCP và tự join WLC;
  WLAN `HOSPITAL-GUEST` (WPA2-PSK) gắn interface VLAN 40.
- Laptop-PT gắn card wireless, đặt tên `GUEST-LAPTOP-01`, nhận IP `10.1.40.x/23`.
- **Dự phòng nếu WLC không chạy**: AccessPoint-PT trên cổng access VLAN 40, cùng SSID, ghi chú trong báo cáo.
- Site phụ: tương tự hoặc chỉ 1 AP đại diện.
- Ảnh (5.7): laptop Guest kết nối và có IP VLAN 40.

### B7. LAN DBP và BHTQ
Làm xong DBP rồi copy-paste sang BHTQ, đổi octet 2 và hostname. Routed port `10.255.x.2/30` tới router,
core chạy OSPF area 0 (`network 10.x.0.0 0.0.255.255`, `network 10.255.x.0 0.0.0.3`). Ảnh topo (5.8).

### B8. Ghép LAN + WAN → `HospitalNet_v01_<ngày>.pkt`
- Nhận bản WAN mới của Người 3 (đã sửa L2, L3), copy-paste ISP, INET, các RTR sang file chính, bỏ MAIN-CORE-TEST, nối dây
  vào cổng đã chừa.
- Định tuyến: core Main chạy OSPF với FW (VRRP + OSPF theo QuyetDinh #22). Nếu ASA trong PT không chạy OSPF được thì dùng static:
  core default route về FW, FW route `10.1.0.0/16` về core và default về RTR, router route `10.1.0.0/16` về FW rồi
  redistribute vào OSPF (chốt với Người 3).
- Trước khi ghép: ghi version + ai thêm gì, giữ 2–3 bản cũ.
- Kiểm nhanh trước khi giao Người 5: T1, T2a, T3a/b (tracert phải qua MAIN-FW-01 như TestCase), T4a, T6.

### B9. Sửa lỗi cùng Người 3, 5
Người 5 áp ACL và hardening ngay sau khi ghép; bài nào fail thì cùng sửa, mỗi lần sửa tăng `v02`, `v03`…

### B10. Lưu cấu hình switch
`show running-config` → `<TÊN THIẾT BỊ>.txt`, lưu sau khi Người 5 đã áp hardening để là bản cuối. `write memory` trên từng
thiết bị trước khi lưu file .pkt.

### B11. Viết Ch.5 (vào tab NV4 của Google Doc báo cáo)
Theo văn phong Ch.2–4 đã có (bảng đánh số "Bảng 5.x", hình "Hình 5.x", đoạn cấu hình ngắn). 5.1 ảnh topo + ghi chú thu nhỏ (1 switch = 1 stack, PC đại diện, model thay thế theo GhiChu_BaoCao #25) · 5.2 VLAN/trunk ·
5.3 SVI + ping · 5.4 EtherChannel/HSRP/STP · 5.5 DHCP (helper-address về SRV-DC) · 5.6 server/DMZ · 5.7 Wi-Fi Guest ·
5.8 DBP, BHTQ. Chương chỉ giữ đoạn cấu hình ngắn, bản đầy đủ ở Phụ lục A.2.

## 7. Điểm cần chốt với nhóm trước khi dựng

| # | Vấn đề | Đề xuất | Chốt với |
|---|---|---|---|
| 1 | Ai dựng firewall ASA trong PT (interface, IP, route) và ai viết rule | NV4 đặt ASA + interface + route để LAN thông; Người 5 viết rule | Người 5 |
| 2 | ASA trong PT không có VRRP/failover: FW-01, FW-02 cùng giữ `.1` không được | Trong PT chỉ FW-01 giữ `.1` cho VLAN 20, 30 và chạy traffic; FW-02 đặt sẵn, cổng tắt, HA trình bày ở báo cáo | Người 5, nhóm trưởng |
| 3 | Lệch L1–L3 (mục 3): IP RTR-02 ↔ FW, RTR site phụ ↔ core | Người 3 sửa theo WAN_Link trước khi gửi bản WAN cho NV4 ghép | Người 3 |
| 4 | Bố trí phòng ban theo tầng (mục 4.1) | Theo bảng đề xuất | Người 1, Người 2, Người 5 (tên PC test) |
| 5 | Phiên bản Packet Tracer của nhóm (8.2 hay 9.0) | Thống nhất 1 bản; máy Hùng chưa cài PT | Cả nhóm |
| 6 | Có đặt webcam + NVR minh họa VLAN 50 không | Có, 1 webcam + MAIN-NVR-01, không tốn thời gian | Người 1 |

## 8. Lịch theo deadline (xong nội bộ 14/11, nộp 15/11)

| Ngày | Việc | Phụ thuộc |
|---|---|---|
| 11/11 tối | Chốt mục 7 trên nhóm; cài PT đúng bản nhóm dùng | |
| 12/11 | B1–B4 Main; tối gửi `HospitalNet_LAN_<tên>.pkt` bản đầu lên Drive | Người 3 xem cổng nối, sửa L2, L3 |
| 13/11 sáng | B5, B6, B7 | |
| 13/11 chiều | B8 ghép → `v01`; giao Người 5 áp rule + ACL; bắt đầu chụp ảnh Ch.5 | Bản WAN đã sửa của Người 3 |
| 14/11 | B9 sửa lỗi theo kết quả test; B10 lưu cấu hình; B11 viết Ch.5 vào Doc | Ảnh test của Người 5 |
| 15/11 | Đệm: chạy lại test lỗi, nộp | |

Lịch rất sát. Nếu đến trưa 13/11 ASA chưa thông thì dùng phương án dự phòng ở B5, B8 để Người 5 kịp test, không chờ.

## 9. Lưu ý khi làm trong Packet Tracer

- File lưu bằng bản PT mới hơn không mở được ở bản cũ: cả nhóm dùng cùng bản.
- Ghép chỉ copy-paste được, dây nối giữa phần dán và phần cũ phải nối lại tay.
- Sau khi bật EtherChannel/HSRP/STP, bấm Fast Forward Time cho hội tụ rồi mới ping; ping đầu hay mất do ARP.
- PC lấy DHCP: bấm DHCP lại sau khi đường relay tới SRV-DC đã thông.
- ASA mặc định chặn ICMP trả về từ vùng security thấp hơn; thiếu `inspect icmp` thì ping từ LAN ra DMZ/Internet sẽ fail dù
  đường đi đúng.

## 10. Tiến độ

| Ngày | Việc | Kết quả |
|---|---|---|
| 12/11 | Đợt 1 Main: 4 × 3650, 10 × 2960, 29 dây, dán cấu hình | Đạt: mọi Po `(SU)`, HSRP đúng Active/Standby theo thiết kế, CDP đúng cổng Gi0/1–2. File `HospitalNet_LAN_Hung.pkt` |
| 12/11 | Đợt 2 Main: 4 × 2960 SRV/DMZ, router tạm MAIN-FW-01, 15 server IP tĩnh | Đạt: CORE-01 OSPF FULL với 10.1.10.3 và 10.1.10.4, ping 10.1.20.17 và 10.1.30.10 thông |
| 12/11 | Đợt 3 Main (phần 1): 11 pool DHCP trên MAIN-SRV-DC, 13 PC DHCP | Đạt: PC nhận đúng dải theo VLAN; ping cùng VLAN (A101→A102) và khác VLAN (A101→A501, TTL 127) thông |
| 12/11 | Đợt 3 Main (phần 2): MAIN-NMS-01, MAIN-NVR-01, MAIN-CAM-A1-01 (Webcam IoT) | Đạt: NMS ping NVR, camera, DC thông |
| 12/11 | LAN DBP: 5 switch, 2 server + NVR, 7 PC, webcam, 9 pool DHCP | Đạt: EtherChannel lên đủ, PC nhận IP 10.2.x, ping DC và khác VLAN thông |
| 12/11 | LAN BHTQ: copy cụm DBP, dán cấu hình BHTQ, đổi IP và 9 pool sang 10.3.x | Đạt: PC-001 nhận 10.3.110.50, ping DC, khác VLAN (PC-004) và camera thông |
| 12/11 | Thay router tạm bằng ASA 5506-X MAIN-FW-01 (static route, ACL tạm TAM-NOI-BO), default route trên 2 core | Đạt: A101 ping và tracert tới SRV-DC qua 10.1.110.3 → 10.255.1.9 → 10.1.20.17; DHCP qua ASA chạy. PT không hỗ trợ same-security-traffic |
| 12/11 | Ghép WAN: copy router, ISP, Internet từ HospitalNet_WAN_TV3_v2 (bỏ MAIN-CORE-TEST), dán Phần A và B SUA_ROUTER_NGUOI3, nối router vào ASA và core site phụ | Đạt: site phụ OSPF FULL với router, học được 10.1.0.0/16; A101 ping DC của DBP và BHTQ thông, tracert qua CORE-02 → FW-01 → RTR-01 → DBP-RTR → DBP-CORE |
| 12/11 | Ra Internet: thêm ACL FROM-WAN cho ICMP echo-reply, time-exceeded, unreachable (PT ASA không tự cho gói trả lời về) | Đạt: A101 ping INET-WEB-01 192.0.2.10 thông qua NAT trên MAIN-RTR-01 |
| 12/11 | Web DMZ từ Internet | Đạt: INET-PC-01 mở http://203.0.113.9 (NAT tĩnh v2 → 10.1.30.10) qua ASA. ACL FROM-WAN tạm chỉ mở web 80/443; MAIL, DNS, VPN, PORTAL chờ rule của Người 5 |
| 12/11 | MAIN-FW-02: dán cấu hình, nối 7 dây | Đạt: 6 cổng dữ liệu tắt theo thiết kế (đèn đỏ), đường HA Gi1/7 lên xanh. Bỏ dòng ACL time-exceeded (PT ASA không hỗ trợ) |
| 13/11 | Đối chiếu bản nhóm HospitalNet_main_final_v2 | Nhóm thêm máy Guest có dây ở MAIN-AS-A1 và DBP-AS-A1 Fa0/19 (VLAN 40; máy DBP chưa có IP); ACL-GUEST-IN trên MAIN-CORE-01 và DBP-CORE-01; ASA: FROM-WAN mở thêm MAIL, DNS, VPN, PORTAL, cổng DMZ gắn DMZ-IN; CORE1, CORE2, SERVER vẫn gắn TAM-NOI-BO. Làm tiếp trên main_final_v2 |
| 14/11 | Wi-Fi Guest Main: WLC-2504 MAIN-WLC-01 (WLAN HOSPITAL-GUEST → interface GUEST VLAN 40), LAP đăng ký WLC; máy khách nhận VLAN 10 qua LAP trong PT nên dùng AccessPoint-PT MAIN-AP-GUEST-01 ở MAIN-AS-A1 Fa0/20 VLAN 40 | Đạt: laptop nhận 10.1.40.106/23, ping 192.0.2.10 thông, ping 10.1.20.17 bị ACL-GUEST-IN chặn (unreachable từ 10.1.40.2) |
