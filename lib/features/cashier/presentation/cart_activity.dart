import 'package:flutter_riverpod/flutter_riverpod.dart';

final cartActivityProvider =
    NotifierProvider<CartActivity, ({bool hasItems, bool paying})>(
      CartActivity.new,
    );

class CartActivity extends Notifier<({bool hasItems, bool paying})> {
  @override
  ({bool hasItems, bool paying}) build() => (hasItems: false, paying: false);

  void update({required bool hasItems, required bool paying}) {
    state = (hasItems: hasItems, paying: paying);
  }
}
