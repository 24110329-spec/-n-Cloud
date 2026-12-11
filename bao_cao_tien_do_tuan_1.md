# BÁO CÁO TIẾN ĐỘ TUẦN 1

**Môn học:** Điện toán Đám mây (Cloud Computing) — Đợt 2, HK1 2026–2027  
**Giảng viên hướng dẫn (GVHD):** Huỳnh Xuân Phụng  
**Nhóm chuyên đề:** Networking & Compute  
**Đề tài:** A High-Performance Computing Cluster (HPC mini) with MPI on EC2 and EFS  
**Repository GitHub:** <https://github.com/24110329-spec/-n-Cloud>  
**Tuần báo cáo:** Tuần 1 / 4 (Giai đoạn: Nghiên cứu dịch vụ, Thiết kế kiến trúc, Vẽ sơ đồ, Thiết lập nền tảng & Gắn Tag)
---
## 1. Thông tin sinh viên thực hiện (Nhóm 1 thành viên)

| Họ và tên | MSSV | Vai trò phụ trách | Số giờ Tuần 1 |
| :--- | :--- | :--- | :-: |
| `Trần Thanh Thảo` | `24110329` | Thực hiện toàn bộ: Thiết kế kiến trúc, hạ tầng AWS (VPC/EC2/EFS/S3/CloudWatch), MPI & Báo cáo | `8.5h` |

## 2. Mục tiêu Tuần 1 (Theo kế hoạch 4 tuần)

Theo lộ trình môn học, nội dung công việc Tuần 1 tập trung vào các đầu việc sau:
1. Nghiên cứu các dịch vụ AWS cần dùng cho cụm HPC mini (`EC2`, `EFS`, `VPC`, `Cluster Placement Group`, `IAM LabRole`, `S3`, `CloudWatch`) và các ràng buộc của môi trường **AWS Learner Lab**.
2. Thiết kế kiến trúc cụm HPC mini (3–4 EC2 `c5.large` dùng chung EFS, tổng tối đa 8 vCPU) và vẽ sơ đồ kiến trúc.
3. Thiết lập hạ tầng nền tảng (Foundation): VPC, Subnet, Internet Gateway, Route Table, Security Groups, Cluster Placement Group, S3 bucket, kiểm tra quyền `LabRole` / `LabInstanceProfile`.
4. Áp dụng quy chuẩn gắn thẻ (`Project`, `Owner`) cho toàn bộ tài nguyên và thiết lập thói quen tắt/xóa tài nguyên sau mỗi phiên làm việc để kiểm soát chi phí.

---

## 3. Nghiên cứu dịch vụ & Ràng buộc triển khai (AWS Learner Lab)

### 3.1. Các dịch vụ AWS sử dụng trong Phase 1

| Dịch vụ / Thành phần | Vai trò trong hệ thống HPC mini | Cấu hình dự kiến & Lưu ý kỹ thuật |
| :--- | :--- | :--- |
| **Amazon EC2 (`c5.large`)** | Đóng vai trò các node tính toán (1 Master/Head node + 2–3 Worker nodes) | Mỗi `c5.large` có **2 vCPU, 4 GiB RAM**, hỗ trợ ENA (băng thông mạng lên tới 10 Gbps). Dùng **3–4 instance** → tổng **6–8 vCPU**. EBS Root volume dùng `gp3` hoặc `gp2` (20 GB/node, tổng ≤ 80 GB). |
| **Amazon EFS** | Hệ thống tệp dùng chung (Shared Storage) qua NFSv4.1 | Mount vào cùng thư mục (ví dụ `/mnt/efs` hoặc `/shared`) trên toàn bộ các node để đồng bộ mã nguồn MPI, file thực thi, dữ liệu đầu vào và kết quả đo. |
| **Amazon VPC** | Hạ tầng mạng cô lập cho cụm | Dải IP `10.0.0.0/16`, triển khai trên 1 Availability Zone (ví dụ `us-east-1a`) để giảm độ trễ liên node và tương thích với Cluster Placement Group. |
| **EC2 Placement Group** | Tối ưu hiệu năng mạng nội bộ cho MPI | Sử dụng chiến lược **Cluster** để đặt các instance `c5.large` gần nhau về mặt vật lý, giảm latency và tăng throughput khi truyền thông điệp MPI (`MPI_Send`/`MPI_Recv`, `MPI_Reduce`, `MPI_Bcast`). |
| **IAM (`LabRole` / `LabInstanceProfile`)** | Cấp quyền cho EC2 truy cập S3/CloudWatch | Tuân thủ quy định Learner Lab: **không tạo mới IAM User/Role**, chỉ sử dụng sẵn `LabRole` và `LabInstanceProfile`. |
| **Amazon S3** | Lưu trữ script cài đặt, mã nguồn và kết quả benchmark | Lưu script cài đặt OpenMPI/`mpi4py`, source code C/Python, file log thời gian chạy và biểu đồ Speedup/Efficiency. |
| **Amazon CloudWatch** | Giám sát tài nguyên hệ thống | Theo dõi `CPUUtilization`, `NetworkIn`, `NetworkOut`, `StatusCheckFailed` (sẽ tích hợp đầy đủ và tạo Dashboard/Alarm ở Tuần 3). |

### 3.2. Bảng đối chiếu ràng buộc AWS Learner Lab & Yêu cầu đề tài

| Ràng buộc | Yêu cầu quy định | Phương án tuân thủ |
| :--- | :--- | :--- |
| **Region** | Chỉ dùng `us-east-1` hoặc `us-west-2` | Cố định triển khai tại `us-east-1` (N. Virginia). |
| **IAM** | Chỉ dùng `LabRole` / `LabInstanceProfile`, không tạo IAM user/role | Sử dụng `LabInstanceProfile` có sẵn trong tài khoản Learner Lab. |
| **Kích thước & số lượng EC2** | Từ `nano` đến `large`, tối đa 9 instance, tối đa 32 vCPU/region; **Đề tài yêu cầu tối đa 8 vCPU** | Dùng tối đa **4 node `c5.large`** (4 × 2 vCPU = **8 vCPU**). |
| **Dung lượng EBS** | Tối đa 100 GB (`gp2`/`gp3`) | Mỗi node cấp 20 GB `gp3` (tối đa 4 × 20 GB = 80 GB ≤ 100 GB). |
| **Tagging** | Bắt buộc gắn tag `Project` và `Owner` | Gắn chuẩn `Project=HPC-MPI-Cluster`, `Owner=24110329` cho mọi tài nguyên hỗ trợ tag. |
| **Quản lý chi phí** | Dừng/xóa tài nguyên sau mỗi phiên đo | Stop EC2 ngay sau mỗi phiên làm việc; chưa tạo EC2 chạy liên tục trong Tuần 1, chỉ thiết lập nền tảng mạng/S3 không tốn phí (hoặc xóa NAT/EFS nếu chưa dùng). |
## 4. Thiết kế kiến trúc & Sơ đồ hệ thống

### 4.1. Sơ đồ kiến trúc (Architecture Diagram)

![Sơ đồ kiến trúc hệ thống HPC Mini Cluster với OpenMPI trên AWS EC2 và EFS](assets/so_do_kien_truc_hpc_mpi.png)

### 4.2. Quy hoạch mạng & Bảo mật (VPC, Subnet, Security Groups)

| Thành phần | Tên / ID tài nguyên | Cấu hình chi tiết |
| :--- | :--- | :--- |
| **VPC** | `vpc-055b6c11093398860` | CIDR: `10.0.0.0/16`, bật DNS hostnames & DNS resolution (bắt buộc để mount EFS bằng DNS). |
| **Public Subnet (AZ a)** | `subnet-079e7a91c7d93f9ef` | AZ: `us-east-1a`, chứa cụm EC2 & EFS Mount Target (`10.0.13.255`). |
| **Public Subnet (AZ b)** | `subnet-0ca9ca9a25a712e1f` | AZ: `us-east-1b`, chứa EFS Mount Target dự phòng (`10.0.26.60`). |
| **Internet Gateway** | IGW (Create VPC flow) | Gắn với `vpc-055b6c11093398860`, định tuyến `0.0.0.0/0` → IGW. |
| **Placement Group** | `hpc-cluster-pg` (dự kiến Tuần 2) | Strategy: `cluster` (đặt các node `c5.large` trong `us-east-1a` để giảm độ trễ MPI). |
| **SG 1 (Cluster Nodes)** | `hpc-node-sg` (`sg-095f924e49449806a`) | **Inbound:**<br>- TCP `22` (SSH) để quản trị từ xa.<br>- *(Tuần 2 bổ sung)* `All Traffic` từ chính `hpc-node-sg` (Self-referencing rule) để OpenMPI giao tiếp thông suốt giữa các node.<br>**Outbound:** All traffic. |
| **SG 2 (EFS)** | `hpc-efs-sg` (`sg-0e1fe0ce32d3894f8`) | **Inbound:**<br>- TCP `2049` (NFS) từ các node trong VPC / `hpc-node-sg`.<br>**Outbound:** All traffic. |

### 4.3. Quy chuẩn Tagging

Tất cả tài nguyên tạo trong dự án áp dụng bộ tag thống nhất:
- `Project`: `HPC-MPI-Cluster`
- `Owner`: `24110329`
- `Course`: `CloudComputing-HK1-2627`

---

## 5. Thiết lập nền tảng Tuần 1 (Foundation Setup) & Minh chứng

> **Hướng dẫn cập nhật trước khi nộp:** Sinh viên thực hiện các bước bên dưới trên AWS Learner Lab (`us-east-1`), đánh dấu trạng thái thực tế (`[x]`), điền tên/ID tài nguyên thật và chèn ảnh chụp màn hình vào thư mục `evidence/week1/` (ảnh chụp bắt buộc thấy rõ **AWS Account ID**, **Region**, và **Thời gian** trên góc màn hình hoặc terminal).

### 5.1. Checklist thiết lập nền tảng Tuần 1

- [x] **Kiểm tra tài khoản AWS Learner Lab & Region:** Đăng nhập AWS Console (Account ID `460769032798`), chọn Region `us-east-1`, chạy `aws sts get-caller-identity; date` trên CloudShell và kiểm tra `LabRole`.
- [x] **Khởi tạo VPC & Subnet:** Tạo VPC `vpc-055b6c11093398860` qua Create VPC flow (cùng các subnet tại `us-east-1a` `subnet-079e7a91c7d93f9ef` và `us-east-1b` `subnet-0ca9ca9a25a712e1f`).
- [x] **Cấu hình Security Groups:** Tạo `hpc-node-sg` (`sg-095f924e49449806a`, SSH TCP 22) và `hpc-efs-sg` (`sg-0e1fe0ce32d3894f8`, NFS TCP 2049).
- [x] **Khởi tạo EFS & Kiểm thử mount:** Tạo `hpc-efs` (`fs-0e4810091ecea9c1d`) với 2 Mount Target trạng thái `Available`; dùng máy tạm `hpc-test` (`t3.micro`, `i-020dd8fb77ac5ece9`) kiểm tra mount vào `/shared`, ghi/đọc `test.txt` (`EFS OK`), sau đó **Terminate** máy tạm để tránh tốn phí.
- [x] **Khởi tạo S3 Bucket nền tảng:** Tạo bucket `hpc-mpi-460769032798-us-east-1-an` tại `us-east-1` để lưu script cài đặt, mã nguồn MPI và kết quả benchmark.
- [ ] **Tạo Cluster Placement Group (Tuần 2):** Tạo `hpc-cluster-pg` (strategy: `cluster`) khi khởi chạy cụm EC2 `c5.large`.

### 5.2. Bảng ghi nhận tài nguyên thực tế trên AWS Learner Lab (`Account: 460769032798`, `us-east-1`)

| Loại tài nguyên | Tên / Tag `Name` | Resource ID thực tế | Region / AZ | Trạng thái ghi nhận (10/12/2026) |
| :--- | :--- | :--- | :--- | :--- |
| VPC | VPC (Create VPC flow) | `vpc-055b6c11093398860` | `us-east-1` | Đã tạo |
| Subnet (AZ a) | Subnet 1 | `subnet-079e7a91c7d93f9ef` | `us-east-1a` | Đã tạo |
| Subnet (AZ b) | Subnet 2 | `subnet-0ca9ca9a25a712e1f` | `us-east-1b` | Đã tạo |
| Security Group (Nodes) | `hpc-node-sg` | `sg-095f924e49449806a` | `us-east-1` | Đã tạo (SSH 22) |
| Security Group (EFS) | `hpc-efs-sg` | `sg-0e1fe0ce32d3894f8` | `us-east-1` | Đã tạo (NFS 2049) |
| EFS File System | `hpc-efs` | `fs-0e4810091ecea9c1d` | `us-east-1` (Regional) | Available (6.00 KiB) |
| EFS Mount Target 1 | — | `fsmt-0e1c32fc2fdc7b729` (`10.0.13.255`) | `us-east-1a` | Available |
| EFS Mount Target 2 | — | `fsmt-09e2c8dcd72091c8f` (`10.0.26.60`) | `us-east-1b` | Available |
| S3 Bucket | `hpc-mpi-460769032798-us-east-1-an` | `arn:aws:s3:::hpc-mpi-460769032798-us-east-1-an` | `us-east-1` | Đã tạo |
| EC2 Test Instance | `hpc-test` (`t3.micro`) | `i-020dd8fb77ac5ece9` | `us-east-1` | Đã Terminate sau khi test EFS |
| IAM Role | `LabRole` | `LabRole` (7 policies) | Global | Đã kiểm tra |
| Placement Group | `hpc-cluster-pg` | `[Tạo khi launch cluster Tuần 2]` | `us-east-1` | Kế hoạch Tuần 2 |

### 5.3. Minh chứng (Screenshots Console / CLI — Ngày 10/12/2026)

*Toàn bộ ảnh chụp hiển thị rõ **Account ID (`4607-6903-2798`)**, **Region (`us-east-1`)**, và **thời gian thực hiện (`Thu Dec 10 2026`)**.*

1. **Minh chứng 1 — Kiểm tra danh tính IAM (`aws sts get-caller-identity; date`) trong CloudShell (`11:50:49 UTC`):**  
   ![CloudShell Identity](evidence/week1/Minh%20chung/K%E1%BA%BFt%20qu%E1%BA%A3%20l%E1%BB%87nh%20trong%20CloudShel.png)

2. **Minh chứng 2 — Kiểm tra quyền `LabRole` trong IAM Console:**  
   ![IAM LabRole](evidence/week1/Minh%20chung/LabRole.png)

3. **Minh chứng 3 — Tạo VPC thành công (`Create a VPC flow`):**  
   ![VPC Created](evidence/week1/Minh%20chung/Resource%20map%20c%E1%BB%A7a%20VPC.png)

4. **Minh chứng 4 — Security Group cho cluster nodes (`hpc-node-sg` — `sg-095f924e49449806a`):**  
   ![Inbound rules hpc-node-sg](evidence/week1/Minh%20chung/Inbound%20rules%20c%E1%BB%A7a%20hpc-node-sg.png)

5. **Minh chứng 5 — Security Group cho EFS (`hpc-efs-sg` — `sg-0e1fe0ce32d3894f8`):**  
   ![Inbound rules hpc-efs-sg](evidence/week1/Minh%20chung/Inbound%20rules%20c%E1%BB%A7a%20hpc-efs-sg.png)

6. **Minh chứng 6 — EFS `hpc-efs` (`fs-0e4810091ecea9c1d`) và Mount Targets ở trạng thái `Available`:**  
   ![EFS Mount Targets Available](evidence/week1/Minh%20chung/EFS%20v%C3%A0%20mount%20target%20%E1%BB%9F%20tr%E1%BA%A1ng%20th%C3%A1i%20Available.png)

7. **Minh chứng 7 — Kiểm thử mount EFS vào `/shared` trên EC2 (`Thu Dec 10 14:05:29 UTC 2026`):**  
   ![EFS Mounted at /shared](evidence/week1/Minh%20chung/EFS%20%C4%91%C3%A3%20mount%20v%C3%A0o%20shared.png)

8. **Minh chứng 8 — Đã Terminate máy tạm `hpc-test` (`i-020dd8fb77ac5ece9`) sau khi kiểm thử:**  
   ![EC2 Terminated](evidence/week1/Minh%20chung/M%C3%A1y%20t%E1%BA%A1m%20%E1%BB%9F%20tr%E1%BA%A1ng%20th%C3%A1i%20Terminated.png)

9. **Minh chứng 9 — Tạo Amazon S3 Bucket (`hpc-mpi-460769032798-us-east-1-an`):**  
   ![S3 Bucket Created](evidence/week1/Minh%20chung/Bucket%20v%C3%A0%20tag.png)

---

## 6. Nhật ký làm việc Tuần 1 (Weekly Worklog)

> Yêu cầu chung: Sinh viên làm việc tối thiểu **8 giờ/tuần**, ghi rõ vai trò và số giờ thực tế.

| Ngày | Sinh viên (MSSV) | Vai trò | Công việc đã thực hiện | Kết quả / Đầu ra | Số giờ |
| :--- | :--- | :--- | :--- | :--- | :-: |
| `10/12/2026` | `24110329` | Nghiên cứu & Thiết kế | Đọc yêu cầu đề tài HPC mini, nghiên cứu giới hạn AWS Learner Lab (`c5.large`, EFS, Placement Group, `LabRole`), định hướng bài toán MPI và lộ trình Phase 2–3. | Bảng đặc tả dịch vụ & giới hạn hạ tầng. | `3.0h` |
| `10/12/2026` | `24110329` | Thiết kế kiến trúc | Thiết kế topology mạng VPC, phân tách Security Group cho MPI & NFS, xuất hình ảnh sơ đồ kiến trúc hệ thống (`assets/so_do_kien_truc_hpc_mpi.png`). | Sơ đồ kiến trúc & quy hoạch IP/SG. | `2.0h` |
| `10/12/2026` | `24110329` | Triển khai nền tảng | Thiết lập VPC, Subnets, `hpc-node-sg`, `hpc-efs-sg`, EFS `hpc-efs`, S3 `hpc-mpi-460769032798-us-east-1-an`, kiểm tra `LabRole`, test mount `/shared` bằng `hpc-test` rồi terminate máy tạm trên AWS Learner Lab (`us-east-1`). | Hạ tầng nền tảng trên AWS + 9 ảnh minh chứng. | `2.5h` |
| `11/12/2026` | `24110329` | Báo cáo & Git | Khởi tạo repository GitHub, tạo cấu trúc `evidence`, chèn minh chứng và hoàn thiện báo cáo tiến độ Tuần 1. | File `bao_cao_tien_do_tuan_1.md` & `evidence/` trên Git. | `1.0h` |
| **Tổng cộng** | | | *(Đạt yêu cầu ≥ 8.0 giờ/tuần)* | | **`8.5h`** |

---

## 7. Minh bạch sử dụng AI (AI Usage Declaration)

Tuân thủ quy định môn học về sử dụng công cụ AI/LLM:
- **Các nội dung có sự hỗ trợ của AI:**
  - Tham khảo cấu trúc chuẩn của cụm HPC dùng OpenMPI trên AWS EC2 + EFS + Cluster Placement Group.
  - Hỗ trợ soạn thảo cấu trúc báo cáo tiến độ Tuần 1 (`bao_cao_tien_do_tuan_1.md`) và vẽ hình ảnh sơ đồ kiến trúc (`assets/so_do_kien_truc_hpc_mpi.png`) dựa trên thông số hạ tầng thực tế.
- **Phần sinh viên tự thực hiện và kiểm chứng:**
  - Trực tiếp đăng nhập, cấu hình, gắn tag và kiểm tra toàn bộ tài nguyên nền tảng trên AWS Learner Lab (`us-east-1`).
  - Tự đọc hiểu kiến trúc VPC, cơ chế hoạt động của Security Group (Self-referencing rule cho OpenMPI, NFS port 2049 cho EFS), Placement Group và sẵn sàng giải trình chi tiết khi vấn đáp.

---

## 8. Kế hoạch Tuần 2 (Core Implementation & Component Testing)

1. Khởi tạo **Amazon EFS** và Mount Target trong `hpc-public-subnet-1a` với `hpc-efs-sg`.
2. Khởi chạy **3–4 EC2 `c5.large`** (1 Master + 2–3 Workers) trong `hpc-cluster-pg`, gắn `hpc-nodes-sg` và `LabInstanceProfile`.
3. Viết bash script cài đặt tự động **OpenMPI** (và Python `mpi4py`), cấu hình SSH không mật khẩu giữa các node, và tự động mount EFS vào `/mnt/efs`.
4. Kiểm thử từng thành phần: kiểm tra `df -h` (EFS dùng chung), `mpirun` qua các node bằng hostfile, và chạy thử bài toán song song đầu tiên (tính $\pi$, nhân ma trận).
5. **Stop các EC2 instance ngay sau khi kết thúc mỗi buổi đo/thử nghiệm** để bảo toàn ngân sách Learner Lab.
