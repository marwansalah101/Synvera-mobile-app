import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'i18n.dart';

Uri phoneUri(String phone) => Uri(scheme: 'tel', path: phone);

/// Synvera stores Egyptian numbers without the country code WhatsApp needs.
Uri whatsAppUri(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return Uri.https('wa.me', '/${digits.startsWith('0') ? '20${digits.substring(1)}' : digits}');
}

/// A page of the Synvera web app, for things the phone app leaves to it.
Uri webUri(String path) => Uri.parse(AppConfig.apiBaseUrl).replace(path: path);

Uri supportUri() => Uri(scheme: 'mailto', path: AppConfig.supportEmail);

Future<void> openExternal(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l;
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    opened = false;
  }
  if (!opened) {
    messenger.showSnackBar(SnackBar(
      content: Text(l('No app on this phone can open this.', 'لا يوجد تطبيق على الهاتف يفتح هذا.')),
    ));
  }
}
