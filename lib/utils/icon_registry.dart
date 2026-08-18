import 'package:flutter/material.dart';

const _supportedIcons = <IconData>[
  Icons.restaurant_rounded,
  Icons.directions_bus_rounded,
  Icons.shopping_bag_rounded,
  Icons.home_rounded,
  Icons.sports_esports_rounded,
  Icons.medical_services_rounded,
  Icons.school_rounded,
  Icons.phone_android_rounded,
  Icons.card_giftcard_rounded,
  Icons.more_horiz_rounded,
  Icons.account_balance_wallet_rounded,
  Icons.workspace_premium_rounded,
  Icons.trending_up_rounded,
  Icons.work_rounded,
  Icons.redeem_rounded,
  Icons.add_circle_rounded,
  Icons.label_rounded,
  Icons.coffee_rounded,
  Icons.pets_rounded,
  Icons.flight_rounded,
  Icons.fitness_center_rounded,
  Icons.child_friendly_rounded,
  Icons.build_rounded,
  Icons.favorite_rounded,
];

IconData iconFromCode(int codePoint) {
  for (final icon in _supportedIcons) {
    if (icon.codePoint == codePoint) return icon;
  }
  return Icons.label_rounded;
}
