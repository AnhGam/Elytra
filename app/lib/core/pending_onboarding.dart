import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:elytra/core/secure_store.dart';
import 'package:elytra/features/onboarding/body_info.dart';

/// Thể trạng đã khai báo nhưng chưa lưu lên server.
/// Giữ từ lúc bấm "Lưu kết quả & tạo tài khoản" tới khi ProfileGate lưu xong.
/// Sau [loadPendingBodyInfo], mọi thay đổi được ghi xuống máy nên tắt app vẫn còn.
final pendingBodyInfo = ValueNotifier<BodyInfo?>(null);

const pendingBodyInfoKey = 'pending_body_info_v1';
bool _persisting = false;

/// Gọi 1 lần lúc mở app: đọc bản nháp đã lưu (hỏng thì xoá) rồi tự ghi mỗi lần đổi.
Future<void> loadPendingBodyInfo() async {
  final raw = await secureRead(pendingBodyInfoKey);
  if (raw != null) {
    final info = BodyInfo.tryDecode(raw);
    if (info == null) {
      await secureDelete(pendingBodyInfoKey);
    } else {
      pendingBodyInfo.value = info;
    }
  }
  if (_persisting) return;
  _persisting = true;
  pendingBodyInfo.addListener(() {
    final v = pendingBodyInfo.value;
    v == null
        ? secureDelete(pendingBodyInfoKey)
        : secureWrite(pendingBodyInfoKey, jsonEncode(v.toJson()));
  });
}
