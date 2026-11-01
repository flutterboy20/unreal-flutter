/// One night's dream as shown on a page.
class DreamEntry {
  const DreamEntry({required this.date, required this.weekday, required this.text});

  final String date;

  /// Column in the calendar week (0 = Monday).
  final int weekday;
  final String text;
}

/// Newest first; turning a page goes back a night.
const dreamEntries = [
  DreamEntry(
    date: 'Wednesday, 28 May 2025',
    weekday: 2,
    text:
        'Released yume in the app store, got 1 million downloads after a week. Then I woke up...',
  ),
  DreamEntry(
    date: 'Tuesday, 27 May 2025',
    weekday: 1,
    text: 'I could finally design things, wow what a feeling',
  ),
  DreamEntry(
    date: 'Monday, 26 May 2025',
    weekday: 0,
    text: 'Flying low over a city made of paper. Every street folded shut behind me.',
  ),
];
