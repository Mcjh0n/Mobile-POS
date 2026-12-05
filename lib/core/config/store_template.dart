enum StoreTemplate {
  generalRetail(
    'general_retail',
    defaultLowStockLevel: 5,
    showCustomerNote: false,
    categories: [
      'Clothing',
      'Electronics',
      'Food and Beverages',
      'Home and Kitchen',
      'Personal Care',
      'Others',
    ],
  ),
  autoMotorParts(
    'auto_motor_parts',
    defaultLowStockLevel: 5,
    showCustomerNote: true,
    categories: defaultMotorPartsCategories,
  ),
  hardware(
    'hardware',
    defaultLowStockLevel: 3,
    showCustomerNote: false,
    categories: [
      'Hand Tools',
      'Power Tools',
      'Electrical',
      'Plumbing',
      'Paint',
      'Fasteners',
      'Safety',
      'Others',
    ],
  ),
  schoolOffice(
    'school_office',
    defaultLowStockLevel: 10,
    showCustomerNote: false,
    categories: [
      'Paper',
      'Writing',
      'Organization',
      'Art Supplies',
      'Printing',
      'Office Equipment',
      'Others',
    ],
  ),
  mobileAccessories(
    'mobile_accessories',
    defaultLowStockLevel: 5,
    showCustomerNote: false,
    categories: [
      'Chargers',
      'Cables',
      'Cases',
      'Screen Protectors',
      'Audio',
      'Power Banks',
      'Others',
    ],
  );

  const StoreTemplate(
    this.id, {
    required this.defaultLowStockLevel,
    required this.showCustomerNote,
    required this.categories,
  });

  final String id;
  final int defaultLowStockLevel;
  final bool showCustomerNote;
  final List<String> categories;

  static StoreTemplate fromId(String id) => StoreTemplate.values.firstWhere(
    (template) => template.id == id,
    orElse: () => StoreTemplate.autoMotorParts,
  );
}

const defaultMotorPartsCategories = [
  'Engine',
  'Transmission and Drive',
  'Brakes',
  'Tires and Wheels',
  'Electrical and Battery',
  'Lights and Bulbs',
  'Suspension',
  'Filters',
  'Oils and Lubricants',
  'Body and Frame',
  'Cables and Controls',
  'Accessories',
  'Tools',
  'Others',
];
