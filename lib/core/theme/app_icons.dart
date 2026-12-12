import 'package:personal_expense_tracker/core/ui.dart';

/// Icons that users can pick for categories, wallets and goals.
///
/// Icons are stored by key (never by code point) so release builds can
/// tree-shake the icon font safely.
abstract final class AppIcons {
  static const Map<String, IconData> registry = {
    // Food & home
    'food': Icons.restaurant_rounded,
    'coffee': Icons.local_cafe_rounded,
    'groceries': Icons.shopping_basket_rounded,
    'delivery': Icons.delivery_dining_rounded,
    'home': Icons.home_rounded,
    'bills': Icons.receipt_long_rounded,
    'electricity': Icons.bolt_rounded,
    'water': Icons.water_drop_rounded,
    'gas': Icons.local_fire_department_rounded,
    'internet': Icons.wifi_rounded,
    'phone': Icons.smartphone_rounded,
    // Moving around
    'transport': Icons.directions_bus_rounded,
    'car': Icons.directions_car_rounded,
    'fuel': Icons.local_gas_station_rounded,
    'taxi': Icons.local_taxi_rounded,
    'flight': Icons.flight_rounded,
    // Life
    'shopping': Icons.shopping_bag_rounded,
    'clothes': Icons.checkroom_rounded,
    'health': Icons.medical_services_rounded,
    'pharmacy': Icons.medication_rounded,
    'fitness': Icons.fitness_center_rounded,
    'beauty': Icons.spa_rounded,
    'education': Icons.school_rounded,
    'books': Icons.menu_book_rounded,
    'kids': Icons.child_care_rounded,
    'pets': Icons.pets_rounded,
    'gift': Icons.card_giftcard_rounded,
    'charity': Icons.volunteer_activism_rounded,
    'entertainment': Icons.movie_rounded,
    'games': Icons.sports_esports_rounded,
    'travel': Icons.luggage_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'family': Icons.family_restroom_rounded,
    'mosque': Icons.mosque_rounded,
    'celebration': Icons.celebration_rounded,
    'moon': Icons.nightlight_round,
    'tools': Icons.build_rounded,
    'other': Icons.category_rounded,
    // Money
    'salary': Icons.payments_rounded,
    'business': Icons.business_center_rounded,
    'freelance': Icons.laptop_mac_rounded,
    'investment': Icons.trending_up_rounded,
    'bonus': Icons.redeem_rounded,
    'refund': Icons.replay_rounded,
    'rent': Icons.apartment_rounded,
    'gold': Icons.diamond_rounded,
    'savings': Icons.savings_rounded,
    'loan': Icons.handshake_rounded,
    // Wallet types
    'cash': Icons.account_balance_wallet_rounded,
    'bank': Icons.account_balance_rounded,
    'card': Icons.credit_card_rounded,
    'mobile_wallet': Icons.phone_iphone_rounded,
    'target': Icons.flag_rounded,
    'star': Icons.star_rounded,
  };

  static IconData of(String? key) => registry[key] ?? Icons.category_rounded;

  /// Keys offered in the category / goal icon picker.
  static List<String> get pickable => registry.keys.toList(growable: false);
}
