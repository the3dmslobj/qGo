import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/theme/app_icons.dart';
import 'package:qgo/features/stalls/presentation/widgets/stall_icon.dart';

void main() {
  test('noodle and soup stalls get a bowl', () {
    expect(stallIcon('Noodle Bar'), PhosphorIconsRegular.bowlFood);
    expect(stallIcon('Tokyo Ramen'), PhosphorIconsRegular.bowlFood);
    expect(stallIcon('Boat Noodles'), PhosphorIconsRegular.bowlFood);
  });

  test('chicken and rice stalls get a fork and knife', () {
    expect(stallIcon('Khao Man Gai Corner'), PhosphorIconsRegular.forkKnife);
    expect(stallIcon('Krapow & Rice'), PhosphorIconsRegular.forkKnife);
    expect(stallIcon('Fried Chicken'), PhosphorIconsRegular.forkKnife);
  });

  test('drinks get a coffee cup', () {
    expect(stallIcon('Smoothie Lab'), PhosphorIconsRegular.coffee);
    expect(stallIcon('Thai Tea House'), PhosphorIconsRegular.coffee);
    expect(stallIcon('Coffee Corner'), PhosphorIconsRegular.coffee);
    expect(stallIcon('Cold Drinks'), PhosphorIconsRegular.coffee);
  });

  test('desserts get a cake', () {
    expect(stallIcon('Dessert Bar'), PhosphorIconsRegular.cake);
    expect(stallIcon('Mango Cakes'), PhosphorIconsRegular.cake);
  });

  test('salads and som tam get a leaf', () {
    expect(stallIcon('Som Tam Station'), PhosphorIconsRegular.leaf);
    expect(stallIcon('Green Salad Co.'), PhosphorIconsRegular.leaf);
  });

  test('keywords match whole word starts, any case', () {
    // "tea" inside "Steak" is not a drink.
    expect(stallIcon('Steakhouse'), PhosphorIconsRegular.storefront);
    expect(stallIcon('NOODLE BAR'), PhosphorIconsRegular.bowlFood);
  });

  test('anything else gets a storefront', () {
    expect(stallIcon('Auntie Pim'), PhosphorIconsRegular.storefront);
    expect(stallIcon(''), PhosphorIconsRegular.storefront);
  });
}
