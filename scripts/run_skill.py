#!/usr/bin/env python3
"""Python runner and input validator for ops-log-centralization-loki-vector."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "445",
  "slug": "ops-log-centralization-loki-vector",
  "title": "Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm",
  "description": "Thiết kế kiến trúc thu thập và lưu trữ nhật ký tập trung nhẹ nhàng bằng Vector/Promtail + Grafana Loki kết hợp Object Storage (S3/R2), chuẩn hóa định dạng JSON Log, che giấu dữ liệu nhạy cảm (PII Masking) và cấu hình thời gian lưu trữ dài hạn 1-3 năm.",
  "category": "Hạ tầng Cloud, VPS, DevOps & SecOps",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Nguồn log cần thu thập",
      "detail": "Log ứng dụng (stdout Docker/PM2), Nginx access/error log, PostgreSQL log, SSH/Auth log (/var/log/auth.log)."
    },
    {
      "field": "Lưu lượng log ước tính mỗi ngày",
      "detail": "Dung lượng GB/ngày để tính toán băng thông và dung lượng S3/R2 lưu trữ 1-3 năm."
    },
    {
      "field": "Thời gian lưu giữ (Retention)",
      "detail": "Ví dụ: 30 ngày tra cứu nhanh hoặc 365-1095 ngày trên Object Storage."
    },
    {
      "field": "Quy tắc ẩn dữ liệu nhạy cảm",
      "detail": "Các trường cần che (Authorization header, password, OTP, số thẻ, token)."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Chuẩn hóa log ứng dụng sang Structured JSON và che PII",
      "actions": [
        "Cấu hình ứng dụng ghi log ra stdout/stderr dưới dạng JSON có đủ timestamp, level, service, request_id, user_id, message.",
        "Cài đặt bộ lọc ẩn (redact/mask) các trường nhạy cảm như password, authorization, cookie, otp, credit_card ngay tại ứng dụng hoặc ở tầng thu thập Vector."
      ]
    },
    {
      "stepTitle": "Triển khai Grafana Loki kết nối Object Storage (S3/R2)",
      "actions": [
        "Chạy Grafana Loki ở chế độ Monolithic (Single Binary) cho quy mô vừa/nhỏ, cấu hình schema_config dùng TSDB và lưu trữ chunks trên S3/Cloudflare R2.",
        "Thiết lập Compactor với retention_enabled: true và retention_period phù hợp (ví dụ 365d hoặc 1095d) kèm Lifecycle Rule trên bucket."
      ]
    },
    {
      "stepTitle": "Cài đặt Agent thu thập (Vector hoặc Grafana Alloy/Promtail) trên các VPS",
      "actions": [
        "Triển khai Vector trên từng VPS để đọc Docker container logs, Nginx logs và systemd/auth.log.",
        "Cấu hình bộ đệm đĩa (disk buffer) trên Vector để không bị mất log nếu máy chủ Loki tạm thời bảo trì, rồi đẩy qua kết nối nội bộ Tailscale/VPN hoặc HTTPS có xác thực."
      ]
    },
    {
      "stepTitle": "Thiết kế nhãn (Labels) tối ưu tránh bùng nổ Cardinality",
      "actions": [
        "Chỉ gắn nhãn (labels) ở mức độ thấp và cố định như: env, host, service, level.",
        "TUYỆT ĐỐI không gắn các giá trị biến thiên vô hạn (user_id, request_id, ip, url) làm Loki label; hãy để chúng nằm trong nội dung JSON để tìm bằng LogQL parser."
      ]
    },
    {
      "stepTitle": "Tạo Dashboard tra cứu Grafana và kiểm thử truy vấn LogQL",
      "actions": [
        "Kết nối Loki làm Data Source trong Grafana để lọc log theo service, mức độ error và truy vết xuyên suốt theo request_id.",
        "Tạo một vài Metric Alert từ log (ví dụ đếm số dòng log 5xx hoặc lỗi kết nối DB vượt ngưỡng)."
      ]
    }
  ],
  "rules": [
    "Quy tắc Cardinality của Loki: Số lượng giá trị nhãn (Label Cardinality) phải thấp (< vài chục tổ hợp trên mỗi service); đưa request_id/ip vào label sẽ làm treo và sập Loki.",
    "Nguyên tắc Không ghi bí mật vào Log: Mọi Bearer Token, Session Cookie, Password, OTP phải được mask trước khi rời khỏi máy chủ nguồn.",
    "Luôn bật Disk Buffer trên agent thu thập để chịu lỗi mất kết nối tạm thời tới máy chủ log."
  ],
  "pitfalls": [
    "Gắn IP người dùng hoặc URL có query string làm label của Loki/Prometheus gây tràn bộ nhớ và lỗi ingestion.",
    "Lưu log dài hạn trực tiếp trên ổ đĩa cục bộ của VPS chạy Loki làm đầy ổ cứng sau vài tháng thay vì đẩy lên S3/R2.",
    "Ghi nguyên văn req.body hoặc req.headers vào log khiến mật khẩu đăng nhập và JWT của người dùng lộ trần trụi trong hệ thống log."
  ],
  "checklist": [
    "Grafana Loki đang chạy ổn định và lưu chunk dữ liệu lên S3/R2 với cấu hình retention rõ ràng.",
    "Vector/Alloy agent đang thu thập đầy đủ log app, Nginx và auth.log trên các VPS.",
    "Quy tắc che dữ liệu nhạy cảm (PII/Secret Masking) đã kiểm chứng hoạt động.",
    "Dashboard Grafana tra cứu log theo service, level và request_id hoạt động mượt mà."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
