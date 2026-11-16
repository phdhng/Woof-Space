# IP và DHCP cho thiết bị đầu cuối

Server, WLC, NVR, NMS đặt IP tĩnh (mask theo VLAN, gateway `.1`, DNS là DC của site). PC, AP, camera, laptop khách lấy DHCP từ `*-SRV-DC` qua `ip helper-address`.

## Vị trí và địa chỉ

### MAIN

| Thiết bị | VLAN | Nối vào | Cổng switch | Địa chỉ |
|---|---|---|---|---|
| MAIN-PC-A101 | 110 | MAIN-AS-A1 | Fa0/1 | DHCP |
| MAIN-PC-A102 | 110 | MAIN-AS-A1 | Fa0/2 | DHCP |
| MAIN-AP-A1-01 | 10 | MAIN-AS-A1 | Fa0/11 | DHCP (AP, tìm WLC qua DHCP (WLC Address)) |
| MAIN-CAM-A1-01 | 50 | MAIN-AS-A1 | Fa0/15 | DHCP |
| MAIN-PC-A201 | 120 | MAIN-AS-A2 | Fa0/1 | DHCP |
| MAIN-PC-A301 | 130 | MAIN-AS-A3 | Fa0/1 | DHCP |
| MAIN-PC-A306 | 140 | MAIN-AS-A3 | Fa0/6 | DHCP |
| MAIN-PC-A401 | 150 | MAIN-AS-A4 | Fa0/1 | DHCP |
| MAIN-PC-A501 | 170 | MAIN-AS-A5 | Fa0/1 | DHCP |
| MAIN-PC-B101 | 100 | MAIN-AS-B1 | Fa0/1 | DHCP |
| MAIN-PC-F101 | 160 | MAIN-AS-B1 | Fa0/6 | DHCP |
| MAIN-AP-B1-01 | 10 | MAIN-AS-B1 | Fa0/11 | DHCP (AP, tìm WLC qua DHCP (WLC Address)) |
| MAIN-PC-B201 | 110 | MAIN-AS-B2 | Fa0/1 | DHCP |
| MAIN-PC-B301 | 120 | MAIN-AS-B3 | Fa0/1 | DHCP |
| MAIN-PC-B401 | 140 | MAIN-AS-B4 | Fa0/1 | DHCP |
| MAIN-PC-B501 | 100 | MAIN-AS-B5 | Fa0/1 | DHCP |
| MAIN-SRV-HIS | 20 | MAIN-SW-SRV-01 | Fa0/1 | tĩnh 10.1.20.11 |
| MAIN-SRV-PACS | 20 | MAIN-SW-SRV-01 | Fa0/2 | tĩnh 10.1.20.12 |
| MAIN-SRV-DB | 20 | MAIN-SW-SRV-01 | Fa0/3 | tĩnh 10.1.20.13 |
| MAIN-SRV-LIS | 20 | MAIN-SW-SRV-01 | Fa0/4 | tĩnh 10.1.20.14 |
| MAIN-SRV-RIS | 20 | MAIN-SW-SRV-01 | Fa0/5 | tĩnh 10.1.20.15 |
| MAIN-SRV-CRM | 20 | MAIN-SW-SRV-01 | Fa0/6 | tĩnh 10.1.20.16 |
| MAIN-SRV-DC | 20 | MAIN-SW-SRV-01 | Fa0/7 | tĩnh 10.1.20.17 |
| MAIN-SRV-FILE | 20 | MAIN-SW-SRV-01 | Fa0/8 | tĩnh 10.1.20.18 |
| MAIN-SRV-BACKUP | 20 | MAIN-SW-SRV-01 | Fa0/9 | tĩnh 10.1.20.19 |
| MAIN-SRV-APP | 20 | MAIN-SW-SRV-01 | Fa0/10 | tĩnh 10.1.20.20 |
| MAIN-DMZ-WEB | 30 | MAIN-SW-DMZ-01 | Fa0/1 | tĩnh 10.1.30.10 |
| MAIN-DMZ-MAIL | 30 | MAIN-SW-DMZ-01 | Fa0/2 | tĩnh 10.1.30.11 |
| MAIN-DMZ-DNS | 30 | MAIN-SW-DMZ-01 | Fa0/3 | tĩnh 10.1.30.12 |
| MAIN-DMZ-VPN | 30 | MAIN-SW-DMZ-01 | Fa0/4 | tĩnh 10.1.30.13 |
| MAIN-DMZ-PORTAL | 30 | MAIN-SW-DMZ-01 | Fa0/5 | tĩnh 10.1.30.14 |
| MAIN-NMS-01 | 10 | MAIN-CORE-01 | Gi1/0/9 | tĩnh 10.1.10.51 |
| MAIN-WLC-01 | 10 | MAIN-CORE-01 | Gi1/0/8 | tĩnh 10.1.10.41 (quản trị), 10.1.40.10 (interface GUEST) |
| MAIN-NVR-01 | 50 | MAIN-CORE-02 | Gi1/0/10 | tĩnh 10.1.50.10/23 |
| GUEST-LAPTOP-01 | 40 | (Wi-Fi HOSPITAL-GUEST) | - | DHCP |

### DBP

| Thiết bị | VLAN | Nối vào | Cổng switch | Địa chỉ |
|---|---|---|---|---|
| DBP-PC-002 | 100 | DBP-AS-A1 | Fa0/1 | DHCP |
| DBP-PC-001 | 110 | DBP-AS-A1 | Fa0/5 | DHCP |
| DBP-PC-003 | 160 | DBP-AS-A1 | Fa0/9 | DHCP |
| DBP-AP-A1-01 | 10 | DBP-AS-A1 | Fa0/11 | DHCP (AP, tìm WLC qua DHCP (WLC Address)) |
| DBP-CAM-A1-01 | 50 | DBP-AS-A1 | Fa0/15 | DHCP |
| DBP-PC-004 | 120 | DBP-AS-A2 | Fa0/1 | DHCP |
| DBP-PC-005 | 130 | DBP-AS-A2 | Fa0/5 | DHCP |
| DBP-PC-006 | 150 | DBP-AS-A2 | Fa0/7 | DHCP |
| DBP-PC-007 | 110 | DBP-AS-A2 | Fa0/9 | DHCP |
| DBP-SRV-DC | 20 | DBP-SW-SRV-01 | Fa0/1 | tĩnh 10.2.20.11 |
| DBP-SRV-FILE | 20 | DBP-SW-SRV-01 | Fa0/2 | tĩnh 10.2.20.12 |
| DBP-WLC-01 | 10 | DBP-CORE-01 | Gi1/0/4 | tĩnh 10.2.10.41 (quản trị), 10.2.40.10 (interface GUEST) |
| DBP-NVR-01 | 50 | DBP-CORE-01 | Gi1/0/6 | tĩnh 10.2.50.10 |

### BHTQ

| Thiết bị | VLAN | Nối vào | Cổng switch | Địa chỉ |
|---|---|---|---|---|
| BHTQ-PC-002 | 100 | BHTQ-AS-A1 | Fa0/1 | DHCP |
| BHTQ-PC-001 | 110 | BHTQ-AS-A1 | Fa0/5 | DHCP |
| BHTQ-PC-003 | 160 | BHTQ-AS-A1 | Fa0/9 | DHCP |
| BHTQ-AP-A1-01 | 10 | BHTQ-AS-A1 | Fa0/11 | DHCP (AP, tìm WLC qua DHCP (WLC Address)) |
| BHTQ-CAM-A1-01 | 50 | BHTQ-AS-A1 | Fa0/15 | DHCP |
| BHTQ-PC-004 | 120 | BHTQ-AS-A2 | Fa0/1 | DHCP |
| BHTQ-PC-005 | 130 | BHTQ-AS-A2 | Fa0/5 | DHCP |
| BHTQ-PC-006 | 150 | BHTQ-AS-A2 | Fa0/7 | DHCP |
| BHTQ-PC-007 | 110 | BHTQ-AS-A2 | Fa0/9 | DHCP |
| BHTQ-SRV-DC | 20 | BHTQ-SW-SRV-01 | Fa0/1 | tĩnh 10.3.20.11 |
| BHTQ-SRV-FILE | 20 | BHTQ-SW-SRV-01 | Fa0/2 | tĩnh 10.3.20.12 |
| BHTQ-WLC-01 | 10 | BHTQ-CORE-01 | Gi1/0/4 | tĩnh 10.3.10.41 (quản trị), 10.3.40.10 (interface GUEST) |
| BHTQ-NVR-01 | 50 | BHTQ-CORE-01 | Gi1/0/6 | tĩnh 10.3.50.10 |

## Pool DHCP trên Server-PT (Services → DHCP)

Packet Tracer không xoá được `serverPool` mặc định: sửa nó để không cấp vào dải server (ví dụ Start IP `.250`, Max Users 1). Server chọn pool theo subnet của SVI gửi relay, nên mỗi VLAN một pool.

### MAIN-SRV-DC (10.1.20.17)

| Pool Name | Default Gateway | DNS Server | Start IP | Subnet Mask | Max Users | WLC Address |
|---|---|---|---|---|---|---|
| POOL-MGMT | 10.1.10.1 | 10.1.20.17 | 10.1.10.100 | 255.255.255.0 | 151 | 10.1.10.41 |
| POOL-GUEST | 10.1.40.1 | 8.8.8.8 (DNS công cộng, chỉ để điền) | 10.1.40.100 | 255.255.254.0 | 407 |  |
| POOL-CAMERA | 10.1.50.1 | 10.1.20.17 | 10.1.50.100 | 255.255.254.0 | 407 |  |
| POOL-ADMIN | 10.1.100.1 | 10.1.20.17 | 10.1.100.100 | 255.255.255.0 | 151 |  |
| POOL-DOCTOR | 10.1.110.1 | 10.1.20.17 | 10.1.110.100 | 255.255.254.0 | 407 |  |
| POOL-NURSE | 10.1.120.1 | 10.1.20.17 | 10.1.120.100 | 255.255.254.0 | 407 |  |
| POOL-LAB | 10.1.130.1 | 10.1.20.17 | 10.1.130.100 | 255.255.255.0 | 151 |  |
| POOL-RADIO | 10.1.140.1 | 10.1.20.17 | 10.1.140.100 | 255.255.255.0 | 151 |  |
| POOL-PHARMA | 10.1.150.1 | 10.1.20.17 | 10.1.150.100 | 255.255.255.0 | 151 |  |
| POOL-FINANCE | 10.1.160.1 | 10.1.20.17 | 10.1.160.100 | 255.255.255.0 | 151 |  |
| POOL-IT | 10.1.170.1 | 10.1.20.17 | 10.1.170.100 | 255.255.255.0 | 151 |  |

### DBP-SRV-DC (10.2.20.11)

| Pool Name | Default Gateway | DNS Server | Start IP | Subnet Mask | Max Users | WLC Address |
|---|---|---|---|---|---|---|
| POOL-MGMT | 10.2.10.1 | 10.2.20.11 | 10.2.10.100 | 255.255.255.0 | 151 | 10.2.10.41 |
| POOL-GUEST | 10.2.40.1 | 8.8.8.8 (DNS công cộng, chỉ để điền) | 10.2.40.100 | 255.255.255.0 | 151 |  |
| POOL-CAMERA | 10.2.50.1 | 10.2.20.11 | 10.2.50.100 | 255.255.255.0 | 151 |  |
| POOL-ADMIN | 10.2.100.1 | 10.2.20.11 | 10.2.100.100 | 255.255.255.0 | 151 |  |
| POOL-DOCTOR | 10.2.110.1 | 10.2.20.11 | 10.2.110.50 | 255.255.255.0 | 201 |  |
| POOL-NURSE | 10.2.120.1 | 10.2.20.11 | 10.2.120.100 | 255.255.255.0 | 151 |  |
| POOL-LAB | 10.2.130.1 | 10.2.20.11 | 10.2.130.100 | 255.255.255.0 | 151 |  |
| POOL-PHARMA | 10.2.150.1 | 10.2.20.11 | 10.2.150.100 | 255.255.255.0 | 151 |  |
| POOL-FINANCE | 10.2.160.1 | 10.2.20.11 | 10.2.160.100 | 255.255.255.0 | 151 |  |

### BHTQ-SRV-DC (10.3.20.11)

| Pool Name | Default Gateway | DNS Server | Start IP | Subnet Mask | Max Users | WLC Address |
|---|---|---|---|---|---|---|
| POOL-MGMT | 10.3.10.1 | 10.3.20.11 | 10.3.10.100 | 255.255.255.0 | 151 | 10.3.10.41 |
| POOL-GUEST | 10.3.40.1 | 8.8.8.8 (DNS công cộng, chỉ để điền) | 10.3.40.100 | 255.255.255.0 | 151 |  |
| POOL-CAMERA | 10.3.50.1 | 10.3.20.11 | 10.3.50.100 | 255.255.255.0 | 151 |  |
| POOL-ADMIN | 10.3.100.1 | 10.3.20.11 | 10.3.100.100 | 255.255.255.0 | 151 |  |
| POOL-DOCTOR | 10.3.110.1 | 10.3.20.11 | 10.3.110.50 | 255.255.255.0 | 201 |  |
| POOL-NURSE | 10.3.120.1 | 10.3.20.11 | 10.3.120.100 | 255.255.255.0 | 151 |  |
| POOL-LAB | 10.3.130.1 | 10.3.20.11 | 10.3.130.100 | 255.255.255.0 | 151 |  |
| POOL-PHARMA | 10.3.150.1 | 10.3.20.11 | 10.3.150.100 | 255.255.255.0 | 151 |  |
| POOL-FINANCE | 10.3.160.1 | 10.3.20.11 | 10.3.160.100 | 255.255.255.0 | 151 |  |

## WLC (giao diện web hoặc tab Config của WLC)

- Cổng quản trị: IP `10.x.10.41/24`, gateway `10.x.10.1`, VLAN 0 (untagged, vì core để native VLAN 10 trên cổng này).
- Interface động `GUEST`: VLAN 40, IP `10.x.40.10`, gateway `10.x.40.1`, DHCP server là DC của site.
- WLAN `HOSPITAL-GUEST` gắn interface `GUEST`, bảo mật WPA2-PSK (mật khẩu lab của nhóm).
- LAP nhận IP VLAN 10 từ `POOL-MGMT` (đã điền WLC Address) rồi tự join WLC.
- Laptop khách: thay card bằng `WPC300N`, kết nối SSID `HOSPITAL-GUEST`, nhận IP dải VLAN 40.
- Nếu WLC không chạy được: thay bằng `AccessPoint-PT` cắm cổng access VLAN 40 cùng SSID, ghi chú trong báo cáo.

## Camera (Webcam IoT, nhóm Home)

- Cổng dây là `GigabitEthernet3`, cắm vào cổng `Fa0/15` của AS; tắt `Wireless0`.
- Config → `GigabitEthernet3`: IP chọn DHCP.
- Config → Settings → Gateway/DNS IPv4: chọn Static, gateway `10.x.50.1`, DNS là DC của site. Để DHCP thì ô gateway trống và camera không trả lời được ngoài VLAN 50.
