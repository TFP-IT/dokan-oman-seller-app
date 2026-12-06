class MbShareTier {
  final String label;
  final double fraction;
  final double priceOmr;
  final double kg;

  const MbShareTier({
    required this.label,
    required this.fraction,
    required this.priceOmr,
    required this.kg,
  });
}

class MbAnimalListing {
  final String id;
  final String category; // goat, lamb, camel, cow
  final String categoryName;
  final String title;
  final String animalTag;
  final String origin;
  final double weightKg;
  final double yieldKg;
  final double priceOmr;
  final String slaughterDate;
  final String imageUrl;
  final String description;
  final String status; // open, funded, slaughtered, completed
  final bool isOpen;
  final int slots;
  final int joinedCount;
  final String passportTag;
  final bool isColdChain;
  final String vetRef;
  final List<MbShareTier> shares;

  const MbAnimalListing({
    required this.id,
    required this.category,
    required this.categoryName,
    required this.title,
    required this.animalTag,
    required this.origin,
    required this.weightKg,
    required this.yieldKg,
    required this.priceOmr,
    required this.slaughterDate,
    required this.imageUrl,
    required this.description,
    required this.status,
    required this.isOpen,
    required this.slots,
    required this.joinedCount,
    required this.passportTag,
    this.isColdChain = true,
    this.vetRef = 'MOH-VET-OM-2026',
    this.shares = const [],
  });

  int get fundedPercent =>
      slots <= 0 ? 0 : ((joinedCount / slots) * 100).round().clamp(0, 100);

  MbAnimalListing copyWith({
    String? category,
    String? categoryName,
    String? title,
    String? animalTag,
    String? origin,
    double? weightKg,
    double? yieldKg,
    double? priceOmr,
    String? slaughterDate,
    String? imageUrl,
    String? description,
    String? status,
    bool? isOpen,
    int? slots,
    int? joinedCount,
    String? passportTag,
    bool? isColdChain,
    String? vetRef,
    List<MbShareTier>? shares,
  }) {
    return MbAnimalListing(
      id: id,
      category: category ?? this.category,
      categoryName: categoryName ?? this.categoryName,
      title: title ?? this.title,
      animalTag: animalTag ?? this.animalTag,
      origin: origin ?? this.origin,
      weightKg: weightKg ?? this.weightKg,
      yieldKg: yieldKg ?? this.yieldKg,
      priceOmr: priceOmr ?? this.priceOmr,
      slaughterDate: slaughterDate ?? this.slaughterDate,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
      status: status ?? this.status,
      isOpen: isOpen ?? this.isOpen,
      slots: slots ?? this.slots,
      joinedCount: joinedCount ?? this.joinedCount,
      passportTag: passportTag ?? this.passportTag,
      isColdChain: isColdChain ?? this.isColdChain,
      vetRef: vetRef ?? this.vetRef,
      shares: shares ?? this.shares,
    );
  }
}

enum MbOrderStatus {
  escrowHeld,
  slaughterScheduled,
  halalProcessed,
  coldChainDispatch,
  delivered,
}

class MbBookingOrder {
  final String id;
  final String orderCode;
  final String listingId;
  final String animalTitle;
  final String animalTag;
  final String passportTag;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final String shareLabel;
  final double kg;
  final double amountOmr;
  final String escrowStatus; // held | released
  final MbOrderStatus status;
  final String coldChainTemp;
  final String slaughterDate;
  final String createdAt;

  const MbBookingOrder({
    required this.id,
    required this.orderCode,
    required this.listingId,
    required this.animalTitle,
    required this.animalTag,
    required this.passportTag,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.shareLabel,
    required this.kg,
    required this.amountOmr,
    required this.escrowStatus,
    required this.status,
    required this.coldChainTemp,
    required this.slaughterDate,
    required this.createdAt,
  });

  bool get isEscrowReleased => escrowStatus == 'released';

  String get statusLabel {
    switch (status) {
      case MbOrderStatus.escrowHeld:
        return 'Escrow Held';
      case MbOrderStatus.slaughterScheduled:
        return 'Slaughter Scheduled';
      case MbOrderStatus.halalProcessed:
        return 'Halal Processed';
      case MbOrderStatus.coldChainDispatch:
        return 'Cold-Chain Transit';
      case MbOrderStatus.delivered:
        return 'Delivered';
    }
  }

  String? get nextActionLabel {
    switch (status) {
      case MbOrderStatus.escrowHeld:
        return 'Confirm Slaughter Slot';
      case MbOrderStatus.slaughterScheduled:
        return 'Mark Halal Processed';
      case MbOrderStatus.halalProcessed:
        return 'Dispatch Cold-Chain';
      case MbOrderStatus.coldChainDispatch:
        return 'Mark Delivered';
      case MbOrderStatus.delivered:
        return null;
    }
  }

  MbBookingOrder copyWith({
    MbOrderStatus? status,
    String? escrowStatus,
    String? coldChainTemp,
  }) {
    return MbBookingOrder(
      id: id,
      orderCode: orderCode,
      listingId: listingId,
      animalTitle: animalTitle,
      animalTag: animalTag,
      passportTag: passportTag,
      customerName: customerName,
      customerPhone: customerPhone,
      deliveryAddress: deliveryAddress,
      shareLabel: shareLabel,
      kg: kg,
      amountOmr: amountOmr,
      escrowStatus: escrowStatus ?? this.escrowStatus,
      status: status ?? this.status,
      coldChainTemp: coldChainTemp ?? this.coldChainTemp,
      slaughterDate: slaughterDate,
      createdAt: createdAt,
    );
  }
}

class MbSellerProfile {
  final String farmName;
  final String ownerName;
  final String region;
  final String phone;
  final String municipalityPermit;
  final String vetLicense;
  final double rating;

  const MbSellerProfile({
    required this.farmName,
    required this.ownerName,
    required this.region,
    required this.phone,
    required this.municipalityPermit,
    required this.vetLicense,
    required this.rating,
  });
}

