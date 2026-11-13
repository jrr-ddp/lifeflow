import '../../data/models/service_record.dart';

/// Where a service stands today.
enum ServiceState { overdue, dueSoon, ok, oneTime }

/// A service is "due soon" within this many days.
const int kServiceDueSoonDays = 14;

/// Status of one service record on [today] (date only).
class ServiceStatus {
  final ServiceState state;

  /// Days until the next service; negative when overdue; null for one-time.
  final int? daysLeft;

  /// How far through the current interval we are, 0–1 (1 = due); null for
  /// one-time services.
  final double? progress;

  const ServiceStatus(this.state, this.daysLeft, this.progress);

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  factory ServiceStatus.of(ServiceRecord s, {DateTime? today}) {
    final now = _day(today ?? DateTime.now());
    final next = s.nextDueDate;
    if (next == null) return const ServiceStatus(ServiceState.oneTime, null, null);

    final days = _day(next).difference(now).inDays;
    final last = _day(s.lastServiceDate);
    final span = _day(next).difference(last).inDays;
    final progress = span <= 0
        ? 1.0
        : (now.difference(last).inDays / span).clamp(0.0, 1.0);

    final state = days < 0
        ? ServiceState.overdue
        : days <= kServiceDueSoonDays
        ? ServiceState.dueSoon
        : ServiceState.ok;
    return ServiceStatus(state, days, progress);
  }

  /// "Overdue by 3 days", "Due today", "In 5 days", "One-time".
  String get label {
    final d = daysLeft;
    if (d == null) return 'One-time';
    if (d < 0) return 'Overdue by ${-d} day${d == -1 ? '' : 's'}';
    if (d == 0) return 'Due today';
    if (d == 1) return 'Due tomorrow';
    return 'In $d days';
  }

  /// Most urgent first: overdue, due soon, ok, one-time — then by days left.
  static int compare(ServiceStatus a, ServiceStatus b) {
    final byState = a.state.index.compareTo(b.state.index);
    if (byState != 0) return byState;
    return (a.daysLeft ?? 1 << 30).compareTo(b.daysLeft ?? 1 << 30);
  }
}

/// The most urgent status among [services] (null when there are none).
ServiceStatus? worstStatus(Iterable<ServiceRecord> services, {DateTime? today}) {
  ServiceStatus? worst;
  for (final s in services) {
    final st = ServiceStatus.of(s, today: today);
    if (worst == null || ServiceStatus.compare(st, worst) < 0) worst = st;
  }
  return worst;
}
