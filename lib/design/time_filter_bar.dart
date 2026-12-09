import 'package:material_ui/material_ui.dart';

import '../domain/log.dart';
import '../domain/range.dart';
import 'tokens.dart';
import 'widgets.dart';

/// The shared chip row: 7 days to All time, plus a custom date range.
class TimeFilterBar extends StatelessWidget {
  const TimeFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
    required this.today,
    this.custom,
  });
  final TimeFilter filter;
  final DayRange? custom;
  final String today;
  final void Function(TimeFilter filter, DayRange? custom) onChanged;

  Future<void> _pickCustom(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: parseDay(today),
      initialDateRange: custom == null
          ? null
          : DateTimeRange(
              start: parseDay(custom!.from),
              end: parseDay(custom!.to),
            ),
    );
    if (picked != null) {
      onChanged(
        TimeFilter.custom,
        DayRange(dayKey(picked.start), dayKey(picked.end)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final f in TimeFilter.values) ...[
          QuickChip(
            f == TimeFilter.custom && custom != null && filter == f
                ? '${custom!.from} → ${custom!.to}'
                : f.label,
            selected: filter == f,
            onTap: () => f == TimeFilter.custom
                ? _pickCustom(context)
                : onChanged(f, null),
          ),
          const SizedBox(width: Space.s),
        ],
      ],
    ),
  );
}
