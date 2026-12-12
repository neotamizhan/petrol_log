import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petrol_log/models/fuel_type.dart';
import 'package:petrol_log/models/maintenance_record.dart';
import 'package:petrol_log/models/vehicle.dart';
import 'package:petrol_log/providers/records_provider.dart';
import 'package:petrol_log/screens/home_screen.dart';
import 'package:petrol_log/screens/maintenance_screen.dart';
import 'package:petrol_log/services/storage_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An oil change that is overdue, stored the way the app stores it.
final overdueOil = MaintenanceRecord(
  id: 'm1',
  vehicleId: 'v1',
  serviceType: 'Oil Change',
  category: 'oil_change',
  serviceDate: DateTime(2024, 1, 10),
  odometerKm: 100,
  nextDueOdometerKm: 1100,
  createdAt: DateTime(2024, 1, 10),
);

Future<RecordsProvider> pumpWith(WidgetTester tester, Widget home) async {
  SharedPreferences.setMockInitialValues({
    'vehicles': Vehicle.encodeVehicles([
      Vehicle(
        id: 'v1',
        name: 'My Car',
        currentOdometer: 1200,
        isDefault: true,
        createdAt: DateTime(2024, 1, 1),
      ),
    ]),
    'selected_vehicle_id': 'v1',
    'fuel_types': FuelType.encodeFuelTypes(const [
      FuelType(
        id: 'regular',
        name: 'Regular',
        pricePerLiter: 100,
        currency: '\$',
        active: true,
      ),
    ]),
    'maintenance_records': MaintenanceRecord.encodeRecords([overdueOil]),
  });
  tester.view.physicalSize = const Size(1200, 3400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final provider = RecordsProvider(StorageService());
  await provider.init();
  await tester.pumpWidget(
    ChangeNotifierProvider<RecordsProvider>.value(
      value: provider,
      child: MaterialApp(home: home),
    ),
  );
  await tester.pumpAndSettle();
  return provider;
}

void main() {
  for (final entry in {
    'the services screen': const MaintenanceScreen() as Widget,
    'the home screen': const HomeScreen() as Widget,
  }.entries) {
    testWidgets('Mark done on ${entry.key} logs the service and clears it',
        (tester) async {
      final provider = await pumpWith(tester, entry.value);

      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final added =
          provider.maintenanceRecords.singleWhere((r) => r.id != 'm1');
      expect(added.serviceType, 'Oil Change');
      expect(added.category, 'oil_change');
      expect(added.vehicleId, 'v1');
      // Same 1000 km interval as last time, from today's reading.
      expect(added.nextDueOdometerKm, 2200);
      expect(
          provider.getMaintenanceOverview(vehicleId: 'v1')['overdueCount'], 0);
      expect(find.text('Mark done'), findsNothing);
    });
  }
}
