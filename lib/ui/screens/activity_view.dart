import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import 'group_screen.dart';

class ActivityView extends StatefulWidget {
  const ActivityView({super.key});

  @override
  State<ActivityView> createState() => _ActivityViewState();
}

class _ActivityViewState extends State<ActivityView> {
  List<ActivityItem> _items = const [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _loading = true);
    try {
      final items = await AppScope.read(context).fetchActivity();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load activity.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = Layout.pagePadding(context);
    final filtered = switch (_filter) {
      'expense' => _items.where((i) => i.type == 'expense').toList(),
      'settlement' => _items.where((i) => i.type == 'settlement').toList(),
      _ => _items,
    };

    final days = <String, List<ActivityItem>>{};
    for (final item in filtered) {
      days.putIfAbsent(dayLabel(item.createdAt), () => []).add(item);
    }

    return RefreshIndicator(
      color: AppColors.mint,
      backgroundColor: AppColors.bgCard,
      onRefresh: () => _load(quiet: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 118),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Layout.maxContent),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'THE LEDGER',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.8,
                                  color: AppColors.inkDim,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Activity',
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontSize: 25,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -1,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GlassIconButton(
                          icon: Icons.refresh_rounded,
                          onTap: _loading ? null : () => _load(),
                          tooltip: 'Refresh',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Reveal(
                    delay: const Duration(milliseconds: 60),
                    child: SegmentedGlass<String>(
                      options: const [
                        SegmentOption(value: 'all', label: 'Everything'),
                        SegmentOption(value: 'expense', label: 'Expenses'),
                        SegmentOption(value: 'settlement', label: 'Settlements'),
                      ],
                      selected: _filter,
                      onChanged: (value) => setState(() => _filter = value),
                      compact: true,
                      height: 40,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 70),
                      child: LoadingView(),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: ErrorView(
                        message: _error!,
                        onRetry: () => _load(),
                      ),
                    )
                  else if (filtered.isEmpty)
                    EmptyState(
                      icon: Icons.hourglass_empty_rounded,
                      title: _items.isEmpty
                          ? 'A quiet ledger'
                          : 'Nothing here yet',
                      message: _items.isEmpty
                          ? 'Expenses, settlements and new friends all show up here.'
                          : 'Try another filter to see the rest of the story.',
                      actionLabel:
                          _items.isEmpty ? null : 'Show everything',
                      onAction: _items.isEmpty
                          ? null
                          : () => setState(() => _filter = 'all'),
                    )
                  else ...[
                    for (final entry in days.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 20, 2, 6),
                        child: Row(
                          children: [
                            Text(
                              entry.key.toUpperCase(),
                              style: AppText.label.copyWith(fontSize: 9.5),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                height: 1,
                                color: Colors.white.withValues(alpha: 0.06),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${entry.value.length} ${entry.value.length == 1 ? 'event' : 'events'}',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkFaint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Glass(
                        radius: 22,
                        blur: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < entry.value.length; i++)
                              Column(
                                children: [
                                  if (i > 0)
                                    const GlassDivider(opacity: 0.05),
                                  ActivityTile(
                                    item: entry.value[i],
                                    onTap: () => openGroup(
                                      context,
                                      entry.value[i].groupId,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        'That is the whole story so far.',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.inkFaint.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
