import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:petrol_log/models/fill_record.dart';
import 'package:petrol_log/models/fuel_type.dart';
import 'package:petrol_log/models/maintenance_record.dart';
import 'package:petrol_log/models/vehicle.dart';
import 'package:petrol_log/providers/records_provider.dart';
import 'package:petrol_log/screens/log_entry_screen.dart';
import 'package:petrol_log/screens/maintenance_screen.dart';
import 'package:petrol_log/services/storage_service.dart';
import 'package:petrol_log/utils/service_interval.dart';

class MockStorageService extends Mock implements StorageService {}

class FakeFillRecord extends Fake implements FillRecord {}

class FakeFuelType extends Fake implements FuelType {}

class FakeVehicle extends Fake implements Vehicle {}

class FakeMaintenanceRecord extends Fake implements MaintenanceRecord {}

void main() {
  late MockStorageService storage;

  const regular = FuelType(
    id: 'regular',
    name: 'Regular',
    pricePerLiter: 100,
    currency: '\$',
    active: true,
  );

  final vehicle = Vehicle(
    id: 'v1',
    name: 'My Car',
    currentOdometer: 1200,
    createdAt: DateTime(2024, 1, 1),
  );

  setUpAll(() {
    registerFallbackValue(FakeFillRecord());
    registerFallbackValue(<FillRecord>[]);
    registerFallbackValue(FakeFuelType());
    registerFallbackValue(<FuelType>[]);
    registerFallbackValue(FakeVehicle());
    registerFallbackValue(<Vehicle>[]);
    registerFallbackValue(FakeMaintenanceRecord());
    registerFallbackValue(<MaintenanceRecord>[]);
  });

  setUp(() {
    storage = MockStorageService();
    when(() => storage.init()).thenAnswer((_) async {});
    when(() => storage.getThemeMode()).thenReturn('light');
    when(() => storage.getRecords()).thenReturn(<FillRecord>[]);
    when(() => storage.getFuelTypes()).thenReturn(const [regular]);
    when(() => storage.getSelectedFuelTypeId()).thenReturn('regular');
    when(() => storage.getCurrency()).thenReturn('\$');
    when(() => storage.getVehicles()).thenReturn([vehicle]);
    when(() => storage.getSelectedVehicleId()).thenReturn('v1');
    when(() => storage.getMaintenanceRecords())
        .thenReturn(<MaintenanceRecord>[]);
    when(() => storage.saveFuelTypes(any())).thenAnswer((_) async {});
    when(() => storage.setSelectedFuelTypeId(any())).thenAnswer((_) async {});
    when(() => storage.saveRecords(any())).thenAnswer((_) async {});
    when(() => storage.saveVehicles(any())).thenAnswer((_) async {});
    when(() => storage.setSelectedVehicle(any())).thenAnswer((_) async {});
    when(() => storage.saveMaintenanceRecords(any())).thenAnswer((_) async {});
    when(() => storage.addRecord(any())).thenAnswer((_) async {});
    when(() => storage.updateRecord(any())).thenAnswer((_) async {});
    when(() => storage.deleteRecord(any())).thenAnswer((_) async {});
    when(() => storage.addMaintenanceRecord(any())).thenAnswer((_) async {});
    when(() => storage.updateMaintenanceRecord(any())).thenAnswer((_) async {});
    when(() => storage.deleteMaintenanceRecord(any())).thenAnswer((_) async {});
  });

  // Launch the screen via a pushed route so save (which pops) returns to a
  // parent. The provider sits above MaterialApp so pushed routes can read it.
  // A tall viewport keeps every field in the lazy ListView built.
  Future<void> openScreen(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(1200, 3400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = RecordsProvider(storage);
    await provider.init();
    await tester.pumpWidget(
      ChangeNotifierProvider<RecordsProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => screen),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> enterByKey(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
  }

  testWidgets('fuel mode saves a fill record with its per-fill price',
      (tester) async {
    await openScreen(tester, const LogEntryScreen(initialMode: LogMode.fuel));

    await enterByKey(tester, 'log-price', '0.11');
    await enterByKey(tester, 'log-odometer', '1500');
    await enterByKey(tester, 'log-cost', '30');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final captured = verify(() => storage.addRecord(captureAny())).captured;
    expect(captured, hasLength(1));
    expect((captured.single as FillRecord).pricePerLiter, 0.11);
    expect(tester.takeException(), isNull);
  });

  testWidgets('service mode saves a maintenance record', (tester) async {
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));

    await enterByKey(tester, 'log-service-type', 'Oil Change');
    await enterByKey(tester, 'log-odometer', '1500');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    verify(() => storage.addMaintenanceRecord(any())).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('service mode offers starter presets', (tester) async {
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));

    expect(find.widgetWithText(ChoiceChip, 'Oil Change'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Brake Service'), findsOneWidget);
  });

  testWidgets('a picked preset stays in the list and shows as selected',
      (tester) async {
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));

    final chip = find.widgetWithText(ChoiceChip, 'Oil Change');
    await tester.tap(chip);
    await tester.pumpAndSettle();

    expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
  });

  testWidgets('a failed save on a phone screen brings the error into view',
      (tester) async {
    await openScreen(
      tester,
      const LogEntryScreen(initialMode: LogMode.service),
      size: const Size(400, 700),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a service type').hitTestable(), findsOneWidget);
    verifyNever(() => storage.addMaintenanceRecord(any()));
  });

  String odometerText(WidgetTester tester) => tester
      .widget<EditableText>(find.descendant(
        of: find.byKey(const Key('log-odometer')),
        matching: find.byType(EditableText),
      ))
      .controller
      .text;

  testWidgets('service mode fills in the last odometer reading',
      (tester) async {
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));

    expect(odometerText(tester), '1200');
  });

  testWidgets('fuel mode leaves the odometer for a new reading',
      (tester) async {
    await openScreen(tester, const LogEntryScreen(initialMode: LogMode.fuel));

    expect(odometerText(tester), '');
  });

  testWidgets('Add Service uses the vehicle shown on the services screen',
      (tester) async {
    when(() => storage.getVehicles()).thenReturn([
      vehicle,
      Vehicle(
        id: 'v2',
        name: 'Second Car',
        currentOdometer: 9000,
        createdAt: DateTime(2024, 1, 1),
      ),
    ]);
    await openScreen(
        tester, const MaintenanceScreen(initialVehicleId: 'v2'));

    await tester.tap(find.text('Add Service'));
    await tester.pumpAndSettle();
    // The form shows that car too.
    expect(find.text('Second Car').hitTestable(), findsOneWidget);
    await enterByKey(tester, 'log-service-type', 'Oil Change');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final saved = verify(() => storage.addMaintenanceRecord(captureAny()))
        .captured
        .single as MaintenanceRecord;
    expect(saved.vehicleId, 'v2');
    expect(saved.odometerKm, 9000);
  });

  testWidgets('edit mode locks the type and pre-fills the record',
      (tester) async {
    final record = FillRecord(
      id: 'f1',
      date: DateTime(2024, 1, 10),
      odometerKm: 1234,
      cost: 40,
      fuelTypeId: 'regular',
      vehicleId: 'v1',
    );
    await openScreen(tester, LogEntryScreen(editFillRecord: record));

    // Type toggle is hidden (locked) in edit mode; delete is available.
    expect(find.byType(SegmentedButton<LogMode>), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    // Odometer pre-filled from the record.
    expect(find.text('1234'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();
    verify(() => storage.updateRecord(any())).called(1);
  });

  Future<MaintenanceRecord> saveAndCapture(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    return verify(() => storage.addMaintenanceRecord(captureAny()))
        .captured
        .single as MaintenanceRecord;
  }

  Future<void> pick(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(ChoiceChip, label));
    await tester.pumpAndSettle();
  }

  MaintenanceRecord past({required DateTime dueDate}) => MaintenanceRecord(
        id: 'm1',
        vehicleId: 'v1',
        serviceType: 'Oil Change',
        serviceDate: DateTime(2024, 1, 10),
        odometerKm: 1000,
        nextDueOdometerKm: 8500,
        nextDueDate: dueDate,
        createdAt: DateTime(2024, 1, 10),
      );

  testWidgets('repeat choices become a due reading and a due date',
      (tester) async {
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));
    await pick(tester, 'Oil Change');
    await pick(tester, '5,000 km');
    await pick(tester, '6 months');

    expect(find.textContaining('Next due at 6200 km'), findsOneWidget);
    final saved = await saveAndCapture(tester);

    expect(saved.nextDueOdometerKm, 6200);
    expect(saved.nextDueDate, addMonths(saved.serviceDate, 6));
  });

  testWidgets('another distance can be typed', (tester) async {
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));
    await pick(tester, 'Oil Change');
    await pick(tester, 'Other distance');
    await enterByKey(tester, 'log-repeat-km', '7500');

    expect((await saveAndCapture(tester)).nextDueOdometerKm, 8700);
  });

  testWidgets('a service type starts with the interval used last time',
      (tester) async {
    when(() => storage.getMaintenanceRecords())
        .thenReturn([past(dueDate: DateTime(2025, 1, 10))]);
    await openScreen(
        tester, const LogEntryScreen(initialMode: LogMode.service));
    await pick(tester, 'Oil Change');

    final saved = await saveAndCapture(tester);

    expect(saved.nextDueOdometerKm, 1200 + 7500);
    expect(saved.nextDueDate, addMonths(saved.serviceDate, 12));
  });

  testWidgets('editing without changes keeps the due values', (tester) async {
    final record = past(dueDate: DateTime(2024, 4, 2));
    await openScreen(
        tester, LogEntryScreen(editMaintenanceRecord: record));

    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();

    final saved = verify(() => storage.updateMaintenanceRecord(captureAny()))
        .captured
        .single as MaintenanceRecord;
    expect(saved.nextDueOdometerKm, 8500);
    expect(saved.nextDueDate, DateTime(2024, 4, 2));
  });
}
