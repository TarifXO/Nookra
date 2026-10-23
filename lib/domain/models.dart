import 'package:flutter/material.dart';

enum FurnitureKind { chair, sofa, lamp, table, vase, shelf }

class Product {
  const Product({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.priceMinor,
    required this.kind,
    required this.colorValue,
    this.stock = 12,
    this.compareAtMinor,
    this.imageUrl = '',
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.featured = false,
    this.active = true,
  });

  final String id,
      nameAr,
      nameEn,
      category,
      imageUrl,
      descriptionAr,
      descriptionEn;
  final int priceMinor, colorValue, stock;
  final int? compareAtMinor;
  final FurnitureKind kind;
  final bool featured, active;

  String name(bool ar) => ar ? nameAr : nameEn;
  String description(bool ar) => ar ? descriptionAr : descriptionEn;
  Color get color => Color(colorValue);

  Map<String, dynamic> toJson() => {
    'nameAr': nameAr,
    'nameEn': nameEn,
    'category': category,
    'priceMinor': priceMinor,
    'colorValue': colorValue,
    'stock': stock,
    'compareAtMinor': compareAtMinor,
    'kind': kind.name,
    'imageUrl': imageUrl,
    'descriptionAr': descriptionAr,
    'descriptionEn': descriptionEn,
    'featured': featured,
    'active': active,
  };

  factory Product.fromJson(String id, Map<String, dynamic> json) => Product(
    id: id,
    nameAr: json['nameAr'] as String? ?? '',
    nameEn: json['nameEn'] as String? ?? '',
    category: json['category'] as String? ?? 'decor',
    priceMinor: (json['priceMinor'] as num?)?.toInt() ?? 0,
    colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFB67A59,
    stock: (json['stock'] as num?)?.toInt() ?? 0,
    compareAtMinor: (json['compareAtMinor'] as num?)?.toInt(),
    kind: FurnitureKind.values.firstWhere(
      (kind) => kind.name == json['kind'],
      orElse: () => FurnitureKind.chair,
    ),
    imageUrl: json['imageUrl'] as String? ?? '',
    descriptionAr: json['descriptionAr'] as String? ?? '',
    descriptionEn: json['descriptionEn'] as String? ?? '',
    featured: json['featured'] == true,
    active: json['active'] != false,
  );
}

class CartLine {
  const CartLine(this.product, this.quantity);
  final Product product;
  final int quantity;
  int get totalMinor => product.priceMinor * quantity;
  Map<String, dynamic> toJson() => {
    'productId': product.id,
    'quantity': quantity,
  };
}

class DeliveryAddress {
  const DeliveryAddress({
    required this.name,
    required this.phone,
    required this.city,
    required this.street,
  });
  final String name, phone, city, street;
  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'phone': phone.trim(),
    'city': city.trim(),
    'street': street.trim(),
  };
  factory DeliveryAddress.fromJson(Map<String, dynamic> json) =>
      DeliveryAddress(
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        city: json['city'] as String? ?? '',
        street: json['street'] as String? ?? '',
      );
}

class StoreOrder {
  const StoreOrder({
    required this.id,
    required this.totalMinor,
    required this.createdAt,
    required this.items,
    required this.address,
    this.status = 'placed',
    this.userId = '',
    this.currency = 'EGP',
    this.subtotalMinor = 0,
    this.shippingMinor = 0,
    this.discountMinor = 0,
  });
  final String id, status, userId, currency;
  final int totalMinor, subtotalMinor, shippingMinor, discountMinor;
  final DateTime createdAt;
  final List<Map<String, dynamic>> items;
  final DeliveryAddress address;
  Map<String, dynamic> toJson() => {
    'id': id,
    'totalMinor': totalMinor,
    'status': status,
    'userId': userId,
    'currency': currency,
    'createdAt': createdAt.toIso8601String(),
    'subtotalMinor': subtotalMinor,
    'shippingMinor': shippingMinor,
    'discountMinor': discountMinor,
    'items': items,
    'address': address.toJson(),
  };
  factory StoreOrder.fromJson(String id, Map<String, dynamic> json) =>
      StoreOrder(
        id: id,
        totalMinor: (json['totalMinor'] as num?)?.toInt() ?? 0,
        subtotalMinor: (json['subtotalMinor'] as num?)?.toInt() ?? 0,
        shippingMinor: (json['shippingMinor'] as num?)?.toInt() ?? 0,
        discountMinor: (json['discountMinor'] as num?)?.toInt() ?? 0,
        status: json['status'] as String? ?? 'placed',
        currency: json['currency'] as String? ?? 'EGP',
        userId: json['userId'] as String? ?? '',
        createdAt:
            DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now(),
        items: (json['items'] as List? ?? [])
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList(),
        address: DeliveryAddress.fromJson(
          Map<String, dynamic>.from(json['address'] as Map? ?? {}),
        ),
      );
}

class CheckoutQuote {
  const CheckoutQuote(
    this.subtotalMinor,
    this.discountMinor,
    this.shippingMinor,
  );
  final int subtotalMinor, discountMinor, shippingMinor;
  int get totalMinor => subtotalMinor - discountMinor + shippingMinor;
}

CheckoutQuote quoteCart(List<CartLine> lines, String coupon) {
  final subtotal = lines.fold<int>(0, (sum, line) => sum + line.totalMinor);
  final discount = coupon.trim().toUpperCase() == 'WELCOME10'
      ? (subtotal * 10) ~/ 100
      : 0;
  final shipping = subtotal == 0 || subtotal - discount >= 150000 ? 0 : 6500;
  return CheckoutQuote(subtotal, discount, shipping);
}
