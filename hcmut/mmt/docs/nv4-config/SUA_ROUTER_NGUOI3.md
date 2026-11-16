# Sửa cấu hình router để ghép LAN + WAN

Router trong `config router/*.txt` đang nối `MAIN-CORE-TEST` và nối core site phụ qua VLAN 10. Khi ghép, MAIN-CORE-TEST được
thay bằng `MAIN-FW-01`/`MAIN-FW-02` (ASA 5506-X) và core site phụ có cổng routed /30 riêng tới router, theo Bảng 2.6.3.

| Router | Cổng | Hiện tại | Theo thiết kế | Đầu bên kia |
|---|---|---|---|---|
| MAIN-RTR-01 | G0/2 | `10.255.1.1/30` → CORE-TEST | `10.255.1.1/30` (giữ IP, đổi mô tả) | MAIN-FW-01 Gi1/5 `10.255.1.2` |
| MAIN-RTR-01 | G0/1 | tắt | `10.255.1.25/30` | MAIN-FW-02 Gi1/5 `10.255.1.26` |
| MAIN-RTR-02 | G0/2 | `10.255.1.5/30` → CORE-TEST | `10.255.1.29/30` | MAIN-FW-01 Gi1/6 `10.255.1.30` |
| MAIN-RTR-02 | G0/1 | tắt | `10.255.1.33/30` | MAIN-FW-02 Gi1/6 `10.255.1.34` |
| DBP-RTR-01 | G0/0 | `10.2.10.6/24` (VLAN 10) | `10.255.2.1/30` | DBP-CORE-01 Gi1/0/3 `10.255.2.2` |
| BHTQ-RTR-01 | G0/0 | `10.3.10.6/24` (VLAN 10) | `10.255.3.1/30` | BHTQ-CORE-01 Gi1/0/3 `10.255.3.2` |

Serial, Loopback, NAT, ISP và default route giữ nguyên.

## Phần A: dán vào từng router

MAIN-RTR-01

```
enable
configure terminal
interface GigabitEthernet0/2
 description TO-MAIN-FW-01-Gi1/5
interface GigabitEthernet0/1
 description TO-MAIN-FW-02-Gi1/5
 ip address 10.255.1.25 255.255.255.252
 ip nat inside
 no shutdown
router ospf 1
 network 10.255.1.24 0.0.0.3 area 0
end
write memory
```

MAIN-RTR-02

```
enable
configure terminal
interface GigabitEthernet0/2
 description TO-MAIN-FW-01-Gi1/6
 ip address 10.255.1.29 255.255.255.252
interface GigabitEthernet0/1
 description TO-MAIN-FW-02-Gi1/6
 ip address 10.255.1.33 255.255.255.252
 ip nat inside
 no shutdown
router ospf 1
 no network 10.255.1.4 0.0.0.3 area 0
 network 10.255.1.28 0.0.0.3 area 0
 network 10.255.1.32 0.0.0.3 area 0
end
write memory
```

DBP-RTR-01

```
enable
configure terminal
interface GigabitEthernet0/0
 description TO-DBP-CORE-01-Gi1/0/3
 ip address 10.255.2.1 255.255.255.252
router ospf 1
 no network 10.2.0.0 0.0.255.255 area 0
 network 10.255.2.0 0.0.0.3 area 0
end
write memory
```

BHTQ-RTR-01

```
enable
configure terminal
interface GigabitEthernet0/0
 description TO-BHTQ-CORE-01-Gi1/0/3
 ip address 10.255.3.1 255.255.255.252
router ospf 1
 no network 10.3.0.0 0.0.255.255 area 0
 network 10.255.3.0 0.0.0.3 area 0
end
write memory
```

Sau khi dán, site phụ học mạng LAN qua OSPF từ `DBP-CORE-01` (router-id `10.2.10.1`) và `BHTQ-CORE-01` (`10.3.10.1`), không
cần `network 10.x.0.0` trên router nữa.

## Phần B: static route tới Main qua firewall

ASA định tuyến bằng static route, không chạy OSPF với router. Router đặt static route `10.1.0.0/16` về FW-01 (FW-02 dự phòng,
AD 10) và đưa vào OSPF để site phụ học được mạng Main.

MAIN-RTR-01

```
enable
configure terminal
ip route 10.1.0.0 255.255.0.0 10.255.1.2
ip route 10.1.0.0 255.255.0.0 10.255.1.26 10
router ospf 1
 redistribute static subnets
end
write memory
```

MAIN-RTR-02

```
enable
configure terminal
ip route 10.1.0.0 255.255.0.0 10.255.1.30
ip route 10.1.0.0 255.255.0.0 10.255.1.34 10
router ospf 1
 redistribute static subnets
end
write memory
```

## Ảnh hưởng tới Chương 4

- Mục 4.4: MAIN-RTR-01/02 không còn láng giềng OSPF phía Main (core kiểm thử bị bỏ, firewall dùng static route); mạng Main
  vào OSPF qua `redistribute static`. Site phụ có thêm láng giềng là core của site. Cần chụp lại Hình 4.1, 4.2 trên file ghép.
- Đoạn mô tả "MAIN-CORE-TEST" và "mạng kiểm thử" ở cổng LAN router site phụ đổi theo bảng trên.
