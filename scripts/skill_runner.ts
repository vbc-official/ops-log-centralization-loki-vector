import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
