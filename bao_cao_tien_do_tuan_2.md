# BÁO CÁO TIẾN ĐỘ TUẦN 2

**Môn học:** Điện toán Đám mây (Cloud Computing) — Đợt 2, HK1 2026–2027  
**Giảng viên hướng dẫn (GVHD):** Huỳnh Xuân Phụng  
**Nhóm chuyên đề:** Networking & Compute  
**Đề tài:** A High-Performance Computing Cluster (HPC mini) with MPI on EC2 and EFS  
**Repository GitHub:** <https://github.com/24110329-spec/-n-Cloud>  
**Tuần báo cáo:** Tuần 2 / 4 (Giai đoạn: Triển khai cốt lõi & Kiểm thử từng thành phần — Core Implementation & Component Testing)

---

## 1. Thông tin sinh viên thực hiện (Nhóm 1 thành viên)

| Họ và tên | MSSV | Vai trò phụ trách | Số giờ Tuần 2 |
| :--- | :--- | :--- | :-: |
| `Trần Thanh Thảo` | `24110329` | Thực hiện toàn bộ: Triển khai cụm 4 EC2 `c5.large`, cấu hình SG/EFS/SSH, viết script `setup-node.sh`, mã nguồn `mpi4py`, chạy kiểm thử & báo cáo | `8.5h` |

---

## 2. Mục tiêu Tuần 2 (Theo kế hoạch đã đề ra từ Tuần 1)

1. Sử dụng **Amazon EFS** và Mount Target trong subnet `us-east-1a` (`subnet-079e7a91c7d93f9ef`) với `hpc-efs-sg`.
2. Khởi chạy **3–4 EC2 `c5.large`** (1 Master/Head + 2–3 Workers) trong `hpc-cluster-pg`, gắn `hpc-node-sg` và `LabInstanceProfile`.
3. Viết bash script cài đặt tự động **OpenMPI** (và Python `mpi4py`), cấu hình **SSH không mật khẩu** giữa các node, và tự động mount EFS dùng chung.
4. Kiểm thử từng thành phần: kiểm tra `df -h` (EFS dùng chung), `mpirun` qua các node bằng `hostfile`, và chạy thử bài toán song song đầu tiên (tính $\pi$, nhân ma trận).
5. **Stop các EC2 instance ngay sau khi kết thúc mỗi buổi đo/thử nghiệm** để bảo toàn ngân sách AWS Learner Lab.

---

## 3. Đánh giá tiến độ Tuần 2: Những phần ĐÃ LÀM và CHƯA LÀM

### 3.1. Bảng tổng hợp đánh giá theo từng đầu mục kế hoạch

| Hạng mục Tuần 2 | Trạng thái | Kết quả thực tế ghi nhận | Phần chưa làm / Sai khác & Hướng xử lý |
| :--- | :---: | :--- | :--- |
| **1. Amazon EFS & Mount Target (`us-east-1a`)** | **Hoàn thành** | Tái sử dụng EFS `hpc-efs` (`fs-0e4810091ecea9c1d`) và Mount Target `fsmt-0e1c32fc2fdc7b729` (`us-east-1a`) với `hpc-efs-sg` (`sg-0e1fe0ce32d3894f8`). Cả 4 node đều mount thành công và đọc/ghi file dùng chung tức thời. | Subnet trên AWS giữ tên mặc định `Subnet 1` (`subnet-079e7a91c7d93f9ef`) thay vì đổi tên thành `hpc-public-subnet-1a`. |
| **2a. Cluster Placement Group (`hpc-cluster-pg`)** | **Bị chặn bởi SCP** | Thử tạo `hpc-cluster-pg` trên AWS Console nhưng **bị từ chối quyền** (`ec2:CreatePlacementGroup` explicit deny bởi Service Control Policy `p-wz8j6lep` của AWS Learner Lab). | **Chấp nhận giới hạn nền tảng:** Đúng theo đề bài *"a cluster placement group if possible"*, giải pháp thay thế là đặt toàn bộ 4 instance vào cùng 1 Availability Zone (`us-east-1a`) để giảm độ trễ mạng liên node. |
| **2b. Khởi chạy 4 EC2 `c5.large` & gắn SG/Tags** | **Hoàn thành** | Khởi chạy thành công **4 node `c5.large`** (1 Head `hpc-head` + 3 Workers `hpc-w1`, `hpc-w2`, `hpc-w3`) tại `us-east-1a`, tổng **8 vCPU** (đúng giới hạn ≤ 8 vCPU). Gắn đủ tag `Project`, `Owner`, `Name`, `Course`. | Trong bộ ảnh chụp Tuần 2 **chưa có ảnh xác nhận `LabInstanceProfile`** gắn trên từng node (cần kiểm tra và chụp bổ sung ở Tuần 3 khi tích hợp CloudWatch/S3). Ngoài ra, rule Inbound của `hpc-node-sg` hiển thị `All traffic` (1 rule) — cần rà soát lại Source ở Tuần 3 để siết đúng chuẩn bảo mật (chỉ mở `All traffic` nội bộ Self-referencing `hpc-node-sg` và port `22` theo IP quản trị). |
| **3a. Script cài tự động OpenMPI, `mpi4py` & mount EFS** | **Hoàn thành** | Đã viết [`scripts/setup-node.sh`](scripts/setup-node.sh) cài đặt `build-essential`, `openmpi-bin` (`4.1.6`), `libopenmpi-dev`, `nfs-common`, `mpi4py` (`4.1.2`), `numpy`, mount EFS qua NFSv4.1 và cấu hình `/etc/fstab`. | Đường dẫn mount sử dụng là `/shared` (thống nhất với Tuần 1) thay vì `/mnt/efs` như văn bản kế hoạch gốc. |
| **3b. Cấu hình SSH không mật khẩu & `hostfile`** | **Hoàn thành** | Đã cấu hình SSH không mật khẩu giữa `hpc-head` (`10.0.1.110`) và các worker (`10.0.5.128`, `10.0.6.19`, `10.0.9.52`), test `ssh 10.0.1.110 hostname`, cấu hình `~/.ssh/config` (`Host 10.0.*`, hết cảnh báo `known_hosts`), và bổ sung script tự động [`scripts/setup-ssh.sh`](scripts/setup-ssh.sh) (hỗ trợ `--role head/worker --hosts ...`). | Lưu ý khi chạy `--hosts "10.0.1.110"` để test đơn lẻ sẽ ghi đè `/shared/hostfile` về 1 node; cần truyền đủ 4 IP khi chạy toàn cụm ở Tuần 3. |
| **4a. Kiểm thử thành phần (`df -h`, SSH, `mpirun hostname`)** | **Hoàn thành** | Kiểm chứng `df -h /shared`, ghi file `/shared/check_w3.txt` từ `hpc-head` và đọc lại từ `10.0.5.128` qua SSH; chạy `mpirun --hostfile /shared/hostfile -np 8 hostname` trả về đủ 8 tiến trình trên cả 4 node. | Xuất hiện cảnh báo nhỏ `plm:rsh: Warning: setpgid(...) failed in parent with errno=Permission denied(13)` khi chạy trong phiên EC2 Instance Connect, không ảnh hưởng kết quả thực thi nhưng nên kiểm tra thêm khi tự động hóa ở Tuần 3. |
| **4b. Chạy thử & đo benchmark sơ bộ ($\pi$, nhân ma trận)** | **Hoàn thành** | Đã viết [`mpi/pi_mpi.py`](mpi/pi_mpi.py) và [`mpi/matmul_mpi.py`](mpi/matmul_mpi.py), chạy kiểm thử đơn lẻ (`-np 8`) và đo lặp 3 lần cho cả `p = 1, 2, 4, 8` lưu tại [`evidence/week2/benchmark_tuan2.log`](evidence/week2/benchmark_tuan2.log). | Chưa đo kịch bản `--map-by ppr:1:node` (1 rank/node tách Hyper-Threading), chưa tăng kích thước `matmul` (`2048x2048`/`4096x4096`) với `OMP_NUM_THREADS=1`, chưa vẽ đồ thị và chưa có bài toán **simulation** thứ 3 (chuyển sang Tuần 3–4). |
| **5. Stop EC2 sau buổi thử nghiệm** | **Hoàn thành** | Toàn bộ 4 instance (`hpc-head`, `hpc-w1`, `hpc-w2`, `hpc-w3`) đã được chuyển sang trạng thái **Stopping** lúc `23:06` ngày `17/12/2026`. | Duy trì kỷ luật Stop ngay sau mỗi phiên đo ở Tuần 3 và Tuần 4. |

### 3.2. Phân tích chi tiết các điểm nổi bật và vướng mắc đã xử lý

1. **Vướng mắc AWS Learner Lab — Cluster Placement Group bị SCP chặn:**
   - Khi tạo Placement Group `hpc-cluster-pg` trên EC2 Console (`20:18`, `17/12/2026`), hệ thống báo lỗi explicit deny từ Service Control Policy `arn:aws:organizations::294267953848:policy/o-k878gmo01j/service_control_policy/p-wz8j6lep` đối với hành động `ec2:CreatePlacementGroup`.
   - **Đánh giá:** Đây là giới hạn cứng của sandbox Learner Lab (không thể tự gỡ SCP), phù hợp với điều kiện *"a cluster placement group if possible"* trong đề bài. Toàn bộ 4 node vẫn được khởi chạy chung trong một Availability Zone (`us-east-1a`) để giữ độ trễ mạng thấp.
2. **Điều chỉnh Public IP cho Worker nodes để cài đặt gói phần mềm:**
   - Ở lần khởi chạy đầu tiên (`21:15`), chỉ `hpc-head` có Public IP còn `hpc-w1`, `hpc-w2`, `hpc-w3` không có Public IP (`-`). Vì VPC dùng Public Subnet và không triển khai NAT Gateway (để tiết kiệm chi phí Learner Lab), các worker không có Public IP sẽ không truy cập được Internet để chạy `apt-get` và `pip3` trong `setup-node.sh`.
   - Sau đó các worker đã được khởi chạy lại với Public IP (thể hiện qua các Instance ID mới ở ảnh chụp lúc `23:06`), nhờ đó cài đặt thành công OpenMPI/`mpi4py` trên toàn cụm.
   - **Lưu ý vận hành:** Sau mỗi lần Stop/Start EC2, Public IP có thể thay đổi nhưng Private IP (`10.0.1.110`, `10.0.9.52`, `10.0.6.19`, `10.0.5.128`) trong VPC được giữ cố định, nên `/shared/hostfile` dùng Private IP sẽ không bị hỏng giữa các phiên.
3. **Các điểm cần hoàn thiện ở Tuần 3:**
   - **Bảo mật (`hpc-node-sg`):** Cần kiểm tra lại Inbound rule của `sg-095f924e49449806a` để chắc chắn rule `All traffic` chỉ áp dụng cho source là chính `hpc-node-sg` (Self-referencing), không mở rộng ra `0.0.0.0/0`; đồng thời giữ rule SSH (`TCP 22`) giới hạn phạm vi hợp lý.
   - **Kiểm tra `LabInstanceProfile`:** Xác nhận và chụp minh chứng `LabInstanceProfile` đã gắn trên cả 4 EC2 trước khi đẩy metric/log lên CloudWatch và đồng bộ kết quả lên S3.
   - **Mở rộng bài toán & tối ưu phép đo Benchmark:** Bổ sung phép đo `--map-by ppr:1:node` (1 tiến trình/node) để đối chứng ảnh hưởng Hyper-Threading trên `c5.large`; tăng kích thước ma trận trong `matmul_mpi.py` (ví dụ `2048x2048` và `4096x4096`), thiết lập `OMP_NUM_THREADS=1` / `OPENBLAS_NUM_THREADS=1` để tránh BLAS đa luồng làm sai lệch phép đo MPI; và bổ sung thêm 1 bài toán **simulation** (hoặc chương trình C) để phục vụ đo Speedup/Efficiency và vẽ biểu đồ hoàn chỉnh ở Tuần 3–4.

---

## 4. Chi tiết triển khai & Kết quả kiểm thử thành phần (Ngày 17/12/2026)

### 4.1. Cấu hình cụm EC2 & Mạng thực tế (`Account: 4607-6903-2798`, `us-east-1`)

| Node | Instance Type | AZ | Instance ID (phiên chạy cuối `23:06`) | Private IP (`/shared/hostfile`) | Vai trò & Trạng thái cuối phiên |
| :--- | :---: | :---: | :--- | :---: | :--- |
| `hpc-head` | `c5.large` (2 vCPU, 4 GiB) | `us-east-1a` | `i-05a767d0d0f4518a0` | `10.0.1.110` (`slots=2`) | Master / Head node — **Stopping** |
| `hpc-w1` | `c5.large` (2 vCPU, 4 GiB) | `us-east-1a` | `i-0651c2cec678c1bf2` *(lần đầu: `i-09189ef4877d5b56b`)* | `10.0.9.52` (`slots=2`) | Worker 1 — **Stopping** |
| `hpc-w2` | `c5.large` (2 vCPU, 4 GiB) | `us-east-1a` | `i-0c06a1f46ed159e00` *(lần đầu: `i-0fdef03a3544995bb`)* | `10.0.6.19` (`slots=2`) | Worker 2 — **Stopping** |
| `hpc-w3` | `c5.large` (2 vCPU, 4 GiB) | `us-east-1a` | `i-093e099a49fc28224` *(lần đầu: `i-058b6855e037443ef`)* | `10.0.5.128` (`slots=2`) | Worker 3 — **Stopping** |

- **Hệ điều hành:** `Ubuntu 24.04.5 LTS` (`GNU/Linux 7.0.0-1021-aws x86_64`).
- **Tổng tài nguyên tính toán:** `4 × c5.large = 8 vCPU, 16 GiB RAM` (đạt đúng trần tối đa `8 vCPU` của đề tài).
- **Tags áp dụng:** `Project=HPC-MPI-Cluster`, `Owner=24110329`, `Course=CloudComputing-HK1-2627`, `Name=<node-name>`.

### 4.2. Script cài đặt & Mã nguồn MPI đã đưa lên GitHub

1. **Script cài đặt node ([`scripts/setup-node.sh`](scripts/setup-node.sh)):**
   - Nhận tham số `<EFS_FILE_SYSTEM_ID>` (`fs-0e4810091ecea9c1d`).
   - Cài đặt `build-essential`, `openmpi-bin`, `openmpi-common`, `libopenmpi-dev`, `nfs-common`, `python3-full`, `python3-pip`, `python3-dev`.
   - Cài đặt `mpi4py` và `numpy` qua `pip3`.
   - Mount `fs-0e4810091ecea9c1d.efs.us-east-1.amazonaws.com:/` vào `/shared` qua NFSv4.1 (`rsize=1048576,wsize=1048576,hard,timeo=600,retrans=2,noresvport`), lưu vào `/etc/fstab` với `_netdev`, và tạo symlink `/mnt/efs -> /shared`.
2. **Script tự động hóa SSH & `hostfile` ([`scripts/setup-ssh.sh`](scripts/setup-ssh.sh)):**
   - Hỗ trợ tham số `--role head|worker`, `--hosts <csv_ips>`, `--slots <n>`.
   - Tự cấu hình `~/.ssh/config` (`Host 10.0.*`, `StrictHostKeyChecking accept-new`, `LogLevel ERROR`), tạo/phân phối khóa `id_ed25519` qua `/shared/.ssh`, cập nhật `authorized_keys`, quét `known_hosts` bằng `ssh-keyscan`, và sinh `/shared/hostfile`.
3. **Bài toán tính $\pi$ song song ([`mpi/pi_mpi.py`](mpi/pi_mpi.py)):**
   - Sử dụng phương pháp tích phân số $\int_0^1 \frac{4}{1+x^2} dx$, phân chia vòng lặp theo `rank` và `size`, gom tổng về `rank 0` bằng `comm.reduce(..., op=MPI.SUM, root=0)`, đo thời gian bằng `MPI.Wtime()`.
4. **Bài toán nhân ma trận song song ([`mpi/matmul_mpi.py`](mpi/matmul_mpi.py)):**
   - Phân tán ma trận $A$ theo hàng bằng `comm.Scatterv`, phát tán ma trận $B$ bằng `comm.Bcast`, tính tích cục bộ `local_A @ B` bằng NumPy và thu kết quả về `rank 0` bằng `comm.Gatherv`.

### 4.3. Kết quả kiểm thử thành phần trên cụm 4 node (`-np 8`)

| Bước kiểm thử | Lệnh thực thi trên `hpc-head` (`10.0.1.110`) | Kết quả quan sát thực tế | Đánh giá |
| :--- | :--- | :--- | :---: |
| **1. Phiên bản OpenMPI & `mpi4py`** | `mpirun --version && python3 -c "import mpi4py; print('mpi4py:', mpi4py.__version__)"` | `mpirun (Open MPI) 4.1.6`<br>`mpi4py: 4.1.2` | Đạt |
| **2. EFS dùng chung & SSH Worker** | `df -h /shared`<br>`echo "hello-from-head" > /shared/check_w3.txt`<br>`ssh 10.0.5.128 "cat /shared/check_w3.txt && df -h /shared"` | Cả `hpc-head` và `10.0.5.128` đều mount `fs-0e4810091ecea9c1d.efs.us-east-1.amazonaws.com:/` (`8.0E`) tại `/shared`; worker đọc được `hello-from-head`. | Đạt |
| **3. Hostfile & `mpirun` qua 4 node** | `cat /shared/hostfile`<br>`mpirun --hostfile /shared/hostfile -np 8 hostname` | Trả về đúng 8 hostname từ 4 node:<br>`ip-10-0-1-110` (×2), `ip-10-0-6-19` (×2), `ip-10-0-9-52` (×2), `ip-10-0-5-128` (×2). | Đạt |
| **4. Chạy thử tính $\pi$ (`-np 8`)** | `mpirun --hostfile /shared/hostfile -np 8 python3 ~/repo/mpi/pi_mpi.py` | `p=8, N=200000000, pi=3.141592653590, time=5.326153s` | Đạt |
| **5. Chạy thử nhân ma trận (`-np 8`)** | `mpirun --hostfile /shared/hostfile -np 8 python3 ~/repo/mpi/matmul_mpi.py` | `p=8, N=1024x1024, checksum=262.655675, time=0.103603s` | Đạt |

### 4.4. Kết quả đo benchmark sơ bộ Tuần 2 (`p = 1, 2, 4, 8`, lặp 3 lần)

Log gốc lưu tại: [`evidence/week2/benchmark_tuan2.log`](evidence/week2/benchmark_tuan2.log).

1. **Bài toán tính $\pi$ (`pi_mpi.py`, `N = 200,000,000`):**

| Số tiến trình ($p$) | Thời gian 3 lần (s) | Trung bình $T_p$ (s) | Speedup ($S_p = T_1/T_p$) | Efficiency ($E_p$) |
| :-: | :--- | :-: | :-: | :-: |
| `1` | `18.058668`, `18.056500`, `18.049164` | `18.054777` | `1.000x` | `100.0%` |
| `2` | `21.238500`, `21.242915`, `21.120198` | `21.200538` | `0.852x` | `42.6%` |
| `4` | `10.630001`, `10.630675`, `10.631433` | `10.630703` | `1.698x` | `42.5%` |
| `8` | `5.320720`, `5.320151`, `5.315725` | `5.318865` | `3.394x` | `42.4%` |

2. **Bài toán nhân ma trận (`matmul_mpi.py`, `N = 1024x1024`):**

| Số tiến trình ($p$) | Thời gian 3 lần (s) | Trung bình $T_p$ (s) | Speedup ($S_p = T_1/T_p$) | Efficiency ($E_p$) |
| :-: | :--- | :-: | :-: | :-: |
| `1` | `0.041427`, `0.041884`, `0.042087` | `0.041799` | `1.000x` | `100.0%` |
| `2` | `0.053886`, `0.058439`, `0.052987` | `0.055104` | `0.759x` | `37.9%` |
| `4` | `0.087649`, `0.090322`, `0.087969` | `0.088647` | `0.472x` | `11.8%` |
| `8` | `0.096321`, `0.098342`, `0.100670` | `0.098444` | `0.425x` | `5.3%` |

3. **Nhận xét kỹ thuật từ số liệu đo Tuần 2:**
   - **Ảnh hưởng Hyper-Threading trên `c5.large` (`pi_mpi.py`):** Mỗi `c5.large` có 2 vCPU nhưng dùng chung **1 nhân vật lý**. Vì `/shared/hostfile` khai báo `slots=2`, khi chạy `p=2` cả 2 tiến trình đều nằm trên `hpc-head` và tranh chấp 1 nhân vật lý nên chậm hơn `p=1` (`0.852x`). Tuy nhiên khi mở rộng đa node từ `p=2` (1 core vật lý) lên `p=4` (2 core vật lý) và `p=8` (4 core vật lý), thời gian giảm gần như tuyến tính (`21.20s → 10.63s → 5.32s`, tức `~1.99x` mỗi lần gấp đôi số node).
   - **Nghẽn giao tiếp với kích thước nhỏ (`matmul_mpi.py`):** Với `N=1024x1024`, thời gian tính toán trên 1 node chỉ ~`0.042s` nhưng chi phí truyền `Bcast`/`Scatterv`/`Gatherv` qua mạng VPC và đồng bộ lại lớn hơn thời gian tính, khiến Speedup giảm khi tăng `p`. Cần nâng `N=2048`/`4096` và đặt `OMP_NUM_THREADS=1` ở Tuần 3–4.

---

## 5. Minh chứng (Screenshots Console / CLI — Ngày 17/12/2026)

*Toàn bộ ảnh chụp hiển thị rõ **Account ID (`4607-6903-2798`)**, **Region (`us-east-1`)**, và **thời gian thực hiện (`Thu Dec 17 2026`)**.*

1. **Minh chứng 1 — Thử tạo Cluster Placement Group `hpc-cluster-pg` bị Learner Lab SCP từ chối (`20:18`):**  
   ![Placement Group SCP Denied](evidence/week2/01_placement_group_scp_denied.png)

2. **Minh chứng 2 — Cập nhật Inbound Rules cho `hpc-node-sg` (`sg-095f924e49449806a`) (`20:23`):**  
   ![hpc-node-sg Inbound Rules](evidence/week2/02_hpc_node_sg_inbound_rules.png)

3. **Minh chứng 3 — Khởi chạy 4 EC2 `c5.large` (`hpc-head`, `hpc-w1`, `hpc-w2`, `hpc-w3`) trong `us-east-1a` (`21:15`):**  
   ![4 EC2 c5.large Running](evidence/week2/03_ec2_4_nodes_c5_large_running.png)

4. **Minh chứng 4 — Kiểm tra bộ Tags (`Project`, `Owner`, `Name`, `Course`) trên `hpc-head` (`21:15`):**  
   ![EC2 Tags on hpc-head](evidence/week2/04_ec2_hpc_head_tags.png)

5. **Minh chứng 5 — Kiểm tra phiên bản `Open MPI 4.1.6` và `mpi4py 4.1.2` trên `hpc-head` (`15:42 UTC` / `22:43`):**  
   ![OpenMPI and mpi4py Versions](evidence/week2/05_openmpi_mpi4py_versions.png)

6. **Minh chứng 6 — Kiểm tra EFS `/shared` và SSH không mật khẩu sang worker `10.0.5.128` (`22:43`):**  
   ![EFS Shared Mount and SSH Worker](evidence/week2/06_efs_shared_mount_and_ssh_worker.png)

7. **Minh chứng 7 — Kiểm tra `/shared/hostfile` và chạy `mpirun -np 8 hostname` trên 4 node (`22:44`):**  
   ![Hostfile and mpirun hostname](evidence/week2/07_hostfile_and_mpirun_hostname_np8.png)

8. **Minh chứng 8 — Chạy thử `pi_mpi.py` và `matmul_mpi.py` với `-np 8` trên cụm 4 node (`22:45`):**  
   ![mpirun pi and matmul](evidence/week2/08_mpirun_pi_and_matmul_np8.png)

9. **Minh chứng 9 — Stop toàn bộ 4 EC2 instance ngay sau khi kết thúc thử nghiệm (`23:06`):**  
   ![EC2 Stopping After Test](evidence/week2/09_ec2_4_nodes_stopping_after_test.png)

---

## 6. Ghi nhận phần có AI hỗ trợ (Theo quy định môn học)

- **Nội dung có hỗ trợ AI:** Hỗ trợ viết khung script [`scripts/setup-node.sh`](scripts/setup-node.sh), khung mã nguồn Python MPI [`mpi/pi_mpi.py`](mpi/pi_mpi.py) và [`mpi/matmul_mpi.py`](mpi/matmul_mpi.py), cũng như tổng hợp cấu trúc báo cáo Markdown Tuần 2.
- **Phần tự triển khai & kiểm chứng thực tế:** Sinh viên tự thao tác toàn bộ hạ tầng trên AWS Learner Lab (`us-east-1`), xử lý lỗi SCP Placement Group, cấu hình lại Security Group & Public IP cho các worker, thiết lập SSH nội bộ + `/shared/hostfile`, trực tiếp chạy kiểm thử trên cụm 4 EC2 `c5.large` và stop tài nguyên bảo toàn ngân sách. Sinh viên nắm rõ cơ chế `Scatterv`/`Gatherv`/`Bcast`/`reduce` và các tùy chọn mount NFSv4.1 để giải trình khi vấn đáp.

---

## 7. Nhật ký làm việc Tuần 2 (Weekly Worklog)

| Sinh viên (MSSV) | Vai trò | Công việc đã thực hiện | Kết quả / Đầu ra | Số giờ |
| :--- | :--- | :--- | :--- | :-: |
| `24110329` | Hạ tầng EC2 & Mạng | Kiểm thử tạo `hpc-cluster-pg` (ghi nhận giới hạn SCP), cập nhật `hpc-node-sg`, khởi chạy 4 EC2 `c5.large` trong `us-east-1a`, gắn tags và khắc phục kết nối mạng cho 3 worker. | Cụm 4 EC2 `c5.large` (8 vCPU) hoạt động ổn định trong `us-east-1a`. | `2.5h` |
| `24110329` | Cài đặt & Tự động hóa | Viết `scripts/setup-node.sh` cài đặt OpenMPI `4.1.6`, `mpi4py` `4.1.2`, `numpy`, tự động mount EFS `/shared`; cấu hình SSH không mật khẩu và `/shared/hostfile`. | Script [`scripts/setup-node.sh`](scripts/setup-node.sh) và cụm kết nối SSH + EFS đồng bộ. | `2.5h` |
| `24110329` | Lập trình MPI & Kiểm thử | Hoàn thiện `pi_mpi.py` và `matmul_mpi.py`, kiểm thử `df -h`, `mpirun hostname`, chạy thử 2 bài toán với `-np 8`, sau đó Stop toàn bộ 4 EC2. | Mã nguồn [`mpi/`](mpi/) + kết quả chạy thực tế trên 4 node. | `2.0h` |
| `24110329` | Báo cáo & Minh chứng Git | Tổng hợp 9 ảnh minh chứng vào `evidence/week2/`, đánh giá phần đã làm/chưa làm và viết báo cáo tiến độ Tuần 2 lên GitHub. | File `bao_cao_tien_do_tuan_2.md` & `evidence/week2/`. | `1.5h` |
| **Tổng cộng** | | | | **`8.5h`** |

---

## 8. Kế hoạch Tuần 3 (Integration, Security, Monitoring & Automation)

1. **Rà soát & siết bảo mật:** Kiểm tra lại Inbound rule của `hpc-node-sg` (chỉ mở `All traffic` nội bộ cho chính `hpc-node-sg`, giới hạn SSH port `22`) và xác nhận `LabInstanceProfile` gắn trên cả 4 EC2.
2. **Tích hợp giám sát CloudWatch:** Thu thập và theo dõi các metric (`CPUUtilization`, `NetworkIn`, `NetworkOut`, EFS/StatusCheck), tạo CloudWatch Dashboard và Alarm cảnh báo để phục vụ theo dõi khi chạy benchmark.
3. **Hoàn thiện Automation / IaC:** Bổ sung tự động hóa thiết lập SSH key nội bộ và sinh `/shared/hostfile` từ Private IP (hoặc script/CloudFormation/Terraform cơ bản phù hợp Learner Lab), đồng bộ kết quả log lên S3 bucket `hpc-mpi-460769032798-us-east-1-an`.
4. **Chuẩn bị bộ kịch bản Benchmark đầy đủ:** Chuẩn hóa tham số chạy (`matmul` cỡ `2048x2048`/`4096x4096`, tắt đa luồng BLAS với `OMP_NUM_THREADS=1`), bổ sung thêm bài toán simulation thứ 3 (hoặc đối chứng C) để sẵn sàng đo Speedup/Efficiency theo số node (`1, 2, 3, 4` node) cho Tuần 3–4.
