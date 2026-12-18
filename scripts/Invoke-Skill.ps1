<#
.SYNOPSIS
PowerShell runner for standalone skill repository ops-log-centralization-loki-vector.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/ops-log-centralization-loki-vector'
)

$ErrorActionPreference = 'Stop'
$SkillId = '445'
$SkillSlug = 'ops-log-centralization-loki-vector'
$RepoUrl = 'https://github.com/vbc-official/ops-log-centralization-loki-vector.git'

$RequiredInputs = @(
    @{ Field = 'Nguồn log cần thu thập'; Detail = 'Log ứng dụng (stdout Docker/PM2), Nginx access/error log, PostgreSQL log, SSH/Auth log (/var/log/auth.log).' },
    @{ Field = 'Lưu lượng log ước tính mỗi ngày'; Detail = 'Dung lượng GB/ngày để tính toán băng thông và dung lượng S3/R2 lưu trữ 1-3 năm.' },
    @{ Field = 'Thời gian lưu giữ (Retention)'; Detail = 'Ví dụ: 30 ngày tra cứu nhanh hoặc 365-1095 ngày trên Object Storage.' },
    @{ Field = 'Quy tắc ẩn dữ liệu nhạy cảm'; Detail = 'Các trường cần che (Authorization header, password, OTP, số thẻ, token).' }
)
$Checklist = @(
    'Grafana Loki đang chạy ổn định và lưu chunk dữ liệu lên S3/R2 với cấu hình retention rõ ràng.',
    'Vector/Alloy agent đang thu thập đầy đủ log app, Nginx và auth.log trên các VPS.',
    'Quy tắc che dữ liệu nhạy cảm (PII/Secret Masking) đã kiểm chứng hoạt động.',
    'Dashboard Grafana tra cứu log theo service, level và request_id hoạt động mượt mà.'
)

$WorkflowSteps = @(
    @{ Step = 'Chuẩn hóa log ứng dụng sang Structured JSON và che PII'; Actions = @('Cấu hình ứng dụng ghi log ra stdout/stderr dưới dạng JSON có đủ timestamp, level, service, request_id, user_id, message.', 'Cài đặt bộ lọc ẩn (redact/mask) các trường nhạy cảm như password, authorization, cookie, otp, credit_card ngay tại ứng dụng hoặc ở tầng thu thập Vector.') },
    @{ Step = 'Triển khai Grafana Loki kết nối Object Storage (S3/R2)'; Actions = @('Chạy Grafana Loki ở chế độ Monolithic (Single Binary) cho quy mô vừa/nhỏ, cấu hình schema_config dùng TSDB và lưu trữ chunks trên S3/Cloudflare R2.', 'Thiết lập Compactor với retention_enabled: true và retention_period phù hợp (ví dụ 365d hoặc 1095d) kèm Lifecycle Rule trên bucket.') },
    @{ Step = 'Cài đặt Agent thu thập (Vector hoặc Grafana Alloy/Promtail) trên các VPS'; Actions = @('Triển khai Vector trên từng VPS để đọc Docker container logs, Nginx logs và systemd/auth.log.', 'Cấu hình bộ đệm đĩa (disk buffer) trên Vector để không bị mất log nếu máy chủ Loki tạm thời bảo trì, rồi đẩy qua kết nối nội bộ Tailscale/VPN hoặc HTTPS có xác thực.') },
    @{ Step = 'Thiết kế nhãn (Labels) tối ưu tránh bùng nổ Cardinality'; Actions = @('Chỉ gắn nhãn (labels) ở mức độ thấp và cố định như: env, host, service, level.', 'TUYỆT ĐỐI không gắn các giá trị biến thiên vô hạn (user_id, request_id, ip, url) làm Loki label; hãy để chúng nằm trong nội dung JSON để tìm bằng LogQL parser.') },
    @{ Step = 'Tạo Dashboard tra cứu Grafana và kiểm thử truy vấn LogQL'; Actions = @('Kết nối Loki làm Data Source trong Grafana để lọc log theo service, mức độ error và truy vết xuyên suốt theo request_id.', 'Tạo một vài Metric Alert từ log (ví dụ đếm số dòng log 5xx hoặc lỗi kết nối DB vượt ngưỡng).') }
)
$Rules = @(
    'Quy tắc Cardinality của Loki: Số lượng giá trị nhãn (Label Cardinality) phải thấp (< vài chục tổ hợp trên mỗi service); đưa request_id/ip vào label sẽ làm treo và sập Loki.',
    'Nguyên tắc Không ghi bí mật vào Log: Mọi Bearer Token, Session Cookie, Password, OTP phải được mask trước khi rời khỏi máy chủ nguồn.',
    'Luôn bật Disk Buffer trên agent thu thập để chịu lỗi mất kết nối tạm thời tới máy chủ log.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Tập trung hóa nhật ký hệ thống (Loki/Vector) đáp ứng lưu trữ 1-3 năm'
            Category = 'Hạ tầng Cloud, VPS, DevOps & SecOps'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
