/// Ready-made packing lists the user can add in one tap.
class PackingTemplate {
  const PackingTemplate(this.name, this.emoji, this.items);

  final String name;
  final String emoji;

  /// category -> items
  final Map<String, List<String>> items;
}

const packingTemplates = <PackingTemplate>[
  PackingTemplate('Essentials', '🎒', {
    'Documents': [
      'Passport / ID',
      'Tickets & boarding passes',
      'Travel insurance',
      'Hotel bookings',
    ],
    'Money': ['Cards', 'Some local cash'],
    'Tech': ['Phone', 'Charger', 'Power bank', 'Travel adapter', 'Headphones'],
    'Toiletries': ['Toothbrush & paste', 'Deodorant', 'Sunscreen', 'Medicines'],
  }),
  PackingTemplate('Beach', '🏖️', {
    'Clothes': ['Swimwear', 'Flip-flops', 'Sun hat', 'Light shirts'],
    'Gear': [
      'Sunglasses',
      'Beach towel',
      'Reusable water bottle',
      'After-sun lotion',
    ],
  }),
  PackingTemplate('Mountains', '🏔️', {
    'Clothes': [
      'Warm jacket',
      'Thermals',
      'Hiking boots',
      'Woollen socks',
      'Gloves & beanie',
    ],
    'Gear': [
      'Daypack',
      'Headlamp',
      'First-aid kit',
      'Trekking poles',
      'Snacks',
    ],
  }),
  PackingTemplate('City break', '🏙️', {
    'Clothes': [
      'Comfortable walking shoes',
      'One smart outfit',
      'Light rain jacket',
    ],
    'Gear': ['Tote bag', 'Offline maps downloaded', 'Metro card'],
  }),
  PackingTemplate('Business', '💼', {
    'Work': [
      'Laptop & charger',
      'Business cards',
      'Notebook & pen',
      'Presentation backup',
    ],
    'Clothes': ['Formal outfit', 'Formal shoes', 'Iron-free shirts'],
  }),
];
