# Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm

> **Nhóm chuyên môn:** Hạ tầng Cloud, VPS, DevOps & SecOps | **Kho độc lập:** `vbc-official/ops-log-centralization-loki-vector` | **Giấy phép:** MIT

Thiết kế kiến trúc thu thập và lưu trữ nhật ký tập trung nhẹ nhàng bằng Vector/Promtail + Grafana Loki kết hợp Object Storage (S3/R2), chuẩn hóa định dạng JSON Log, che giấu dữ liệu nhạy cảm (PII Masking) và cấu hình thời gian lưu trữ dài hạn 1-3 năm.

---

## 1. Chức năng cốt lõi của Skill

Skill này giúp AI Agent và người dùng thực hiện trọn vẹn nghiệp vụ **Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm** theo quy trình chuẩn hóa:
1. **Kiểm tra & thu thập đủ đầu vào bắt buộc:** Tự động rà soát 4 trường dữ liệu đầu vào trước khi xử lý.
2. **Thực thi theo quy trình 5 bước chuẩn:** Dẫn dắt từng bước từ phân tích điều kiện, áp dụng căn cứ pháp lý đến hoàn thiện hồ sơ/kết quả đầu ra.
3. **Kiểm soát rủi ro & nghiệm thu:** Áp dụng các quy tắc kiểm soát bắt buộc, cảnh báo lỗi thường gặp và xuất checklist nghiệm thu 4 điểm.

## 2. Khi nào kích hoạt & Câu lệnh gọi mẫu

- Hệ thống có nhiều VPS/Container khiến việc tìm lỗi phải SSH vào từng máy grep log thủ công rất mất thời gian.
- Cần tra cứu lại lịch sử truy cập, lỗi giao dịch hoặc dấu vết bảo mật từ nhiều tháng trước nhưng log trên VPS đã bị xoay vòng xóa mất.
- Cần đáp ứng yêu cầu lưu trữ nhật ký hệ thống 12-36 tháng theo quy định kiểm toán hoặc pháp luật chuyên ngành.

**Ví dụ câu lệnh gọi AI Agent (Prompt mẫu):**
- *"Áp dụng skill `ops-log-centralization-loki-vector` để thực hiện: Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm."*
- *"Kiểm tra dữ liệu đầu vào và lập checklist nghiệm thu cho nghiệp vụ Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm."*
- *"Hướng dẫn chi tiết từng bước và cảnh báo lỗi thường gặp khi làm Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm."*

## 3. Căn cứ pháp lý & Chuẩn nghiệp vụ

- Luật An ninh mạng và Nghị định 53/2022/NĐ-CP (lưu trữ dữ liệu log truy cập/hệ thống theo quy định khi có yêu cầu).
- Grafana Loki Architecture (lưu index nhẹ + nén chunk log lên S3/R2 với chi phí thấp hơn Elasticsearch nhiều lần).
- OWASP Logging Cheat Sheet (không ghi mật khẩu, token, số thẻ, dữ liệu nhạy cảm dạng văn bản rõ vào log).

## 4. Dữ liệu đầu vào cần chuẩn bị

| Trường dữ liệu | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Nguồn log cần thu thập** | Log ứng dụng (stdout Docker/PM2), Nginx access/error log, PostgreSQL log, SSH/Auth log (/var/log/auth.log). |
| **Lưu lượng log ước tính mỗi ngày** | Dung lượng GB/ngày để tính toán băng thông và dung lượng S3/R2 lưu trữ 1-3 năm. |
| **Thời gian lưu giữ (Retention)** | Ví dụ: 30 ngày tra cứu nhanh hoặc 365-1095 ngày trên Object Storage. |
| **Quy tắc ẩn dữ liệu nhạy cảm** | Các trường cần che (Authorization header, password, OTP, số thẻ, token). |

**Mẫu JSON đầu vào (`input.json`):**
```json
{
  "Nguồn log cần thu thập": "<Log ứng dụng (stdout Docker/PM2), Nginx access/e>",
  "Lưu lượng log ước tính mỗi ngày": "<Dung lượng GB/ngày để tính toán băng thông và du>",
  "Thời gian lưu giữ (Retention)": "<Ví dụ: 30 ngày tra cứu nhanh hoặc 365-1095 ngày >",
  "Quy tắc ẩn dữ liệu nhạy cảm": "<Các trường cần che (Authorization header, passwo>"
}
```

## 5. Quy trình thực hiện chi tiết từng bước

### Bước 1: Chuẩn hóa log ứng dụng sang Structured JSON và che PII
  - Cấu hình ứng dụng ghi log ra stdout/stderr dưới dạng JSON có đủ timestamp, level, service, request_id, user_id, message.
  - Cài đặt bộ lọc ẩn (redact/mask) các trường nhạy cảm như password, authorization, cookie, otp, credit_card ngay tại ứng dụng hoặc ở tầng thu thập Vector.

### Bước 2: Triển khai Grafana Loki kết nối Object Storage (S3/R2)
  - Chạy Grafana Loki ở chế độ Monolithic (Single Binary) cho quy mô vừa/nhỏ, cấu hình schema_config dùng TSDB và lưu trữ chunks trên S3/Cloudflare R2.
  - Thiết lập Compactor với retention_enabled: true và retention_period phù hợp (ví dụ 365d hoặc 1095d) kèm Lifecycle Rule trên bucket.

### Bước 3: Cài đặt Agent thu thập (Vector hoặc Grafana Alloy/Promtail) trên các VPS
  - Triển khai Vector trên từng VPS để đọc Docker container logs, Nginx logs và systemd/auth.log.
  - Cấu hình bộ đệm đĩa (disk buffer) trên Vector để không bị mất log nếu máy chủ Loki tạm thời bảo trì, rồi đẩy qua kết nối nội bộ Tailscale/VPN hoặc HTTPS có xác thực.

### Bước 4: Thiết kế nhãn (Labels) tối ưu tránh bùng nổ Cardinality
  - Chỉ gắn nhãn (labels) ở mức độ thấp và cố định như: env, host, service, level.
  - TUYỆT ĐỐI không gắn các giá trị biến thiên vô hạn (user_id, request_id, ip, url) làm Loki label; hãy để chúng nằm trong nội dung JSON để tìm bằng LogQL parser.

### Bước 5: Tạo Dashboard tra cứu Grafana và kiểm thử truy vấn LogQL
  - Kết nối Loki làm Data Source trong Grafana để lọc log theo service, mức độ error và truy vết xuyên suốt theo request_id.
  - Tạo một vài Metric Alert từ log (ví dụ đếm số dòng log 5xx hoặc lỗi kết nối DB vượt ngưỡng).

## 6. Công thức, Định mức & Quy tắc kiểm soát

- Quy tắc Cardinality của Loki: Số lượng giá trị nhãn (Label Cardinality) phải thấp (< vài chục tổ hợp trên mỗi service); đưa request_id/ip vào label sẽ làm treo và sập Loki.
- Nguyên tắc Không ghi bí mật vào Log: Mọi Bearer Token, Session Cookie, Password, OTP phải được mask trước khi rời khỏi máy chủ nguồn.
- Luôn bật Disk Buffer trên agent thu thập để chịu lỗi mất kết nối tạm thời tới máy chủ log.

## 7. Lỗi thường gặp & Checklist nghiệm thu

### Lỗi thực tế cần tránh
- [!] Gắn IP người dùng hoặc URL có query string làm label của Loki/Prometheus gây tràn bộ nhớ và lỗi ingestion.
- [!] Lưu log dài hạn trực tiếp trên ổ đĩa cục bộ của VPS chạy Loki làm đầy ổ cứng sau vài tháng thay vì đẩy lên S3/R2.
- [!] Ghi nguyên văn req.body hoặc req.headers vào log khiến mật khẩu đăng nhập và JWT của người dùng lộ trần trụi trong hệ thống log.

### Checklist đầu ra bắt buộc
- [ ] Grafana Loki đang chạy ổn định và lưu chunk dữ liệu lên S3/R2 với cấu hình retention rõ ràng.
- [ ] Vector/Alloy agent đang thu thập đầy đủ log app, Nginx và auth.log trên các VPS.
- [ ] Quy tắc che dữ liệu nhạy cảm (PII/Secret Masking) đã kiểm chứng hoạt động.
- [ ] Dashboard Grafana tra cứu log theo service, level và request_id hoạt động mượt mà.

## 8. Hướng dẫn Cài đặt & Cấu trúc Kho

### Cài đặt trực tiếp vào dự án / công cụ AI
```bash
git clone https://github.com/vbc-official/ops-log-centralization-loki-vector.git
```

- **Antigravity Plugin:** chép thư mục này vào `%USERPROFILE%\.gemini\config\plugins\ops-log-centralization-loki-vector` (Windows) hoặc `~/.gemini/config/plugins/ops-log-centralization-loki-vector` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** chép `skills/ops-log-centralization-loki-vector/` vào `.agents/skills/ops-log-centralization-loki-vector` hoặc `.claude/skills/ops-log-centralization-loki-vector`.

### Cấu trúc tệp trong Repository
```text
ops-log-centralization-loki-vector/
├── SKILL.md                              # Hướng dẫn chuẩn cho AI Agent (YAML + 6 mục)
├── skills/ops-log-centralization-loki-vector/SKILL.md         # Bản tương thích Plugin/Agents
├── plugin.json                           # Metadata Antigravity Plugin
├── README.md                             # Tài liệu hướng dẫn đầy đủ
└── assets/icon.svg
```

## Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
