# Workflow cho agent (Claude Code, Codex, Gemini CLI...)

Tài liệu này dành cho AI agent (và người) muốn dùng tab2api như một API kiểu OpenAI chạy trên ChatGPT Web đã đăng nhập. Agent đọc file này trước khi gọi bridge.

## 1. Cài đặt (người làm một lần)

Yêu cầu: Windows, Node.js 20+, Google Chrome, tài khoản ChatGPT (Plus nếu cần tạo ảnh).

```powershell
git clone <repo-url> tab2api
cd tab2api
npm ci
npm run build
scripts\start-cdp.cmd login   # Chrome mở ra, đăng nhập ChatGPT, rồi ĐÓNG Chrome
scripts\start-cdp.cmd         # mở lại profile đó kèm cổng 9222 + chạy bridge ở 127.0.0.1:3210
```

Cách thay thế không dùng Chrome thật: `npm run login` rồi `npm start` (Chromium của Playwright, hay bị ChatGPT chặn "bot detected").

Token quản trị nằm ở `.tab2api/api-token` (tự sinh lần chạy đầu). Cấp key riêng cho từng agent/máy:

```powershell
npm run keys -- create "claude-code"   # in key MỘT lần, lưu lại
npm run keys -- revoke <id>            # thu hồi khi không dùng
```

## 2. Quy tắc cho agent

1. **Không tự khởi động bridge** bằng `npm start`/Playwright nếu người dùng đã có quy trình riêng. Chỉ kiểm tra: `curl.exe -s http://127.0.0.1:3210/healthz`. Không lên thì báo người dùng chạy `scripts\start-cdp.cmd`.
2. **Không đọc, in, commit** `.tab2api/`, `.chrome-profile/`, token, log. Profile Chrome = phiên đăng nhập ChatGPT.
3. Mỗi request mở một tab ChatGPT mới, chậm (10s–5 phút với ảnh). Đặt timeout client ≥ 300s cho ảnh, gọi tuần tự hoặc tối đa bằng `TAB2API_CONCURRENCY`.
4. Gặp CAPTCHA/đăng xuất: dừng, báo người dùng xử lý tay trên cửa sổ Chrome. Không tự giải.
5. Lỗi thì chạy `npm run doctor` trước khi đoán. Xem thêm `docs/troubleshooting.md`.

## 3. Gọi API

Header chung: `Authorization: Bearer <key>`. Chi tiết schema: `docs/api.md`.

Chat:

```powershell
curl.exe http://127.0.0.1:3210/v1/chat/completions `
  -H "Authorization: Bearer $env:TAB2API_KEY" -H "Content-Type: application/json" `
  -d '{"model":"chatgpt-web","messages":[{"role":"user","content":"Xin chao"}]}'
```

Tạo ảnh (trả `data[].b64_json`, PNG):

```powershell
curl.exe http://127.0.0.1:3210/v1/images/generations --max-time 900 `
  -H "Authorization: Bearer $env:TAB2API_KEY" -H "Content-Type: application/json" `
  -d '{"model":"gpt-image","prompt":"a red fox, watercolor","n":1,"size":"auto","quality":"auto","response_format":"b64_json"}' `
  -o out.json
```

- `n` 1–3 (mỗi ảnh một tab riêng; ảnh lỗi bị bỏ, ảnh xong vẫn trả về).
- `reference_images`: mảng 1–4 data URL (PNG/JPEG/WebP) làm ảnh tham chiếu. Không nhận URL từ xa.
- Giải mã: `node -e "const r=require('./out.json');r.data.forEach((d,i)=>require('fs').writeFileSync('img'+i+'.png',Buffer.from(d.b64_json,'base64')))"`

Endpoint khác: `/v1/responses`, `/v1/messages` (Claude Code), `/v1/audio/*`, `/v1/projects/*`, `GET /v1/models`.

Dùng với Claude Code: xem mục "Claude Code" trong `README.md`.

## 4. Lỗi hay gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
|---|---|
| 503 "did not finish uploading" | Hết hạn mức đính kèm file của ChatGPT (không phải lỗi đăng nhập). Chờ hoặc bỏ `reference_images`. |
| `doctor` báo `login_required` dù đã đăng nhập | Có thể báo sai; mở Chrome cổng 9222 xem banner thật. |
| Cổng 3210 bị chiếm, bridge không lên | Có tiến trình node cũ mồ côi: `Get-NetTCPConnection -LocalPort 3210` rồi tắt PID đó. |
| Ảnh bị cắt mép trái | Sidebar ChatGPT đang mở; bản này đã vá trong `src/adapters/chatgpt/adapter.ts`. |

## Pháp lý

Fork của tab2api (MIT, xem `LICENSE`, `NOTICE.md`). Tự động hoá giao diện ChatGPT có thể trái điều khoản OpenAI; tự chịu trách nhiệm, chỉ dùng cho tài khoản của chính mình.
