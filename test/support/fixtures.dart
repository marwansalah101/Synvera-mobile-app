import 'package:synvera_mobile/core/format.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/core/session/viewer.dart';

import 'fake_backend.dart';

// Responses shaped like the live Synvera API, with long names in both
// languages so that the layout is tested at its worst.

final today = cairoToday();
final tomorrow = isoDay(cairoNow().add(const Duration(days: 1)));
final lastWeek = isoDay(cairoNow().subtract(const Duration(days: 7)));
final stamp = DateTime.now().toUtc().subtract(const Duration(minutes: 42)).toIso8601String();

Viewer viewerFor(Role role, {Set<String>? features}) => Viewer(
      id: switch (role) { Role.manager => 'u1', Role.doctor => 'u2', Role.receptionist => 'u3' },
      clinicId: 'c1',
      role: role,
      permissions: rolePermissions[role]!,
      name: switch (role) {
        Role.manager => 'Mona Adel Abdelrahman',
        Role.doctor => 'Dr. Abdelrahman El-Sherbiny',
        Role.receptionist => 'Yasmine Farouk Hassan',
      },
      nameAr: switch (role) {
        Role.manager => 'منى عادل عبد الرحمن',
        Role.doctor => 'د. عبد الرحمن الشربيني',
        Role.receptionist => 'ياسمين فاروق حسن',
      },
      email: 'staff@example.com',
      clinicName: 'Nile Family Dental and Orthodontics Centre',
      clinicNameAr: 'مركز النيل لطب الأسنان وتقويم الأسنان للعائلة',
      clinicPhone: '0223456789',
      clinicAddress: '14 Mohamed Mazhar Street, Zamalek, Cairo',
      features: features,
      planName: 'Clinic Pro',
    );

const _patientRef = {
  'id': 'p1',
  'name': 'Abdelrahman Mohamed El-Sayed El-Sherbiny',
  'name_ar': 'عبد الرحمن محمد السيد الشربيني',
  'phone': '01012345678',
  'code': 'P-00231',
  'allergies': ['Penicillin', 'Latex gloves'],
};

const _otherPatientRef = {
  'id': 'p2',
  'name': 'Salma Hassan',
  'name_ar': 'سلمى حسن',
  'phone': '01198765432',
  'code': 'P-00232',
  'allergies': <String>[],
};

const _doctorRef = {'id': 'u2', 'name': 'Dr. Abdelrahman El-Sherbiny', 'name_ar': 'د. عبد الرحمن الشربيني'};

Map<String, dynamic> appointment(
  String id, {
  String status = 'scheduled',
  String? date,
  String time = '09:30:00',
  Map<String, dynamic> patient = _patientRef,
  String source = 'reception',
}) =>
    {
      'id': id,
      'date': date ?? today,
      'time': time,
      'duration': 20,
      'reason': 'Follow-up after root canal treatment on the lower left molar',
      'status': status,
      'type': 'follow_up',
      'source': source,
      'patient_id': patient['id'],
      'doctor_id': 'u2',
      'patients': patient,
      'profiles': _doctorRef,
    };

final appointments = [
  appointment('a1'),
  appointment('a2', time: '10:00:00', patient: _otherPatientRef, status: 'checked-in'),
  appointment('a3', time: '11:15:00', status: 'pending', source: 'online'),
  appointment('a4', time: '12:00:00', status: 'done', patient: _otherPatientRef),
  appointment('a5', time: '13:00:00', status: 'cancelled'),
];

final queue = [
  {
    'id': 'q1',
    'queue_number': 1,
    'status': 'with_doctor',
    'wait_since': '09:05',
    'session_start': '09:25',
    'reason': 'Severe pain in the upper right wisdom tooth since yesterday evening',
    'is_urgent': true,
    'appointment_id': 'a1',
    'appointments': {'time': '09:30:00'},
    'patient_id': 'p1',
    'doctor_id': 'u2',
    'patients': _patientRef,
    'profiles': _doctorRef,
  },
  {
    'id': 'q2',
    'queue_number': 12,
    'status': 'waiting',
    'wait_since': '09:40',
    'is_urgent': false,
    'patient_id': 'p2',
    'doctor_id': 'u2',
    'patients': _otherPatientRef,
    'profiles': _doctorRef,
  },
];

final members = [
  {
    'id': 'u1',
    'name': 'Mona Adel Abdelrahman',
    'nameAr': 'منى عادل عبد الرحمن',
    'primaryRole': 'manager',
    'secondaryRoles': <String>[],
    'permissionKeys': null,
    'phone': '01000000001',
    'email': 'owner@example.com',
    'active': true,
  },
  {
    'id': 'u2',
    'name': 'Dr. Abdelrahman El-Sherbiny',
    'nameAr': 'د. عبد الرحمن الشربيني',
    'primaryRole': 'doctor',
    'secondaryRoles': ['manager'],
    'permissionKeys': ['view_patients', 'write_notes', 'send_prescriptions', 'view_analytics'],
    'specialty': 'Orthodontics and paediatric dentistry',
    'phone': '01000000002',
    'email': 'doctor@example.com',
    'active': true,
  },
  {
    'id': 'u4',
    'name': 'Dr. Karim Nabil',
    'nameAr': 'د. كريم نبيل',
    'primaryRole': 'doctor',
    'secondaryRoles': <String>[],
    'permissionKeys': null,
    'specialty': 'Endodontics',
    'active': true,
  },
  {
    'id': 'u3',
    'name': 'Yasmine Farouk Hassan',
    'nameAr': 'ياسمين فاروق حسن',
    'primaryRole': 'receptionist',
    'secondaryRoles': <String>[],
    'permissionKeys': null,
    'phone': '01000000003',
    'active': true,
  },
];

final patient = {
  'id': 'p1',
  'code': 'P-00231',
  'name': 'Abdelrahman Mohamed El-Sayed El-Sherbiny',
  'name_ar': 'عبد الرحمن محمد السيد الشربيني',
  'age': 47,
  'gender': 'male',
  'phone': '01012345678',
  'blood_type': 'O+',
  'allergies': ['Penicillin', 'Latex gloves', 'Ibuprofen'],
  'chronic': ['Type 2 diabetes', 'High blood pressure'],
  'daily_medications': ['Metformin 500 mg twice a day'],
  'last_visit': lastWeek,
  'total_visits': 14,
  'is_new': false,
  'consent_signed': true,
  'outstanding_balance': 1250,
  'national_id': '28001010101234',
  'notes': 'Prefers morning appointments. Anxious about injections.',
};

final prescriptions = [
  {
    'id': 'rx1',
    'date': today,
    'diagnosis': 'Acute irreversible pulpitis of the lower left first molar',
    'followup': 'Come back in one week for the second root canal session.',
    'sent_via_whatsapp': true,
    'sent_at': stamp,
    'patient_id': 'p1',
    'doctor_id': 'u2',
    'patients': _patientRef,
    'profiles': _doctorRef,
    'medications': [
      {
        'name': 'Amoxicillin and clavulanic acid 1 g',
        'dose': '1 tablet',
        'frequency': 'Every 12 hours after meals',
        'duration': '7 days',
        'notes': 'Finish the whole course even if the pain stops.',
      },
      {'name': 'Paracetamol 500 mg', 'dose': '2 tablets', 'frequency': 'When needed', 'duration': '5 days', 'notes': ''},
    ],
  },
];

final invoices = [
  {
    'id': 'inv1',
    'invoice_no': 'INV-2026-000231',
    'date': today,
    'amount': 2450,
    'amount_paid': 1200,
    'refunded_amount': 0,
    'method': 'cash',
    'service_type': 'Consultation',
    'due_date': tomorrow,
    'visit_id': 'v1',
    'status': 'partial',
    'patient_id': 'p1',
    'patient': _patientRef,
  },
  {
    'id': 'inv2',
    'invoice_no': 'INV-2026-000232',
    'date': today,
    'amount': 850,
    'amount_paid': 850,
    'refunded_amount': 0,
    'method': 'card',
    'service_type': 'Follow-up',
    'status': 'paid',
    'refund_request_status': 'pending',
    'refund_request_amount': 300,
    'refund_request_reason': 'The patient was charged twice for the X-ray.',
    'patient_id': 'p2',
    'patient': _otherPatientRef,
  },
  {
    'id': 'inv3',
    'invoice_no': 'INV-2026-000233',
    'date': lastWeek,
    'amount': 12500.5,
    'amount_paid': 12500.5,
    'refunded_amount': 500,
    'method': 'insurance',
    'service_type': null,
    'status': 'partially_refunded',
    'patient_id': 'p1',
    'patient': _patientRef,
  },
];

final invoiceDetail = {
  'id': 'inv1',
  'invoiceNo': 'INV-2026-000231',
  'date': today,
  'status': 'partial',
  'patient': _patientRef,
  'summary': {'invoiceTotal': 2450, 'amountPaid': 1200, 'refundedAmount': 0, 'outstanding': 1250},
  'details': {
    'service': 'Consultation',
    'paymentMethod': 'cash',
    'receiptNo': 'R-000981',
    'dueDate': tomorrow,
    'doctor': _doctorRef,
    'visitId': 'v1',
  },
  'activity': [
    {'direction': 'in', 'amount': 1200, 'method': 'cash', 'createdAt': stamp},
    {'direction': 'out', 'amount': 100, 'method': 'cash', 'reason': 'Discount agreed after the visit', 'createdAt': stamp},
  ],
};

final procedures = [
  {'id': 'pr1', 'code': 'RCT-1', 'name': 'Root canal treatment, molar, first session', 'price': 1800, 'is_active': true},
  {'id': 'pr2', 'code': 'XR', 'name': 'Periapical X-ray', 'price': 150, 'is_active': true},
  {'id': 'pr3', 'code': 'SCL', 'name': 'Scaling and polishing', 'price': 600, 'is_active': false},
];

final stockItems = [
  {
    'id': 'i1',
    'name_en': 'Lidocaine 2% with adrenaline cartridges',
    'name_ar': 'خراطيش ليدوكايين ٢٪ مع الأدرينالين',
    'category': 'medication',
    'quantity': 4,
    'unit': 'box',
    'min_stock': 10,
    'expiry': tomorrow,
    'batch_no': 'LD-22931',
    'unit_cost': 450,
    'unit_price': 600,
  },
  {
    'id': 'i2',
    'name_en': 'Nitrile examination gloves, medium',
    'name_ar': 'قفازات فحص نيتريل مقاس متوسط',
    'category': 'supplies',
    'quantity': 120,
    'unit': 'box',
    'min_stock': 20,
    'unit_cost': 95,
    'unit_price': 0,
  },
  {
    'id': 'i3',
    'name_en': 'Composite resin A2',
    'name_ar': 'حشو كومبوزيت A2',
    'category': 'supplies',
    'quantity': 0,
    'unit': 'syringe',
    'min_stock': 5,
    'unit_cost': 380,
    'unit_price': 0,
  },
];

final stockLogs = [
  {
    'id': 'l1',
    'itemId': 'i1',
    'itemName': 'Lidocaine 2% with adrenaline cartridges',
    'itemNameAr': 'خراطيش ليدوكايين ٢٪ مع الأدرينالين',
    'type': 'restock',
    'quantity': 10,
    'unit': 'box',
    'totalCost': 4500,
    'createdAt': stamp,
  },
  {
    'id': 'l2',
    'itemId': 'i1',
    'itemName': 'Lidocaine 2% with adrenaline cartridges',
    'itemNameAr': 'خراطيش ليدوكايين ٢٪ مع الأدرينالين',
    'type': 'consume',
    'quantity': 2,
    'unit': 'box',
    'totalCost': 0,
    'doctorId': 'u2',
    'createdAt': stamp,
  },
];

final doctorStock = [
  {
    'id': 'ds1',
    'item_id': 'i1',
    'doctor_id': 'u2',
    'quantity': 3,
    'unit': 'box',
    'item_name_en': 'Lidocaine 2% with adrenaline cartridges',
    'item_name_ar': 'خراطيش ليدوكايين ٢٪ مع الأدرينالين',
    'doctor_name': 'Dr. Abdelrahman El-Sherbiny',
    'doctor_name_ar': 'د. عبد الرحمن الشربيني',
  },
];

final plan = {
  'id': 'tp1',
  'name': 'Full orthodontic treatment with fixed braces, upper and lower',
  'cadence': 'monthly',
  'status': 'active',
  'sessions_done': 3,
  'sessions_total': 12,
  'next_session_date': tomorrow,
  'instructions': 'Avoid hard food. Brush after every meal.',
  'session_statuses': ['done', 'done', 'done', 'booked', 'upcoming'],
  'visits': {'patients': _patientRef, 'profiles': _doctorRef},
};

final followUps = [
  {
    'id': 'f1',
    'reason': 'Check healing after the extraction of the lower wisdom tooth',
    'note': 'Call before noon, the patient works evenings.',
    'due_date': today,
    'requires_appointment': true,
    'assignee': {'name': 'Yasmine Farouk Hassan'},
    'patient_id': 'p1',
    'patient': _patientRef,
    'originating_doctor': _doctorRef,
  },
  {
    'id': 'f2',
    'reason': 'Review X-ray results',
    'due_date': lastWeek,
    'outcome_status': 'completed',
    'requires_appointment': false,
    'patient_id': 'p2',
    'patient': _otherPatientRef,
    'originating_doctor': _doctorRef,
  },
];

List<Map<String, dynamic>> _trend(String key, num Function(int) value) => [
      for (var i = 0; i < 7; i++)
        {'date': isoDay(cairoNow().subtract(Duration(days: 6 - i))), key: value(i)},
    ];

final analytics = {
  'kpis': {
    'totalRevenue': 184350,
    'totalAppointments': 412,
    'totalPatients': 296,
    'noShowRate': 6.4,
    'returningPct': 71,
    'avgRevenuePerDay': 26335.7,
  },
  'revenueTrend': {'points': _trend('revenue', (i) => [12000, 31000, 0, 18500, 42750, 9000, 27500][i])},
  'appointmentsTrend': {
    'points': _trend('count', (i) => [14, 22, 0, 17, 31, 8, 19][i]),
    'byWeekday': [
      for (final (i, day) in ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].indexed)
        {'day': day, 'count': [30, 42, 38, 51, 47, 0, 61][i]},
    ],
    'doneCount': 360,
    'noShowCount': 26,
    'cancelledCount': 26,
  },
  'doctorComparison': [
    {'name': 'Dr. Abdelrahman El-Sherbiny', 'nameAr': 'د. عبد الرحمن الشربيني', 'patients': 180, 'revenue': 120000},
    {'name': 'Dr. Karim Nabil', 'nameAr': 'د. كريم نبيل', 'patients': 116, 'revenue': 64350},
  ],
  'diagnosisMix': [
    {'name': 'Dental caries of the enamel and dentine', 'count': 88},
    {'name': 'Gingivitis', 'count': 41},
  ],
  'patientMix': {'returning': 210, 'newPatients': 86},
  'financialSummary': {
    'revenue': 184350,
    'totalExpenses': 61200,
    'netProfit': 123150,
    'expensesByCategory': {'supplies': 40000, 'rent': 18000, 'other': 3200},
  },
  'topProcedures': [
    {'name': 'Root canal treatment, molar, first session', 'count': 44, 'revenue': 79200},
    {'name': 'Periapical X-ray', 'count': 120, 'revenue': 18000},
  ],
  'meta': {'canCompareDoctors': true, 'canViewRevenue': true},
};

/// The dashboard as the API shapes it for each role: reception counts the
/// day's visits, the owner sees money, a doctor sees their own day.
Map<String, dynamic> dashboardFor(Role role) => switch (role) {
      Role.receptionist => {
          'kpis': {
            'reservationsToday': 23,
            'checkedInToday': 14,
            'waitingNow': 4,
            'withDoctorNow': 1,
            'doneToday': 9,
            'collectedToday': 18450,
          },
          'queue': queue,
        },
      Role.manager || Role.doctor => {
          'kpis': {
            'revenue': role == Role.manager ? 18450 : null,
            'revenueTrend': role == Role.manager ? {'deltaPct': -12} : null,
            'unpaidCount': role == Role.manager ? 3 : null,
            'unpaidAmount': role == Role.manager ? 4300 : null,
            'patientsToday': 19,
            'reservationsToday': 23,
            'waitingNow': 4,
          },
          'appointments': appointments,
          'queue': queue,
          'outstandingBalances': role == Role.manager
              ? {
                  'total': 4300,
                  'items': [
                    {
                      'id': 'p1',
                      'name': _patientRef['name'],
                      'name_ar': _patientRef['name_ar'],
                      'amount': 1250,
                      'detail': 'INV-2026-000231',
                    },
                  ],
                }
              : null,
          'meta': {'canViewRevenue': role == Role.manager, 'scopedToOwnDoctor': role == Role.doctor},
        },
    };

/// Every read the app makes, answered as the API answers [role].
Map<String, Reply Function(SentRequest)> clinicRoutes({Role role = Role.manager}) => {
      'GET /api/dashboard': (_) => ok({'dashboard': dashboardFor(role)}),
      'GET /api/notifications': (_) => ok({
            'unreadCount': 1,
            'notifications': [
              {
                'id': 'n1',
                'type': 'low_stock',
                'priority': 'high',
                'title': 'Lidocaine 2% with adrenaline cartridges is running low',
                'message': '4 boxes left, the warning level is 10.',
                'read': false,
                'item_id': 'i1',
                'created_at': stamp,
              },
              {
                'id': 'n2',
                'type': 'appointment',
                'title': 'New online booking',
                'read': true,
                'patient_id': 'p1',
                'created_at': stamp,
              },
            ],
          }),
      'GET /api/queue': (_) => ok(queue),
      'GET /api/appointments': (request) {
        final rows = request.query['status'] == 'pending' ? [appointments[2]] : appointments;
        return ok({'appointments': rows, 'total': rows.length});
      },
      'GET /api/availability': (_) => ok({
            'duration': 20,
            'slots': [
              for (final (i, time) in ['09:00', '09:20', '09:40', '10:00', '10:20', '10:40', '11:00'].indexed)
                {'time': time, 'state': i.isEven ? 'available' : 'booked'},
            ],
          }),
      'GET /api/Team/members': (_) => ok({'members': members}),
      'GET /api/Team/members/:id': (request) => ok({
            'member': members.firstWhere((member) => member['id'] == request.path.split('/').last),
          }),
      'GET /api/Team/members/:id/days-off': (_) => ok({
            'pendingRequests': [
              {'id': 'd1', 'startDate': tomorrow, 'endDate': tomorrow, 'reason': 'Family wedding in Alexandria', 'status': 'pending'},
            ],
            'blockedPeriods': [
              {'id': 'd2', 'startDate': lastWeek, 'endDate': today, 'reason': 'Conference', 'status': 'approved'},
            ],
          }),
      'GET /api/Team/invitations': (_) => ok({
            'invitations': [
              {
                'id': 'inv-1',
                'email': 'new.receptionist.with.a.long.address@example.com',
                'recipientName': 'Nour Ibrahim',
                'role': 'receptionist',
                'expiresAt': DateTime.now().add(const Duration(days: 5)).toUtc().toIso8601String(),
                'status': 'pending',
              },
            ],
          }),
      'GET /api/Team/settings-time-off': (_) => ok({
            'requests': [
              {'id': 'd1', 'startDate': tomorrow, 'endDate': tomorrow, 'reason': 'Family wedding', 'status': 'pending'},
              {'id': 'd3', 'startDate': lastWeek, 'endDate': lastWeek, 'status': 'approved'},
            ],
          }),
      'GET /api/patients': (_) => ok({
            'patients': [patient, {...patient, ..._otherPatientRef, 'allergies': <String>[], 'outstanding_balance': 0}],
            'total': 2,
            'counts': {'all': 2, 'new': 0, 'owing': 1},
          }),
      'GET /api/patients/:id': (_) => ok({
            'patient': patient,
            'visits': [
              {
                'id': 'v1',
                'doctor_id': 'u2',
                'date': lastWeek,
                'complaint': 'Pain when chewing on the left side',
                'diagnosis': 'Acute irreversible pulpitis of the lower left first molar',
              },
            ],
            'appointments': [appointment('a6', date: tomorrow)],
            'visitProcedures': [
              {'visit_id': 'v1', 'name_snapshot': 'Root canal treatment, molar, first session'},
            ],
            'treatmentPlans': [plan],
            'labAttachments': [
              {
                'id': 'att1',
                'label': 'Panoramic X-ray before treatment',
                'category': 'xray',
                'file_type': 'image/jpeg',
                'size_bytes': 2400000,
                'created_at': stamp,
              },
            ],
            'prescriptions': prescriptions,
            'invoices': invoices.where((invoice) => invoice['patient_id'] == 'p1').toList(),
          }),
      'GET /api/visits/:id/encounter': (_) => ok({
            'checkup': {
              'chief_complaint': 'Pain when chewing on the left side.',
              'blood_pressure': '130/85',
              'pulse': 78,
              'temperature': 37.1,
            },
            'record': {'diagnosis': 'Pulpitis', 'notes': 'Started the root canal.'},
            'procedures': [
              {'id': 'vp1', 'name_snapshot': 'Root canal treatment, molar, first session', 'unit_price_snapshot': 1800, 'quantity': 1},
            ],
            'components': [
              {'id': 'vc1', 'name': 'Lidocaine 2% with adrenaline cartridges', 'quantity': 2},
            ],
            'medicines': [
              {'id': 'vm1', 'name': 'Amoxicillin 1 g', 'dosage': '1 tablet', 'frequency': 'Every 12 hours', 'duration': '7 days', 'quantity': 1},
            ],
            'treatmentPlan': {'id': 'tp1', 'name': plan['name']},
            'treatmentPlanSessions': [{}, {}],
          }),
      'GET /api/procedures': (_) => ok(procedures),
      'GET /api/prescriptions': (_) => ok({'prescriptions': prescriptions, 'total': 1}),
      'GET /api/treatment-plans': (_) => ok({'treatmentPlans': [plan], 'total': 1}),
      'GET /api/treatment-plans/:id': (_) => ok({
            'plan': plan,
            'sessions': [
              for (var i = 1; i <= 5; i++)
                {
                  'id': 's$i',
                  'session_number': i,
                  'name': i == 1 ? 'Bonding the upper and lower brackets' : null,
                  'status': i <= 3 ? 'done' : (i == 4 ? 'booked' : 'upcoming'),
                  if (i == 4) 'appointments': {'date': tomorrow, 'time': '10:00:00'},
                },
            ],
            'billing': {'id': 'inv3', 'amount': 12500.5, 'due_amount': 0},
          }),
      'GET /api/follow-ups': (_) => ok(followUps),
      'GET /api/Billing/Billingsummary': (_) => ok({
            'summary': {
              'todayRevenue': 18450,
              'paymentsCount': 11,
              'outstandingToday': 4300,
              'unpaidCount': 3,
              'totalExpenses': 2150,
              'netRevenue': 16300,
              'collectedByMethod': {'cash': 12000, 'card': 4450, 'insurance': 2000},
            },
          }),
      'GET /api/Billing/invoices': (_) => ok({'invoices': invoices}),
      'GET /api/Billing/invoices/:id': (_) => ok({'invoice': invoiceDetail}),
      'GET /api/Billing/expenses': (_) => ok({
            'expenses': [
              {'id': 'e1', 'date': today, 'category': 'supplies', 'description': 'Restock: Lidocaine 2% with adrenaline cartridges', 'amount': 4500},
              {'id': 'e2', 'date': lastWeek, 'category': 'rent', 'description': 'Clinic rent', 'amount': 18000},
            ],
          }),
      'GET /api/Inventory/items': (_) => ok({'items': stockItems}),
      'GET /api/Inventory/inventory-logs': (_) => ok({'logs': stockLogs}),
      'GET /api/Inventory/doctor-stock': (_) => ok({'stock': doctorStock}),
      'GET /api/analytics': (_) => ok({'analytics': analytics}),
      'GET /api/clinic/branches': (_) => ok({
            'branches': [
              {
                'id': 'c1',
                'name': 'Nile Family Dental and Orthodontics Centre',
                'name_ar': 'مركز النيل لطب الأسنان وتقويم الأسنان للعائلة',
                'address': '14 Mohamed Mazhar Street, Zamalek, Cairo',
                'phone': '0223456789',
                'specialty': 'Dentistry',
              },
            ],
          }),
      'GET /api/Settings/inventory': (_) => ok({
            'inventory': {
              'lowStockThreshold': 10,
              'expiryWarningDays': 30,
              'lowStockNotifications': true,
              'expiryWarnings': true,
            },
          }),
      'GET /api/subscription': (_) => ok({
            'subscription': {
              'status': 'active',
              'currentPeriodEnd': DateTime.now().add(const Duration(days: 20)).toUtc().toIso8601String(),
              'billingInterval': 'monthly',
            },
            'plan': {'name': 'pro', 'display_name': 'Clinic Pro', 'display_name_ar': 'العيادة برو'},
            'entitlements': {'features': ['ai_agent', 'ai_assistant', 'audit_log']},
          }),
      'GET /api/WhatsApp/status': (_) => ok({'connected': true, 'state': 'open', 'handoffConfigured': true}),
      'GET /api/WhatsApp/summary': (_) => ok({'totalMessages': 1284, 'failedMessages': 3, 'humanReplyNeeded': 2}),
      'GET /api/WhatsApp/human-replies': (_) => ok({
            'conversations': [
              {
                'conversationId': 'w1',
                'patientId': 'p1',
                'patientName': _patientRef['name'],
                'patientNameAr': _patientRef['name_ar'],
                'phone': '01012345678',
                'reason': 'Asked whether the clinic accepts their insurance company',
                'lastMessageAt': stamp,
              },
            ],
          }),
      'GET /api/WhatsApp/messages': (_) => ok({
            'messages': [
              {
                'patientName': 'Salma Hassan',
                'phone': '01198765432',
                'type': 'reminder',
                'status': 'delivered',
                'preview': 'Reminder: your appointment is tomorrow at 10:00 AM with Dr. Abdelrahman.',
                'sentAt': stamp,
              },
              {
                'phone': '01011111111',
                'type': 'prescription',
                'status': 'failed',
                'errorReason': 'The number is not on WhatsApp.',
                'sentAt': stamp,
              },
            ],
          }),
      'GET /api/ai/history': (_) => ok([
            {'role': 'user', 'content': 'How many patients did we see this week?'},
            {'role': 'assistant', 'content': 'You saw 96 patients this week, 12 more than last week.'},
          ]),
      'GET /api/audit': (_) => ok({
            'entries': [
              {
                'action': 'UPDATE',
                'table_name': 'invoices',
                'summary': 'Refunded 500 EGP on INV-2026-000233',
                'actor': {'name': 'Mona Adel Abdelrahman', 'name_ar': 'منى عادل عبد الرحمن'},
                'actor_role': 'manager',
                'flagged': true,
                'flag_reason': 'Refund over 300 EGP',
                'created_at': stamp,
              },
            ],
          }),
    };

/// The main fixture patient's name as the screen shows it.
List<String> patientName(bool arabic) =>
    [arabic ? 'عبد الرحمن محمد السيد الشربيني' : 'Abdelrahman Mohamed El-Sayed El-Sherbiny'];
