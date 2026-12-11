# Thư mục Minh chứng (Evidence)

Thư mục này dùng để lưu trữ ảnh chụp màn hình (AWS Console / CLI) và minh chứng thực thi cho từng tuần trong kế hoạch 4 tuần.

## Yêu cầu bắt buộc đối với ảnh chụp minh chứng
Theo quy định môn học, mỗi ảnh chụp Console/CLI phải hiển thị rõ:
1. **AWS Account ID** (góc trên bên phải AWS Console hoặc kết quả `aws sts get-caller-identity`).
2. **Region** (`us-east-1` hoặc `us-west-2`).
3. **Thời gian thực hiện** (ngày/giờ trên thanh hệ thống hoặc timestamp trong terminal).

## Cấu trúc thư mục
- `week1/`: Minh chứng thiết lập nền tảng (IAM `LabRole`, VPC, Subnet, IGW, Route Table, Security Groups, Cluster Placement Group, S3 Bucket, Tags `Project`/`Owner`).
  - `01_learner_lab_iam_role.png`
  - `02_vpc_subnet_setup.png`
  - `03_sg_placement_group.png`
  - `04_s3_and_tags.png`
- `week2/`: Minh chứng triển khai cụm EC2 `c5.large`, mount EFS dùng chung, cài đặt OpenMPI/`mpi4py` và chạy thử nghiệm MPI.
- `week3/`: Minh chứng tích hợp, bảo mật, giám sát CloudWatch (Metrics/Dashboard/Alarms) và automation/IaC.
- `week4/`: Minh chứng kiểm thử tổng thể, biểu đồ Speedup/Efficiency, dọn dẹp/stop tài nguyên và báo cáo chi phí cuối đợt.
