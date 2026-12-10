import 'package:intl/intl.dart';

/// Cached DateFormat instances to avoid repeated locale/pattern allocations in build().
class AppDateFormats {
  AppDateFormats._();

  static final DateFormat shortDateTime = DateFormat('dd MMM, HH:mm');
  static final DateFormat fullDateTime = DateFormat('dd MMM yyyy, HH:mm');
  static final DateFormat timelineTime = DateFormat('dd MMM • HH.mm');
  static final DateFormat activityTime = DateFormat('dd MMM yyyy • HH.mm');
  static final DateFormat monthYear = DateFormat('MMMM yyyy');
}
