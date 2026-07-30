import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/features/menus/utils/scalable_activity_list.dart';
import 'package:ens_owner_app/shared/models/menu_activity.dart';

void main() {
  group('resolveOrdersTabQuery', () {
    test('Active has no forced date range and no single status', () {
      final q = resolveOrdersTabQuery(
        tab: OwnerOrdersTab.active,
        historyPreset: HistoryDatePreset.last7,
      );
      expect(q.dateFrom, isNull);
      expect(q.dateTo, isNull);
      expect(q.status, isNull);
    });

    test('Completed maps to delivered without today-only dates', () {
      final q = resolveOrdersTabQuery(
        tab: OwnerOrdersTab.completed,
        historyPreset: HistoryDatePreset.today,
      );
      expect(q.dateFrom, isNull);
      expect(q.dateTo, isNull);
      expect(q.status, 'delivered');
    });

    test('Cancelled maps to cancelled without today-only dates', () {
      final q = resolveOrdersTabQuery(
        tab: OwnerOrdersTab.cancelled,
        historyPreset: HistoryDatePreset.today,
      );
      expect(q.dateFrom, isNull);
      expect(q.dateTo, isNull);
      expect(q.status, 'cancelled');
    });

    test('History last7 uses local calendar window', () {
      final q = resolveOrdersTabQuery(
        tab: OwnerOrdersTab.history,
        historyPreset: HistoryDatePreset.last7,
      );
      final today = startOfLocalDay();
      final from = today.subtract(const Duration(days: 6));
      expect(q.dateFrom, formatYmd(from));
      expect(q.dateTo, formatYmd(today));
      expect(q.status, isNull);
    });
  });

  group('kActiveOrderStatusList', () {
    test('covers only active lifecycle statuses', () {
      expect(kActiveOrderStatusList.toSet(), equals(kActiveOrderStatuses));
      expect(kActiveOrderStatusList, isNot(contains('delivered')));
      expect(kActiveOrderStatusList, isNot(contains('cancelled')));
      expect(kActiveOrderStatusList, isNot(contains('completed')));
    });
  });

  group('matchesActiveOrdersTab', () {
    test('accepts pending confirmed prepared only', () {
      MenuActivityEntry entry(String status) => MenuActivityEntry(
        id: '1',
        actionType: 'TABLE_CALL_CREATED',
        title: 'Order',
        entityType: 'order',
        status: status,
        createdAt: DateTime.now().toUtc().toIso8601String(),
      );

      expect(matchesActiveOrdersTab(entry('pending')), isTrue);
      expect(matchesActiveOrdersTab(entry('confirmed')), isTrue);
      expect(matchesActiveOrdersTab(entry('prepared')), isTrue);
      expect(matchesActiveOrdersTab(entry('delivered')), isFalse);
      expect(matchesActiveOrdersTab(entry('cancelled')), isFalse);
    });
  });
}
