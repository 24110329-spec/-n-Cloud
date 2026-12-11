# BÁO CÁO TIẾN ĐỘ TUẦN 1

**Môn học:** Điện toán Đám mây (Cloud Computing) — Đợt 2, HK1 2026–2027  
**Giảng viên hướng dẫn (GVHD):** Huỳnh Xuân Phụng  
**Nhóm chuyên đề:** Networking & Compute  
**Đề tài (Phase 1):** A High-Performance Computing Cluster (HPC mini) with MPI on EC2 and EFS  
**Định hướng đề tài lớn:** An on-demand HPC platform for scientific research  
**Repository GitHub:** <https://github.com/24110329-spec/-n-Cloud>  
**Tuần báo cáo:** Tuần 1 / 4 (Giai đoạn: Nghiên cứu dịch vụ, Thiết kế kiến trúc, Vẽ sơ đồ, Thiết lập nền tảng & Gắn Tag)

---

## 1. Thông tin nhóm thực hiện

| STT | Họ và tên | MSSV | Vai trò phụ trách | Số giờ Tuần 1 |
| :-: | :--- | :--- | :--- | :-: |
| 1 | `[Cần điền: Họ và tên SV1]` | `24110329` | `[Cần điền: Thiết kế kiến trúc, VPC/EC2/EFS, MPI]` | `[>= 8h]` |
| 2 | `[Cần điền: Họ và tên SV2 (nếu có)]` | `[MSSV2]` | `[Cần điền: S3/CloudWatch, Tagging, Tài liệu & Diagram]` | `[>= 8h]` |

> **Lưu ý:** Nếu nhóm chỉ có 1 sinh viên, xóa dòng SV2 trước khi nộp. Mỗi sinh viên cần đảm bảo tối thiểu **8 giờ/tuần**.

---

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

| Ràng buộc | Yêu cầu quy định | Phương án tuân thủ của nhóm |
| :--- | :--- | :--- |
| **Region** | Chỉ dùng `us-east-1` hoặc `us-west-2` | Cố định triển khai tại `us-east-1` (N. Virginia). |
| **IAM** | Chỉ dùng `LabRole` / `LabInstanceProfile`, không tạo IAM user/role | Sử dụng `LabInstanceProfile` có sẵn trong tài khoản Learner Lab. |
| **Kích thước & số lượng EC2** | Từ `nano` đến `large`, tối đa 9 instance, tối đa 32 vCPU/region; **Đề tài yêu cầu tối đa 8 vCPU** | Dùng tối đa **4 node `c5.large`** (4 × 2 vCPU = **8 vCPU**). |
| **Dung lượng EBS** | Tối đa 100 GB (`gp2`/`gp3`) | Mỗi node cấp 20 GB `gp3` (tối đa 4 × 20 GB = 80 GB ≤ 100 GB). |
| **Tagging** | Bắt buộc gắn tag `Project` và `Owner` | Gắn chuẩn `Project=HPC-MPI-Cluster`, `Owner=24110329` (hoặc tên nhóm) cho mọi tài nguyên hỗ trợ tag. |
| **Quản lý chi phí** | Dừng/xóa tài nguyên sau mỗi phiên đo | Stop EC2 ngay sau mỗi phiên làm việc; chưa tạo EC2 chạy liên tục trong Tuần 1, chỉ thiết lập nền tảng mạng/S3 không tốn phí (hoặc xóa NAT/EFS nếu chưa dùng). |

### 3.3. Định hướng bài toán song song & lộ trình nghiên cứu dài hạn

- **Bài toán thử nghiệm (Tuần 2–4):**
  1. Tính gần đúng số $\pi$ (Monte Carlo hoặc tích phân số bằng MPI).
  2. Nhân ma trận phân tán (`Matrix Multiplication`).
  3. Bài toán mô phỏng (ví dụ: truyền nhiệt 1D/2D hoặc mô phỏng Monte Carlo).
- **Chỉ số đánh giá:** Thời gian thực thi $T_p$ theo số lượng process/node $p$, hệ số tăng tốc $S(p) = \frac{T_1}{T_p}$ và hiệu suất song song $E(p) = \frac{S(p)}{p}$.
- **Liên kết đề tài lớn (Phase 2, Phase 3 & Nghiên cứu):**
  - *Phase 2:* Mở rộng thành cụm có bộ lập lịch **Slurm** và tự động cấp phát node.
  - *Phase 3:* So sánh hiệu năng và chi phí với dịch vụ **AWS Batch** trên các bài toán thực tế.
  - *Hướng nghiên cứu:* Kiểm chứng **Định luật Amdahl** (Strong Scaling — kích thước bài toán cố định) và **Định luật Gustafson** (Weak Scaling — kích thước bài toán tăng theo số node) trên hạ tầng đám mây AWS.

---

## 4. Thiết kế kiến trúc & Sơ đồ hệ thống

### 4.1. Sơ đồ kiến trúc (Architecture Diagram)

```mermaid
flowchart TB
    User["Sinh viên / SSH Client"] -->|SSH Port 22| IGW["Internet Gateway"]

    subgraph AWS["AWS Cloud - Region: us-east-1 (Learner Lab)"]
        subgraph VPC["VPC (10.0.0.0/16) - Tags: Project, Owner"]
            IGW --> RT["Route Table (0.0.0.0/0 -> IGW)"]
            RT --> Subnet["Public Subnet (10.0.1.0/24) - AZ: us-east-1a"]

            subgraph SubnetArea["Subnet: us-east-1a"]
                subgraph PG["Cluster Placement Group (hpc-cluster-pg)"]
                    Master["hpc-master (EC2 c5.large - 2 vCPU, 4GB RAM) - LabInstanceProfile"]
                    W1["hpc-worker-1 (EC2 c5.large - 2 vCPU, 4GB RAM) - LabInstanceProfile"]
                    W2["hpc-worker-2 (EC2 c5.large - 2 vCPU, 4GB RAM) - LabInstanceProfile"]
                    W3["hpc-worker-3 (EC2 c5.large - 2 vCPU, 4GB RAM) - LabInstanceProfile"]

                    Master <-->|"SSH & OpenMPI (SG nội bộ)"| W1
                    Master <-->|"SSH & OpenMPI (SG nội bộ)"| W2
                    Master <-->|"SSH & OpenMPI (SG nội bộ)"| W3
                    W1 <-->|"MPI All-to-All"| W2
                    W2 <-->|"MPI All-to-All"| W3
                end

                EFSMT["EFS Mount Target (10.0.1.x - NFS Port 2049)"]
                Master -->|"Mount /mnt/efs (NFSv4.1)"| EFSMT
                W1 -->|"Mount /mnt/efs (NFSv4.1)"| EFSMT
                W2 -->|"Mount /mnt/efs (NFSv4.1)"| EFSMT
                W3 -->|"Mount /mnt/efs (NFSv4.1)"| EFSMT
            end

            EFSMT --- EFS[("Amazon EFS (hpc-shared-efs)")]
        end

        S3[("Amazon S3 Bucket (hpc-mpi-artifacts-24110329)")]
        CW["Amazon CloudWatch (Metrics & Alarms)"]

        Master -.->|"Upload/Download scripts & results"| S3
        Master -.->|"EC2 / EFS Metrics"| CW
        W1 -.->|"EC2 Metrics"| CW
        W2 -.->|"EC2 Metrics"| CW
        W3 -.->|"EC2 Metrics"| CW
    end
```

### 4.2. Quy hoạch mạng & Bảo mật (VPC, Subnet, Security Groups)

| Thành phần | Tên tài nguyên dự kiến | Cấu hình chi tiết |
| :--- | :--- | :--- |
| **VPC** | `hpc-mpi-vpc` | CIDR: `10.0.0.0/16`, Enable DNS hostnames & DNS resolution (bắt buộc để mount EFS bằng DNS). |
| **Public Subnet** | `hpc-public-subnet-1a` | CIDR: `10.0.1.0/24`, AZ: `us-east-1a`, Auto-assign public IPv4 enabled. |
| **Internet Gateway** | `hpc-igw` | Gắn với `hpc-mpi-vpc`. |
| **Route Table** | `hpc-public-rt` | `10.0.0.0/16` → `local`; `0.0.0.0/0` → `hpc-igw`. |
| **Placement Group** | `hpc-cluster-pg` | Strategy: `cluster`. |
| **SG 1 (Cluster Nodes)** | `hpc-nodes-sg` | **Inbound:**<br>- TCP `22` (SSH) từ IP của sinh viên (hoặc giới hạn khi thao tác).<br>- `All Traffic` từ chính `hpc-nodes-sg` (Self-referencing rule) để OpenMPI và SSH nội bộ giao tiếp thông suốt.<br>**Outbound:** All traffic. |
| **SG 2 (EFS)** | `hpc-efs-sg` | **Inbound:**<br>- TCP `2049` (NFS) từ nguồn `hpc-nodes-sg`.<br>**Outbound:** All traffic. |

### 4.3. Quy chuẩn Tagging

Tất cả tài nguyên tạo trong dự án áp dụng bộ tag thống nhất:
- `Project`: `HPC-MPI-Cluster`
- `Owner`: `24110329` *(hoặc `24110329-nhom`)*
- `Course`: `CloudComputing-HK1-2627`
- `ManagedBy`: `Manual-Week1` *(sẽ cập nhật sang IaC ở Tuần 3 nếu dùng CloudFormation/Terraform)*

---

## 5. Thiết lập nền tảng Tuần 1 (Foundation Setup) & Minh chứng

> **Hướng dẫn cập nhật trước khi nộp:** Sinh viên thực hiện các bước bên dưới trên AWS Learner Lab (`us-east-1`), đánh dấu trạng thái thực tế (`[x]`), điền tên/ID tài nguyên thật và chèn ảnh chụp màn hình vào thư mục `evidence/week1/` (ảnh chụp bắt buộc thấy rõ **AWS Account ID**, **Region**, và **Thời gian** trên góc màn hình hoặc terminal).

### 5.1. Checklist thiết lập nền tảng Tuần 1

- [ ] **Kiểm tra tài khoản AWS Learner Lab & Region:** Đăng nhập AWS Console, chọn Region `us-east-1`, xác minh vai trò `LabRole` / `LabInstanceProfile` hoạt động bình thường.
- [ ] **Khởi tạo VPC & Subnet:** Tạo `hpc-mpi-vpc` (`10.0.0.0/16`), bật DNS hostnames, tạo `hpc-public-subnet-1a` (`10.0.1.0/24`), gắn `hpc-igw` và cấu hình `hpc-public-rt`.
- [ ] **Cấu hình Security Groups:** Tạo `hpc-nodes-sg` (SSH 22 + All Traffic từ chính SG) và `hpc-efs-sg` (NFS 2049 từ `hpc-nodes-sg`).
- [ ] **Tạo Cluster Placement Group:** Tạo `hpc-cluster-pg` (strategy: `cluster`).
- [ ] **Tạo S3 Bucket nền tảng:** Tạo bucket lưu trữ script/kết quả (ví dụ `hpc-mpi-artifacts-24110329-<suffix>`), bật Block Public Access, gắn tag `Project` và `Owner`.
- [ ] **Kiểm tra Tagging & Chi phí:** Xác minh toàn bộ tài nguyên đã gắn đủ tag `Project` và `Owner`; kiểm tra AWS Billing/Learner Lab budget không phát sinh chi phí chạy ngầm cuối Tuần 1.

### 5.2. Bảng ghi nhận tài nguyên đã tạo trên AWS Learner Lab

| Loại tài nguyên | Tên / Tag `Name` | Resource ID / ARN thực tế | Region | Trạng thái cuối Tuần 1 |
| :--- | :--- | :--- | :--- | :--- |
| VPC | `hpc-mpi-vpc` | `[Cần điền: vpc-...]` | `us-east-1` | `[Chưa tạo / Đã tạo]` |
| Subnet | `hpc-public-subnet-1a` | `[Cần điền: subnet-...]` | `us-east-1` | `[Chưa tạo / Đã tạo]` |
| Security Group (Nodes) | `hpc-nodes-sg` | `[Cần điền: sg-...]` | `us-east-1` | `[Chưa tạo / Đã tạo]` |
| Security Group (EFS) | `hpc-efs-sg` | `[Cần điền: sg-...]` | `us-east-1` | `[Chưa tạo / Đã tạo]` |
| Placement Group | `hpc-cluster-pg` | `[Cần điền: pg-...]` | `us-east-1` | `[Chưa tạo / Đã tạo]` |
| S3 Bucket | `hpc-mpi-artifacts-...` | `[Cần điền: tên bucket thật]` | `us-east-1` | `[Chưa tạo / Đã tạo]` |
| IAM Instance Profile | `LabInstanceProfile` | `LabInstanceProfile` (có sẵn) | Global | `[Đã kiểm tra]` |

### 5.3. Minh chứng (Screenshots Console / CLI)

*Yêu cầu môn học: ảnh chụp màn hình cần hiển thị rõ **Account ID**, **Region**, và **thời gian thực hiện**.*

1. **Minh chứng 1 — AWS Learner Lab Console & IAM `LabRole`:**  
   `[Chèn ảnh: evidence/week1/01_learner_lab_iam_role.png]`
2. **Minh chứng 2 — VPC, Subnet, Internet Gateway & Route Table:**  
   `[Chèn ảnh: evidence/week1/02_vpc_subnet_setup.png]`
3. **Minh chứng 3 — Security Groups & Cluster Placement Group:**  
   `[Chèn ảnh: evidence/week1/03_sg_placement_group.png]`
4. **Minh chứng 4 — S3 Bucket & Tagging (`Project`, `Owner`):**  
   `[Chèn ảnh: evidence/week1/04_s3_and_tags.png]`

---

## 6. Nhật ký làm việc Tuần 1 (Weekly Worklog)

> Yêu cầu chung: Mỗi sinh viên làm việc tối thiểu **8 giờ/tuần**, ghi rõ vai trò và số giờ thực tế.

| Ngày | Thành viên (MSSV) | Vai trò | Công việc đã thực hiện | Kết quả / Đầu ra | Số giờ |
| :--- | :--- | :--- | :--- | :--- | :-: |
| `[DD/MM/2026]` | `[SV1 - 24110329]` | Nghiên cứu & Thiết kế | Đọc yêu cầu đề tài HPC mini, nghiên cứu giới hạn AWS Learner Lab (`c5.large`, EFS, Placement Group, `LabRole`), định hướng bài toán MPI và lộ trình Phase 2–3. | Bảng đặc tả dịch vụ & giới hạn hạ tầng. | `[VD: 3.0h]` |
| `[DD/MM/2026]` | `[SV1 - 24110329]` | Thiết kế kiến trúc | Thiết kế topology mạng VPC, phân tách Security Group cho MPI & NFS, vẽ sơ đồ kiến trúc hệ thống. | Sơ đồ kiến trúc Mermaid & quy hoạch IP/SG. | `[VD: 2.5h]` |
| `[DD/MM/2026]` | `[SV1 - 24110329]` | Triển khai nền tảng | Thiết lập VPC, Subnet, IGW, Route Table, Security Groups, Cluster Placement Group, S3 bucket trên AWS Learner Lab (`us-east-1`), gắn tag `Project`/`Owner` và chụp minh chứng. | Hạ tầng nền tảng trên AWS + ảnh minh chứng. | `[VD: 2.5h]` |
| `[DD/MM/2026]` | `[SV1 - 24110329]` | Báo cáo & Git | Khởi tạo repository GitHub, hoàn thiện báo cáo tiến độ Tuần 1 và worklog. | File `bao_cao_tien_do_tuan_1.md` trên Git. | `[VD: 1.0h]` |
| **Tổng cộng SV1** | | | *(Cần đảm bảo ≥ 8.0 giờ)* | | **`[Cần điền tổng giờ]`** |

*(Nếu có SV2, bổ sung thêm các dòng nhật ký tương ứng cho SV2 và dòng Tổng cộng SV2 ≥ 8.0 giờ).*

---

## 7. Minh bạch sử dụng AI (AI Usage Declaration)

Tuân thủ quy định môn học về sử dụng công cụ AI/LLM:
- **Các nội dung có sự hỗ trợ của AI:**
  - Tham khảo cấu trúc chuẩn của cụm HPC dùng OpenMPI trên AWS EC2 + EFS + Cluster Placement Group.
  - Hỗ trợ soạn thảo cấu trúc báo cáo tiến độ Tuần 1 (`bao_cao_tien_do_tuan_1.md`) và mã sơ đồ kiến trúc Mermaid.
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
