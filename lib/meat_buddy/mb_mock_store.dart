import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:flutter/foundation.dart';

/// In-memory mock store for MeatBuddy Seller module.
class MbMockStore extends ChangeNotifier {
  MbMockStore._();
  static final MbMockStore instance = MbMockStore._();

  final MbSellerProfile profile = const MbSellerProfile(
    farmName: 'Ibri Heritage Livestock & Abattoir',
    ownerName: 'Hamed Al Kalbani',
    region: 'Ibri, Ad Dhahirah · Oman',
    phone: '+968 9123 4567',
    municipalityPermit: 'OM-MUN-ABT-2026-441',
    vetLicense: 'MOH-VET-IBRI-9144',
    rating: 4.9,
  );

  final List<MbAnimalListing> _listings = [
    const MbAnimalListing(
      id: 'mb-101',
      category: 'cow',
      categoryName: 'Local Cow',
      title: 'Omani Dhofari Bull (Share Lock)',
      animalTag: 'MB-COW-4091',
      origin: 'Ibri Livestock Farm · Ad Dhahirah',
      weightKg: 320,
      yieldKg: 168,
      priceOmr: 560.000,
      slaughterDate: '08 Dec 2026, 05:30 AM',
      imageUrl:
          'https://images.unsplash.com/photo-1570042225831-d98fa7577f1e?w=600&q=80',
      description:
          'Grass-fed Omani bull split into 7 equal shares. Municipal vet inspected with cold-chain vacuum packaging.',
      status: 'open',
      isOpen: true,
      slots: 7,
      joinedCount: 5,
      passportTag: 'PP-MB-2026-4091',
      vetRef: 'MOH-VET-IBRI-4091',
      shares: [
        MbShareTier(label: '1/7 Share', fraction: 0.143, priceOmr: 80.000, kg: 24.0),
        MbShareTier(label: '2/7 Share', fraction: 0.286, priceOmr: 160.000, kg: 48.0),
        MbShareTier(label: 'Full Animal', fraction: 1.0, priceOmr: 560.000, kg: 168.0),
      ],
    ),
    const MbAnimalListing(
      id: 'mb-102',
      category: 'goat',
      categoryName: 'Mountain Goat',
      title: 'Jabal Akhdar Mountain Goat',
      animalTag: 'MB-GOAT-2180',
      origin: 'Nizwa Pastures · Ad Dakhiliyah',
      weightKg: 38,
      yieldKg: 20,
      priceOmr: 112.000,
      slaughterDate: '07 Dec 2026, 06:00 AM',
      imageUrl:
          'https://images.unsplash.com/photo-1524024973431-2ad916746881?w=600&q=80',
      description:
          'Free-grazing Omani mountain goat. Available as half or full carcass share with Halal Zabihah certificate.',
      status: 'funded',
      isOpen: true,
      slots: 2,
      joinedCount: 2,
      passportTag: 'PP-MB-2026-2180',
      vetRef: 'MOH-VET-NZ-2180',
      shares: [
        MbShareTier(label: '1/2 Share', fraction: 0.5, priceOmr: 56.000, kg: 10.0),
        MbShareTier(label: 'Full Goat', fraction: 1.0, priceOmr: 112.000, kg: 20.0),
      ],
    ),
    const MbAnimalListing(
      id: 'mb-103',
      category: 'camel',
      categoryName: 'Omani Camel',
      title: 'Young Salalah Camel (7-Share)',
      animalTag: 'MB-CML-8812',
      origin: 'Salalah Pastures · Dhofar',
      weightKg: 390,
      yieldKg: 210,
      priceOmr: 665.000,
      slaughterDate: '09 Dec 2026, 05:00 AM',
      imageUrl:
          'https://images.unsplash.com/photo-1548543604-a87c9906fdce?w=600&q=80',
      description:
          'Prime young Dhofari camel, pasture raised. Portion-packed in 2°C chilled boxes.',
      status: 'open',
      isOpen: true,
      slots: 7,
      joinedCount: 4,
      passportTag: 'PP-MB-2026-8812',
      vetRef: 'MOH-VET-DH-8812',
      shares: [
        MbShareTier(label: '1/7 Share', fraction: 0.143, priceOmr: 95.000, kg: 30.0),
        MbShareTier(label: 'Full Camel', fraction: 1.0, priceOmr: 665.000, kg: 210.0),
      ],
    ),
    const MbAnimalListing(
      id: 'mb-104',
      category: 'lamb',
      categoryName: 'Omani Lamb',
      title: 'Ibri Grass-Fed Lamb',
      animalTag: 'MB-LMB-3304',
      origin: 'Ibri Livestock Farm · Ad Dhahirah',
      weightKg: 32,
      yieldKg: 17,
      priceOmr: 84.000,
      slaughterDate: '05 Dec 2026, 05:45 AM',
      imageUrl:
          'https://images.unsplash.com/photo-1484557052118-f32bd25b45b5?w=600&q=80',
      description:
          'Tender local Omani lamb, custom butcher cuts and cold-chain delivered.',
      status: 'completed',
      isOpen: false,
      slots: 2,
      joinedCount: 2,
      passportTag: 'PP-MB-2026-3304',
      vetRef: 'MOH-VET-IBRI-3304',
      shares: [
        MbShareTier(label: '1/2 Share', fraction: 0.5, priceOmr: 42.000, kg: 8.5),
        MbShareTier(label: 'Full Lamb', fraction: 1.0, priceOmr: 84.000, kg: 17.0),
      ],
    ),
  ];

  final List<MbBookingOrder> _orders = [
    const MbBookingOrder(
      id: 'ord-501',
      orderCode: 'MB-2026-0501',
      listingId: 'mb-101',
      animalTitle: 'Omani Dhofari Bull (Share Lock)',
      animalTag: 'MB-COW-4091',
      passportTag: 'PP-MB-2026-4091',
      customerName: 'Salim Al Harthi',
      customerPhone: '+968 9944 1122',
      deliveryAddress: 'Al Khoudh, Seeb · Muscat',
      shareLabel: '1/7 Share',
      kg: 24.0,
      amountOmr: 80.000,
      escrowStatus: 'held',
      status: MbOrderStatus.escrowHeld,
      coldChainTemp: '2.3°C',
      slaughterDate: '08 Dec 2026, 05:30 AM',
      createdAt: '06 Dec, 09:20 AM',
    ),
    const MbBookingOrder(
      id: 'ord-502',
      orderCode: 'MB-2026-0498',
      listingId: 'mb-102',
      animalTitle: 'Jabal Akhdar Mountain Goat',
      animalTag: 'MB-GOAT-2180',
      passportTag: 'PP-MB-2026-2180',
      customerName: 'Amina Al Riyami',
      customerPhone: '+968 9821 3344',
      deliveryAddress: 'Qurum Heights · Muscat',
      shareLabel: '1/2 Share',
      kg: 10.0,
      amountOmr: 56.000,
      escrowStatus: 'held',
      status: MbOrderStatus.slaughterScheduled,
      coldChainTemp: '2.1°C',
      slaughterDate: '07 Dec 2026, 06:00 AM',
      createdAt: '05 Dec, 04:10 PM',
    ),
    const MbBookingOrder(
      id: 'ord-503',
      orderCode: 'MB-2026-0489',
      listingId: 'mb-103',
      animalTitle: 'Young Salalah Camel (7-Share)',
      animalTag: 'MB-CML-8812',
      passportTag: 'PP-MB-2026-8812',
      customerName: 'Khalid Al Balushi',
      customerPhone: '+968 9512 8899',
      deliveryAddress: 'Bawshar · Muscat',
      shareLabel: '1/7 Share',
      kg: 30.0,
      amountOmr: 95.000,
      escrowStatus: 'held',
      status: MbOrderStatus.coldChainDispatch,
      coldChainTemp: '2.0°C',
      slaughterDate: '06 Dec 2026, 05:00 AM',
      createdAt: '04 Dec, 11:45 AM',
    ),
    const MbBookingOrder(
      id: 'ord-504',
      orderCode: 'MB-2026-0472',
      listingId: 'mb-104',
      animalTitle: 'Ibri Grass-Fed Lamb',
      animalTag: 'MB-LMB-3304',
      passportTag: 'PP-MB-2026-3304',
      customerName: 'Nasser Al Mamari',
      customerPhone: '+968 9333 7711',
      deliveryAddress: 'Sohar Central · Al Batinah North',
      shareLabel: 'Full Lamb',
      kg: 17.0,
      amountOmr: 84.000,
      escrowStatus: 'released',
      status: MbOrderStatus.delivered,
      coldChainTemp: '2.2°C',
      slaughterDate: '05 Dec 2026, 05:45 AM',
      createdAt: '03 Dec, 02:30 PM',
    ),
  ];

  List<MbAnimalListing> get listings => List.unmodifiable(_listings);
  List<MbBookingOrder> get orders => List.unmodifiable(_orders);

  int get activeListingsCount => _listings.where((l) => l.isOpen).length;
  int get totalShareholdersCount =>
      _listings.fold<int>(0, (sum, l) => sum + l.joinedCount);

  int get actionNeededCount => _orders
      .where(
        (o) =>
            o.status == MbOrderStatus.escrowHeld ||
            o.status == MbOrderStatus.slaughterScheduled ||
            o.status == MbOrderStatus.halalProcessed,
      )
      .length;

  double get escrowHeldOmr => _orders
      .where((o) => !o.isEscrowReleased)
      .fold<double>(0.0, (sum, o) => sum + o.amountOmr);

  double get releasedEarningsOmr => _orders
      .where((o) => o.isEscrowReleased)
      .fold<double>(0.0, (sum, o) => sum + o.amountOmr);

  void toggleListingOpen(String id) {
    final idx = _listings.indexWhere((l) => l.id == id);
    if (idx == -1) return;
    final curr = _listings[idx];
    _listings[idx] = curr.copyWith(isOpen: !curr.isOpen);
    notifyListeners();
  }

  void saveListing(MbAnimalListing listing) {
    final idx = _listings.indexWhere((l) => l.id == listing.id);
    if (idx >= 0) {
      _listings[idx] = listing;
    } else {
      _listings.insert(0, listing);
    }
    notifyListeners();
  }

  void advanceOrderStatus(String orderId) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final curr = _orders[idx];
    MbOrderStatus nextStatus = curr.status;
    String nextEscrow = curr.escrowStatus;

    switch (curr.status) {
      case MbOrderStatus.escrowHeld:
        nextStatus = MbOrderStatus.slaughterScheduled;
        break;
      case MbOrderStatus.slaughterScheduled:
        nextStatus = MbOrderStatus.halalProcessed;
        break;
      case MbOrderStatus.halalProcessed:
        nextStatus = MbOrderStatus.coldChainDispatch;
        break;
      case MbOrderStatus.coldChainDispatch:
        nextStatus = MbOrderStatus.delivered;
        nextEscrow = 'released';
        break;
      case MbOrderStatus.delivered:
        return;
    }

    _orders[idx] = curr.copyWith(
      status: nextStatus,
      escrowStatus: nextEscrow,
    );
    notifyListeners();
  }
}

