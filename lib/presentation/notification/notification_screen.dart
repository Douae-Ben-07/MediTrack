import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../widgets/custom_button.dart' show SeniorModeController;
import '../screens/history/history_screen.dart';
import '../screens/medicaments/traitements_list_screen.dart';
import '../screens/medicaments/add_medicament_screen.dart' show MedicamentItem;

/// Types de notifications affichées dans la boîte de réception.
enum NotificationType { rappel, stockFaible, priseOubliee, priseEffectuee }

class NotificationItem {
  const NotificationItem({
    required this.type,
    required this.title,
    required this.message,
    required this.time,
    this.isNew = false,
  });

  final NotificationType type;
  final String title;
  final String message;
  final String time;
  final bool isNew;

  NotificationItem copyWith({bool? isNew}) {
    return NotificationItem(
      type: type,
      title: title,
      message: message,
      time: time,
      isNew: isNew ?? this.isNew,
    );
  }
}

class NotificationInboxStore extends ChangeNotifier {
  NotificationInboxStore._();

  static final NotificationInboxStore instance = NotificationInboxStore._();

  final List<NotificationItem> _items = [];

  List<NotificationItem> get items => List.unmodifiable(_items);

  void add({
    required NotificationType type,
    required String title,
    required String message,
    String? time,
    bool isNew = true,
  }) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');

    _items.insert(
      0,
      NotificationItem(
        type: type,
        title: title,
        message: message,
        time: time ?? '$hh:$mm',
        isNew: isNew,
      ),
    );
    notifyListeners();
  }

  void markReadAt(int index) {
    if (index < 0 || index >= _items.length) return;
    if (_items[index].isNew) {
      _items[index] = _items[index].copyWith(isNew: false);
      notifyListeners();
    }
  }

  void markAllRead() {
    var changed = false;
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].isNew) {
        _items[i] = _items[i].copyWith(isNew: false);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void clearAll() {
    _items.clear();
    notifyListeners();
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.notifications,
    this.treatments = const <TreatmentGroupViewData>[],
    this.onAddTreatment,
    this.onDeleteTreatmentRequested,
    this.onDeleteMedicationRequested,
    this.onUpdateMedicationRequested,
  });

  final List<NotificationItem>? notifications;

  /// The treatments and callbacks are passed from HomeScreen/Data layer.
  /// This screen does not read or write the database.
  final List<TreatmentGroupViewData> treatments;
  final VoidCallback? onAddTreatment;
  final Future<bool> Function(TreatmentGroupViewData treatment)?
  onDeleteTreatmentRequested;
  final Future<bool> Function(
    TreatmentGroupViewData treatment,
    MedicamentItem medication,
  )?
  onDeleteMedicationRequested;
  final TreatmentMedicationUpdateCallback? onUpdateMedicationRequested;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color _primary = Color(0xFF0B7A4B);
  static const Color _green = Color(0xFF16856B);
  static const Color _background = Color(0xFFE8F5EE);
  static const Color _chip = Color(0xFFDDE2E0);
  static const Color _soft = Color(0xFFD5EDDF);

  bool _onlyUnread = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SeniorModeController.isSenior,
      builder: (context, senior, _) {
        return ListenableBuilder(
          listenable: NotificationInboxStore.instance,
          builder: (context, _) {
            final all =
                widget.notifications ?? NotificationInboxStore.instance.items;
            final unread = all.where((n) => n.isNew).toList();
            final shown = _onlyUnread ? unread : all;

            return Scaffold(
              backgroundColor: _background,
              bottomNavigationBar: _bottomNav(),
              body: SafeArea(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    senior ? 24 : 16,
                    senior ? 20 : 12,
                    senior ? 24 : 16,
                    16,
                  ),
                  children: [
                    _appBar(senior),
                    SizedBox(height: senior ? 16 : 10),
                    _headerCard(unread.length, senior),
                    SizedBox(height: senior ? 20 : 16),
                    Row(
                      children: [
                        _tab(
                          'notifications_all'.tr(
                            namedArgs: {'count': '${all.length}'},
                          ),
                          !_onlyUnread,
                          senior,
                          () => setState(() => _onlyUnread = false),
                        ),
                        const SizedBox(width: 12),
                        _tab(
                          'notifications_unread'.tr(
                            namedArgs: {'count': '${unread.length}'},
                          ),
                          _onlyUnread,
                          senior,
                          () => setState(() => _onlyUnread = true),
                        ),
                      ],
                    ),
                    SizedBox(height: senior ? 22 : 16),
                    Text(
                      'notifications_today'.tr(),
                      style: TextStyle(
                        fontSize: senior ? 15 : 12,
                        fontWeight: FontWeight.w700,
                        color: _primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (shown.isEmpty) _emptyState(senior),
                    for (int i = 0; i < shown.length; i++)
                      _tile(shown[i], all.indexOf(shown[i]), senior),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _appBar(bool senior) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          child: Icon(
            Icons.chevron_left,
            color: _primary,
            size: senior ? 38 : 28,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            'notifications_title'.tr(),
            style: TextStyle(
              fontSize: senior ? 26 : 20,
              fontWeight: FontWeight.w600,
              color: _primary,
            ),
          ),
        ),
        if (widget.notifications == null &&
            NotificationInboxStore.instance.items.any((n) => n.isNew))
          IconButton(
            tooltip: 'Lu',
            onPressed: () => NotificationInboxStore.instance.markAllRead(),
            icon: Icon(Icons.done_all, color: _primary, size: senior ? 28 : 22),
          ),
      ],
    );
  }

  Widget _headerCard(int unread, bool senior) {
    return Row(
      children: [
        Container(
          width: senior ? 84 : 68,
          height: senior ? 84 : 68,
          decoration: const BoxDecoration(color: _soft, shape: BoxShape.circle),
          child: Icon(
            Icons.notifications_active_outlined,
            color: _primary,
            size: senior ? 42 : 34,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'notifications_my'.tr(),
                style: TextStyle(
                  fontSize: senior ? 24 : 19,
                  fontWeight: FontWeight.w800,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                unread == 0
                    ? 'notifications_none_new'.tr()
                    : 'notifications_new_count'.tr(
                        namedArgs: {'count': '$unread'},
                      ),
                style: TextStyle(
                  fontSize: senior ? 16 : 12,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(String label, bool selected, bool senior, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: senior ? 52 : 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _primary : _chip,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: senior ? 17 : 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState(bool senior) {
    return Padding(
      padding: const EdgeInsets.only(top: 45, bottom: 30),
      child: Column(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: senior ? 80 : 60,
            color: _green,
          ),
          const SizedBox(height: 14),
          Text(
            'notifications_empty'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: senior ? 20 : 15,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'notifications_empty_description'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: senior ? 16 : 12, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  Widget _leading(NotificationType type, bool senior) {
    final size = senior ? 32.0 : 26.0;

    switch (type) {
      case NotificationType.rappel:
        return Transform.rotate(
          angle: -0.6,
          child: Icon(
            Icons.medication_rounded,
            size: size,
            color: const Color(0xFF3B82F6),
          ),
        );
      case NotificationType.stockFaible:
        return Icon(
          Icons.inventory_2_outlined,
          size: size,
          color: const Color(0xFFE08A00),
        );
      case NotificationType.priseOubliee:
        return Icon(Icons.access_time, size: size, color: _primary);
      case NotificationType.priseEffectuee:
        return Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: _primary,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check, size: size - 8, color: Colors.white),
        );
    }
  }

  Widget _tile(NotificationItem notification, int realIndex, bool senior) {
    return GestureDetector(
      onTap: () {
        if (widget.notifications == null && notification.isNew) {
          NotificationInboxStore.instance.markReadAt(realIndex);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.all(senior ? 18 : 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: senior ? 38 : 32,
              child: Center(child: _leading(notification.type, senior)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: senior ? 17 : 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        notification.time,
                        style: TextStyle(
                          fontSize: senior ? 15 : 12,
                          fontWeight: notification.isNew
                              ? FontWeight.w800
                              : FontWeight.w400,
                          color: notification.isNew ? _primary : Colors.black45,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          notification.message,
                          style: TextStyle(
                            fontSize: senior ? 15 : 12,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                      if (notification.isNew)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _soft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'notifications_new'.tr(),
                            style: TextStyle(
                              fontSize: senior ? 12 : 9,
                              fontWeight: FontWeight.w700,
                              color: _primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNav() {
    final double bottomSpace = (MediaQuery.of(context).viewPadding.bottom - 10)
        .clamp(0.0, 100.0)
        .toDouble();

    return Container(
      margin: EdgeInsets.fromLTRB(8, 0, 8, bottomSpace),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _navItem(
            Icons.home_outlined,
            'notifications_nav_home'.tr(),
            onTap: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
          _navItem(
            Icons.medication_outlined,
            'notifications_nav_medicines'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TreatmentsListScreen(
                    treatments: widget.treatments,
                    onAddTreatment: widget.onAddTreatment,
                    onDeleteRequested: widget.onDeleteTreatmentRequested,
                    onDeleteMedicationRequested:
                        widget.onDeleteMedicationRequested,
                    onUpdateMedicationRequested:
                        widget.onUpdateMedicationRequested,
                  ),
                ),
              );
            },
          ),
          _navItem(
            Icons.calendar_month_outlined,
            'notifications_nav_history'.tr(),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoriqueScreen()),
              );
            },
          ),
          _navItem(
            Icons.person_outline,
            'notifications_nav_profile'.tr(),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('notifications_profile_soon'.tr())),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, {VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _green, size: 22),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.black),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (widget.notifications == null) {
      Future.microtask(() => NotificationInboxStore.instance.markAllRead());
    }
    super.dispose();
  }
}
