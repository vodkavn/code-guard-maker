# Code Guard Maker

Skill dựng bộ guard lint hoàn chỉnh cho một dự án mới.
Skill hoạt động theo ba bước: khám phá dự án, sinh cấu hình và rule, kiểm chứng bằng seed.
Mỗi ngôn ngữ có một profile riêng. Phần lõi của skill không chứa nội dung theo ngôn ngữ.

## Cài đặt

Thư mục chuẩn của skill là `skills/code-guard-maker/` trong repo này.
Mở repo này trực tiếp trong từng harness: các thư mục adapter ở gốc repo (`.opencode/skills/`, `.claude/skills/`, `.agents/skills/`) là symlink tới cây chuẩn.
Repo gốc cũng là plugin root cho Claude Code (`.claude-plugin/plugin.json`) và Codex (`.codex-plugin/plugin.json`, trỏ tới `./skills/`).

Cài vào một dự án khác bằng script ở gốc repo (sao chép, không symlink, an toàn trên Windows).
Không truyền harness là chế độ tự động: cài cả bốn harness ở tầng dự án, cộng tầng toàn cục cho harness phát hiện được trên máy này.

```bash
./install.sh                                    # tự động: cả bốn harness + toàn cục khi phát hiện được
./install.sh opencode --project <dir-du-an>     # cài một harness, mặc định thư mục hiện tại
./install.sh claude --project <dir-du-an>
./install.sh codex --project <dir-du-an>
./install.sh antigravity --project <dir-du-an>
./install.sh opencode --global                  # cài toàn cục một harness (kèm cảnh báo khi không phát hiện được)
./install.sh claude --dry-run                   # chỉ in kế hoạch, không ghi file
./install.sh claude --force                     # thay thế thư mục đích khác nội dung
```

Script từ chối ghi đè thư mục đích khác bản sao chuẩn khi thiếu `--force`, và in đường dẫn đích chính xác. Symlink trong git có thể hỏng trên một số bản checkout Windows, vì vậy cài đặt bằng sao chép là đường chính.
Chi tiết bằng chứng theo từng harness: xem `references/harness-compatibility.md`. Trường version chỉ nằm trong manifest của plugin ở gốc repo; `SKILL.md` không có trường version.

### Bảng harness

| Harness | Đường dẫn trong dự án | Đường dẫn toàn cục | Lệnh cài | Tín hiệu tự phát hiện (heuristic) | Trạng thái docs |
| --- | --- | --- | --- | --- | --- |
| OpenCode | `.opencode/skills/code-guard-maker/` | `~/.config/opencode/skills/code-guard-maker/` | `./install.sh opencode [--project <dir>\|--global]` | `opencode` trên PATH, hoặc thư mục `~/.config/opencode` tồn tại | Đã xác minh (opencode.ai/docs/skills, 2026-12-30); symlink chưa xác minh |
| Claude Code | `.claude/skills/code-guard-maker/` | `~/.claude/skills/code-guard-maker/` | `./install.sh claude [--project <dir>\|--global]` | `claude` trên PATH, hoặc thư mục `~/.claude` tồn tại | Đã xác minh (code.claude.com/docs/en/skills, 2026-12-30); symlink được hỗ trợ rõ ràng |
| Codex | `.agents/skills/code-guard-maker/` | `~/.agents/skills/code-guard-maker/` | `./install.sh codex [--project <dir>\|--global]` | `codex` trên PATH, thư mục `~/.codex`, hoặc thư mục `~/.agents/skills` tồn tại | Đã xác minh (developers.openai.com/codex/skills, 2026-12-30); symlink được hỗ trợ rõ ràng |
| Antigravity | `.agents/skills/code-guard-maker/` | `~/.gemini/config/skills/code-guard-maker/` | `./install.sh antigravity [--project <dir>\|--global]` | `antigravity`/`agy` trên PATH, hoặc thư mục `~/.gemini` tồn tại | Đã xác minh (antigravity.google/docs/skills, 2026-12-30); cơ chế symlink chưa xác minh, dùng sao chép |

## Cấu trúc thư mục

Cây chuẩn của skill nằm ở `skills/code-guard-maker/` trong repo. Các đường dẫn dưới đây tính từ thư mục đó.

| Đường dẫn | Nội dung |
| --- | --- |
| `SKILL.md` | Điểm vào của skill: khi dùng, khi không dùng, mô hình ba tốc độ, cổng dừng |
| `README.md` | Tài liệu này |
| `agents/openai.yaml` | Metadata tùy chọn cho Codex (tên hiển thị, prompt mặc định) |
| `references/harness-compatibility.md` | Bằng chứng đường dẫn skill theo từng harness, kèm URL và ngày truy cập |
| `references/core-workflow.md` | Khám phá, sinh cấu hình, kiểm chứng, danh sách bàn giao |
| `references/profile-contract.md` | Hợp đồng profile gồm 15 phần bắt buộc |
| `references/rule-taxonomy.md` | Các lớp guard và đường dẫn mẫu trong `product`, `product-backend` |
| `references/classification.md` | Phân loại nội dung dùng chung, theo stack, theo miền nghiệp vụ |
| `references/exemptions-and-ratchets.md` | Sổ đăng ký miễn trừ và quy tắc ratchet |
| `references/adding-a-language.md` | Các bước thêm một ngôn ngữ mới |
| `profiles/registry.md` | Bảng chọn profile theo tín hiệu nhận diện |
| `profiles/_template/PROFILE.md` | Khung profile với 15 tiêu đề theo hợp đồng |
| `profiles/_template/templates/README.md` | Quy ước đặt tên và định dạng bảng kê file template |
| `profiles/_template/seeds/README.md` | Định dạng bảng seed và probe dương tính giả |
| `profiles/typescript/` | Profile TypeScript |
| `profiles/go/` | Profile Go |
| `profiles/python/` | Profile Python |

## Thêm một ngôn ngữ

1. Sao chép `profiles/_template/` thành `profiles/<lang>/`.
2. Điền đủ 15 phần trong `PROFILE.md` theo `references/profile-contract.md`.
3. Thêm file template với hậu tố `.tmpl` hoặc `.example` vào `templates/`.
4. Thêm seed kèm kết quả kỳ vọng vào `seeds/`.
5. Thêm một dòng vào `profiles/registry.md`.
6. Kiểm tra toolchain bằng tài liệu chính thức và ghi log vào phần 2 của profile.

Phần lõi gồm `SKILL.md` và `references/` không thay đổi khi thêm ngôn ngữ.
Chi tiết: xem `references/adding-a-language.md`.

## Trạng thái profile

| Ngôn ngữ | Thư mục | Trạng thái |
| --- | --- | --- |
| TypeScript | `profiles/typescript/` | Sẵn sàng |
| Go | `profiles/go/` | Sẵn sàng |
| Python | `profiles/python/` | Sẵn sàng |

Trạng thái từng profile nằm ở cột status trong `profiles/registry.md`.
