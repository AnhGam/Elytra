/// Kiểm tra tên hiển thị; trả thông báo lỗi hoặc null nếu hợp lệ.
String? validateDisplayName(String raw) {
  final name = raw.trim();
  if (name.length < 2 || name.length > 50) return 'Tên từ 2 đến 50 ký tự';
  if (name.contains('@')) return 'Tên không được chứa @';
  return null;
}
