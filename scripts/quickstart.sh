#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="445"
SKILL_SLUG="ops-log-centralization-loki-vector"
REPO_URL="https://github.com/vbc-official/ops-log-centralization-loki-vector.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Nguồn log cần thu thập" "Log ứng dụng (stdout Docker/PM2), Nginx access/error log, PostgreSQL log, SSH/Auth log (/var/log/auth.log)."
  printf '  - %s: %s\n' "Lưu lượng log ước tính mỗi ngày" "Dung lượng GB/ngày để tính toán băng thông và dung lượng S3/R2 lưu trữ 1-3 năm."
  printf '  - %s: %s\n' "Thời gian lưu giữ (Retention)" "Ví dụ: 30 ngày tra cứu nhanh hoặc 365-1095 ngày trên Object Storage."
  printf '  - %s: %s\n' "Quy tắc ẩn dữ liệu nhạy cảm" "Các trường cần che (Authorization header, password, OTP, số thẻ, token)."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Grafana Loki đang chạy ổn định và lưu chunk dữ liệu lên S3/R2 với cấu hình retention rõ ràng."
  printf '%s\n' "2. [ ] Vector/Alloy agent đang thu thập đầy đủ log app, Nginx và auth.log trên các VPS."
  printf '%s\n' "3. [ ] Quy tắc che dữ liệu nhạy cảm (PII/Secret Masking) đã kiểm chứng hoạt động."
  printf '%s\n' "4. [ ] Dashboard Grafana tra cứu log theo service, level và request_id hoạt động mượt mà."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
