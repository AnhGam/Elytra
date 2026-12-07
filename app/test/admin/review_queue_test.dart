import 'package:elytra/features/admin/admin_models.dart';
import 'package:elytra/features/admin/review_queue.dart';
import 'package:elytra/features/admin/widgets/reject_sheet.dart';
import 'package:elytra/features/admin/widgets/review_queue_card.dart';
import 'package:elytra/features/community/community_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_admin_repository.dart';

/// Dòng hàng chờ thứ [i]; total_count = [total].
Map<String, dynamic> row(int i, int total) => {
      'id': 'r$i',
      'title': 'Món $i',
      'category': 'mon_man',
      'servings': 1,
      'calories_per_serving': 100,
      'protein_g_per_serving': 1,
      'fat_g_per_serving': 1,
      'carbs_g_per_serving': 1,
      'author_name': 'A',
      'submitted_at': '2026-12-01T00:00:00+00:00',
      'total_count': total,
    };

/// Server giả: [n] món, total_count luôn khớp số món còn lại.
void seed(FakeAdminRepository repo, int n) =>
    repo.pendingRows = [for (var i = 0; i < n; i++) row(i, n)];

void serverRemove(FakeAdminRepository repo, String id) {
  final left = [for (final r in repo.pendingRows) if (r['id'] != id) r];
  repo.pendingRows = [for (final r in left) {...r, 'total_count': left.length}];
}

void main() {
  late FakeAdminRepository repo;
  late ReviewQueue q;

  setUp(() {
    repo = FakeAdminRepository();
    q = ReviewQueue(repo: repo, pageSize: 10);
  });
  tearDown(() => q.dispose());

  test('Q1 remove giảm totalCount; replace thay đúng dòng', () async {
    seed(repo, 3);
    await q.loadFirst();
    expect(q.totalCount, 3);
    q.remove('r1');
    expect(q.items.map((r) => r.id), ['r0', 'r2']);
    expect(q.totalCount, 2);
    // Id không có trong danh sách: không đổi
    q.remove('zz');
    expect(q.totalCount, 2);

    final p = q.items.last.copyWith(submittedAtRaw: '2026-12-02T00:00:00+00:00');
    q.replace(p);
    expect(q.items.last.submittedAtRaw, '2026-12-02T00:00:00+00:00');
    expect(q.items.map((r) => r.id), ['r0', 'r2']);

    q.remove('r0');
    q.remove('r2');
    expect(q.status, QueueStatus.empty);
  });

  test('Q2 appendReason', () {
    expect(appendReason('', 'Ảnh không phù hợp'), 'Ảnh không phù hợp');
    expect(appendReason('  ', 'Ảnh không phù hợp'), 'Ảnh không phù hợp');
    expect(appendReason('Sai ', 'Trùng món đã có'), 'Sai; Trùng món đã có');
  });

  test('Q3 bỏ món rồi tải thêm: không sót món bị dịch lên trang trước', () async {
    seed(repo, 25);
    await q.loadFirst();
    expect(q.items.length, 10);
    q.remove('r0');
    serverRemove(repo, 'r0');
    await q.loadMore();
    // Trang 1 trên server giờ là r1…r10: lấy lại trang 1, thêm r10
    expect(repo.pendingPages, [1, 1]);
    expect(q.items.last.id, 'r10');
    await q.loadMore();
    expect(repo.pendingPages.last, 2);
    expect(q.items.map((r) => r.id), [for (var i = 1; i <= 20; i++) 'r$i']);
    expect(q.totalCount, 24);
  });

  test('Q4 tải lại lỗi khi đã có danh sách: giữ danh sách; lần đầu lỗi: error', () async {
    repo.failOnce['pending'] = const NetworkFailure();
    seed(repo, 2);
    await q.loadFirst();
    expect(q.status, QueueStatus.error);
    await q.loadFirst();
    expect(q.status, QueueStatus.ready);
    repo.failOnce['pending'] = const NetworkFailure();
    await q.refresh();
    expect(q.refreshFailed, isTrue);
    expect(q.items.length, 2);
    await q.refresh();
    expect(q.refreshFailed, isFalse);
  });

  test('Q5 pendingFromDetail lấy bản mới, giữ tác giả', () async {
    seed(repo, 1);
    await q.loadFirst();
    final base = q.items.single;
    final d = ReviewDetail.fromRow({
      'id': 'r0',
      'title': 'Tên mới',
      'category': 'mon_man',
      'servings': 2,
      'calories_per_serving': 250,
      'status': 'pending',
      'submitted_at': '2026-12-01T05:00:00.5+00:00',
    });
    final p = pendingFromDetail(d, base);
    expect(p.title, 'Tên mới');
    expect(p.kcal, 250);
    expect(p.authorName, 'A');
    expect(p.submittedAtRaw, '2026-12-01T05:00:00.5+00:00');
    expect(p.submittedAt, DateTime.utc(2026, 12, 1, 5, 0, 0, 500));
  });

  test('Q6 submittedAgo', () {
    final now = DateTime.utc(2026, 12, 3, 10); // 10:00 giờ VN
    DateTime vn(int d, int h, [int m = 0]) =>
        DateTime.utc(2026, 12, d, h, m).subtract(const Duration(hours: 7));
    expect(submittedAgo(vn(3, 9, 59), now), '1 phút trước');
    expect(submittedAgo(vn(3, 10), now), 'vừa xong');
    expect(submittedAgo(vn(3, 8), now), '2 giờ trước');
    expect(submittedAgo(vn(2, 11), now), '23 giờ trước');
    expect(submittedAgo(vn(2, 9), now), 'hôm qua');
    expect(submittedAgo(vn(1, 9), now), '2 ngày trước');
  });
}
