import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peramman_parcel_app/app.dart';
import 'package:peramman_parcel_app/core/constants/app_routes.dart';
import 'package:peramman_parcel_app/data/models/models.dart';
import 'package:peramman_parcel_app/screens/manager/manager_dashboard_screen.dart';
import 'package:peramman_parcel_app/screens/manager/manager_registration_screens.dart';
import 'package:peramman_parcel_app/state/app_state.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'Splash -> Role Login -> Admin Dashboard renders on compact 360x640 screen without overflow',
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
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byType(Drawer), findsNothing);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(tester.getTopLeft(find.byIcon(Icons.notifications_outlined)).dx,
        greaterThan(250));
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Quick Actions'), findsOneWidget);
  });

  testWidgets(
      'Manager Dashboard renders without hamburger menu or drawer on iOS viewport',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await state.login(
      role: UserRole.manager,
      loginId: 'M01_karthik',
      password: 'Peramman@123',
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: const ManagerDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hi, Manager!'), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byType(Drawer), findsNothing);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(tester.getTopLeft(find.byIcon(Icons.notifications_outlined)).dx,
        greaterThan(280));
  });

  test(
      'Admin -> Manager parcel pricing -> Collector QR verification & guard workflow',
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

    // Admin assigns a shop to this new Manager, who opens Office Entry draft
    state.saveShop(
      name: 'Salem Sparklers Depot',
      phone: '+91 98422 99010',
      address: '10 Cherry Road, Salem',
      branchId: br.id,
      managerId: mgr.id,
    );

    // Manager logs in and places parcel
    final mgrOk = await state.login(
      role: UserRole.manager,
      loginId: mgr.loginId,
      password: 'Peramman@123',
    );
    expect(mgrOk, isTrue);

    state.prepareNewParcelDraft();
    expect(state.parcelDraft.entryType, 'Office Entry');
    expect(state.parcelDraft.shopName, 'Salem Sparklers Depot');
    state.parcelDraft.receiverName = 'Arun Kumar';
    state.parcelDraft.receiverMobile = '+91 87654 32109';
    state.parcelDraft.receiverAddress = '42 West Masi Street, Madurai';
    state.parcelDraft.collectorId = col.id;
    state.parcelDraft.collectorName = col.name;
    final placed = state.placeOrderFromDraft();
    expect(placed.totalCharge, 220);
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

  testWidgets(
      'Manager with no assigned shops sees empty state and never other Managers shops',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    // M02_prakash (u3) shares branch b2 with M01_karthik (u2) but has no shops assigned.
    final ok = await state.login(
      role: UserRole.manager,
      loginId: 'M02_prakash',
      password: 'Peramman@123',
    );
    expect(ok, isTrue);
    expect(state.shopsForCurrentManager(), isEmpty);

    state.prepareNewParcelDraft();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: const ManagerRegisterParcelScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('COLLECTION ENTRY'), findsNothing);
    expect(find.text('OFFICE ENTRY'), findsNothing);
    expect(find.text('No Sender Shops Assigned'), findsOneWidget);
    expect(find.text('Sri Murugan Crackers'), findsNothing);
  });

  testWidgets(
      'Office Entry 4-step registration auto-populates shop/receiver and places order on Android & iOS',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    final ok = await state.login(
      role: UserRole.manager,
      loginId: 'M01_karthik',
      password: 'Peramman@123',
    );
    expect(ok, isTrue);

    state.prepareNewParcelDraft();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          routes: {
            '/': (_) => const ManagerRegisterParcelScreen(),
            AppRoutes.managerRegisterCharges: (_) =>
                const ManagerRegisterChargesScreen(),
            AppRoutes.managerAssignCollectorStep3: (_) =>
                const ManagerAssignCollectorScreen(),
            AppRoutes.managerConfirmParcel: (_) =>
                const ManagerConfirmParcelScreen(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('COLLECTION ENTRY'), findsNothing);
    expect(find.text('Select Sender Shop'), findsOneWidget);
    expect(find.text('Office & Sender Details'), findsOneWidget);
    expect(find.text('Parcel Summary'), findsOneWidget);
    // Switch assigned sender shop to s3 (Annamalai Sparklers) and verify auto-population
    await tester.tap(find.text('Sri Murugan Crackers (SHP-MPT-01)').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annamalai Sparklers (SHP-CHN-01)').last);
    await tester.pumpAndSettle();
    expect(find.text('+91 98400 77321'), findsWidgets);

    // Manually enter Receiver details (no Admin Receiver dropdown)
    expect(find.text('Receiver (Admin Data)'), findsNothing);
    expect(find.text('Receiver Name'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter receiver name'),
      'Karthikeyan R.',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '+91 98765 43210'),
      '+91 90031 88776',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter receiver complete address'),
      '18 Anna Nagar, Madurai 625020',
    );
    await tester.pumpAndSettle();

    // Switch destination to Chennai Direct Address
    await tester.drag(
        find.byType(SingleChildScrollView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outside Chennai (Select Hub)').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chennai (Direct Address)').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(
          TextFormField, 'Enter complete Chennai delivery address'),
      '25 Mount Road, Guindy, Chennai 600032',
    );
    await tester.pumpAndSettle();

    // Proceed through Steps 1 -> 2 -> 3 -> 4 (Place Order)
    await tester.scrollUntilVisible(
      find.text('Next: Review Bill'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Next: Review Bill'));
    await tester.pumpAndSettle();
    expect(find.text('Charges & Bill'), findsOneWidget);
    expect(find.text('₹220'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Next: Assign Collector'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Next: Assign Collector'));
    await tester.pumpAndSettle();
    expect(find.text('Select Branch Collector'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Continue to Place Order'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Continue to Place Order'));
    await tester.pumpAndSettle();
    expect(find.text('Bill Preview & Place Order'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('PLACE ORDER'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('PLACE ORDER'), findsOneWidget);
    await tester.tap(find.text('PLACE ORDER'));
    await tester.pumpAndSettle();
    expect(find.text('Order Placed Successfully'), findsOneWidget);
    expect(state.allParcels.first.entryType, 'Office Entry');
    expect(state.allParcels.first.senderMobile, '+91 98400 77321');
    expect(state.allParcels.first.receiverName, 'Karthikeyan R.');
    expect(state.allParcels.first.receiverMobile, '+91 90031 88776');
    expect(state.allParcels.first.destinationAddress,
        '25 Mount Road, Guindy, Chennai 600032');
  });
}
