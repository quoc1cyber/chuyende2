# The Editorial Stream — Xem phim (Flutter)

**→ Hướng dẫn cài đặt và chạy chi tiết (Web, Android, LDPlayer): [HUONG_DAN_CHAY.md](HUONG_DAN_CHAY.md)**

Ứng dụng **The Editorial Stream** được xây dựng bằng **Flutter / Dart**, chạy trên **Web**, **Android** (điện thoại / giả lập như **LDPlayer**), và có thể mở rộng thêm nền tảng khác. Dữ liệu phim lấy từ **API miễn phí VSMOV** ([tài liệu](https://vsmov.com/api-document), base URL mặc định `https://vsmov.com`). **Cơ sở dữ liệu cục bộ chỉ có một bảng `tai_khoan`** (SQLite trên Android/desktop) để đăng ký/đăng nhập; không lưu phim hay media vào DB.

### Giao diện responsive

Layout dùng `AppLayout` (padding theo chiều ngang màn hình, breakpoint phone / tablet / desktop), thanh điều hướng **thu gọn trên điện thoại** (menu + tìm kiếm), lưới poster/lưỡi tự điều chỉnh số cột, và giới hạn tỷ lệ phóng chữ hệ thống để tránh tràn khi người dùng tăng cỡ chữ.

Thiết kế giao diện tham chiếu: thư mục `stitch_trang_web_xem_phim/` (bản HTML + ảnh màn hình từng màn).

---

## Màn hình và chức năng (theo thiết kế)

### 1. Trang chủ (`trang_ch_phim_m_i`)

- **Thanh điều hướng**: logo *The Editorial Stream*, liên kết Trang chủ / Khám phá / Diễn viên (highlight trang đang xem), ô tìm kiếm, thông báo, avatar.
- **Hero**: phim nổi bật — ảnh nền cinematic, nhãn trending, điểm đánh giá, tiêu đề, mô tả ngắn, nút **Xem ngay** và **Danh sách** (yêu thích / watchlist — trạng thái gắn với tài khoản khi đã đăng nhập).
- **Phim thịnh hành**: carousel/grid poster dọc, thể loại, điểm sao; **Xem tất cả** dẫn tới khám phá hoặc danh sách lọc.
- **Phim mới cập nhật**: thẻ ngang (thumbnail + tên + mùa/tập hoặc nhãn “Tập mới” / “Phim lẻ”).
- **CTA**: banner đăng ký / trải nghiệm; footer đa cột (giới thiệu, thể loại, hỗ trợ, mạng xã hội, bản quyền).

### 2. Chi tiết phim (`chi_ti_t_phim`)

- Hero với **poster**, **nền/backdrop**, tiêu đề lớn, tag (ví dụ Thịnh hành), năm phát hành, điểm, thời lượng, thể loại, badge chất lượng (4K HDR).
- Nút **Xem ngay**, **Lưu vào danh sách**, **Chia sẻ**.
- **Tóm tắt phim**; **Dàn diễn viên** (cuộn ngang: ảnh, tên, vai) + **Xem tất cả** nếu có.
- Cột phụ: **Thông tin chi tiết** (đạo diễn, quốc gia, ngôn ngữ, giới hạn tuổi…); **Đề cử cho bạn** (danh sách từ API).

### 3. Đang xem phim (`ang_xem_phim`)

- Tiêu đề phim, tag Premium/thể loại (theo API).
- **Trình phát video** (Web: `video_player` + URL từ API / trailer), lớp UI: play/pause, tua ±10s, âm lượng, thanh tiến trình, phụ đề/ngôn ngữ, cài đặt, toàn màn hình.
- **Tóm tắt** + **thẻ metadata** (đạo diễn, diễn viên, năm, đánh giá).
- **Phim liên quan** (sidebar); có thể có khối quảng bá Premium.
- Hành động: **Danh sách của tôi**, **Chia sẻ**, **Tải về** (nếu API/policy cho phép — mặc định có thể ẩn hoặc mở bằng URL).

### 4. Khám phá / danh sách phim (`danh_s_ch_phim`)

- Sidebar **Thể loại** (Tất cả + số lượng), **Quốc gia**.
- Tiêu đề **Khám phá điện ảnh**, mô tả ngắn.
- Tab sắp xếp: **Mới nhất** / **Xem nhiều nhất** (query API).
- **Lưới poster** (genre, năm, chất lượng, thời lượng); **phân trang** cuối trang.

### 5. Tìm kiếm phim (`t_m_ki_m_phim`)

- Tiêu đề **Tìm kiếm cảm hứng**, ô tìm kiếm lớn (phim / đạo diễn / thể loại).
- **Chip gợi ý** thể loại; bộ lọc dropdown: thể loại, năm, quốc gia; hiển thị **số kết quả**.
- Lưới poster với badge (4K, HD, Premium, tuổi…); nút **Tải thêm** (phân trang / infinite scroll).

### 6. Diễn viên (`danh_s_ch_di_n_vi_n`)

- Tiêu đề giới thiệu, mô tả.
- **Lưới diễn viên**: ảnh tròn, tên, tag thể loại, **Tác phẩm nổi bật** (chuỗi tên phim từ API).
- **Phân trang** (trước / sau / số trang).

### Thành phần dùng chung

- **Header + Footer** đồng bộ giữa các màn (theme nâu/cam *editorial*, font Be Vietnam Pro + Inter như bản Stitch).
- Điều hướng giữa các route trên.

---

## Dữ liệu: API và SQLite

| Nguồn | Nội dung |
|--------|-----------|
| **API (HTTP)** | Danh sách phim, chi tiết, tìm kiếm, diễn viên, ảnh poster/backdrop, URL video hoặc trailer, thể loại, quốc gia, phân trang. |
| **SQLite (local)** | **Chỉ bảng `tai_khoan`**: ví dụ `id`, `email`, `mat_khau_hash` (hoặc token), `ho_ten`, `ngay_tao` — phục vụ đăng ký/đăng nhập và nhận diện phiên (không lưu nội dung phim). |

**Lưu ý Flutter Web:** gói `sqflite` truyền thống **không chạy trên trình duyệt**. Khi triển khai web, cần một trong các hướng: `sqflite_common_ffi_web` + SQLite WASM, hoặc lưu tài khoản tối giản qua lớp trừu tượng (ví dụ `shared_preferences` chỉ cho web) trong khi vẫn giữ schema `tai_khoan` trên mobile/desktop. README này mô tả **ý đồ kiến trúc**; phần triển khai cụ thể nằm trong `lib/data/local/`.

---

## Kiến trúc MVC (trong Flutter)

| Lớp | Vai trò | Trong dự án |
|-----|---------|-------------|
| **Model** | Dữ liệu + truy cập nguồn | `lib/data/models/*`, `VsmovRepository` (gọi `VsmovApiClient`), SQLite tài khoản |
| **View** | Giao diện, không chứa logic gọi API trực tiếp | `lib/features/*/presentation/*_screen.dart`, `lib/shared/widgets/*` |
| **Controller** | Trạng thái màn hình, gọi Repository, `notifyListeners` | `lib/features/*/controllers/*_controller.dart` (`ChangeNotifier`), cung cấp qua `ChangeNotifierProvider` trên từng route |

Điều hướng: `go_router` + `Provider` để inject `VsmovRepository` và Controller.

---

## API VSMOV đang dùng

| Mục đích | Endpoint (GET) |
|----------|----------------|
| Phim mới / gợi ý trang chủ | `/api/danh-sach/phim-moi-cap-nhat` |
| Danh sách + phân trang | `/api/danh-sach?page=&limit=&type=` |
| Tìm kiếm | `/api/tim-kiem?keyword=&page=&limit=` |
| Chi tiết phim | `/api/phim/{slug}` |
| Thể loại (danh sách) | `/api/the-loai` |
| Phim theo thể loại | `/api/the-loai/{slug}?page=&limit=` |
| Quốc gia (danh sách) | `/api/quoc-gia` |
| Phim theo quốc gia | `/api/quoc-gia/{slug}?page=&limit=` |

Có thể đổi base URL: `--dart-define=VSMOV_BASE=https://...` (mặc định `https://vsmov.com`).

**Flutter Web:** nếu trình duyệt chặn CORS, cần proxy hoặc server cho phép origin của app.

---

## Cấu trúc thư mục `lib/`

```
lib/
├── main.dart
├── app.dart                  # MultiProvider + MaterialApp.router
├── core/
│   ├── constants/            # ApiConstants (VSMOV_BASE)
│   ├── router/               # go_router + ChangeNotifierProvider theo route
│   └── theme/
├── data/
│   ├── local/                # SQLite bảng tai_khoan (conditional web/io)
│   ├── remote/               # vsmov_api_client.dart
│   ├── repositories/         # vsmov_repository.dart
│   └── models/               # vsmov_*.dart, account.dart
├── features/
│   ├── home/                 # controllers/ + presentation/
│   ├── movie_detail/
│   ├── watch/
│   ├── explore/
│   ├── actors/
│   └── search/
└── shared/widgets/
```

Thư mục **`stitch_trang_web_xem_phim/`** giữ bản thiết kế HTML + `screen.png` để đối chiếu UI khi code.

---

## Chạy dự án

```bash
flutter pub get
```

**Web**

```bash
flutter run -d chrome
```

**Android (thiết bị thật hoặc giả lập / LDPlayer)**

```bash
flutter devices
flutter run -d emulator-5554
```

(`emulator-5554` là ví dụ khi `adb devices` báo đúng dòng đó; id thực tế xem trong `flutter devices`.)

Chi tiết kết nối **LDPlayer** qua ADB, bật USB debugging trong giả lập, và lệnh `adb connect` nếu cần: xem **[HUONG_DAN_CHAY.md — mục Android / LDPlayer](HUONG_DAN_CHAY.md)**.

Đặt **API key** (ví dụ TMDB) trong `--dart-define` hoặc file env (cấu hình trong `core/constants/`).

---

## Tài liệu thiết kế trong repo

| Thư mục | Màn hình |
|---------|----------|
| `stitch_trang_web_xem_phim/trang_ch_phim_m_i/` | Trang chủ |
| `stitch_trang_web_xem_phim/chi_ti_t_phim/` | Chi tiết phim |
| `stitch_trang_web_xem_phim/ang_xem_phim/` | Đang xem phim |
| `stitch_trang_web_xem_phim/danh_s_ch_phim/` | Khám phá |
| `stitch_trang_web_xem_phim/t_m_ki_m_phim/` | Tìm kiếm |
| `stitch_trang_web_xem_phim/danh_s_ch_di_n_vi_n/` | Diễn viên |
