import 'package:url_launcher/url_launcher.dart';

/// Opens turn-by-turn navigation to a point in another app (FR-14).
/// Returns false when no app could open it.
typedef OpenNavigation = Future<bool> Function(double lat, double lng);

/// The real [OpenNavigation]: no API key and no cost (PRD section 11).
///
/// First a `geo:` link: on Android every navigation app (Waze, Google Maps,
/// ...) can answer it, and the phone asks which one to use. iOS does not know
/// `geo:`, so then a Google Maps web link, which opens the app or the browser.
Future<bool> openNavigationApp(double lat, double lng) async {
  final candidates = [
    Uri.parse('geo:$lat,$lng?q=$lat,$lng'),
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '$lat,$lng',
    }),
  ];
  for (final uri in candidates) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } on Exception {
      // No app for this link: try the next one.
    }
  }
  return false;
}

/// The coordinates as text to copy, when no app opened (PRD section 11).
String coordinatesText(double lat, double lng) =>
    '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
