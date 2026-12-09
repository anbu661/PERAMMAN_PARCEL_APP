import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peramman_parcel_app/app.dart';
import 'package:peramman_parcel_app/data/models/models.dart';
import 'package:peramman_parcel_app/state/app_state.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Splash -> Role Login -> Admin Dashboard renders on compact 360x640 screen without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const PerammanParcelApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PERAMMAN'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Login as Admin'), findsOneWidget);

    await tester.tap(find.text('Login as Admin'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Admin 👋'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Quick Actions'), findsOneWidget);
  });

  test('Admin -> Manager parcel pricing -> Collector QR verification & guard workflow',
      () async {
    final state = AppState();

    // Admin creates branch, manager, collector, and adjusts pricing
    final br = state.addBranch(name: 'Salem Hub Office', code: 'SVK_SLM');
    final mgr = state.saveManager(
      name: 'Senthil K.',
      phone: '+91 98422 99001',
      loginId: 'M05_senthil',
      password: 'Peramman@123',
      branchId: br.id,
    );
    final col = state.saveCollector(
      name: 'Bala M.',
      phone: '+91 98422 99002',
      loginId: 'COL-SLM-01',
      password: 'Peramman@123',
      branchId: br.id,
      parentManagerId: mgr.id,
    );

    // Manager logs in and places parcel
    final mgrOk = await state.login(
      role: UserRole.manager,
      loginId: mgr.loginId,
      password: 'Peramman@123',
    );
    expect(mgrOk, isTrue);

    state.prepareNewParcelDraft(entryType: 'Collection Entry');
    state.parcelDraft.collectorId = col.id;
    state.parcelDraft.collectorName = col.name;
    final placed = state.placeOrderFromDraft();
    expect(placed.totalCharge, 250);
    expect(placed.status, 'Order Placed');

    // Unassigned collector blocked from scanning this parcel's QR
    final otherColOk = await state.login(
      role: UserRole.collector,
      loginId: 'COL-M01-04',
      password: 'Peramman@123',
    );
    expect(otherColOk, isTrue);
    final unauthRes = await state.verifyQrPayload(placed.qrPayload);
    expect(unauthRes.verified, isFalse);

    // Invalid QR rejected
    final badRes = await state.verifyQrPayload('PPS|#INVALID_000|PRC-0000');
    expect(badRes.verified, isFalse);

    // Assigned collector logs in, verifies QR, dispatches, prevents duplicate, delivers
    final colOk = await state.login(
      role: UserRole.collector,
      loginId: col.loginId,
      password: 'Peramman@123',
    );
    expect(colOk, isTrue);

    final verified = await state.verifyQrPayload(placed.qrPayload);
    expect(verified.verified, isTrue);
    expect(verified.parcel?.trackingId, placed.trackingId);

    final err1 = await state.confirmParcelScanAsync(
      parcelId: placed.id,
      nextStatus: 'Dispatched',
      location: 'Salem Loading Point',
      qrPayload: placed.qrPayload,
    );
    expect(err1, isNull);

    // Duplicate Dispatched scan rejected
    final dupErr = await state.confirmParcelScanAsync(
      parcelId: placed.id,
      nextStatus: 'Dispatched',
      location: 'Salem Loading Point',
      qrPayload: placed.qrPayload,
    );
    expect(dupErr, isNotNull);

    // Complete delivery
    final delivErr = await state.confirmParcelScanAsync(
      parcelId: placed.id,
      nextStatus: 'Delivered / Completed',
      location: 'Madurai Point Hub',
      qrPayload: placed.qrPayload,
    );
    expect(delivErr, isNull);
    final updated = state.findParcelByCodeOrTracking(placed.trackingId);
    expect(updated?.status, 'Delivered');
    expect(updated?.history.length, 3);
  });
}
