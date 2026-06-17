/**
 * UI copy for Medaar — Arabic-first. Both layers written natively to brand voice:
 * calm, plain, specific. No hype, no "simply/just", no emojis around data.
 */

export type Lang = 'ar' | 'en';

/** A bilingual string value — English and Arabic side by side. */
export type Bi = { en: string; ar: string };

export const strings = {
  // App / nav
  appName: { en: 'Medaar', ar: 'مدار' },
  tabDashboard: { en: 'Home', ar: 'الرئيسية' },
  tabAppointments: { en: 'Schedule', ar: 'المواعيد' },
  tabPatients: { en: 'Patients', ar: 'المرضى' },
  tabBilling: { en: 'Billing', ar: 'الحساب' },
  tabSettings: { en: 'Settings', ar: 'الإعدادات' },

  // Greetings
  goodMorning: { en: 'Good morning', ar: 'صباح الخير' },
  todayAtClinic: { en: 'Today at the clinic', ar: 'عيادتك النهاردة' },

  // Dashboard KPIs
  revenueToday: { en: 'Revenue today', ar: 'إيراد اليوم' },
  patientsToday: { en: 'Patients today', ar: 'مرضى اليوم' },
  waitingNow: { en: 'Waiting now', ar: 'في الانتظار' },
  unpaid: { en: 'Unpaid', ar: 'غير مدفوع' },
  monthlyPerformance: { en: 'Monthly revenue', ar: 'الإيراد الشهري' },
  totalPatientsSeen: { en: 'Patients this month', ar: 'مرضى هذا الشهر' },
  liveRevenue: { en: 'Live · updates through the day', ar: 'مباشر · يتحدّث طوال اليوم' },

  // Up next / queue
  upNext: { en: 'Up next', ar: 'التالي' },
  nowWithDoctor: { en: 'Now with the doctor', ar: 'مع الطبيب الآن' },
  liveQueue: { en: 'Live queue', ar: 'قائمة الانتظار' },
  todaysList: { en: "Today's list", ar: 'قائمة اليوم' },
  viewAll: { en: 'See all', ar: 'عرض الكل' },
  waiting: { en: 'Waiting', ar: 'في الانتظار' },
  inRoom: { en: 'In room', ar: 'في الكشف' },
  done: { en: 'Done', ar: 'تم' },
  upcoming: { en: 'Upcoming', ar: 'قادم' },

  // Periods / filters
  morning: { en: 'Morning', ar: 'صباحًا' },
  afternoon: { en: 'Afternoon', ar: 'ظهرًا' },
  evening: { en: 'Evening', ar: 'مساءً' },
  all: { en: 'All', ar: 'الكل' },

  // Patients
  searchPatients: { en: 'Search by name or phone', ar: 'ابحث بالاسم أو رقم الموبايل' },
  addPatient: { en: 'Add patient', ar: 'إضافة مريض' },
  newPatient: { en: 'New patient', ar: 'مريض جديد' },
  allPatients: { en: 'All patients', ar: 'كل المرضى' },
  noPatients: {
    en: 'No patients yet. Register your first one to start a file.',
    ar: 'لا يوجد مرضى بعد. سجّل أول مريض لفتح ملف.',
  },
  noResults: { en: 'No patient matches that.', ar: 'لا يوجد مريض مطابق.' },
  visitsLabel: { en: 'visits', ar: 'زيارة' },
  lastVisit: { en: 'Last visit', ar: 'آخر زيارة' },

  // Patient file
  allergy: { en: 'Allergy', ar: 'حساسية' },
  noKnownAllergies: { en: 'No known allergies', ar: 'لا توجد حساسية معروفة' },
  chronic: { en: 'Chronic', ar: 'مزمن' },
  patientFile: { en: 'Patient file', ar: 'ملف المريض' },
  history: { en: 'Visit history', ar: 'سجل الزيارات' },
  openHistory: { en: 'Open history', ar: 'فتح السجل' },
  sendPrescription: { en: 'Send prescription', ar: 'إرسال الروشتة' },
  prescriptionSent: {
    en: 'Prescription sent to {name} on WhatsApp.',
    ar: 'تم إرسال الروشتة لـ {name} على واتساب.',
  },
  fileNo: { en: 'File', ar: 'ملف' },

  // Appointments
  mySchedule: { en: 'My schedule', ar: 'مواعيدي' },
  book: { en: 'Book appointment', ar: 'حجز موعد' },
  reschedule: { en: 'Reschedule', ar: 'تغيير الموعد' },
  bookAppointment: { en: 'Book appointment', ar: 'حجز موعد' },
  reasonForVisit: { en: 'Reason for visit', ar: 'سبب الزيارة' },
  reasonPlaceholder: { en: 'e.g. follow-up, blood pressure', ar: 'مثال: متابعة، قياس ضغط' },
  patientPhone: { en: 'Patient phone number', ar: 'رقم موبايل المريض' },
  phonePlaceholder: { en: '010 0000 0000', ar: '٠١٠ ٠٠٠٠ ٠٠٠٠' },
  pickTime: { en: 'Pick a time', ar: 'اختر الوقت' },
  confirmBooking: { en: 'Confirm booking', ar: 'تأكيد الحجز' },
  bookingConfirmed: {
    en: 'Booked at {time}. Reminder will go out on WhatsApp.',
    ar: 'تم الحجز الساعة {time}. هيتبعت تذكير على واتساب.',
  },
  appointmentBooked: { en: 'Appointment booked', ar: 'تم حجز الموعد' },

  // Billing
  logVisitFee: { en: 'Log visit fee', ar: 'تسجيل رسوم الكشف' },
  cash: { en: 'Cash', ar: 'نقدًا' },
  card: { en: 'Card', ar: 'بطاقة' },
  markUnpaid: { en: 'Unpaid', ar: 'غير مدفوع' },
  paid: { en: 'Paid', ar: 'مدفوع' },
  collect: { en: 'Collect', ar: 'تحصيل' },
  sendReceipt: { en: 'Send e-receipt', ar: 'إرسال الإيصال' },
  receiptSent: { en: 'Receipt sent to {name}.', ar: 'تم إرسال الإيصال لـ {name}.' },
  todaysVisits: { en: "Today's visits", ar: 'زيارات اليوم' },
  daySummary: { en: 'End-of-day summary', ar: 'ملخص نهاية اليوم' },
  collected: { en: 'Collected', ar: 'المحصّل' },
  outstanding: { en: 'Outstanding', ar: 'المتبقّي' },
  markCollected: { en: 'Mark collected', ar: 'تم التحصيل' },
  collectedToast: { en: 'Marked paid — {amount} EGP.', ar: 'تم التحصيل — {amount} جنيه.' },
  feeAmount: { en: 'Visit fee', ar: 'قيمة الكشف' },
  feeLogged: { en: 'Logged {amount} EGP · {method}.', ar: 'تم التسجيل {amount} جنيه · {method}.' },
  howPaid: { en: 'How was it paid?', ar: 'اتدفعت إزاي؟' },

  // Settings
  account: { en: 'Account', ar: 'الحساب' },
  role: { en: 'Role', ar: 'الصلاحية' },
  switchRole: { en: 'Switch role', ar: 'تبديل الصلاحية' },
  language: { en: 'Language', ar: 'اللغة' },
  arabic: { en: 'العربية', ar: 'العربية' },
  english: { en: 'English', ar: 'English' },
  clinicProfile: { en: 'Clinic profile', ar: 'بيانات العيادة' },
  notifications: { en: 'Notifications', ar: 'الإشعارات' },
  morningPush: { en: "Morning summary of today's list", ar: 'ملخص الصباح بقائمة اليوم' },
  appointmentReminders: { en: 'Appointment reminders', ar: 'تذكيرات المواعيد' },
  roleManagement: { en: 'Roles & access', ar: 'الصلاحيات والوصول' },
  manager: { en: 'Owner', ar: 'المالك' },
  doctor: { en: 'Doctor', ar: 'الطبيب' },
  reception: { en: 'Receptionist', ar: 'موظفة الاستقبال' },

  // Generic
  close: { en: 'Close', ar: 'إغلاق' },
  cancel: { en: 'Cancel', ar: 'إلغاء' },
  save: { en: 'Save', ar: 'حفظ' },
  egp: { en: 'EGP', ar: 'جنيه' },
  call: { en: 'Call', ar: 'اتصال' },
  years: { en: 'yrs', ar: 'سنة' },
} as const;

export type StringKey = keyof typeof strings;
