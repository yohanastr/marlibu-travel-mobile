import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../services/notification_service.dart';

/// Menyimpan jumlah notifikasi yang belum dibaca untuk badge di ikon lonceng.
class NotificationProvider extends ChangeNotifier with WidgetsBindingObserver {
  NotificationProvider() {
    WidgetsBinding.instance.addObserver(this);
  }

  static const Duration _interval = Duration(seconds: 10);

  final NotificationService _service = NotificationService();

  Timer? _timer;
  bool _pollingEnabled = false;
  bool _isFetching = false;
  bool _disposed = false;

  int _unreadCount = 0;

  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;

  /// Panggil setelah pengguna login (dipanggil dari HomeScreen).
  void startPolling() {
    _pollingEnabled = true;
    _restartTimer();
    refresh();
  }

  void stopPolling() {
    _pollingEnabled = false;
    _timer?.cancel();
    _timer = null;
  }

  /// Panggil saat logout, supaya data pengguna lama tidak terbawa.
  void reset() {
    stopPolling();
    _unreadCount = 0;
    notifyListeners();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => refresh());
  }

  Future<void> refresh() async {
    if (_isFetching || _disposed) return;
    _isFetching = true;

    try {
      final result = await _service.getNotifications();
      if (_disposed || result['success'] != true) return;

      _unreadCount = result['unread_count'] as int;
      notifyListeners();
    } finally {
      _isFetching = false;
    }
  }

  /// Dipanggil layar Notifikasi saat satu notifikasi ditandai dibaca.
  void onMarkedRead() {
    if (_unreadCount > 0) {
      _unreadCount--;
      notifyListeners();
    }
  }

  /// Dipanggil layar Notifikasi saat "Tandai dibaca" ditekan.
  void onAllMarkedRead() {
    _unreadCount = 0;
    notifyListeners();
  }

  // Hemat baterai: berhenti saat aplikasi di latar belakang, lanjut saat dibuka lagi.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_pollingEnabled) return;

    if (state == AppLifecycleState.resumed) {
      _restartTimer();
      refresh();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }
}