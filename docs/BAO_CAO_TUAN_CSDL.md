# BÁO CÁO TIẾN ĐỘ TUẦN — ĐỒ ÁN MÔN HỌC

**TRƯỜNG ĐẠI HỌC CÔNG NGHỆ TP.HCM (HUTECH)**
**KHOA CÔNG NGHỆ THÔNG TIN**
**Môn học:** Lập trình trên thiết bị di động

---

## I. THÔNG TIN CHUNG

- **Tên đề tài:** Ứng dụng Quản lý Lịch trình và Ghi chú Cá nhân đồng bộ đám mây (*SmartNote & Planner*)
- **Tên tiếng Anh:** *Cloud-Synced Personal Schedule & Note-Taking Mobile Application*
- **Nội dung trọng tâm tuần này:** Thiết kế và bổ sung tầng cơ sở dữ liệu (CSDL cục bộ SQLite hỗ trợ ngoại tuyến + lược đồ & luật bảo mật đồng bộ Cloud Firestore).

### Thành viên nhóm thực hiện

| STT | Họ và tên | MSSV | Vai trò |
| :-: | :--- | :---: | :--- |
| 1 | Lý Nguyên Phong | 2380601678 | Nhóm trưởng |
| 2 | Nguyễn Châu Minh Quang | 2380614800 | Thành viên |
| 3 | Mai Đức Danh | 2380614727 | Thành viên |

---

## II. CÔNG VIỆC ĐÃ HOÀN THÀNH TRONG TUẦN

Trong tuần này, nhóm đã bổ sung hoàn chỉnh tầng **Cơ sở dữ liệu** cho dự án `smartnote_planner` nhằm phục vụ lưu trữ ngoại tuyến (offline-first) trên thiết bị bằng **SQLite (`sqflite`)**, đồng thời thiết kế cấu trúc tương thích 1-1 với **Cloud Firestore** để sẵn sàng cho bước đồng bộ đám mây thời gian thực.

### 1. Thiết kế lược đồ cơ sở dữ liệu (ERD)

Cơ sở dữ liệu cục bộ `smartnote_planner.db` (phiên bản 1) gồm 3 bảng chính, có bật ràng buộc khóa ngoại (`PRAGMA foreign_keys = ON`) và cơ chế `ON DELETE CASCADE` để đảm bảo toàn vẹn dữ liệu và tách biệt tuyệt đối theo từng tài khoản (`user_id`):

```mermaid
erDiagram
    USERS ||--o{ SCHEDULES : "owns (1-N)"
    USERS ||--o{ NOTES : "owns (1-N)"

    USERS {
        TEXT uid PK
        TEXT email UNIQUE
        TEXT display_name
        INTEGER created_at
        INTEGER updated_at
    }

    SCHEDULES {
        TEXT id PK
        TEXT user_id FK
        TEXT title
        TEXT description
        INTEGER scheduled_at
        INTEGER is_completed
        INTEGER reminder_enabled
        INTEGER reminder_minutes_before
        INTEGER created_at
        INTEGER updated_at
        TEXT sync_status
    }

    NOTES {
        TEXT id PK
        TEXT user_id FK
        TEXT title
        TEXT content
        TEXT color_hex
        INTEGER is_pinned
        INTEGER created_at
        INTEGER updated_at
        TEXT sync_status
    }
```

### 2. Chi tiết các bảng và chỉ mục (Indexes)

1. **Bảng `users`** *(tương ứng `users/{uid}` trên Cloud Firestore)*
   - Lưu thông tin tài khoản người dùng (`uid`, `email`, `display_name`, `created_at`, `updated_at`).
2. **Bảng `schedules`** *(tương ứng `users/{uid}/schedules/{id}` trên Cloud Firestore)*
   - Lưu lịch học, hạn nộp bài tập, công việc theo ngày giờ (`scheduled_at`), trạng thái hoàn thành (`is_completed`), cấu hình nhắc việc (`reminder_enabled`, `reminder_minutes_before`) và trạng thái đồng bộ (`sync_status`: `pending` / `synced` / `deleted`).
   - Tạo chỉ mục `idx_schedules_user_date (user_id, scheduled_at)` tối ưu truy vấn lịch theo ngày/tuần.
3. **Bảng `notes`** *(tương ứng `users/{uid}/notes/{id}` trên Cloud Firestore)*
   - Lưu ghi chú nhanh (`title`, `content`), màu thẻ phân nhóm (`color_hex`), trạng thái ghim lên đầu danh sách (`is_pinned`) và trạng thái đồng bộ (`sync_status`).
   - Tạo chỉ mục `idx_notes_user_pinned_updated (user_id, is_pinned DESC, updated_at DESC)` tối ưu hiển thị ghi chú ghim và tìm kiếm.

### 3. Các thành phần mã nguồn đã bổ sung

| Thành phần | Đường dẫn file | Mô tả |
| :--- | :--- | :--- |
| Thư viện CSDL | `pubspec.yaml` | Bổ sung `sqflite`, `path` và `sqflite_common_ffi` (phục vụ kiểm thử). |
| Hằng số & đường dẫn | `lib/core/database/database_tables.dart` | Khai báo tên bảng, cột SQLite, `SyncStatus` và đường dẫn collection Firestore. |
| Khởi tạo SQLite | `lib/core/database/database_helper.dart` | Singleton `DatabaseHelper` khởi tạo bảng, khóa ngoại, chỉ mục và chế độ `inMemory` cho unit test. |
| Repository Người dùng | `lib/features/auth/data/user_repository.dart` | Thêm/cập nhật, truy vấn và xóa hồ sơ người dùng (`CASCADE`). |
| Model & Repo Lịch trình | `lib/features/schedule/domain/schedule_item.dart`<br>`lib/features/schedule/data/schedule_repository.dart` | CRUD lịch trình, lọc theo khoảng tuần, đánh dấu hoàn thành, thống kê tiến độ (`ScheduleProgress`), hỗ trợ đồng bộ & ánh xạ Firestore. |
| Model & Repo Ghi chú | `lib/features/notes/domain/note_item.dart`<br>`lib/features/notes/data/note_repository.dart` | CRUD ghi chú, sắp xếp ghim lên đầu, đổi màu thẻ, tìm kiếm theo từ khóa, ánh xạ Firestore. |
| Luật bảo mật Firestore | `firestore.rules` | Thiết lập Cloud Firestore Security Rules tách biệt dữ liệu theo `request.auth.uid == userId`. |
| Kiểm thử tự động | `test/database_test.dart` | Bộ unit test kiểm chứng toàn bộ thao tác CSDL và ánh xạ Firestore. |

---

## III. KẾT QUẢ KIỂM THỬ

Nhóm đã chạy kiểm thử tự động bằng `flutter test` với kết quả **7/7 test đạt (100% passed)**:

- **`test/database_test.dart` (6 test cases):**
  - Lưu và truy vấn hồ sơ người dùng theo `uid`.
  - Xóa người dùng tự động xóa lịch trình và ghi chú liên quan (`ON DELETE CASCADE`).
  - CRUD lịch trình, lọc theo khoảng thời gian trong tuần, tách biệt dữ liệu giữa các tài khoản, đánh dấu hoàn thành, thống kê tiến độ và đánh dấu trạng thái đồng bộ.
  - Chuyển đổi dữ liệu `ScheduleItem` hai chiều với Cloud Firestore (`toFirestore` / `fromFirestore`).
  - Sắp xếp ghi chú đã ghim lên đầu danh sách, đổi màu thẻ và tìm kiếm ghi chú theo từ khóa.
  - Chuyển đổi dữ liệu `NoteItem` hai chiều với Cloud Firestore (`toFirestore` / `fromFirestore`).
- **`test/widget_test.dart` (1 test case):**
  - Luồng giao diện `Welcome → Đăng nhập → Màn hình Home` vẫn hoạt động ổn định.

---

## IV. KẾ HOẠCH TUẦN TIẾP THEO

1. Kết nối giao diện **Tab Lịch trình**, **Tab Ghi chú** và **Tab Cá nhân & Thống kê** với `ScheduleRepository` và `NoteRepository`.
2. Tích hợp **Firebase Authentication** và **Cloud Firestore** (đồng bộ các bản ghi `sync_status = pending/deleted` khi có kết nối mạng).
3. Tích hợp **Local Notification** đặt lịch thông báo nhắc việc theo trường `scheduled_at` và `reminder_minutes_before`.
