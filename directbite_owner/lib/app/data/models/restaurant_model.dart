import 'package:latlong2/latlong.dart';

import 'model_utils.dart';

class RestaurantModel {
  const RestaurantModel({
    required this.id,
    this.ownerId,
    required this.name,
    required this.slug,
    required this.cuisines,
    required this.rating,
    required this.reviewCount,
    required this.etaMin,
    required this.etaMax,
    required this.deliveryFee,
    required this.minOrder,
    required this.status,
    required this.verified,
    required this.image,
    required this.alt,
    this.offer,
    required this.priceTier,
    required this.zones,
    required this.closesAt,
    this.opensAt,
    this.platformStatus = 'active',
    this.statusReason,
    this.place,
    this.taxPercent = 16,
  });

  final String id;
  final String? ownerId;
  final String name;
  final String slug;
  final List<String> cuisines;
  final double rating;
  final int reviewCount;
  final int etaMin;
  final int etaMax;
  final int deliveryFee;
  final int minOrder;
  final String status; // open | busy | closed
  final bool verified;
  final String image;
  final String alt;
  final String? offer;
  final int priceTier;
  final List<String> zones;
  final String closesAt;
  final String? opensAt;
  final String
  platformStatus; // pending | active | paused | cancelled (set by the admin)
  final String? statusReason;

  /// Where it is on the map. Older restaurants may have none.
  final LatLng? place;

  /// GST added to each order, in whole percent.
  final int taxPercent;

  factory RestaurantModel.fromMap(Map<String, dynamic> m) => RestaurantModel(
    id: m['id'] as String,
    ownerId: m['owner_id'] as String?,
    name: m['name'] as String,
    slug: m['slug'] as String,
    cuisines: asStringList(m['cuisines']),
    rating: asDouble(m['rating']),
    reviewCount: asInt(m['review_count']),
    etaMin: asInt(m['eta_min']),
    etaMax: asInt(m['eta_max']),
    deliveryFee: asInt(m['delivery_fee']),
    minOrder: asInt(m['min_order']),
    status: (m['status'] as String?) ?? 'open',
    verified: (m['verified'] as bool?) ?? false,
    image: (m['image'] as String?) ?? '',
    alt: (m['alt'] as String?) ?? '',
    offer: m['offer'] as String?,
    priceTier: asInt(m['price_tier'], 2),
    zones: asStringList(m['zones']),
    closesAt: (m['closes_at'] as String?) ?? '',
    opensAt: m['opens_at'] as String?,
    platformStatus: (m['platform_status'] as String?) ?? 'active',
    statusReason: m['status_reason'] as String?,
    place: asPlace(m['lat'], m['lng']),
    taxPercent: asInt(m['tax_percent'], 16),
  );
}
