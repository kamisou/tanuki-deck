import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Unicode language identifiers (no region) the app ships meanings + UI strings
/// for. Keep this list in sync with `supportedLocales` in `app.dart`; `en` must
/// stay first as the resolution fallback.
const supportedLanguageCodes = ['en', 'pt'];

/// The canonical fallback when the device locale isn't one we support.
const fallbackLanguageCode = 'en';

/// Resolves a [Locale] to one of [supportedLanguageCodes], else the fallback.
/// Locale extensions (region, script) are dropped — only the language matters.
String resolveLanguageCode(Locale locale) =>
    supportedLanguageCodes.contains(locale.languageCode)
        ? locale.languageCode
        : fallbackLanguageCode;

/// The active meaning/UI language code (`en` | `pt`), derived from the OS.
///
/// Reads [PlatformDispatcher.instance.locale] so non-widget code (Riverpod
/// notifiers, the meaning grader) can obtain the language without a
/// [BuildContext]. Widgets that have a context can equivalently use
/// `resolveLanguageCode(Localizations.localeOf(context))`.
final activeLanguageProvider = Provider<String>(
    (ref) => resolveLanguageCode(PlatformDispatcher.instance.locale));
