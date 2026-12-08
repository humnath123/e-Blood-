import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../services/auth_state.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';

class GamificationLeaderboardScreen extends StatefulWidget {
  const GamificationLeaderboardScreen({super.key});

  @override
  State<GamificationLeaderboardScreen> createState() =>
      _GamificationLeaderboardScreenState();
}

class _GamificationLeaderboardScreenState
    extends State<GamificationLeaderboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<RewardModel> _rewards = const [];
  List<DonationRecord> _donations = const [];
  List<Map<String, dynamic>> _badges = const [];
  List<Map<String, dynamic>> _earnedBadges = const [];
  List<Map<String, dynamic>> _achievements = const [];
  List<Map<String, dynamic>> _monthlyLeaders = const [];
  List<Map<String, dynamic>> _allTimeLeaders = const [];
  List<PromoCodeModel> _promoCodes = const [];
  bool _monthlyMode = true;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<EBloodApi>();
    try {
      final results = await Future.wait([
        api.getRewards().catchError((_) => <RewardModel>[]),
        api.getDonations().catchError((_) => <DonationRecord>[]),
        api.getBadges().catchError((_) => <Map<String, dynamic>>[]),
        api.getEarnedBadges().catchError((_) => <Map<String, dynamic>>[]),
        api.getAchievements().catchError((_) => <Map<String, dynamic>>[]),
        api.getMonthlyLeaderboard().catchError((_) => <Map<String, dynamic>>[]),
        api.getAllTimeLeaderboard().catchError((_) => <Map<String, dynamic>>[]),
        api.getMyPromoCodes().catchError((_) => <PromoCodeModel>[]),
      ]);
      if (mounted) {
        setState(() {
          _rewards = results[0] as List<RewardModel>;
          _donations = results[1] as List<DonationRecord>;
          _badges = results[2] as List<Map<String, dynamic>>;
          _earnedBadges = results[3] as List<Map<String, dynamic>>;
          _achievements = results[4] as List<Map<String, dynamic>>;
          _monthlyLeaders = results[5] as List<Map<String, dynamic>>;
          _allTimeLeaders = results[6] as List<Map<String, dynamic>>;
          _promoCodes = results[7] as List<PromoCodeModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load milestones: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _claim(RewardModel reward) async {
    try {
      await context.read<EBloodApi>().claimReward(reward.rewardId);
      if (mounted) {
        await SuccessAnimationDialog.show(
          context,
          title: 'Reward Claimed',
          message: 'You unlocked ${reward.name}!',
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user;
    final completed =
        _donations.where((d) => d.status.toUpperCase() == 'COMPLETED').length;
    final total = user?.totalDonations ?? completed;
    final earnedIds = _earnedBadges
        .map((b) => (b['id'] ?? b['badgeId'] ?? b['code'] ?? b['name']).toString())
        .toSet();
    final leaders = _monthlyMode ? _monthlyLeaders : _allTimeLeaders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Badges, Leaderboards & Rewards'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppTheme.crimson,
          indicatorColor: AppTheme.crimson,
          tabs: const [
            Tab(text: 'Badges'),
            Tab(text: 'Leaderboards'),
            Tab(text: 'Milestones'),
          ],
        ),
      ),
      body: _loading
          ? const AppLoadingView(shimmer: true)
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: AppErrorBanner(message: _error!, onRetry: _load),
                )
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    // 1. Badges & Achievements
                    RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          DashboardCard(
                            darkNavy: true,
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.royalGradient,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.military_tech_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$total Completed Donations',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${_earnedBadges.length} badges earned • Up to ${total * 3} lives saved',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const SectionHeader(title: 'Donor Badges'),
                          const SizedBox(height: 10),
                          if (_badges.isEmpty && _earnedBadges.isEmpty)
                            const EmptyStateWidget(
                              icon: Icons.workspace_premium_outlined,
                              title: 'No Badges Unlocked Yet',
                              subtitle:
                                  'Complete verified donations or emergency responses to earn donor badges.',
                            )
                          else
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: (_badges.isNotEmpty
                                      ? _badges
                                      : _earnedBadges)
                                  .length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 1.15,
                              ),
                              itemBuilder: (_, idx) {
                                final b = (_badges.isNotEmpty
                                        ? _badges
                                        : _earnedBadges)[idx];
                                final bid = (b['id'] ??
                                        b['badgeId'] ??
                                        b['code'] ??
                                        b['name'])
                                    .toString();
                                final unlocked = b['earned'] == true ||
                                    earnedIds.contains(bid);
                                return AnimatedStaggerEntrance(
                                  index: idx,
                                  child: DashboardCard(
                                    softRed: unlocked,
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          unlocked
                                              ? Icons.verified_rounded
                                              : Icons.lock_outline_rounded,
                                          size: 32,
                                          color: unlocked
                                              ? AppTheme.crimson
                                              : AppTheme.muted,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          (b['name'] ?? b['title'] ?? 'Badge')
                                              .toString(),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          (b['description'] ??
                                                  (unlocked
                                                      ? 'Unlocked'
                                                      : 'Keep donating'))
                                              .toString(),
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          if (_achievements.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const SectionHeader(title: 'Achievements'),
                            const SizedBox(height: 8),
                            ..._achievements.map(
                              (a) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: DashboardCard(
                                  padding: const EdgeInsets.all(12),
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.emoji_events_rounded,
                                      color: AppTheme.gold,
                                    ),
                                    title: Text(
                                      (a['name'] ?? a['title'] ?? 'Achievement')
                                          .toString(),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                    subtitle: Text(
                                      (a['description'] ?? '').toString(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 2. Monthly & All-Time Leaderboards
                    RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                  value: true, label: Text('Monthly Top')),
                              ButtonSegment(
                                  value: false, label: Text('All-Time Heroes')),
                            ],
                            selected: {_monthlyMode},
                            onSelectionChanged: (s) =>
                                setState(() => _monthlyMode = s.first),
                          ),
                          const SizedBox(height: 14),
                          if (leaders.isEmpty)
                            const EmptyStateWidget(
                              icon: Icons.leaderboard_outlined,
                              title: 'No Leaderboard Data Yet',
                              subtitle:
                                  'Top blood donors across Nepal will appear here.',
                            )
                          else
                            ...List.generate(leaders.length, (idx) {
                              final row = leaders[idx];
                              final rank = idx + 1;
                              final bgColor = rank == 1
                                  ? AppTheme.gold
                                  : rank == 2
                                      ? AppTheme.muted
                                      : rank == 3
                                          ? AppTheme.crimson
                                          : AppTheme.navySoft;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: AnimatedStaggerEntrance(
                                  index: idx,
                                  child: DashboardCard(
                                    padding: const EdgeInsets.all(12),
                                    child: ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: CircleAvatar(
                                        backgroundColor: bgColor,
                                        foregroundColor: rank <= 3
                                            ? Colors.white
                                            : AppTheme.navy,
                                        child: Text(
                                          '#$rank',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        (row['fullName'] ??
                                                row['full_name'] ??
                                                row['name'] ??
                                                'Donor')
                                            .toString(),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                      subtitle: Text(
                                        '${row['bloodGroup'] ?? row['blood_group'] ?? '-'} • ${row['district'] ?? 'Nepal'}',
                                      ),
                                      trailing: Text(
                                        '${row['totalDonations'] ?? row['donations'] ?? row['score'] ?? 0} pts',
                                        style: const TextStyle(
                                          color: AppTheme.crimson,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),

                    // 3. Milestones & Rewards + Promo Codes
                    RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const SectionHeader(title: 'Achievement Tiers'),
                          const SizedBox(height: 10),
                          if (_rewards.isEmpty)
                            const EmptyStateWidget(
                              icon: Icons.emoji_events_outlined,
                              title: 'No Tiers Configured',
                              subtitle:
                                  'Complete verified donations to unlock donor badges and rewards.',
                            )
                          else
                            ..._rewards.map((r) {
                              final progress =
                                  (total / r.donationsRequired).clamp(0.0, 1.0);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: DashboardCard(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            r.claimed
                                                ? Icons.verified_rounded
                                                : r.earned
                                                    ? Icons.card_giftcard_rounded
                                                    : Icons.lock_outline_rounded,
                                            color: r.earned || r.claimed
                                                ? AppTheme.gold
                                                : AppTheme.muted,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              r.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${r.donationsRequired} donations',
                                            style: const TextStyle(
                                              color: AppTheme.muted,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (r.description != null) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          r.description!,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.muted,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(5),
                                        child: LinearProgressIndicator(
                                          value: progress,
                                          minHeight: 7,
                                          backgroundColor: AppTheme.ivory,
                                          color: r.claimed
                                              ? AppTheme.success
                                              : AppTheme.crimson,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          if (r.claimed)
                                            const StatusBadge(status: 'CLAIMED')
                                          else if (r.earned)
                                            AppButton(
                                              label: 'Claim Reward',
                                              fullWidth: false,
                                              height: 40,
                                              onPressed: () => _claim(r),
                                            )
                                          else
                                            const StatusBadge(status: 'LOCKED'),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          if (_promoCodes.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const SectionHeader(title: 'My Partner Promo Codes'),
                            const SizedBox(height: 8),
                            ..._promoCodes.map(
                              (p) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: DashboardCard(
                                  softRed: true,
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.code,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 16,
                                                color: AppTheme.crimson,
                                              ),
                                            ),
                                            Text(
                                              '${p.title ?? 'Partner Reward'} • ${p.discount ?? ''}',
                                              style: const TextStyle(
                                                  fontSize: 12.5),
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusBadge(status: p.status),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
