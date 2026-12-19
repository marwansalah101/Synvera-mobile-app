import 'api/api_exception.dart';
import 'i18n.dart';

/// Says what went wrong and what to do next, in the reader's language.
String errorText(L10n l, Object error) {
  if (error is! ApiException) {
    return l('Something went wrong in the app. Close this screen and open it again.',
        'حدث خطأ في التطبيق. أغلق هذه الشاشة وافتحها مرة أخرى.');
  }
  final known = _known(l, error);
  if (known != null) return known;
  return switch (error.status) {
    400 || 422 => l('Some details were not accepted. Check the form and try again.',
        'لم تُقبل بعض البيانات. راجع النموذج وحاول مرة أخرى.'),
    403 => l('Your account cannot do this. Ask the clinic owner for access.',
        'حسابك لا يسمح بهذا الإجراء. اطلب الصلاحية من مالك العيادة.'),
    404 => l('This record no longer exists. Refresh the list.',
        'هذا السجل لم يعد موجودًا. حدّث القائمة.'),
    409 => l('This was changed by someone else. Refresh and try again.',
        'تم تعديل هذا السجل من مستخدم آخر. حدّث وحاول مرة أخرى.'),
    _ => l('Synvera could not finish this. Try again in a minute.',
        'تعذر إتمام العملية. حاول مرة أخرى بعد دقيقة.'),
  };
}

String? _known(L10n l, ApiException e) => switch (e.code) {
      ApiException.network => l('No connection to Synvera. Check the internet and try again.',
          'لا يوجد اتصال بسينفيرا. تحقق من الإنترنت وحاول مرة أخرى.'),
      'INVALID_CREDENTIALS' => l('The email or password is wrong. Check both and try again.',
          'البريد الإلكتروني أو كلمة المرور غير صحيحة. راجعهما وحاول مرة أخرى.'),
      'ACCOUNT_INACTIVE' => l('This account is switched off. Ask the clinic owner to activate it.',
          'هذا الحساب موقوف. اطلب من مالك العيادة تفعيله.'),
      'AUTH_REQUIRED' =>
        l('Your session ended. Sign in again.', 'انتهت الجلسة. سجّل الدخول مرة أخرى.'),
      'SUBSCRIPTION_INACTIVE' => l('The clinic subscription is not active. The owner can renew it on the web.',
          'اشتراك العيادة غير نشط. يمكن للمالك تجديده من الموقع.'),
      'FEATURE_NOT_INCLUDED' => l('This is not part of the clinic’s plan. The owner can change the plan on the web.',
          'هذه الميزة ليست ضمن باقة العيادة. يمكن للمالك تغيير الباقة من الموقع.'),
      'RATE_LIMITED' || 'AI_QUOTA_EXCEEDED' => _rateLimited(l, e),
      'SLOT_CONFLICT' => l('This time was just taken. Choose another slot.',
          'تم حجز هذا الموعد للتو. اختر وقتًا آخر.'),
      'CLINIC_CLOSED' => l('The clinic is closed on this day. Choose another day.',
          'العيادة مغلقة في هذا اليوم. اختر يومًا آخر.'),
      'OUTSIDE_WORKING_HOURS' => l('This time is outside working hours. Choose another slot.',
          'هذا الوقت خارج مواعيد العمل. اختر وقتًا آخر.'),
      'DOCTOR_UNAVAILABLE' => l('The doctor is away on this day. Choose another day or doctor.',
          'الطبيب غير متاح في هذا اليوم. اختر يومًا أو طبيبًا آخر.'),
      'NO_AVAILABLE_SLOT_TODAY' => l('This doctor has no free slot left today. Choose another doctor or book another day.',
          'لا يوجد موعد متاح لهذا الطبيب اليوم. اختر طبيبًا آخر أو احجز يومًا آخر.'),
      'ALREADY_CHECKED_IN' => l('This patient is already in the queue.', 'المريض موجود بالفعل في قائمة الانتظار.'),
      'ALREADY_AT_BOUNDARY' => l('This patient cannot move further in the queue.',
          'لا يمكن تحريك المريض أكثر من ذلك في القائمة.'),
      'BOOKING_ALREADY_RESOLVED' => l('Someone already answered this booking. Refresh the list.',
          'تم الرد على هذا الحجز بالفعل. حدّث القائمة.'),
      'QUEUE_ENTRY_UNAVAILABLE' => l('This patient is no longer waiting for you. Refresh the queue.',
          'لم يعد هذا المريض في انتظارك. حدّث القائمة.'),
      'DOCTOR_REQUIRED' =>
        l('Only a doctor can start a visit.', 'بدء الكشف متاح للطبيب فقط.'),
      'INVALID_STATUS_TRANSITION' => l('The status already changed. Refresh and try again.',
          'تغيرت الحالة بالفعل. حدّث وحاول مرة أخرى.'),
      'PATIENT_DUPLICATE' => l('A patient with this phone number already exists. Search for them instead.',
          'يوجد مريض مسجل بنفس رقم الهاتف. ابحث عنه بدلًا من ذلك.'),
      'PATIENT_NAME_REQUIRED' => l('Enter the patient’s name.', 'أدخل اسم المريض.'),
      'PROCEDURE_REQUIRED' => l('Add at least one procedure before finishing the visit.',
          'أضف إجراءً واحدًا على الأقل قبل إنهاء الكشف.'),
      'PROCEDURE_CODE_IN_USE' => l('Another procedure uses this code. Choose a different code.',
          'هذا الكود مستخدم لإجراء آخر. اختر كودًا مختلفًا.'),
      'INSUFFICIENT_DOCTOR_STOCK' => l('The doctor does not carry this much. Lower the quantity.',
          'الكمية الموجودة مع الطبيب لا تكفي. قلل الكمية.'),
      'INSUFFICIENT_STOCK' || 'INSUFFICIENT_CLINIC_STOCK' => l('There is not enough stock. Lower the quantity or restock first.',
          'الكمية المتاحة لا تكفي. قلل الكمية أو أضف مخزونًا أولًا.'),
      'INVOICE_ALREADY_PAID' => l('This invoice is already paid. Refresh the list.',
          'هذه الفاتورة مدفوعة بالفعل. حدّث القائمة.'),
      'PAYMENT_EXCEEDS_REMAINING' || 'AMOUNT_PAID_TOO_HIGH' => l('The amount is more than what is left to pay.',
          'المبلغ أكبر من المتبقي على الفاتورة.'),
      'DUE_DATE_REQUIRED' => l('Choose a due date for the unpaid part.', 'اختر تاريخ استحقاق للمبلغ المتبقي.'),
      'INVALID_INVOICE_TOTAL' => l('The invoice total must be more than zero. Add a visit fee or a procedure.',
          'يجب أن يكون إجمالي الفاتورة أكبر من صفر. أضف رسوم كشف أو إجراء.'),
      'REFUND_REQUIRES_OWNER' => l('Only the clinic owner can refund an invoice.',
          'رد المبلغ متاح لمالك العيادة فقط.'),
      'REFUND_EXCEEDS_REFUNDABLE_AMOUNT' => l('The refund is more than what was paid.',
          'مبلغ الاسترداد أكبر من المبلغ المدفوع.'),
      'REFUND_REQUEST_REQUIRES_OWNER' => l('Only the clinic owner can answer a refund request.',
          'الرد على طلب الاسترداد متاح لمالك العيادة فقط.'),
      'REFUND_REQUEST_NOT_ALLOWED' => l('Your account cannot ask for refunds. Ask the clinic owner directly.',
          'حسابك لا يسمح بطلب استرداد. تواصل مع مالك العيادة مباشرة.'),
      'REFUND_REQUEST_ALREADY_PENDING' => l('A refund was already requested for this invoice.',
          'يوجد طلب استرداد قيد الانتظار لهذه الفاتورة.'),
      'OWNER_ROLES_PROTECTED' => l('The owner’s own access cannot be changed.', 'لا يمكن تعديل صلاحيات المالك.'),
      'ADMIN_DELEGATION_DOCTORS_ONLY' => l('Only a doctor can be made an administrator.',
          'يمكن منح صلاحية المسؤول للأطباء فقط.'),
      'ADMIN_PERMISSIONS_REQUIRED' => l('Choose what the administrator may do.', 'حدد صلاحيات المسؤول.'),
      'MANAGE_STAFF_NOT_DELEGABLE' => l('Managing the team stays with the owner.', 'إدارة الفريق تبقى للمالك فقط.'),
      'MANAGER_REQUIRED' => l('Only the clinic owner or an administrator can do this.',
          'هذا الإجراء متاح للمالك أو المسؤول فقط.'),
      'DAY_OFF_NOT_PENDING' => l('Someone already answered this request. Refresh the page.',
          'تم الرد على هذا الطلب بالفعل. حدّث الصفحة.'),
      'ALREADY_ACCEPTED' => l('This person already joined the team.', 'انضم هذا الشخص للفريق بالفعل.'),
      'INVITATION_REVOKED' => l('This invitation was cancelled. Send a new one.', 'تم إلغاء هذه الدعوة. أرسل دعوة جديدة.'),
      'OWNER_REQUIRED' =>
        l('Only the clinic owner can do this.', 'هذا الإجراء متاح لمالك العيادة فقط.'),
      'USER_ALREADY_EXISTS' => l('Someone already has an account with this email.',
          'يوجد حساب مسجل بهذا البريد الإلكتروني.'),
      'INVITATION_ALREADY_PENDING' => l('This email already has an open invitation.',
          'توجد دعوة مفتوحة لهذا البريد الإلكتروني.'),
      'FOLLOWUP_ALREADY_CLOSED' => l('This follow-up is already closed.', 'تم إغلاق هذه المتابعة بالفعل.'),
      'FILE_TOO_LARGE' => l('This file is too large. Choose a smaller one.', 'الملف كبير جدًا. اختر ملفًا أصغر.'),
      'INVALID_FILE_TYPE' => l('This file type is not supported. Use a PDF, photo or video.',
          'نوع الملف غير مدعوم. استخدم PDF أو صورة أو فيديو.'),
      'STORAGE_LIMIT_EXCEEDED' => l('The clinic’s file storage is full. The owner can change the plan on the web.',
          'مساحة تخزين العيادة ممتلئة. يمكن للمالك تغيير الباقة من الموقع.'),
      'SEND_FAILED' => l('WhatsApp did not accept the message. Try again in a minute.',
          'لم يتم إرسال الرسالة عبر واتساب. حاول مرة أخرى بعد دقيقة.'),
      'AI_PROVIDER_ERROR' => l('Synvera AI did not answer. Ask again in a minute.',
          'لم يرد مساعد سينفيرا. أعد السؤال بعد دقيقة.'),
      _ => null,
    };

String _rateLimited(L10n l, ApiException e) {
  final seconds = e.retryAfter?.inSeconds;
  if (e.code == 'AI_QUOTA_EXCEEDED') {
    return l('The clinic has used its Synvera AI allowance for this period.',
        'استهلكت العيادة رصيد مساعد سينفيرا لهذه الفترة.');
  }
  return seconds == null
      ? l('Too many attempts. Wait a minute and try again.', 'محاولات كثيرة. انتظر دقيقة وحاول مرة أخرى.')
      : l('Too many attempts. Try again in $seconds seconds.', 'محاولات كثيرة. حاول مرة أخرى بعد $seconds ثانية.');
}
