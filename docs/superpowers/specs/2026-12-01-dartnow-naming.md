# DartNow: tên app, slogan và thuật ngữ vai trò

Ngày: 2026-12-01 · Trạng thái: chủ dự án quyết định · Thay cho tên cũ "Cộng đồng nhiếp ảnh gia"

## 1. Tên và slogan

| | Nội dung | Dùng ở |
|---|---|---|
| Tên app | **DartNow** | Tên dưới icon (Android `app_name`, iOS `CFBundleDisplayName`), chuỗi `appName`, cửa hàng ứng dụng |
| Câu đi kèm tên | **DartNow: bắt, chụp ngay** | Màn đăng nhập (tiêu đề "DartNow" + dòng nhấn "bắt, chụp ngay"), chuỗi `appTagline` |
| Slogan | **DartNow — Đặt nhanh, chụp ngay, trả ảnh cấp tốc.** | Dòng giới thiệu ở màn đăng nhập, mô tả cửa hàng, chuỗi `appSlogan` |

Tên dưới icon chỉ là "DartNow" vì iOS và Android cắt tên dài.

## 2. Danh hiệu sau xác thực

Chủ dự án (2026-12-01): bốn danh từ dưới đây là **danh hiệu** của tài khoản trong app **sau khi đã xác thực** (như một huy hiệu cạnh tên). Mọi chữ khác trong giao diện vẫn dùng tên tiếng Việt dễ đọc, dễ hiểu ("khách", "thợ ảnh", "nhiếp ảnh gia", "studio").

| Danh hiệu | Ai được | Tên tiếng Việt trong câu chữ | Mã |
|---|---|---|---|
| **Dartor** | Khách đi chụp ảnh đã xác thực | khách, khách hàng | role `customer` |
| **Darter** | Thợ chụp ảnh đã xác minh danh tính | thợ ảnh, thợ chụp | `providerType = photographer` |
| **DartKing** | Nhiếp ảnh gia chuyên nghiệp: hạng đã duyệt giải thưởng (trước gọi là NAG) | nhiếp ảnh gia | `providerType = artist` |
| **DartHub** | Studio đã xác minh giấy phép | studio | `providerType = studio` |

## 3. Luật dùng

- **Chưa hiển thị ở đâu trong app** (chủ dự án, 2026-12-01). Danh hiệu được ghi vào `README.md` để dành cho tính năng cộng đồng sau này.
- Mọi chữ trong giao diện giữ tên tiếng Việt dễ đọc, dễ hiểu ("khách", "thợ ảnh", "nhiếp ảnh gia", "studio").
- Khi làm tính năng cộng đồng: chốt điều kiện "đã xác thực" của từng danh hiệu và chỗ hiển thị, có mock trước. Danh hiệu là danh từ riêng, viết đúng như bảng, không dịch.
- Không đổi mã, khoá chuỗi, route hay dữ liệu. Văn bản quy định đã ký (`verifyRule1`–`verifyRule4`) giữ nguyên.
