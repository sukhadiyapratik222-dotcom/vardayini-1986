import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/product_model.dart';
import 'package:app/widgets/category_pill.dart';
import 'package:app/widgets/custom_button.dart';
import 'package:app/widgets/empty_state.dart';
import 'package:app/widgets/product_card.dart';
import 'package:app/widgets/brand_logo.dart';

void main() {
  testWidgets('CategoryPill renders correctly and responds to tap', (tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryPill(
            label: 'Mithai',
            isSelected: true,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Mithai'), findsOneWidget);
    await tester.tap(find.text('Mithai'));
    expect(tapped, isTrue);
  });

  testWidgets('CustomButton renders label and handles click', (tester) async {
    bool clicked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomButton(
            label: 'Add to Cart',
            onPressed: () => clicked = true,
          ),
        ),
      ),
    );

    expect(find.text('Add to Cart'), findsOneWidget);
    await tester.tap(find.text('Add to Cart'));
    expect(clicked, isTrue);
  });

  testWidgets('EmptyState displays title and message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'Your cart is empty',
            message: 'Explore our sweets!',
          ),
        ),
      ),
    );

    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Explore our sweets!'), findsOneWidget);
  });

  testWidgets('ProductCard renders name, price, and responds to actions', (tester) async {
    bool addedToCart = false;

    final dummyProduct = ProductModel(
      id: 1,
      name: 'Kaju Katli',
      slug: 'kaju-katli',
      rawImageUrl: 'https://example.com/kaju.jpg',
      isBestseller: true,
      isSpecial: false,
      isActive: true,
      variants: [
        ProductVariantModel(
          id: 10,
          productId: 1,
          weight: '500 g',
          price: 450,
          discountedPrice: 400,
          stock: 30,
          isDefault: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            height: 300,
            child: ProductCard(
              product: dummyProduct,
              onTap: () {},
              onAddToCart: () => addedToCart = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Kaju Katli'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);
    expect(find.text('₹400'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);

    await tester.tap(find.text('ADD +'));
    expect(addedToCart, isTrue);
  });

  testWidgets('BrandLogo renders royal crest and title text', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandLogo(
            size: 40,
            showText: true,
          ),
        ),
      ),
    );

    expect(find.text('VARDAYINI'), findsOneWidget);
    expect(find.text('SWEET MART · ESTD 1951'), findsOneWidget);
  });
}
