import 'dart:ui';

import '../theme.dart';

enum CardArt { arcs, shore, tiles, rays, rings }

/// A bank card. Banks, numbers and balances are all made up.
class BankCard {
  const BankCard({
    required this.bank,
    required this.balance,
    required this.last4,
    required this.expires,
    required this.cvv,
    required this.art,
    required this.base,
    required this.ink,
    required this.silk,
    required this.screenInk,
    this.darkScreen = false,
  });

  final String bank;
  final int balance;
  final String last4;
  final String expires;
  final String cvv;
  final CardArt art;

  /// The plastic, and the text printed on it.
  final Color base;
  final Color ink;

  /// The screen behind the card, and the text on it.
  final SilkColors silk;
  final Color screenInk;
  final bool darkScreen;
}

const holder = 'Flutter Boy';

const wallet = [
  BankCard(
    bank: 'Solstice',
    balance: 8240,
    last4: '8842',
    expires: '09/31',
    cvv: '418',
    art: CardArt.arcs,
    base: Color(0xFFFF4B2E),
    ink: Color(0xFFFFF6E0),
    silk: SilkColors(Color(0xFFFFD642), Color(0xFFFFB340), Color(0xFFFF9C8C)),
    screenInk: Color(0xFF4A1206),
  ),
  BankCard(
    bank: 'Tidal',
    balance: 3615,
    last4: '2071',
    expires: '04/30',
    cvv: '902',
    art: CardArt.shore,
    base: Color(0xFF1F3BFF),
    ink: Color(0xFFFFFFFF),
    silk: SilkColors(Color(0xFF9CF0D6), Color(0xFF62D9E6), Color(0xFFD2EEFF)),
    screenInk: Color(0xFF06175E),
  ),
  BankCard(
    bank: 'Meadow',
    balance: 12908,
    last4: '5519',
    expires: '11/32',
    cvv: '267',
    art: CardArt.tiles,
    base: Color(0xFF12915C),
    ink: Color(0xFFFFFFFF),
    silk: SilkColors(Color(0xFFFFB3CF), Color(0xFFFF86B0), Color(0xFFFFD9B8)),
    screenInk: Color(0xFF04351F),
  ),
  BankCard(
    bank: 'Encore',
    balance: 964,
    last4: '7300',
    expires: '02/29',
    cvv: '735',
    art: CardArt.rays,
    base: Color(0xFF7A3BFF),
    ink: Color(0xFFFFFFFF),
    silk: SilkColors(Color(0xFFFF8F45), Color(0xFFFF6A57), Color(0xFFFFC862)),
    screenInk: Color(0xFF2A0A66),
  ),
  BankCard(
    bank: 'Halo',
    balance: 27300,
    last4: '1146',
    expires: '07/33',
    cvv: '051',
    art: CardArt.rings,
    base: Color(0xFFE5C6FF),
    ink: Color(0xFF2A1B45),
    silk: SilkColors(Color(0xFF4B2BE0), Color(0xFF2A1AAE), Color(0xFFB43BE0)),
    screenInk: Color(0xFFF4EDFF),
    darkScreen: true,
  ),
];
