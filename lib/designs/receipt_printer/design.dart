import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'receipt_printer_screen.dart';
import 'showcase.dart';

/// Recreated from: https://www.pinterest.com/pin/1110629958149902392/
final entry = DesignEntry(
  slug: 'receipt-printer',
  title: 'Receipt Printer',
  accent: const Color(0xFFD58228),
  thumbnail: 'assets/designs/receipt-printer/thumb.jpg',
  builder: (_) => const ReceiptPrinterScreen(),
  showcase: showcase,
);
