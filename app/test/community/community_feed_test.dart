import 'dart:async';

import 'package:elytra/features/community/community_errors.dart';
import 'package:elytra/features/community/community_feed.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_community_repository.dart';

List<Map<String, dynamic>> rows(int from, int to, int total) => [
      for (var i = from; i < to; i++)
        {'id': 'c$i', 'title': 'Món $i', 'total_count': total},
    ];

void main() {
  late FakeCommunityRepository repo;
  late CommunityFeed feed;

  setUp(() {
    repo = FakeCommunityRepository()
      ..communityRows = {1: rows(0, 20, 25), 2: rows(20, 25, 25)};
    feed = CommunityFeed(repo: repo);
  });
  tearDown(() => feed.dispose());

  test('F1 tải trang 2 theo total_count, hết thì dừng', () async {
    await feed.loadFirst();
    expect(feed.status, FeedStatus.ready);
    expect(feed.items.length, 20);
    expect(feed.hasMore, isTrue);
    await feed.loadMore();
    expect(feed.items.length, 25);
    expect(feed.hasMore, isFalse);
    final calls = repo.listCalls;
    await feed.loadMore();
    expect(repo.listCalls, calls);
  });

  test('F2 loadMore lỗi giữ danh sách, moreFailed; gọi trùng chỉ 1 request', () async {
    await feed.loadFirst();
    repo.failOnce['listCommunity'] = const NetworkFailure();
    await feed.loadMore();
    expect(feed.moreFailed, isTrue);
    expect(feed.items.length, 20);
    final gate = repo.listGate = Completer<void>();
    final before = repo.listCalls;
    final a = feed.loadMore();
    final b = feed.loadMore();
    expect(feed.loadingMore, isTrue);
    gate.complete();
    await Future.wait([a, b]);
    expect(repo.listCalls - before, 1);
    expect(feed.items.length, 25);
    expect(feed.moreFailed, isFalse);
  });

  test('F3 trống và lỗi lần đầu', () async {
    repo.communityRows = {};
    await feed.loadFirst();
    expect(feed.status, FeedStatus.empty);
    repo.failOnce['listCommunity'] = const NetworkFailure();
    await feed.loadFirst();
    expect(feed.status, FeedStatus.error);
  });

  test('refresh giữ danh sách cũ tới khi có kết quả', () async {
    await feed.loadFirst();
    final gate = repo.listGate = Completer<void>();
    final f = feed.refresh();
    expect(feed.items.length, 20);
    expect(feed.status, FeedStatus.ready);
    repo.communityRows = {1: rows(0, 3, 3)};
    gate.complete();
    await f;
    expect(feed.items.length, 3);
    expect(feed.hasMore, isFalse);
  });

  test('refresh lỗi khi loadMore đang chạy: cờ loadingMore được reset, loadMore chạy lại được', () async {
    await feed.loadFirst();
    final gate = repo.listGate = Completer<void>();
    final more = feed.loadMore();
    expect(feed.loadingMore, isTrue);
    repo.listGate = null;
    repo.failOnce['listCommunity'] = const NetworkFailure();
    await feed.refresh();
    expect(feed.items.length, 20);
    gate.complete();
    await more;
    expect(feed.loadingMore, isFalse);
    expect(feed.items.length, 20);
    await feed.loadMore();
    expect(feed.items.length, 25);
  });
}
