# Lenovo Tab 3 8 Plus (`TB-8703`) — LineageOS 17.1 (Android 10) Bug Fixes

Tổng hợp các lỗi thực tế gặp phải khi cài **LineageOS 17.1 (Android 10)** trên máy tính bảng **Lenovo Tab 3 8 Plus (`TB-8703N / X / R / F`, chip Snapdragon 625 `msm8953`)** kèm hướng dẫn và script ADB khắc phục đã test chạy ổn định.

> Tham khảo bài ROM XDA cho TB-8703 (bản Android 13 / LineageOS 20.0): [XDA Forums #4674665](https://xdaforums.com/t/rom-unofficial-treble-13-tb8703n-x-r-lineageos-20-0-for-lenovo-tab-3-8-plus.4674665/)

---

## Mục lục
1. [Lỗi #1: Video Facebook / FB Lite / Instagram đứng hình ở ảnh thumbnail](#lỗi-1-video-facebook--fb-lite--instagram-đứng-hình-ở-ảnh-thumbnail)
2. [Lỗi #2: Màn hình khóa bị mất 1 góc số PIN rồi tối đen phải khởi động lại](#lỗi-2-màn-hình-khóa-bị-mất-1-góc-số-pin-rồi-tối-đen-phải-khởi-động-lại)
3. [Tùy biến thêm: Nhập đúng mã PIN tự mở khóa (Quick Unlock)](#tùy-biến-thêm-nhập-đúng-mã-pin-tự-mở-khóa-quick-unlock)
4. [Sử dụng nhanh bằng Script ADB](#sử-dụng-nhanh-bằng-script-adb)
5. [Lưu ý sau khi sửa lỗi](#lưu-ý-sau-khi-sửa-lỗi)

---

## Lỗi #1: Video Facebook / FB Lite / Instagram đứng hình ở ảnh thumbnail

### Triệu chứng
* Khi bấm Play video trên **Facebook**, **Facebook Lite**, hoặc **Instagram**, video chỉ đứng im ở ảnh đại diện (thumbnail), không chạy.
* Các ứng dụng khác như **YouTube**, **TikTok** vẫn phát video hoàn toàn bình thường.

### Nguyên nhân
* Các ứng dụng của Meta dùng chung bộ phát video **HeroPlayer (ExoPlayer)** và gọi trực tiếp **MediaCodec** hệ thống.
* Trên Android 10 (LineageOS 17.1), Android bật **Codec 2.0 (`c2.android.*`, gồm cả AV1)** song song với **OMX** từ vendor cũ của `TB-8703`, dẫn đến xung đột và treo bộ giải mã ngay khung hình đầu tiên.
* YouTube và TikTok dùng bộ giải mã phần mềm tích hợp sẵn trong app nên không gặp lỗi này.

### Cách khắc phục (Đã xác nhận hoạt động 100%)

#### Bước 1: Bật ADB có quyền Root trên máy tính bảng
1. Vào **Cài đặt → Giới thiệu về máy tính bảng** → bấm 7 lần vào **Số bản dựng (Build number)**.
2. Vào **Hệ thống → Tùy chọn nhà phát triển (Developer options)** → bật:
   * **Gỡ lỗi USB (USB debugging)**
   * **Gỡ lỗi có quyền root (Rooted debugging)**
3. Kết nối tablet với máy tính qua cáp USB và chấp nhận thông báo *Cho phép gỡ lỗi USB*.

#### Bước 2: Test nhanh (tạm thời, khởi động lại máy sẽ về như cũ)
Chạy từng dòng trên CMD / PowerShell:
```powershell
adb devices
adb root
adb shell setprop debug.stagefright.ccodec 0
adb shell "pkill -f media; am force-stop com.facebook.katana; am force-stop com.facebook.lite; am force-stop com.instagram.android"
```
Mở lại Facebook / Instagram để kiểm tra video.

*(Trường hợp một số bản build khác vẫn đứng hình sau khi tắt Codec 2.0, có thể thử hướng ngược lại — đẩy OMX phần cứng xuống ưu tiên thấp: `adb shell setprop debug.stagefright.ccodec 4` và `adb shell setprop debug.stagefright.omx_default_rank 1000`).*

#### Bước 3: Lưu vĩnh viễn vào `/system/build.prop`
Chạy lần lượt từng dòng:
```powershell
adb root
adb remount
adb shell "grep -rn stagefright.ccodec /system/build.prop /vendor/build.prop 2>/dev/null"
```
Nếu lệnh `grep` không trả về dòng cấu hình nào đang tồn tại, tiếp tục chạy:
```powershell
adb pull /system/build.prop build.prop.bak
adb shell "printf '\ndebug.stagefright.ccodec=0\n' >> /system/build.prop"
adb shell "tail -n 5 /system/build.prop"
adb reboot
```

#### Bước 4: Kiểm tra lại sau khi khởi động lại
```powershell
adb shell getprop debug.stagefright.ccodec
```
Kết quả trả về `0` là thành công.

---

## Lỗi #2: Màn hình khóa bị mất 1 góc số PIN rồi tối đen phải khởi động lại

### Triệu chứng
* Khi khóa màn hình xong, bấm nút nguồn mở lại màn hình khóa để nhập mã PIN thì bị **mất 1 góc bàn phím số**, sau đó **màn hình tối đen và đơ cứng**, phải giữ nút nguồn để khởi động lại máy.

### Nguyên nhân
* Xung đột giữa **SystemUI / Hardware Composer (HWC)** của bản port Android 10 với tính năng **xoay màn hình khóa**, **LiveDisplay**, hoặc **Ambient Display** khi máy tỉnh dậy từ chế độ ngủ sâu (deep sleep).

### Cách khắc phục
Thực hiện đủ 3 cài đặt sau trên máy tính bảng:

1. **Tắt Xoay màn hình khóa:**
   * **Cài đặt → Hiển thị (Display) → Cài đặt xoay màn hình (Rotation settings)** → tắt **Xoay màn hình khóa (Rotate lock screen)**.
2. **Tắt LiveDisplay & Màn hình xung quanh (Ambient Display):**
   * **Cài đặt → Hiển thị → LiveDisplay** → chuyển *Chế độ hiển thị* sang **Tắt (Off)**.
   * **Cài đặt → Hiển thị → Màn hình khóa (Lock screen display)** → tắt **Màn hình xung quanh (Ambient display)** và **Đánh thức khi có thông báo mới**.
3. **Đưa Kích thước hiển thị về mặc định:**
   * **Cài đặt → Hiển thị → Kích thước hiển thị (Display size)** → chọn **Mặc định (Default)**.

> Nếu vẫn còn hiện tượng lỗi dựng hình lớp phủ, thử bật **Tắt lớp phủ phần cứng (Disable HW overlays)** trong *Tùy chọn nhà phát triển* để kiểm chứng lỗi HWC, hoặc chuyển sang khóa bằng **Hình vẽ (Pattern)** / nâng cấp lên bản **LineageOS 20.0 (Android 13)**.

---

## Tùy biến thêm: Nhập đúng mã PIN tự mở khóa (Quick Unlock)

Trên **LineageOS 17.1 (Android 10)**, tính năng *Quick Unlock* (nhập đúng PIN tự mở không cần bấm ✓) đã bị gỡ bỏ ở bản gốc. Có 2 hướng giải quyết:

* **Hướng 1 (Đầy đủ tính năng — cần Root):**
  1. Cài **Magisk** và bật **Zygisk** trong cài đặt Magisk.
  2. Cài module **LSPosed (Zygisk)** qua Magisk → khởi động lại.
  3. Cài APK **GravityBox [Q]** (bản dành cho Android 10).
  4. Bật **GravityBox [Q]** trong LSPosed Manager (tick *System Framework* và *System UI*) → khởi động lại.
  5. Mở **GravityBox → Lockscreen tweaks → bật Quick unlock**.
* **Hướng 2 (Không cần Root):**
  * Chuyển kiểu khóa màn hình sang **Hình vẽ (Pattern)** để mở khóa ngay mà không cần bấm xác nhận.

---

## Sử dụng nhanh bằng Script ADB

Thư mục [`scripts/`](./scripts/) chứa sẵn các script hỗ trợ chạy nhanh qua ADB (yêu cầu máy tính đã cài `adb` trong `PATH` và tablet đã bật **USB debugging** + **Rooted debugging**):

| Script | Hệ điều hành | Chức năng |
| --- | --- | --- |
| [`scripts/fix-meta-video-test.bat`](./scripts/fix-meta-video-test.bat) | Windows | Test tạm thời `debug.stagefright.ccodec=0` (mất khi reboot) |
| [`scripts/fix-meta-video-permanent.bat`](./scripts/fix-meta-video-permanent.bat) | Windows | Backup `build.prop`, ghi vĩnh viễn `debug.stagefright.ccodec=0` và reboot |
| [`scripts/restore-build-prop.bat`](./scripts/restore-build-prop.bat) | Windows | Khôi phục `/system/build.prop` từ file `build.prop.bak` |
| [`scripts/fix-meta-video-permanent.sh`](./scripts/fix-meta-video-permanent.sh) | Linux / macOS | Backup `build.prop`, ghi vĩnh viễn `debug.stagefright.ccodec=0` và reboot |

---

## Lưu ý sau khi sửa lỗi
* Sau khi hoàn tất, nên tắt **Gỡ lỗi có quyền root (Rooted debugging)** trong *Tùy chọn nhà phát triển* để tăng bảo mật.
* Nếu sau này flash cập nhật lại ROM Android 10, file `/system/build.prop` sẽ bị ghi đè — chỉ cần chạy lại script hoặc thêm lại `debug.stagefright.ccodec=0`.
