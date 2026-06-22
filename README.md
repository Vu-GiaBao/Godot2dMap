# ARCHITECTURE & INTEGRATION GUIDE: CHUNK GENERATION & BOSS EVENT SYSTEM

Tài liệu này tổng hợp cấu trúc logic và các điểm mấu chốt kỹ thuật trong các file script thuộc hệ thống sinh bản đồ vô hạn (Procedural Generation) và cơ chế kích hoạt hang Boss.

---

## 1. Bản Đồ Tổng Quan Hệ Thống (Architecture Overview)
* **`LevelDirector` (Autoload/Singleton):** Sử dụng thuật toán nhiễu Perlin (`FastNoiseLite`) để phân tích tọa độ toàn cục và trả về quyết định sinh địa hình (`water_cluster`, `stone_cluster` hoặc `none`).
* **`ChunkFactory`:** Đóng vai trò cấu trúc các ô gạch cục bộ (32x32 ô) cho từng mảnh map. Quản lý việc bốc xếp ngẫu nhiên gạch ao, đá, thư viện bia mộ (`GRAVESTONES_POOL`) và rương đồ.
* **`MapManager`:** Quản lý vòng đời của các Chunk xung quanh Player (load/unload theo bán kính tầm nhìn). Nhận tín hiệu từ `EventManager` để dừng sinh map vô hạn và gọi cấu trúc Hang Boss.
* **`BossDungeon`:** Quản lý logic bên trong hang độc lập, xử lý bẫy sập bịt kín cửa hang khi Player bước vào vùng kích hoạt.

---

## 2. Chi Tiết Các Script & Lưu Ý Tích Hợp (Integration Details)

### 📁 `level_director.gd`
* **Chức năng:** Trả về nhãn chuỗi quyết định sinh cụm tài nguyên dựa trên Threshold ép chặt:
    * `noise_val` từ `[-1.0, -0.6)` -> `"water_cluster"` (Ao nước).
    * `noise_val` từ `[0.6, 1.0]` -> `"stone_cluster"` (Mảng đá).
* **Cần đồng bộ khi add vào project tổng:** Đảm bảo `noise.frequency` được thiết lập đồng nhất (khuyến nghị `0.15` - `0.2`) để các mảng ao/đá có kích thước gọn gàng, rải rác tự nhiên.

### 📁 `chunk_factory.gd`
* **Chức năng:** Duyệt vòng lặp 32x32 ô của một mảnh Chunk để đặt ID ô gạch tương ứng lên `TileMapLayer`.
* **Logic nâng cấp cần chú ý:**
    * **Ngẫu nhiên hóa Bia mộ:** Sử dụng mảng hằng số `const GRAVESTONES_POOL: Array[Vector2i]` kết hợp phương thức `.pick_random()` để tránh hiện tượng trùng lặp hình ảnh đơn điệu.
    * **Distance Check cho Rương đồ (`LootChest`):** Khi sinh rương với tỷ lệ độc lập (`roll < 0.002`), hệ thống thực hiện quét kiểm tra bán kính an toàn (`check_radius := 5`). Ô chứa rương phải được đánh dấu nhãn chuỗi biệt lập: `used_tiles[local_pos] = "chest"`.
    * **Tránh Crash kiểu dữ liệu:** Sử dụng hàm `str(used_tiles[check_pos]) == "chest"` khi quét vùng để tránh lỗi xung đột so sánh giữa kiểu dữ liệu `bool` (của ao/đá) và kiểu dữ liệu `String` (của rương).

### 📁 `map_manager.gd`
* **Chức năng:** Trực tiếp instance nhân vật, tính toán vị trí Chunk dựa trên `floor(player.global_position / CHUNK_SIZE_PIXELS)`.
* **Logic kích hoạt Boss (`_spawn_boss_arena`):**
    * Khi nhận signal đạt điều kiện, biến trạng thái `infinite_generation_enabled` sẽ chuyển về `false` để đóng luồng sinh map thường.
    * **Không xóa map cũ:** Đoạn vòng lặp giải phóng bộ nhớ (`queue_free()`) các chunk cũ đã được vô hiệu hóa để giữ nguyên thế giới và vật thể xung quanh khi cấu trúc hang Boss sinh ra.
    * Hang Boss được ép tọa độ xuất hiện chính xác phía trên nhân vật: `player.global_position + Vector2(0, -150)` nhằm tối ưu hiển thị cho thiết lập `Camera2D` có độ thu phóng lớn (`zoom = 3.5`).
    * **UI Arrow Điều Hướng:** Khởi tạo một lớp `CanvasLayer` chứa node `Polygon2D` hình mũi tên đỏ rực ghim giữa màn hình. Trong hàm cập nhật hướng quay, bắt buộc sử dụng lá chắn bảo hiểm `if is_instance_valid(arrow) and boss_spawned:` để chặn đứng lỗi gọi node rỗng khi bẫy sập xóa UI.

### 📁 `boss_dungeon.gd`
* **Chức năng:** Giam chân người chơi chuẩn bị cho trận đánh lớn.
* **Logic sập bẫy cửa hang (`_on_player_entered`):**
    * Ngay khi Player va chạm vùng kích hoạt, node `$TriggerZone` tự giải phóng để tránh lặp trigger.
    * Gọi dọn dẹp mũi tên chỉ đường ngoài giao diện thông qua group: `get_tree().call_group("navigation_arrow", "queue_free")`.
    * **Bịt lối vào bằng tọa độ định vị tuyệt đối:** Không sử dụng thuật toán quét tự động hàng đáy (`y = 23`) của AI để tránh sinh tường bia mộ lơ lửng sai vị trí. Hệ thống sử dụng mảng tĩnh `var entrance_tiles` lưu chính xác vị trí ô trống nằm giữa 2 cây đuốc (Ví dụ: `Vector2i(19, 21)`, `Vector2i(20, 21)`) và gọi `set_cell` để dựng tường vật cản ngay lập tức.

---

## 3. Các Bước Tích Hợp Nhanh Vào Main Project (Quick Checklist)

1. **Khai báo Autoload:** Đăng ký file `level_director.gd` (hoặc `EventManager`) vào danh sách **Autoload** trong mục *Project Settings* để các file khác có thể gọi trực tiếp.
2. **Đồng bộ Layer gạch:** Đảm bảo node `$DungeonFenceLayer` (trong Scene BossDungeon) và node `$FloorLayer` (trong BaseChunk) sử dụng chung một `TileSet` gốc chứa tài nguyên ảnh nghĩa địa để tránh lỗi sai ID nguồn ảnh (`TILESET_SOURCE_ID = 0`).
3. **Gán Nhóm (Groups):** Đảm bảo Scene nhân vật chính của project tổng đã được add vào Group mang tên **`"player"`** để các vùng nhận diện va chạm bẫy hang và mũi tên tính toán khoảng cách hoạt động chính xác.
4. **Cân lề Trigger:** Điều chỉnh vị trí hình va chạm của `$TriggerZone` trong file hang Boss lùi sâu lên phía trên từ 2 đến 3 ô gạch so với cửa hang để người chơi không bị dính lỗi kẹt Collision khi bia mộ sập xuống phía sau lưng.
