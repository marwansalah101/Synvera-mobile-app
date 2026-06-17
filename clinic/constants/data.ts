/**
 * Static demo data for Medaar. Frontend-only — no backend.
 * Every person/string carries both English and Arabic so the language
 * toggle shows native content, not a translation.
 */

import { Bi } from '@/i18n/strings';

export type Role = 'manager' | 'doctor' | 'reception';

export type { Bi };

export type PaymentStatus = 'paid' | 'unpaid';
export type PaymentMethod = 'cash' | 'card' | 'unpaid';

export type Patient = {
  id: string;
  fileNo: string;
  name: Bi;
  phone: string;
  age: number;
  gender: Bi;
  lastVisit: Bi;
  visits: number;
  allergy: Bi | null;
  chronic: Bi[];
  isNew?: boolean;
};

export type Appointment = {
  id: string;
  patientId: string;
  time: string; // 24h-free display, e.g. "4:00"
  period: 'morning' | 'afternoon' | 'evening';
  reason: Bi;
  status: 'waiting' | 'in-room' | 'done' | 'upcoming';
};

export type Visit = {
  id: string;
  patientId: string;
  date: Bi;
  fee: number;
  status: PaymentStatus;
  method: PaymentMethod;
};

export const clinic = {
  name: { en: 'Nile Family Clinic', ar: 'عيادة النيل للأسرة' } as Bi,
  doctor: { en: 'Dr. Hoda Kamel', ar: 'د. هدى كامل' } as Bi,
  specialty: { en: 'Internal Medicine', ar: 'باطنة' } as Bi,
  address: { en: 'Maadi, Cairo', ar: 'المعادي، القاهرة' } as Bi,
  phone: '02 2358 1100',
};

export const users: Record<Role, { name: Bi; role: Bi; initials: string }> = {
  manager: {
    name: { en: 'Karim Adel', ar: 'كريم عادل' },
    role: { en: 'Owner', ar: 'المالك' },
    initials: 'KA',
  },
  doctor: {
    name: { en: 'Dr. Hoda Kamel', ar: 'د. هدى كامل' },
    role: { en: 'Doctor', ar: 'الطبيب' },
    initials: 'HK',
  },
  reception: {
    name: { en: 'Mariam Saeed', ar: 'مريم سعيد' },
    role: { en: 'Receptionist', ar: 'موظفة الاستقبال' },
    initials: 'MS',
  },
};

export const patients: Patient[] = [
  {
    id: 'p1',
    fileNo: 'MD-1042',
    name: { en: 'Ahmed Mostafa', ar: 'أحمد مصطفى' },
    phone: '010 •••• 4417',
    age: 42,
    gender: { en: 'Male', ar: 'ذكر' },
    lastVisit: { en: '12 days ago', ar: 'منذ ١٢ يوم' },
    visits: 8,
    allergy: { en: 'Penicillin', ar: 'بنسلين' },
    chronic: [
      { en: 'Diabetes', ar: 'سكري' },
      { en: 'Hypertension', ar: 'ضغط' },
    ],
  },
  {
    id: 'p2',
    fileNo: 'MD-1043',
    name: { en: 'Sara Ali', ar: 'سارة علي' },
    phone: '011 •••• 9032',
    age: 29,
    gender: { en: 'Female', ar: 'أنثى' },
    lastVisit: { en: 'First visit', ar: 'أول زيارة' },
    visits: 1,
    allergy: null,
    chronic: [],
    isNew: true,
  },
  {
    id: 'p3',
    fileNo: 'MD-1044',
    name: { en: 'Mona Hassan', ar: 'منى حسن' },
    phone: '012 •••• 7781',
    age: 55,
    gender: { en: 'Female', ar: 'أنثى' },
    lastVisit: { en: '3 weeks ago', ar: 'منذ ٣ أسابيع' },
    visits: 14,
    allergy: null,
    chronic: [{ en: 'Hypertension', ar: 'ضغط' }],
  },
  {
    id: 'p4',
    fileNo: 'MD-1045',
    name: { en: 'Omar Khaled', ar: 'عمر خالد' },
    phone: '010 •••• 2210',
    age: 36,
    gender: { en: 'Male', ar: 'ذكر' },
    lastVisit: { en: '2 months ago', ar: 'منذ شهرين' },
    visits: 4,
    allergy: { en: 'Sulfa drugs', ar: 'أدوية السلفا' },
    chronic: [],
  },
  {
    id: 'p5',
    fileNo: 'MD-1046',
    name: { en: 'Laila Ibrahim', ar: 'ليلى إبراهيم' },
    phone: '011 •••• 5563',
    age: 48,
    gender: { en: 'Female', ar: 'أنثى' },
    lastVisit: { en: '5 days ago', ar: 'منذ ٥ أيام' },
    visits: 11,
    allergy: null,
    chronic: [
      { en: 'Asthma', ar: 'ربو' },
      { en: 'Diabetes', ar: 'سكري' },
    ],
  },
  {
    id: 'p6',
    fileNo: 'MD-1047',
    name: { en: 'Youssef Nabil', ar: 'يوسف نبيل' },
    phone: '012 •••• 8890',
    age: 24,
    gender: { en: 'Male', ar: 'ذكر' },
    lastVisit: { en: 'First visit', ar: 'أول زيارة' },
    visits: 1,
    allergy: null,
    chronic: [],
    isNew: true,
  },
];

export const appointments: Appointment[] = [
  {
    id: 'a1',
    patientId: 'p1',
    time: '4:00',
    period: 'afternoon',
    reason: { en: 'Follow-up', ar: 'متابعة' },
    status: 'waiting',
  },
  {
    id: 'a2',
    patientId: 'p2',
    time: '4:20',
    period: 'afternoon',
    reason: { en: 'First visit', ar: 'أول زيارة' },
    status: 'waiting',
  },
  {
    id: 'a3',
    patientId: 'p3',
    time: '4:40',
    period: 'afternoon',
    reason: { en: 'Blood pressure', ar: 'قياس الضغط' },
    status: 'upcoming',
  },
  {
    id: 'a4',
    patientId: 'p5',
    time: '5:00',
    period: 'evening',
    reason: { en: 'Diabetes review', ar: 'مراجعة السكري' },
    status: 'upcoming',
  },
  {
    id: 'a5',
    patientId: 'p4',
    time: '5:30',
    period: 'evening',
    reason: { en: 'Lab results', ar: 'نتائج التحاليل' },
    status: 'upcoming',
  },
];

export const visits: Visit[] = [
  { id: 'v1', patientId: 'p3', date: { en: 'Today · 9:10', ar: 'اليوم · ٩:١٠' }, fee: 350, status: 'paid', method: 'cash' },
  { id: 'v2', patientId: 'p5', date: { en: 'Today · 9:45', ar: 'اليوم · ٩:٤٥' }, fee: 350, status: 'paid', method: 'card' },
  { id: 'v3', patientId: 'p4', date: { en: 'Today · 10:30', ar: 'اليوم · ١٠:٣٠' }, fee: 500, status: 'paid', method: 'cash' },
  { id: 'v4', patientId: 'p1', date: { en: 'Today · 11:15', ar: 'اليوم · ١١:١٥' }, fee: 350, status: 'unpaid', method: 'unpaid' },
  { id: 'v5', patientId: 'p6', date: { en: 'Today · 12:00', ar: 'اليوم · ١٢:٠٠' }, fee: 400, status: 'paid', method: 'card' },
  { id: 'v6', patientId: 'p2', date: { en: 'Today · 1:20', ar: 'اليوم · ١:٢٠' }, fee: 350, status: 'unpaid', method: 'unpaid' },
];

/** Pre-computed daily figures (would be derived from a backend in production). */
export const todayKpis = {
  revenue: 4250,
  patients: 18,
  waiting: 3,
  unpaid: 2,
  unpaidValue: 700,
};

/** Six-month revenue trend (in EGP) for the manager view. */
export const monthlyTrend: { month: Bi; value: number }[] = [
  { month: { en: 'Jan', ar: 'يناير' }, value: 78000 },
  { month: { en: 'Feb', ar: 'فبراير' }, value: 84500 },
  { month: { en: 'Mar', ar: 'مارس' }, value: 79200 },
  { month: { en: 'Apr', ar: 'أبريل' }, value: 96800 },
  { month: { en: 'May', ar: 'مايو' }, value: 102400 },
  { month: { en: 'Jun', ar: 'يونيو' }, value: 118600 },
];

export type HistoryEntry = { date: Bi; reason: Bi; fee: number; status: PaymentStatus };

/** Static visit history per patient, newest first. */
export const history: Record<string, HistoryEntry[]> = {
  p1: [
    { date: { en: '12 days ago', ar: 'منذ ١٢ يوم' }, reason: { en: 'Diabetes follow-up', ar: 'متابعة السكري' }, fee: 350, status: 'paid' },
    { date: { en: '6 weeks ago', ar: 'منذ ٦ أسابيع' }, reason: { en: 'Blood pressure check', ar: 'قياس الضغط' }, fee: 350, status: 'paid' },
    { date: { en: '3 months ago', ar: 'منذ ٣ شهور' }, reason: { en: 'Lab results review', ar: 'مراجعة التحاليل' }, fee: 500, status: 'paid' },
  ],
  p3: [
    { date: { en: '3 weeks ago', ar: 'منذ ٣ أسابيع' }, reason: { en: 'Blood pressure check', ar: 'قياس الضغط' }, fee: 350, status: 'paid' },
    { date: { en: '2 months ago', ar: 'منذ شهرين' }, reason: { en: 'Follow-up', ar: 'متابعة' }, fee: 350, status: 'paid' },
  ],
  p4: [
    { date: { en: '2 months ago', ar: 'منذ شهرين' }, reason: { en: 'First visit', ar: 'أول زيارة' }, fee: 500, status: 'paid' },
  ],
  p5: [
    { date: { en: '5 days ago', ar: 'منذ ٥ أيام' }, reason: { en: 'Asthma review', ar: 'مراجعة الربو' }, fee: 350, status: 'paid' },
    { date: { en: '1 month ago', ar: 'منذ شهر' }, reason: { en: 'Diabetes follow-up', ar: 'متابعة السكري' }, fee: 350, status: 'unpaid' },
  ],
};

export const getPatient = (id: string) => patients.find((p) => p.id === id);
export const getHistory = (id: string) => history[id] ?? [];
