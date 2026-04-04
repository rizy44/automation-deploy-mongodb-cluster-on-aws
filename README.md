# TỰ ĐỘNG HÓA TRIỂN KHAI CỤM MONGODB REPLICA SET TRÊN AWS
## Giới thiệu

Trong bài báo cáo này, nhóm trình bày quy trình tự động hóa triển khai cụm cơ sở dữ liệu MongoDB Replica Set trên nền tảng đám mây AWS. Kiến trúc hệ thống bao gồm 5 máy chủ EC2 (được đặt tên từ mongo1 đến mongo5), hoạt động với tên cụm đồng bộ (replica set name) là rs0. Toàn bộ quy trình được thiết kế theo hướng Zero-Touch (hạn chế tối đa thao tác thủ công), chia làm hai lớp công nghệ rõ rệt:

+ Terraform (Quản lý Hạ tầng - IaC): Đóng vai trò mô tả và triển khai phần cứng dưới dạng mã nguồn (.tf). Trong dự án, Terraform chịu trách nhiệm khởi tạo VPC, Subnet Public, Route Table, Internet Gateway, Security Group, Key Pair và 5 máy ảo EC2. Điểm đặc biệt là Terraform sẽ tự động sinh ra file inventory chứa IP của các máy ảo để bàn giao cho Ansible.

+ Ansible (Quản lý Cấu hình - Configuration Management): Hoạt động theo cơ chế không cần cài đặt tác nhân (agentless) thông qua SSH. Ansible sẽ tiếp quản hạ tầng đã có để cài đặt MongoDB bản 6.0, áp dụng file cấu hình mongod, thiết lập cụm Replica Set rs0, và kiểm tra sức khỏe của cụm. Ngoài ra, quy trình còn hỗ trợ nâng cấp luân phiên (rolling upgrade) từ bản 6.0 lên 7.0 theo nguyên tắc zero-downtime (ưu tiên nâng cấp các node phụ - secondary trước, node chính - primary sau cùng).

**Mục tiêu chính**: Chuẩn hóa hệ thống máy chủ cơ sở dữ liệu trên AWS, giúp việc mở rộng, bảo trì và tái tạo môi trường trở nên nhanh chóng, nhất quán, phù hợp cho cả môi trường nghiên cứu lẫn thực tiễn.

## Thành viên

| STT | Họ và tên | MSSV |
|-----|-----------|------|
| 1   | Đoàn Quốc An | 23520006 |
| 2   | Lê Đặng Quốc An | 23520008 |
| 3   | Trần Gia Bảo | 23520139 |
| 4   | Phạm Khôi | 23520785 |

## Cài đặt Ansisble và Terraform
### Ansible
```bash
# 1. Cập nhật hệ thống
sudo apt update
# 2. Cài đặt gói hỗ trợ quản lý kho lưu trữ
sudo apt install software-properties-common -y
# 3. Thêm kho lưu trữ (PPA) của Ansible vào hệ thống
sudo add-apt-repository --yes --update ppa:ansible/ansible
# 4. Cài đặt Ansible
sudo apt install ansible -y
```
Verify: `ansible --version`

![alt text](asset/ansible-verify.png)
### Terraform

```bash
# 1. Cài đặt các gói phụ trợ cần thiết
sudo apt-get update && sudo apt-get install -y gnupg software-properties-common wget

# 2. Tải và thêm khóa bảo mật (GPG key) của HashiCorp
wget -O- https://apt.releases.hashicorp.com/gpg | \
gpg --dearmor | \
sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null

# 3. Thêm kho lưu trữ Terraform vào Ubuntu
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
sudo tee /etc/apt/sources.list.d/hashicorp.list

# 4. Cập nhật lại danh sách gói và tiến hành cài đặt
sudo apt update
sudo apt-get install terraform -y
```
Verify: `terraform --version`

![alt text](asset/terraform-verify.png)
### Cài đặt aws cli
```bash
sudo apt update
sudo apt install -y curl unzip
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
aws --version
```
## Triển khai
### export aws credential
```
aws configure
```
sau đó chèn cre vào
![alt text](asset/aws.png)

### Triển khai các máy ảo trên aws bằng terraform
Thay vì phải tự tay tạo máy ảo thủ công, dùng terraform để cấp phát
```bash
cd infrastructure
terraform init
terraform plan
terraform apply -auto-approve
```
![alt text](asset/terrraform-apply.png)

![alt text](asset/check-after-deploy.png)

### Sau khi tạo thì cần chuyển key sang home và set alij qyền truy cập
Chép key sang ~/.ssh với set quyền 
```bash
mkdir -p ~/.ssh
install -m 400 "/mnt/d/HocKi6/Tự động hóa/ansible-mongodb/infrastructure/mongodb-key.pem" ~/.ssh/mongodb-key.pem
chown $USER:$USER ~/.ssh/mongodb-key.pem
```
Cập nhật inventory đang dùng ngay bây giờ
```bash
sed -i 's|^ansible_ssh_private_key_file=.*|ansible_ssh_private_key_file=~/.ssh/mongodb-key.pem|' "/mnt/d/HocKi6/Tự động hóa/ansible-mongodb/ansible/inventory.ini"
```
Test lại rồi chạy playbook
```bash
cd "/mnt/d/HocKi6/Tự động hóa/ansible-mongodb/ansible"
ansible -i inventory.ini mongodb -m ping
ansible-playbook -i inventory.ini playbooks/deploy-mongodb.yml
```
![alt text](asset/ansible-apply.png)
### Verifly
Dùng 1 playbook để kiểm tra luôn
```bash
ansible-playbook -i inventory.ini playbooks/verify-cluster.yml
```
Kết quả trả về
```json
ok: [mongo1] => {
    "rs_status.stdout_lines": [
        "{",
        "  \"replSetName\": \"rs0\",",
        "  \"ok\": 1,",
        "  \"totalMembers\": 5,",
        "  \"members\": [",
        "    {",
        "      \"name\": \"10.0.1.11:27017\",",
        "      \"stateStr\": \"PRIMARY\",",
        "      \"health\": 1,",
        "      \"uptime\": \"784s\",",
        "      \"optimeDate\": \"2026-04-04T04:03:55.000Z\"",
        "    },",
        "    {",
        "      \"name\": \"10.0.1.12:27017\",",
        "      \"stateStr\": \"SECONDARY\",",
        "      \"health\": 1,",
        "      \"uptime\": \"770s\",",
        "      \"optimeDate\": \"2026-04-04T04:03:55.000Z\"",
        "    },",
        "    {",
        "      \"name\": \"10.0.1.13:27017\",",
        "      \"stateStr\": \"SECONDARY\",",
        "      \"health\": 1,",
        "      \"uptime\": \"770s\",",
        "      \"optimeDate\": \"2026-04-04T04:03:55.000Z\"",
        "    },",
        "    {",
        "      \"name\": \"10.0.1.14:27017\",",
        "      \"stateStr\": \"SECONDARY\",",
        "      \"health\": 1,",
        "      \"uptime\": \"770s\",",
        "      \"optimeDate\": \"2026-04-04T04:03:55.000Z\"",
        "    },",
        "    {",
        "      \"name\": \"10.0.1.15:27017\",",
        "      \"stateStr\": \"SECONDARY\",",
        "      \"health\": 1,",
        "      \"uptime\": \"770s\",",
        "      \"optimeDate\": \"2026-04-04T04:03:55.000Z\"",
        "    }",
        "  ]",
        "}"
    ]
}
```
Node Chính (PRIMARY):  10.0.1.11 (Tương ứng với mongo1).
+ Tất cả các thao tác Ghi (Write) dữ liệu từ ứng dụng của bạn bắt buộc phải đi qua node này.
Các Node Phụ (SECONDARY):
+ Gồm 4 máy còn lại: 10.0.1.12, 10.0.1.13, 10.0.1.14, 10.0.1.15 (Tương ứng với mongo2 đến mongo5).
+ Nhiệm vụ của chúng là liên tục sao chép dữ liệu từ node PRIMARY để làm bản dự phòng.
+ Nếu máy mongo1 bất ngờ bị sập hoặc mất kết nối mạng, 4 máy này sẽ tự động tổ chức bầu cử trong vài giây để chọn ra một PRIMARY mới, giúp hệ thống không bị gián đoạn (High Availability).

### Test ghi lê mongo1 và sang các node khác đọc
Trên mongo1 ta sẽ ghi
```bash
ansible -i inventory.ini mongo1 -m shell -a "mongosh --quiet --eval 'use testdb; db.smoke.insertOne({source:"cli", ts:new Date()}); printjson(db.smoke.find().sort({_id:-1}).limit(1).toArray())'"
```
mongo3 
```bash
ansible -i inventory.ini mongo3 -m shell -a "mongosh --quiet --eval 'rs.secondaryOk(); use testdb; printjson(db.smoke.find().sort({_id:-1}).limit(1).toArray())'"
```
Nhưng lại xảy ra lỗi
```
[ERROR]: Task failed: Module failed: non-zero return code
Origin: <adhoc 'shell' task>

{'action': 'shell', 'args': {'_raw_params': "mongosh --quiet --eval 'rs.secondaryOk(); use testdb; [...]

mongo3 | FAILED | rc=1 >>
SyntaxError: Missing semicolon. (1:21)

> 1 | rs.secondaryOk(); use testdb; printjson(db.smoke.find().sort({_id:-1}).limit(1).toArray())
    |                      ^non-zero return code
```
Nguyên nhân: Lệnh use testdb là một "từ khóa hỗ trợ" (helper) của giao diện dòng lệnh mongosh, không phải là mã JavaScript chuẩn. Khi dùng tham số --eval, mongosh yêu cầu chuỗi truyền vào phải là JavaScript thuần túy 100%. Khi nó đọc đến chữ use, nó không hiểu cú pháp này và báo lỗi thiếu dấu chấm phẩy.

Cách khắc phục: Thay vì dùng use testdb; bên trong --eval, em sẽ truyền thẳng tên database testdb ra bên ngoài lệnh mongosh. Đồng thời, ở các bản MongoDB mới, rs.secondaryOk() đã lỗi thời, dùng db.getMongo().setReadPref('secondary').

Sửa:
bash ghi trên mongo1 
```bash
ansible -i inventory.ini mongo1 -m shell -a 'mongosh testdb --quiet --eval "db.smoke.insertOne({source: \"cli\", ts: new Date()}); printjson(db.smoke.find().sort({_id:-1}).limit(1).toArray())"'
```
mongo1 | CHANGED | rc=0 >>
[
  {
    _id: ObjectId('69d0901d79a2ab2f8244ba89'),
    source: 'cli',
    ts: ISODate('2026-04-04T04:14:21.467Z')
  }
]
test
```bash
ansible -i inventory.ini mongo3 -m shell -a 'mongosh testdb --quiet --eval "db.getMongo().setReadPref(\"secondary\"); printjson(db.smoke.find().sort({_id:-1}).limit(1).toArray())"'
```
mongo3 | CHANGED | rc=0 >>
[
  {
    _id: ObjectId('69d0901d79a2ab2f8244ba89'),
    source: 'cli',
    ts: ISODate('2026-04-04T04:14:21.467Z')
  }
]
### Test PRIMARY chết và chuyển sang node khác làm PRIMARY
Lên aws console tắt mongo1
![alt text](asset/aws-mongo1-die.png)
chạy lệnh verify nhưng bỏ mongo1 ra vì đã stop rồi
```bash
ansible -i inventory.ini 'mongodb:!mongo1' -m shell -a \
'mongosh --quiet --eval "print(db.hello().isWritablePrimary ? \"PRIMARY\" : \"SECONDARY\")"' -o | grep PRIMARY
```
![alt text](asset/verifly-after-stop-pri.png)

Start lại mongo1, sau khi start nó sẽ có một ip public mới, nhớ sửa trước khi chạy playbook verify
![alt text](asset/image.png)
Có thể thấy mongo2  sẽ vẫn giữ PRIMARY chứ không chuyển ngược lại mongo1