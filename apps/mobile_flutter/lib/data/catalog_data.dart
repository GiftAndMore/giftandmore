import 'dart:math';

import 'package:gifts_and_more/models/models.dart';

class CatalogData {
  static const List<String> categories = [
    'Wedding',
    'Birthday',
    'Valentine',
    'Anniversary',
    'Celebration',
    'Baby',
    'Thank You',
    'Baby Shower',
  ];

  static const List<String> _genders = ['Male', 'Female', 'Unisex'];

  static const Map<String, List<String>> _titles = {
    'Wedding': [
      'Luxury Bedding Set',
      'Couple Robes',
      'Crystal Toasting Flutes',
      'Dinner Plate Set',
      'Custom Photo Frame',
      'Honeymoon Travel Kit',
      'Mr & Mrs Towels',
      'Wedding Cake Knife',
      'Keepsake Box',
      'Elegant Candle Set',
      'Formal Wedding Shoes',
      'Designer Wedding Trousers',
    ],
    'Birthday': [
      'Gaming Headset',
      'Smart Watch Series 9',
      'Designer Handbag',
      'Premium Cologne',
      'Running Sneakers',
      'Birthday Party Pack',
      'Wireless Earbuds',
      'Leather Jacket',
      'Makeup Box Set',
      'Personalized Mug',
      'Slim Fit Jeans',
      'Casual Leather Shoes',
    ],
    'Valentine': [
      'Giant Teddy Bear',
      'Red Rose Bouquet',
      'Chocolate Heart Box',
      'Luxury Spa Voucher',
      'Gold Necklace',
      'Couple Bracelets',
      'Romantic Dinner Set',
      'Love Letter Scroll',
      'Perfume Gift Set',
      'Date Night Box',
      'Red Velvet Dress',
      'Silk Trousers',
    ],
    'Anniversary': [
      'Anniversary Plaque',
      'Couple Watches',
      'Vintage Wine Set',
      'Photo Album',
      'Engraved Jewelry',
      'Weekend Getaway Voucher',
      'Matching T-Shirts',
      'Home Decor Statue',
      'Silver Picture Frame',
      'Love Keychains',
      'Leather Boots',
      'Tailored Pants',
    ],
    'Celebration': [
      'Champagne Bottle',
      'Gourmet Hamper',
      'Party Speaker',
      'Confetti Cannons',
      'Celebration Cake',
      'Balloon Arch Kit',
      'Cocktail Shaker Set',
      'Cheese Board',
      'BBQ Grill Set',
      'Karaoke Machine',
      'Party Dress Shoes',
      'Chino Pants',
    ],
    'Baby': [
      'Baby Onesie Set',
      'Soft Plush Toy',
      'Baby Blanket',
      'Teething Ring Set',
      'Nursery Lamp',
      'Baby Walker',
      'Bath Toy Set',
      'Musical Mobile',
      'Baby Monitor',
      'Stroller Organizer',
      'Baby Denim Jeans',
      'Crib Shoes',
      'Tiny Trousers',
    ],
    'Thank You': [
      'Thank You Card & Pen',
      'Scented Candle',
      'Box of Chocolates',
      'Potted Plant',
      'Gourmet Cookies',
      'Fruit Basket',
      'Coffee Mug',
      'Desk Organizer',
      'Premium Tea Set',
      'Relaxation Kit',
      'Comfortable Loafers',
      'Smart Canvas Trousers',
    ],
    'Baby Shower': [
      'Diaper Cake',
      'Baby Bottle Set',
      'Maternity Pillow',
      'Baby Clothes Hamper',
      'Digital Thermometer',
      'Changing Mat',
      'Baby Care Kit',
      'Keepsake Handprint',
      'Nursery Wall Art',
      'Feeding Chair',
      'Newborn Booties',
      'Baby Jogger Pants',
    ],
  };

  static const List<String> _colors = [
    'Red',
    'Blue',
    'Black',
    'White',
    'Gold',
    'Silver',
    'Pink',
    'Green',
  ];

  static const List<String> _clothingSizes = ['S', 'M', 'L', 'XL', 'XXL'];
  static final List<String> _numericSizes =
      List.generate(32, (i) => (i + 15).toString());
  static const List<String> _babySizes = [
    '0-1 Year',
    '1-2 Years',
    '2-3 Years',
    '3-4 Years',
    '4-5 Years',
    '5-6 Years',
  ];

  static List<String> _sizesForTitle(String title, String category) {
    final t = title.toLowerCase();
    final c = category.toLowerCase();

    if (c.contains('baby')) {
      if (t.contains('shirt') ||
          t.contains('onesie') ||
          t.contains('clothes') ||
          t.contains('shoe') ||
          t.contains('bootie') ||
          t.contains('pant') ||
          t.contains('trouser') ||
          t.contains('jean') ||
          t.contains('jogger')) {
        return _babySizes;
      }
    }
    if (t.contains('shirt') ||
        t.contains('robe') ||
        t.contains('jacket') ||
        t.contains('onesie') ||
        t.contains('clothes') ||
        t.contains('bedding') ||
        t.contains('dress')) {
      return _clothingSizes;
    }
    if (t.contains('pant') ||
        t.contains('trouser') ||
        t.contains('jean') ||
        t.contains('shoe') ||
        t.contains('sneaker') ||
        t.contains('boot') ||
        t.contains('loafer') ||
        t.contains('chino')) {
      return _numericSizes;
    }
    return const ['Free Size'];
  }

  static final List<CatalogProduct> allProducts = _generateProducts();

  static List<CatalogProduct> _generateProducts() {
    final rng = Random(42);
    final products = <CatalogProduct>[];
    var idCounter = 1;

    for (final category in categories) {
      final titles = _titles[category] ?? const ['Gift Item'];
      for (var i = 0; i < 42; i++) {
        final baseTitle = titles[i % titles.length];
        final variant = (i ~/ titles.length) + 1;
        final fullTitle = variant > 1 ? '$baseTitle (Ver. $variant)' : baseTitle;
        final gender = (category == 'Baby' || category == 'Baby Shower')
            ? 'Unisex'
            : _genders[rng.nextInt(_genders.length)];
        final price = (5000 + rng.nextInt(145001)).toDouble();

        final availableSizes = _sizesForTitle(fullTitle, category);
        List<String> selectedSizes;
        if (availableSizes.length > 5) {
          final copy = List<String>.from(availableSizes)..shuffle(rng);
          selectedSizes = copy.take(5).toList();
          if (identical(availableSizes, _numericSizes)) {
            selectedSizes.sort((a, b) => int.parse(a).compareTo(int.parse(b)));
          }
        } else {
          selectedSizes = List<String>.from(availableSizes);
        }

        final colorCopy = List<String>.from(_colors)..shuffle(rng);
        final media = <CatalogMedia>[
          CatalogMedia(
            type: 'image',
            url:
                'https://via.placeholder.com/400?text=${Uri.encodeComponent('$fullTitle 1')}',
          ),
          CatalogMedia(
            type: 'image',
            url:
                'https://via.placeholder.com/400/0000FF/808080?text=${Uri.encodeComponent('$fullTitle 2')}',
          ),
          CatalogMedia(
            type: 'image',
            url:
                'https://via.placeholder.com/400/FF0000/FFFFFF?text=${Uri.encodeComponent('$fullTitle 3')}',
          ),
          if (rng.nextDouble() > 0.7)
            const CatalogMedia(
              type: 'video',
              url: 'https://www.w3schools.com/html/mov_bbb.mp4',
            ),
        ];

        products.add(CatalogProduct(
          id: idCounter.toString(),
          title: fullTitle,
          category: category,
          price: price,
          gender: gender,
          description:
              'This huge $fullTitle is perfect for the $category occasion! Handpicked with love and wrapped for premium presentation. Guaranteed to bring a smile.',
          media: media,
          colors: colorCopy.take(3).toList(),
          sizes: selectedSizes,
        ));
        idCounter++;
      }
    }

    return products;
  }

  static CatalogProduct? getById(String id) {
    for (final p in allProducts) {
      if (p.id == id) return p;
    }
    return null;
  }
}
