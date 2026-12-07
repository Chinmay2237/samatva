import 'package:flutter/material.dart';

/// Category metadata shared by expenses, activity and insights.
class CategoryMeta {
  const CategoryMeta({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
}

const categories = <String, CategoryMeta>{
  'food': CategoryMeta(
    id: 'food',
    label: 'Food & drinks',
    icon: Icons.restaurant_rounded,
    color: Color(0xFF0098FF),
  ),
  'stay': CategoryMeta(
    id: 'stay',
    label: 'Stay',
    icon: Icons.bed_rounded,
    color: Color(0xFFD4D4D4),
  ),
  'transport': CategoryMeta(
    id: 'transport',
    label: 'Transport',
    icon: Icons.directions_car_rounded,
    color: Color(0xFF858585),
  ),
  'activities': CategoryMeta(
    id: 'activities',
    label: 'Activities',
    icon: Icons.surfing_rounded,
    color: Color(0xFF569CD6),
  ),
  'groceries': CategoryMeta(
    id: 'groceries',
    label: 'Groceries',
    icon: Icons.shopping_basket_rounded,
    color: Color(0xFF4EC9B0),
  ),
  'shopping': CategoryMeta(
    id: 'shopping',
    label: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFF6B6B6B),
  ),
  'rent': CategoryMeta(
    id: 'rent',
    label: 'Rent',
    icon: Icons.home_work_rounded,
    color: Color(0xFF3C3C3C),
  ),
  'utilities': CategoryMeta(
    id: 'utilities',
    label: 'Utilities',
    icon: Icons.bolt_rounded,
    color: Color(0xFF2D2D2D),
  ),
  'household': CategoryMeta(
    id: 'household',
    label: 'Household',
    icon: Icons.cleaning_services_rounded,
    color: Color(0xFF858585),
  ),
  'entertainment': CategoryMeta(
    id: 'entertainment',
    label: 'Entertainment',
    icon: Icons.movie_rounded,
    color: Color(0xFF569CD6),
  ),
  'health': CategoryMeta(
    id: 'health',
    label: 'Health',
    icon: Icons.favorite_rounded,
    color: Color(0xFF4EC9B0),
  ),
  'other': CategoryMeta(
    id: 'other',
    label: 'Other',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFF3C3C3C),
  ),
};

CategoryMeta categoryOf(String id) => categories[id] ?? categories['other']!;

const tripEmojis = <String>[
  '✈️',
  '🏝️',
  '🏔️',
  '🚗',
  '🏡',
  '🥂',
  '🍜',
  '🎉',
  '⛺',
  '🚂',
  '🏖️',
  '🎿',
  '🌮',
  '🎸',
  '🌿',
  '💼',
  '🚴',
  '🐾',
  '🏕️',
  '🍕',
];
