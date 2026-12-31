import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One typed page.
class TypedPage {
  TypedPage({required this.id, required this.text, required this.edited});

  factory TypedPage.fromJson(Map<String, dynamic> json) => TypedPage(
    id: json['id'] as int,
    text: json['text'] as String,
    edited: DateTime.fromMillisecondsSinceEpoch(json['edited'] as int),
  );

  final int id;
  String text;
  DateTime edited;

  bool get isBlank => text.trim().isEmpty;

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'edited': edited.millisecondsSinceEpoch,
  };

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String dateOf(DateTime d) => '${d.day} ${_months[d.month - 1]}';
}

/// Everything the app remembers between launches.
class LamplightState {
  LamplightState({
    required this.pages,
    this.current,
    this.dark = false,
    this.muted = false,
  });

  /// First run: a few filed pages, so the box isn't empty.
  factory LamplightState.fresh() {
    final now = DateTime.now();
    TypedPage page(int id, int daysAgo, String text) =>
        TypedPage(id: id, text: text, edited: now.subtract(Duration(days: daysAgo)));
    return LamplightState(
      pages: [
        page(4, 1, 'Rain all day.\nThe good kind. The kind that makes tea taste better.'),
        page(3, 3, 'Buy oranges.\nCall mum.\nFix the drawer that squeaks.'),
        page(2, 8, 'Idea: a small cafe where every table gets one good lamp.'),
        page(1, 15, 'Train 7:42, platform 3.\nWindow seat if you can.'),
      ],
    );
  }

  /// Filed pages, newest first. Includes [current] once it has text.
  final List<TypedPage> pages;

  /// Page in the machine, by id. Null means a blank sheet.
  int? current;
  bool dark;
  bool muted;
}

class PageStore {
  /// With [remember] off nothing is read or written: scripted demos always
  /// start from the same place and never touch the user's pages.
  const PageStore({required this.remember});

  final bool remember;
  static const _key = 'lamplight.v1';

  Future<LamplightState> load() async {
    if (!remember) return LamplightState.fresh();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return LamplightState.fresh();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return LamplightState(
        pages: [
          for (final p in json['pages'] as List)
            TypedPage.fromJson(p as Map<String, dynamic>),
        ],
        current: json['current'] as int?,
        dark: json['dark'] as bool? ?? false,
        muted: json['quiet'] as bool? ?? false,
      );
    } catch (_) {
      return LamplightState.fresh();
    }
  }

  Future<void> save(LamplightState s) async {
    if (!remember) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'pages': [for (final p in s.pages) if (!p.isBlank) p.toJson()],
          'current': s.current,
          'dark': s.dark,
          // Not 'muted': builds that wrote it were silent on most phones, so a
          // mute saved back then shouldn't hide the sounds now.
          'quiet': s.muted,
        }),
      );
    } catch (_) {
      // Storage is unavailable: the session still works, it just won't persist.
    }
  }
}
