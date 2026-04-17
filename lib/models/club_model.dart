import 'package:cloud_firestore/cloud_firestore.dart';

class ClubModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final String? logoUrl;
  final int maxSlots;
  final int currentMemberCount;

  const ClubModel({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.logoUrl,
    required this.maxSlots,
    this.currentMemberCount = 0,
  });

  bool get isFull => currentMemberCount >= maxSlots;
  int get remainingSlots => maxSlots - currentMemberCount;

  factory ClubModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ClubModel(
      id:                 doc.id,
      name:               d['name']               ?? '',
      description:        d['description']        ?? '',
      category:           d['category']           ?? '',
      logoUrl:            d['logoUrl'],
      maxSlots:           d['maxSlots']           ?? 50,
      currentMemberCount: d['currentMemberCount'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name':               name,
    'description':        description,
    'category':           category,
    'logoUrl':            logoUrl,
    'maxSlots':           maxSlots,
    'currentMemberCount': currentMemberCount,
  };

  ClubModel copyWith({
    String? name,
    String? description,
    String? category,
    String? logoUrl,
    int? maxSlots,
    int? currentMemberCount,
  }) => ClubModel(
    id:                 id,
    name:               name               ?? this.name,
    description:        description        ?? this.description,
    category:           category           ?? this.category,
    logoUrl:            logoUrl            ?? this.logoUrl,
    maxSlots:           maxSlots           ?? this.maxSlots,
    currentMemberCount: currentMemberCount ?? this.currentMemberCount,
  );
}
