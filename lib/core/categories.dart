import 'package:flutter/material.dart';

import 'theme.dart';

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
    color: AppColors.coral,
  ),
  'stay': CategoryMeta(
    id: 'stay',
    label: 'Stay',
    icon: Icons.bed_rounded,
    color: AppColors.iris,
  ),
  'transport': CategoryMeta(
    id: 'transport',
    label: 'Transport',
    icon: Icons.directions_car_rounded,
    color: AppColors.sky,
  ),
  'activities': CategoryMeta(
    id: 'activities',
    label: 'Activities',
    icon: Icons.surfing_rounded,
    color: AppColors.amber,
  ),
  'groceries': CategoryMeta(
    id: 'groceries',
    label: 'Groceries',
    icon: Icons.shopping_basket_rounded,
    color: AppColors.mint,
  ),
  'shopping': CategoryMeta(
    id: 'shopping',
    label: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    color: AppColors.rose,
  ),
  'rent': CategoryMeta(
    id: 'rent',
    label: 'Rent',
    icon: Icons.home_work_rounded,
    color: AppColors.violet,
  ),
  'utilities': CategoryMeta(
    id: 'utilities',
    label: 'Utilities',
    icon: Icons.bolt_rounded,
    color: AppColors.amber,
  ),
  'household': CategoryMeta(
    id: 'household',
    label: 'Household',
    icon: Icons.cleaning_services_rounded,
    color: AppColors.sky,
  ),
  'entertainment': CategoryMeta(
    id: 'entertainment',
    label: 'Entertainment',
    icon: Icons.movie_rounded,
    color: AppColors.coral,
  ),
  'health': CategoryMeta(
    id: 'health',
    label: 'Health',
    icon: Icons.favorite_rounded,
    color: AppColors.rose,
  ),
  'other': CategoryMeta(
    id: 'other',
    label: 'Other',
    icon: Icons.receipt_long_rounded,
    color: AppColors.inkDim,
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
