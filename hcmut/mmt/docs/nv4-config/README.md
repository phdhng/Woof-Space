# Bộ cấu hình LAN (NV4) cho Packet Tracer

Cấu hình CLI soạn sẵn cho 28 switch của 3 site, theo bảng VLAN/IP, QuyetDinh và Ch.2 (Bảng 2.2.2, 2.6.1–2.6.3) của nhóm.
Mỗi file `<TÊN THIẾT BỊ>.txt` dán thẳng vào CLI của thiết bị cùng tên. Đây là bản soạn để dựng; bản nộp Phụ lục A.2 là
`show running-config` lấy lại sau khi Người 5 áp hardening (B10 trong plan).

Bảng IP và DHCP cho server, PC, AP, WLC, NVR: [DAU_CUOI.md](DAU_CUOI.md).

## Thứ tự làm

1. Đặt thiết bị theo model: core và DS `3650-24PS` (kéo module `AC-POWER-SUPPLY` vào rồi bật), access và switch server/DMZ
   `2960-24TT`, server `Server-PT`, PC `PC-PT`, WLC `WLC-2504`/`WLC-3504`, AP `LAP-PT`. Đặt nhãn đúng tên.
2. Nối dây theo bảng ở mục "Nối dây". Cổng PC, AP, camera xem trong `DAU_CUOI.md`.
3. Dán cấu hình theo thứ tự: core → DS → access → switch server/DMZ. Mỗi file đã có sẵn `enable`, `configure terminal`
   ở đầu và `end`, `write memory` ở cuối.
4. Đặt IP tĩnh cho server, WLC, NVR, NMS; bật DHCP trên `*-SRV-DC` và nhập pool theo `DAU_CUOI.md`.
5. Bấm Fast Forward Time vài lần cho STP, LACP, HSRP, OSPF hội tụ, rồi cho PC lấy DHCP.

## Chưa có firewall thì test thế nào

Gateway VLAN 20 và 30 ở Main nằm trên firewall, nên khi chưa có ASA thì PC Main chưa lấy được DHCP (relay tới
`MAIN-SRV-DC` phải qua firewall). Dựng tạm 1 router 2911 tên `MAIN-FW-01`, dán `TAM_MAIN-FW-01_router2911.txt`, nối:
G0/0 → `MAIN-CORE-01 Gi1/0/6`, G0/1 → `MAIN-SW-SRV-01 Gi0/1`, G0/2 → `MAIN-SW-DMZ-01 Gi0/1`. Router chạy OSPF với core
nên LAN thông tới server và DMZ ngay. Khi có ASA thì thay router này, giữ nguyên dây và IP.

Site phụ không cần firewall: server nằm sau core, test được ngay.

## Thiết kế đã áp dụng

- VLAN đủ danh sách ở mọi switch, `vtp mode transparent`, native VLAN 99, cổng thừa vào VLAN 999 và tắt.
- Trunk Main cho phép `10,40,50,99,100-170`; site phụ `10,40,50,99,100,110,120,130,150,160`.
- Main: SVI `.2` (CORE-01) và `.3` (CORE-02), HSRP v2 VIP `.1`, group = VLAN ID. CORE-01 active cho VLAN 10, 40, 100, 120,
  140, 160; CORE-02 active cho 50, 110, 130, 150, 170. STP root primary trùng HSRP active.
- `ip helper-address` trên mọi SVI có DHCP: Main về `10.1.20.17`, site phụ về `10.x.20.11`.
- CORE-01 ↔ CORE-02 là link L3 `10.255.1.16/30` (Bảng 2.6.3). VLAN vẫn thông L2 giữa 2 core qua DS-A, DS-B; STP chặn 1 nhánh.
- Core chạy OSPF area 0 với firewall (Main) hoặc router (site phụ), SVI để passive. Cuối file core Main có sẵn 2 dòng
  route mặc định tĩnh (đang comment) nếu ASA không chạy OSPF.
- EtherChannel LACP: access ↔ DS (2 cổng Gig của 2960), DS ↔ mỗi core.
- Cổng PC, AP, camera: `portfast` + `bpduguard`. Port security, SSH, ACL để Người 5 áp sau khi ghép.
- WLC nối core bằng trunk VLAN 10 (untagged, cổng quản trị) và 40 (interface GUEST). Đây là ngoại lệ duy nhất không dùng
  native VLAN 99.
- Mỗi tủ tầng chỉ dựng 1 access switch đại diện cho stack; 1–2 PC đại diện mỗi VLAN; 1 AP ở tầng 1 mỗi tòa.

## Phòng ban theo tầng (đề xuất, chờ nhóm chốt)

| Switch | Fa0/1–10 | Fa0/11–14 | Fa0/15–18 |
|---|---|---|---|
| MAIN-AS-A1 | DOCTOR 110 | AP (VLAN 10) | Camera (VLAN 50) |
| MAIN-AS-A2 | NURSE 120 | AP | Camera |
| MAIN-AS-A3 | LAB 130 (1–5), RADIO 140 (6–10) | AP | Camera |
| MAIN-AS-A4 | PHARMA 150 | AP | Camera |
| MAIN-AS-A5 | IT 170 | AP | Camera |
| MAIN-AS-B1 | ADMIN 100 (1–5), FINANCE 160 (6–10) | AP | Camera |
| MAIN-AS-B2 | DOCTOR 110 | AP | Camera |
| MAIN-AS-B3 | NURSE 120 | AP | Camera |
| MAIN-AS-B4 | RADIO 140 | AP | Camera |
| MAIN-AS-B5 | ADMIN 100 | AP | Camera |
| DBP/BHTQ-AS-A1 | ADMIN 100 (1–4), DOCTOR 110 (5–8), FINANCE 160 (9–10) | AP | Camera |
| DBP/BHTQ-AS-A2 | NURSE 120 (1–4), LAB 130 (5–6), PHARMA 150 (7–8), DOCTOR 110 (9–10) | AP | Camera |

Đổi phòng ban của 1 tầng chỉ cần sửa `switchport access vlan` của dải Fa0/1–10 trên switch đó.

## Cổng ASA đề xuất (để Người 5 dựng firewall khớp dây)

| ASA | Gi1/1 | Gi1/2 | Gi1/3 | Gi1/4 | Gi1/5 | Gi1/6 | Gi1/7 |
|---|---|---|---|---|---|---|---|
| MAIN-FW-01 | CORE-01 `10.255.1.5` | CORE-02 `10.255.1.9` | SW-SRV-01 `10.1.20.2` (VIP `.1`) | SW-DMZ-01 `10.1.30.2` (VIP `.1`) | RTR-01 `10.255.1.2` | RTR-02 `10.255.1.30` | HA `10.255.1.37` |
| MAIN-FW-02 | CORE-01 `10.255.1.14` | CORE-02 `10.255.1.22` | SW-SRV-02 `10.1.20.3` | SW-DMZ-02 `10.1.30.3` | RTR-01 `10.255.1.26` | RTR-02 `10.255.1.34` | HA `10.255.1.38` |

ASA trong Packet Tracer không có VRRP: nếu chỉ chạy FW-01 thì FW-01 giữ luôn `10.1.20.1`, `10.1.30.1` (chờ nhóm chốt).

## Có thể phải chỉnh khi dán

- `switchport trunk encapsulation dot1q` có trong file core và DS. Nếu bản PT báo `% Invalid input` ở dòng này thì bỏ qua,
  các dòng sau vẫn chạy.
- `show etherchannel summary` trên DS có thể không in dòng Po15 dù đầu bảng ghi 7 group; kiểm riêng bằng
  `show interfaces port-channel 15` (PT 9.0.1 không có `show etherchannel 15 summary`).
- Server-PT chỉ có 1 cổng mạng nên NVR Main nối 1 link vào CORE-02, không làm LACP 2 link như thiết kế.
- Switch server/DMZ không có IP quản trị trong bản mô phỏng (thiết kế dùng cổng MGMT riêng nối về core).

## Nối dây

| Thiết bị A | Cổng A | Thiết bị B | Cổng B | Ghi chú |
|---|---|---|---|---|
| MAIN-CORE-01 | Gi1/0/1-2 (Po1) | MAIN-DS-A | Gi1/0/1-2 (Po1) | LACP trunk |
| MAIN-CORE-01 | Gi1/0/3-4 (Po2) | MAIN-DS-B | Gi1/0/1-2 (Po1) | LACP trunk |
| MAIN-CORE-01 | Gi1/0/5 | MAIN-CORE-02 | Gi1/0/5 | L3 10.255.1.16/30 |
| MAIN-CORE-01 | Gi1/0/6 | MAIN-FW-01 | Gi1/1 | L3, FW-01 10.255.1.5 |
| MAIN-CORE-01 | Gi1/0/7 | MAIN-FW-02 | Gi1/1 | L3, FW-02 10.255.1.14 |
| MAIN-CORE-01 | Gi1/0/8 | MAIN-WLC-01 | Gi1 | trunk 10 (untagged), 40 |
| MAIN-CORE-01 | Gi1/0/9 | MAIN-NMS-01 | Fa0 | access VLAN 10 |
| MAIN-CORE-02 | Gi1/0/1-2 (Po1) | MAIN-DS-A | Gi1/0/3-4 (Po2) | LACP trunk |
| MAIN-CORE-02 | Gi1/0/3-4 (Po2) | MAIN-DS-B | Gi1/0/3-4 (Po2) | LACP trunk |
| MAIN-CORE-02 | Gi1/0/6 | MAIN-FW-01 | Gi1/2 | L3, FW-01 10.255.1.9 |
| MAIN-CORE-02 | Gi1/0/7 | MAIN-FW-02 | Gi1/2 | L3, FW-02 10.255.1.22 |
| MAIN-CORE-02 | Gi1/0/10 | MAIN-NVR-01 | Fa0 | access VLAN 50 |
| MAIN-DS-A | Gi1/0/5-6 (Po11) | MAIN-AS-A1 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-A | Gi1/0/7-8 (Po12) | MAIN-AS-A2 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-A | Gi1/0/9-10 (Po13) | MAIN-AS-A3 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-A | Gi1/0/11-12 (Po14) | MAIN-AS-A4 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-A | Gi1/0/13-14 (Po15) | MAIN-AS-A5 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-B | Gi1/0/5-6 (Po11) | MAIN-AS-B1 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-B | Gi1/0/7-8 (Po12) | MAIN-AS-B2 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-B | Gi1/0/9-10 (Po13) | MAIN-AS-B3 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-B | Gi1/0/11-12 (Po14) | MAIN-AS-B4 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-DS-B | Gi1/0/13-14 (Po15) | MAIN-AS-B5 | Gi0/1-2 (Po1) | LACP trunk |
| MAIN-SW-SRV-01 | Gi0/1 | MAIN-FW-01 | Gi1/3 | access VLAN 20 |
| MAIN-SW-SRV-01 | Gi0/2 | MAIN-SW-SRV-02 | Gi0/2 | access VLAN 20 |
| MAIN-SW-SRV-02 | Gi0/1 | MAIN-FW-02 | Gi1/3 | access VLAN 20 |
| MAIN-SW-DMZ-01 | Gi0/1 | MAIN-FW-01 | Gi1/4 | access VLAN 30 |
| MAIN-SW-DMZ-01 | Gi0/2 | MAIN-SW-DMZ-02 | Gi0/2 | access VLAN 30 |
| MAIN-SW-DMZ-02 | Gi0/1 | MAIN-FW-02 | Gi1/4 | access VLAN 30 |
| DBP-CORE-01 | Gi1/0/1-2 (Po1) | DBP-DS-A | Gi1/0/1-2 (Po1) | LACP trunk |
| DBP-CORE-01 | Gi1/0/3 | DBP-RTR-01 | G0/0 | L3 10.255.2.0/30, RTR .1 |
| DBP-CORE-01 | Gi1/0/4 | DBP-WLC-01 | Gi1 | trunk 10 (untagged), 40 |
| DBP-CORE-01 | Gi1/0/6 | DBP-NVR-01 | Fa0 | access VLAN 50 |
| DBP-DS-A | Gi1/0/3-4 (Po11) | DBP-AS-A1 | Gi0/1-2 (Po1) | LACP trunk |
| DBP-DS-A | Gi1/0/5-6 (Po12) | DBP-AS-A2 | Gi0/1-2 (Po1) | LACP trunk |
| DBP-SW-SRV-01 | Gi0/1 | DBP-CORE-01 | Gi1/0/5 | access VLAN 20 |
| BHTQ-CORE-01 | Gi1/0/1-2 (Po1) | BHTQ-DS-A | Gi1/0/1-2 (Po1) | LACP trunk |
| BHTQ-CORE-01 | Gi1/0/3 | BHTQ-RTR-01 | G0/0 | L3 10.255.3.0/30, RTR .1 |
| BHTQ-CORE-01 | Gi1/0/4 | BHTQ-WLC-01 | Gi1 | trunk 10 (untagged), 40 |
| BHTQ-CORE-01 | Gi1/0/6 | BHTQ-NVR-01 | Fa0 | access VLAN 50 |
| BHTQ-DS-A | Gi1/0/3-4 (Po11) | BHTQ-AS-A1 | Gi0/1-2 (Po1) | LACP trunk |
| BHTQ-DS-A | Gi1/0/5-6 (Po12) | BHTQ-AS-A2 | Gi0/1-2 (Po1) | LACP trunk |
| BHTQ-SW-SRV-01 | Gi0/1 | BHTQ-CORE-01 | Gi1/0/5 | access VLAN 20 |

Dây giữa router và ISP, WAN do Người 3 nối khi ghép. Router site phụ dùng G0/0 `10.255.x.1/30` về core.
