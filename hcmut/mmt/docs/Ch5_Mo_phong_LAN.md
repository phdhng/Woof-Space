# Chương 5. Mô phỏng LAN

# 5.1. Topo mô phỏng

## 5.1.1. Tổng quan topo

Mô hình Packet Tracer gồm ba site. Tại Main, mạng chia ba lớp: hai switch lõi MAIN-CORE-01 và MAIN-CORE-02 (3650-24PS), hai switch phân phối MAIN-DS-A, MAIN-DS-B cho tòa A và tòa B, và mười switch truy cập (2960-24TT), mỗi tầng một switch. Vùng server và vùng DMZ nằm sau cặp firewall MAIN-FW-01, MAIN-FW-02 (ASA 5506-X). Firewall nối lên MAIN-RTR-01 (ISP1, kênh thuê riêng tới DBP) và MAIN-RTR-02 (ISP2, kênh thuê riêng tới BHTQ). Mỗi site phụ có một switch lõi, một switch phân phối, hai switch truy cập và một switch server; switch lõi site phụ nối router của site bằng liên kết định tuyến /30.

[Hinh_5.01_topo_toan_bo.png]
*Hình 5.1. Toàn bộ topo HospitalNet trên Packet Tracer gồm LAN ba site, cặp firewall, các router và vùng Internet mô phỏng.*

[Hinh_5.02_topo_main_final.png]
*Hình 5.2. LAN Main gồm hai core, hai switch phân phối, mười switch truy cập, vùng server và vùng DMZ sau firewall.*

## 5.1.2. Các phần thu nhỏ khi mô phỏng

Mô hình được thu nhỏ so với thiết kế ở Chương 2 để chạy được trên Packet Tracer:

- Mỗi switch truy cập chỉ đặt một đến hai PC đại diện cho các VLAN của tầng; các cổng còn lại vẫn được gán VLAN theo thiết kế.
- Mỗi site đặt một camera (Webcam) đại diện cho VLAN 50. Main và DBP có thêm một máy Guest có dây ở cổng VLAN 40 để kiểm thử chính sách khách.
- MAIN-FW-02 đặt sẵn với các cổng dữ liệu tắt, chỉ giữ liên kết HA với MAIN-FW-01, vì Packet Tracer không mô phỏng failover giữa hai ASA. Toàn bộ lưu lượng đi qua MAIN-FW-01.
- ASA định tuyến bằng static route; router đưa tuyến `10.1.0.0/16` vào OSPF bằng `redistribute static`.
- Kênh thuê riêng giữa các site mô phỏng bằng liên kết serial trên router 2911; Internet mô phỏng bằng các router ISP, INET-RTR-01 và một web server.

# 5.2. VLAN và trunk

## 5.2.1. VLAN và cổng truy cập

Mọi switch dùng chung bảng VLAN ở mục 2.6, chạy VTP transparent để tránh một switch ghi đè cơ sở dữ liệu VLAN của switch khác. Cổng truy cập gán đúng VLAN phòng ban, bật PortFast và BPDU Guard. Cổng không dùng đưa vào VLAN 999 BLACKHOLE và tắt.

**Bảng 5.1. VLAN dùng trong mô phỏng**

| VLAN | Tên | Dải Main | Dải site phụ (x = 2, 3) |
|---|---|---|---|
| 10 | MGMT | 10.1.10.0/24 | 10.x.10.0/24 |
| 20 | SERVER | 10.1.20.0/24 | 10.x.20.0/24 |
| 30 | DMZ | 10.1.30.0/24 | không có |
| 40 | GUEST | 10.1.40.0/23 | 10.x.40.0/24 |
| 50 | CAMERA | 10.1.50.0/23 | 10.x.50.0/24 |
| 100–170 | ADMIN, DOCTOR, NURSE, LAB, RADIO, PHARMA, FINANCE, IT | 10.1.110.0/23 và 10.1.120.0/23 cho DOCTOR, NURSE; còn lại /24 | /24 |
| 99 | NATIVE | không gán địa chỉ | không gán địa chỉ |
| 999 | BLACKHOLE | không gán địa chỉ | không gán địa chỉ |

**MAIN-AS-A3** (tầng có hai phòng ban LAB và RADIO)

```
vtp mode transparent
interface range FastEthernet0/1 - 5
 description TO-PC-LAB
 switchport mode access
 switchport access vlan 130
 spanning-tree portfast
 spanning-tree bpduguard enable
interface range FastEthernet0/6 - 10
 description TO-PC-RADIO
 switchport mode access
 switchport access vlan 140
interface range FastEthernet0/19 - 24
 description UNUSED
 switchport mode access
 switchport access vlan 999
 shutdown
```

[Hinh_5.03_show_vlan_brief_AS-A3.png]
*Hình 5.3. Lệnh show vlan brief trên MAIN-AS-A3 cho thấy Fa0/1–5 thuộc VLAN 130 LAB, Fa0/6–10 thuộc VLAN 140 RADIO, cổng AP thuộc VLAN 10, cổng camera thuộc VLAN 50 và các cổng không dùng nằm trong VLAN 999.*

## 5.2.2. Trunk

Trunk giữa các lớp dùng native VLAN 99 không mang dữ liệu người dùng, tắt DTP và chỉ cho phép các VLAN cần thiết.

**MAIN-DS-A** (trunk lên MAIN-CORE-01)

```
interface Port-channel1
 description TO-MAIN-CORE-01-Po1
 switchport mode trunk
 switchport trunk native vlan 99
 switchport trunk allowed vlan 10,40,50,99,100-170
 switchport nonegotiate
```

[Hinh_5.04_show_trunk_DS-A.png]
*Hình 5.4. Lệnh show interfaces trunk trên MAIN-DS-A cho thấy các Port-channel ở trạng thái trunking, native VLAN 99 và danh sách VLAN được phép 10, 40, 50, 99–170.*

# 5.3. Định tuyến giữa các VLAN

## 5.3.1. SVI trên switch lõi

Định tuyến giữa các VLAN thực hiện bằng SVI trên hai switch lõi. Mỗi SVI có địa chỉ thật `.2` trên MAIN-CORE-01, `.3` trên MAIN-CORE-02 và gateway ảo `.1` do HSRP giữ (mục 5.4.2). Các SVI chuyển tiếp yêu cầu DHCP tới MAIN-SRV-DC bằng `ip helper-address`. Hai core chạy OSPF với nhau qua liên kết định tuyến `10.255.1.16/30`; các SVI đặt passive để không gửi gói OSPF xuống VLAN người dùng. Lưu lượng ra ngoài LAN Main đi theo tuyến mặc định về firewall.

**MAIN-CORE-01**

```
ip routing
interface Vlan110
 description DOCTOR
 ip address 10.1.110.2 255.255.254.0
 ip helper-address 10.1.20.17
 standby version 2
 standby 110 ip 10.1.110.1
 standby 110 priority 100
 standby 110 preempt
router ospf 1
 router-id 10.1.10.2
 network 10.1.0.0 0.0.255.255 area 0
 network 10.255.1.16 0.0.0.3 area 0
 passive-interface Vlan110
ip route 0.0.0.0 0.0.0.0 10.255.1.5
ip route 0.0.0.0 0.0.0.0 10.255.1.14 10
```

[Hinh_5.05_show_ip_int_brief_CORE-01.png]
*Hình 5.5. Lệnh show ip interface brief trên MAIN-CORE-01 cho thấy các SVI VLAN 10 đến VLAN 170 ở trạng thái up/up với địa chỉ .2 của từng VLAN.*

## 5.3.2. Kiểm tra kết nối giữa các VLAN

Ping trong cùng VLAN không qua thiết bị định tuyến nên giữ TTL 128; ping sang VLAN khác giảm TTL một đơn vị tại SVI của core.

[Hinh_5.06_ping_cung_vlan_A101-A102.png]
*Hình 5.6. MAIN-PC-A101 (10.1.110.101) ping MAIN-PC-A102 (10.1.110.103) cùng VLAN 110 thành công với TTL 128, gói tin không qua thiết bị định tuyến.*

[Hinh_5.07_ping_khac_vlan_A101-A501.png]
*Hình 5.7. MAIN-PC-A101 (VLAN 110) ping MAIN-PC-A501 (10.1.170.101, VLAN 170) thành công với TTL 127, gói tin đi qua một chặng định tuyến tại SVI của core.*

[Hinh_5.08_ping_NMS-camera.png]
*Hình 5.8. MAIN-NMS-01 (VLAN 10) ping camera MAIN-CAM-A1-01 (10.1.50.101, VLAN 50) thành công.*

[Hinh_5.09_ping_NMS-NVR.png]
*Hình 5.9. MAIN-NMS-01 ping đầu ghi MAIN-NVR-01 (10.1.50.10) thành công với TTL 127; hai gói đầu mất do ARP.*

# 5.4. Dự phòng: EtherChannel, HSRP và STP

## 5.4.1. EtherChannel

Mỗi liên kết switch truy cập lên phân phối và phân phối lên lõi gồm hai dây gộp bằng EtherChannel LACP. Khi một dây hỏng, Port-channel vẫn chạy trên dây còn lại và STP không phải tính lại.

**MAIN-DS-A** (EtherChannel lên MAIN-CORE-01)

```
interface range GigabitEthernet1/0/1 - 2
 description TO-MAIN-CORE-01-Po1
 switchport mode trunk
 switchport trunk native vlan 99
 channel-group 1 mode active
```

[Hinh_5.10_etherchannel_DS-A.png]
*Hình 5.10. Lệnh show etherchannel summary trên MAIN-DS-A cho thấy các Port-channel dùng LACP ở trạng thái SU, mỗi nhóm có hai cổng thành viên ở trạng thái P. Thiết bị có 7 nhóm; Packet Tracer chỉ in từ Po1 đến Po14, Po15 kiểm tra riêng bằng show interfaces port-channel 15.*

## 5.4.2. HSRP

Hai core chia nhau vai trò HSRP Active theo VLAN để cùng chuyển tải lưu lượng. Core Active có priority 110 và bật preempt để lấy lại vai trò sau khi khôi phục.

**Bảng 5.2. Phân vai HSRP và STP root**

| VLAN | HSRP Active, STP root | HSRP Standby |
|---|---|---|
| 10, 40, 100, 120, 140, 160 | MAIN-CORE-01 (priority 110) | MAIN-CORE-02 |
| 50, 110, 130, 150, 170 | MAIN-CORE-02 (priority 110) | MAIN-CORE-01 |

**MAIN-CORE-01**

```
interface Vlan120
 ip address 10.1.120.2 255.255.254.0
 standby version 2
 standby 120 ip 10.1.120.1
 standby 120 priority 110
 standby 120 preempt
```

[Hinh_5.11_standby_core01.png]
*Hình 5.11. Lệnh show standby brief trên MAIN-CORE-01 cho thấy core này Active ở VLAN 10, 40, 100, 120, 140, 160 và Standby ở các VLAN còn lại; cờ P cho biết preempt đã bật.*

[Hinh_5.12_standby_core02.png]
*Hình 5.12. Lệnh show standby brief trên MAIN-CORE-02 cho thấy core này Active ở VLAN 50, 110, 130, 150, 170.*

## 5.4.3. STP

Các switch chạy Rapid PVST+. STP root của từng VLAN đặt trùng với core giữ HSRP Active, nên khung tin đi thẳng tới gateway mà không vòng qua core kia.

**MAIN-CORE-01**

```
spanning-tree mode rapid-pvst
spanning-tree vlan 10,40,100,120,140,160 root primary
spanning-tree vlan 50,110,130,150,170 root secondary
```

[Hinh_5.13_stp_root_core01.png]
*Hình 5.13. Lệnh show spanning-tree summary trên MAIN-CORE-01 cho thấy chế độ rapid-pvst và core là root bridge của MGMT, GUEST, ADMIN, NURSE, RADIO, FINANCE, trùng với các VLAN core giữ HSRP Active.*

# 5.5. DHCP

## 5.5.1. Pool DHCP

Mỗi site có một server DHCP tập trung: MAIN-SRV-DC (10.1.20.17), DBP-SRV-DC (10.2.20.11), BHTQ-SRV-DC (10.3.20.11). Mỗi VLAN cấp địa chỉ động có một pool riêng, server chọn pool theo địa chỉ SVI chuyển tiếp yêu cầu. Dải động bắt đầu từ `.100`, riêng DOCTOR ở site phụ bắt đầu từ `.50`; phần đầu dải để dành cho thiết bị đặt địa chỉ tĩnh. Pool VLAN 10 có trường WLC Address để AP tìm controller (mục 5.7). Server, NVR, NMS và WLC đặt địa chỉ tĩnh.

**Bảng 5.3. Pool DHCP trên MAIN-SRV-DC (rút gọn)**

| Pool | Default gateway | DNS | Start IP | Subnet mask | Max users |
|---|---|---|---|---|---|
| POOL-MGMT | 10.1.10.1 | 10.1.20.17 | 10.1.10.100 | 255.255.255.0 | 151 (WLC 10.1.10.41) |
| POOL-GUEST | 10.1.40.1 | 8.8.8.8 | 10.1.40.100 | 255.255.254.0 | 407 |
| POOL-CAMERA | 10.1.50.1 | 10.1.20.17 | 10.1.50.100 | 255.255.254.0 | 407 |
| POOL-DOCTOR | 10.1.110.1 | 10.1.20.17 | 10.1.110.100 | 255.255.254.0 | 407 |
| POOL-NURSE | 10.1.120.1 | 10.1.20.17 | 10.1.120.100 | 255.255.254.0 | 407 |
| POOL-ADMIN, LAB, RADIO, PHARMA, FINANCE, IT | 10.1.<VLAN>.1 | 10.1.20.17 | 10.1.<VLAN>.100 | 255.255.255.0 | 151 |

Pool mặc định serverPool của Packet Tracer không xóa được nên thu về một địa chỉ 10.1.20.250 để không cấp trùng dải server.

[Hinh_5.14_dhcp_pool_SRV-DC.png]
*Hình 5.14. Bảng pool DHCP trên MAIN-SRV-DC gồm 11 pool theo VLAN, mặt nạ /23 cho GUEST, CAMERA, DOCTOR, NURSE và địa chỉ WLC trong POOL-MGMT.*

## 5.5.2. Thiết bị nhận địa chỉ

PC và camera nhận địa chỉ đúng dải của VLAN, gateway là địa chỉ ảo HSRP và DNS là DC của site.

[Hinh_5.15_dhcp_A102.png]
*Hình 5.15. MAIN-PC-A102 nhận địa chỉ 10.1.110.103/23, gateway 10.1.110.1 và DNS 10.1.20.17 qua DHCP.*

[Hinh_5.16_dhcp_A501.png]
*Hình 5.16. MAIN-PC-A501 nhận địa chỉ 10.1.170.101/24, gateway 10.1.170.1 qua DHCP.*

[Hinh_5.17_dhcp_camera_A1-01.png]
*Hình 5.17. Camera MAIN-CAM-A1-01 nhận địa chỉ 10.1.50.101/23 qua DHCP. Với thiết bị IoT Webcam, gateway và DNS đặt tĩnh ở mục Settings để camera trả lời được thiết bị ngoài VLAN 50.*

# 5.6. Server farm và DMZ

## 5.6.1. Server farm và vùng DMZ

Mười server nội bộ (HIS, PACS, DB, LIS, RIS, CRM, DC, FILE, BACKUP, APP) đặt trong VLAN 20, địa chỉ 10.1.20.11–20. Năm server công khai (WEB, MAIL, DNS, VPN, PORTAL) đặt trong VLAN 30 DMZ, địa chỉ 10.1.30.10–14. Hai vùng nối trực tiếp vào firewall, gateway `.1` của hai VLAN đặt trên MAIN-FW-01, nên mọi lưu lượng từ LAN người dùng hay từ Internet tới server đều phải qua firewall.

[Hinh_5.18_ip_srv_dc.png]
*Hình 5.18. MAIN-SRV-DC đặt địa chỉ tĩnh 10.1.20.17/24, gateway 10.1.20.1 trên firewall.*

[Hinh_5.19_ip_dmz_web.png]
*Hình 5.19. MAIN-DMZ-WEB đặt địa chỉ tĩnh 10.1.30.10/24, gateway 10.1.30.1.*

## 5.6.2. Firewall

Mỗi cổng ASA là một vùng với mức tin cậy riêng: CORE1, CORE2 (100) hướng về hai core, SERVER (90), DMZ (50), RTR1, RTR2 (0) hướng về hai router. Packet Tracer không hỗ trợ lệnh `same-security-traffic`, nên vùng SERVER đặt mức 90 để lưu lượng từ core xuống server được phép theo chiều cao xuống thấp. Tuyến về các VLAN người dùng chia theo core giữ HSRP Active, để gói đi và gói về qua cùng một cổng firewall. Danh sách kiểm soát truy cập trên firewall trình bày ở Chương 6.

**Bảng 5.4. Địa chỉ cổng MAIN-FW-01**

| Cổng | Vùng | Mức | Địa chỉ | Nối tới |
|---|---|---|---|---|
| Gi1/1 | CORE1 | 100 | 10.255.1.5/30 | MAIN-CORE-01 Gi1/0/6 |
| Gi1/2 | CORE2 | 100 | 10.255.1.9/30 | MAIN-CORE-02 Gi1/0/6 |
| Gi1/3 | SERVER | 90 | 10.1.20.1/24 | MAIN-SW-SRV-01 Gi0/1 |
| Gi1/4 | DMZ | 50 | 10.1.30.1/24 | MAIN-SW-DMZ-01 Gi0/1 |
| Gi1/5 | RTR1 | 0 | 10.255.1.2/30 | MAIN-RTR-01 G0/2 |
| Gi1/6 | RTR2 | 0 | 10.255.1.30/30 | MAIN-RTR-02 G0/2 |
| Gi1/7 | HA | 100 | 10.255.1.37/30 | MAIN-FW-02 Gi1/7 |

**MAIN-FW-01**

```
interface GigabitEthernet1/2
 nameif CORE2
 security-level 100
 ip address 10.255.1.9 255.255.255.252
interface GigabitEthernet1/3
 nameif SERVER
 security-level 90
 ip address 10.1.20.1 255.255.255.0
interface GigabitEthernet1/4
 nameif DMZ
 security-level 50
 ip address 10.1.30.1 255.255.255.0
interface GigabitEthernet1/5
 nameif RTR1
 security-level 0
 ip address 10.255.1.2 255.255.255.252
route CORE1 10.1.0.0 255.255.0.0 10.255.1.6 1
route CORE2 10.1.110.0 255.255.254.0 10.255.1.10 1
route RTR1 10.2.0.0 255.255.0.0 10.255.1.1 1
route RTR2 10.3.0.0 255.255.0.0 10.255.1.29 1
route RTR1 0.0.0.0 0.0.0.0 10.255.1.1 1
route RTR2 0.0.0.0 0.0.0.0 10.255.1.29 10
```

[Hinh_5.20_tracert_A101-SRV-DC_qua_FW.png]
*Hình 5.20. Lệnh tracert từ MAIN-PC-A101 tới MAIN-SRV-DC đi qua 10.1.110.3 (MAIN-CORE-02, Active của VLAN 110), 10.255.1.9 (MAIN-FW-01) rồi tới 10.1.20.17, cho thấy lưu lượng vào vùng server đi qua firewall.*

## 5.6.3. Truy cập web DMZ

Web server DMZ phục vụ cả người dùng nội bộ (địa chỉ 10.1.30.10) và người dùng Internet (địa chỉ công cộng 203.0.113.9, MAIN-RTR-01 chuyển vào bằng NAT tĩnh).

[Hinh_5.21_web_DMZ_tu_A101.png]
*Hình 5.21. MAIN-PC-A101 mở trang web của MAIN-DMZ-WEB tại http://10.1.30.10.*

[Hinh_5.22_web_DMZ_tu_Internet.png]
*Hình 5.22. INET-PC-01 trên Internet mở http://203.0.113.9; MAIN-RTR-01 chuyển địa chỉ công cộng này sang 10.1.30.10 bằng NAT tĩnh và firewall cho phép cổng 80 vào DMZ.*

# 5.7. Wi-Fi

## 5.7.1. WLC và AP

Theo Bảng 2.2.2, mạng không dây phát một SSID HOSPITAL-GUEST cho khách và bệnh nhân, gắn VLAN 40, bảo mật WPA2-PSK. Nhân viên dùng mạng có dây theo VLAN phòng ban. Thiết kế dùng AP lightweight: AP nằm trong VLAN 10, nhận địa chỉ từ POOL-MGMT kèm địa chỉ WLC, rồi tự đăng ký với controller. Mô hình dựng MAIN-WLC-01 (10.1.10.41) nối MAIN-CORE-01 bằng trunk native VLAN 10, mang thêm VLAN 40 cho interface GUEST (10.1.40.10), và WLAN HOSPITAL-GUEST gắn interface này.

**MAIN-CORE-01** (cổng nối WLC)

```
interface GigabitEthernet1/0/8
 description TO-MAIN-WLC-01-Gi1
 switchport mode trunk
 switchport trunk native vlan 10
 switchport trunk allowed vlan 10,40
```

[Hinh_5.23_wlc_wlans.png]
*Hình 5.23. Danh sách WLAN trên MAIN-WLC-01: HOSPITAL-GUEST ở trạng thái Enabled, bảo mật WPA2-PSK.*

[Hinh_5.24_wlc_all_aps.png]
*Hình 5.24. Danh sách AP trên MAIN-WLC-01: MAIN-AP-A1-01 đăng ký với địa chỉ 10.1.10.100 nhận từ POOL-MGMT, chụp trong lúc kiểm thử AP lightweight.*

## 5.7.2. Kết nối của máy khách

Trong Packet Tracer, AP lightweight đăng ký được với WLC nhưng máy khách vẫn nhận địa chỉ theo VLAN của cổng AP (VLAN 10) thay vì VLAN của interface GUEST. Vì vậy mô hình cuối giữ MAIN-WLC-01 với WLAN đã cấu hình, bỏ AP lightweight để tránh phát trùng SSID, và minh họa kết nối của máy khách bằng AP độc lập MAIN-AP-GUEST-01 (AccessPoint-PT) cắm cổng truy cập VLAN 40 trên MAIN-AS-A1, phát cùng SSID và mật khẩu. Thiết bị khách nhận địa chỉ VLAN 40 qua DHCP và chịu danh sách ACL-GUEST-IN trên SVI VLAN 40: chỉ được xin DHCP, truy cập web DMZ, DNS ngoài và Internet, bị chặn vào mọi mạng 10.0.0.0/8.

**MAIN-AS-A1** (cổng AP và AP khách)

```
interface range FastEthernet0/11 - 14
 description TO-AP
 switchport mode access
 switchport access vlan 10
interface FastEthernet0/20
 description TO-MAIN-AP-GUEST-01
 switchport mode access
 switchport access vlan 40
```

[Hinh_5.25_laptop_guest_ip.png]
*Hình 5.25. MAIN-LAPTOP-GUEST kết nối SSID HOSPITAL-GUEST qua MAIN-AP-GUEST-01 và nhận địa chỉ 10.1.40.106/23, gateway 10.1.40.1, DNS 8.8.8.8 từ POOL-GUEST.*

[Hinh_5.26_laptop_guest_ping.png]
*Hình 5.26. Laptop khách ping 192.0.2.10 trên Internet thành công, còn ping MAIN-SRV-DC (10.1.20.17) nhận Destination host unreachable từ 10.1.40.2: ACL-GUEST-IN trên SVI VLAN 40 của MAIN-CORE-01 chặn khách vào mạng nội bộ.*

[Hinh_5.27_laptop_guest_web_dmz.png]
*Hình 5.27. Laptop khách mở web DMZ tại http://10.1.30.10, địa chỉ được ACL-GUEST-IN cho phép ở cổng 80 và 443.*

# 5.8. LAN DBP và BHTQ

## 5.8.1. Cấu trúc chung

Hai site phụ dùng cùng mô hình thu gọn: DBP-CORE-01/BHTQ-CORE-01 làm lõi và định tuyến giữa các VLAN, một switch phân phối, hai switch truy cập cho hai tầng và một switch server. Không dùng HSRP vì mỗi site chỉ có một core. Liên kết core lên router của site là cổng định tuyến /30 (10.255.2.0/30 cho DBP, 10.255.3.0/30 cho BHTQ) chạy OSPF; site phụ học tuyến mạng Main 10.1.0.0/16 và tuyến mặc định từ router qua OSPF. DHCP do DC của từng site cấp, vùng server nối trực tiếp core qua VLAN 20.

**DBP-CORE-01**

```
interface GigabitEthernet1/0/3
 description TO-DBP-RTR-01-G0/0
 no switchport
 ip address 10.255.2.2 255.255.255.252
interface GigabitEthernet1/0/5
 description TO-DBP-SW-SRV-01-Gi0/1
 switchport mode access
 switchport access vlan 20
interface Vlan20
 ip address 10.2.20.1 255.255.255.0
router ospf 1
 router-id 10.2.10.1
 network 10.2.0.0 0.0.255.255 area 0
 network 10.255.2.0 0.0.0.3 area 0
```

## 5.8.2. LAN DBP

[Hinh_5.28_topo_dbp.png]
*Hình 5.28. Topo LAN DBP; các EtherChannel giữa core, phân phối và truy cập đều hoạt động.*

[Hinh_5.29_dhcp_pool_DBP-SRV-DC.png]
*Hình 5.29. Bảng pool DHCP trên DBP-SRV-DC gồm 9 pool /24; POOL-DOCTOR bắt đầu từ 10.2.110.50.*

[Hinh_5.30_dhcp_DBP-PC-004.png]
*Hình 5.30. DBP-PC-004 nhận địa chỉ 10.2.120.100/24, gateway 10.2.120.1, DNS 10.2.20.11 qua DHCP.*

[Hinh_5.31_ping_DBP.png]
*Hình 5.31. Một PC VLAN 100 tại DBP (10.2.100.101) ping DBP-SRV-DC (10.2.20.11) và DBP-PC-004 (10.2.120.100, VLAN 120) thành công với TTL 127.*

[Hinh_5.32_dhcp_DBP-camera.png]
*Hình 5.32. Camera DBP-CAM-A1-01 nhận địa chỉ 10.2.50.101/24 qua DHCP.*

## 5.8.3. LAN BHTQ

[Hinh_5.33_topo_bhtq.png]
*Hình 5.33. Topo LAN BHTQ.*

[Hinh_5.34_ipconfig_BHTQ-PC-001.png]
*Hình 5.34. BHTQ-PC-001 nhận địa chỉ 10.3.110.50/24, đầu dải POOL-DOCTOR của BHTQ.*

[Hinh_5.35_ping_BHTQ-SRV-DC.png]
*Hình 5.35. BHTQ-PC-001 ping BHTQ-SRV-DC (10.3.20.11) thành công.*

[Hinh_5.36_ping_BHTQ_khac_vlan.png]
*Hình 5.36. BHTQ-PC-001 (VLAN 110) ping BHTQ-PC-004 (10.3.120.100, VLAN 120) thành công với TTL 127.*

[Hinh_5.37_ping_BHTQ-camera.png]
*Hình 5.37. BHTQ-PC-001 ping camera BHTQ-CAM-A1-01 (10.3.50.101) thành công.*

## 5.8.4. Kết nối giữa Main và các site phụ

Lưu lượng từ Main tới site phụ đi qua core, firewall, router Main, kênh thuê riêng và router site rồi tới core site phụ.

[Hinh_5.38_ping_tracert_MAIN-DBP-BHTQ.png]
*Hình 5.38. MAIN-PC-A101 ping DC của DBP (10.2.20.11) và BHTQ (10.3.20.11) thành công; tracert tới 10.2.20.11 đi qua MAIN-CORE-02, MAIN-FW-01 (10.255.1.9), MAIN-RTR-01 (10.255.1.1), DBP-RTR-01, DBP-CORE-01 (10.255.2.2).*

# Phụ lục A.2. Cấu hình switch và firewall

Cấu hình đầy đủ đưa vào phụ lục theo tên thiết bị:

- Main, lõi và phân phối: MAIN-CORE-01, MAIN-CORE-02, MAIN-DS-A, MAIN-DS-B.
- Main, truy cập: MAIN-AS-A1 đến MAIN-AS-A5, MAIN-AS-B1 đến MAIN-AS-B5.
- Main, server và DMZ: MAIN-SW-SRV-01, MAIN-SW-SRV-02, MAIN-SW-DMZ-01, MAIN-SW-DMZ-02.
- Main, firewall: MAIN-FW-01, MAIN-FW-02.
- DBP: DBP-CORE-01, DBP-DS-A, DBP-AS-A1, DBP-AS-A2, DBP-SW-SRV-01.
- BHTQ: BHTQ-CORE-01, BHTQ-DS-A, BHTQ-AS-A1, BHTQ-AS-A2, BHTQ-SW-SRV-01.
