# Phát hành app

PR và push (`develop`, `main`) chỉ chạy `analyze` và test. Bản build chỉ chạy khi bấm tay, theo ba bước:

1. **Chuẩn bị:** GitHub → Actions → `release` → Run workflow, nhánh `develop`, chọn `patch`, `minor` hoặc `major`. Workflow build APK release (và kiểm tra không lọt giao diện thanh toán giả, be#25), build iOS cho Simulator, rồi đẩy nhánh `release/vX.Y.Z` đã đổi version. Một bước lỗi thì không có nhánh nào được tạo.
2. **Mở PR vào `main`** bằng link trong phần tóm tắt của lần chạy. Bạn phải tự mở: PR do bot mở thì test không chạy. Merge bằng **merge commit**, không squash.
3. **Tag và release note** được `release-tag.yml` tạo ngay sau khi merge: tag `vX.Y.Z` trên `main`, kèm danh sách PR từ bản trước.

## Version

- Tag mới nhất là chuẩn, không phải `pubspec.yaml` trên `develop` (file đó giữ số cũ). Số build luôn tăng 1.
- Lần đầu chưa có tag nào: phát hành đúng version đang ghi trong `pubspec.yaml`, lựa chọn patch/minor/major không có tác dụng.
- Đừng sửa thẳng trên `main`. Sửa ở `develop` rồi phát hành.
- Muốn bỏ một bản đang chuẩn bị: đóng PR và xoá nhánh `release/vX.Y.Z`, rồi chạy lại.

## Chưa có

Workflow không tạo file để đưa lên cửa hàng: APK ở bước 1 ký bằng khoá tạm và chỉ để kiểm tra, iOS chỉ build cho Simulator. Cách build bản ký thật: [RELEASE-SIGNING.md](RELEASE-SIGNING.md).
