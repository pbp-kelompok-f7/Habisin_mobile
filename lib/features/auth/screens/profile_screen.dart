import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/auth/screens/edit_profile_screen.dart';
import 'package:habisin_mobile/features/auth/screens/welcome_screen.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/services/bookmarks_api.dart';
import 'package:habisin_mobile/features/saved_meals/models/saved_meal.dart';
import 'package:habisin_mobile/features/saved_meals/services/saved_meals_endpoints.dart';
import 'package:http/http.dart' as http;

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  bool loggingOut = false;
  int? _mealsMade;
  int? _portionsSaved;
  int? _bookmarksCount;
  List<int> _weeklyCounts = List<int>.filled(7, 0);

  @override
  void initState() {
    super.initState();
    _loadProfileStats();
  }

  DateTime get _currentWeekMonday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: today.weekday - 1));
  }

  String _formatWeekRange() {
    final monday = _currentWeekMonday;
    final sunday = monday.add(const Duration(days: 6));
    final start = '${monday.day} ${_months[monday.month - 1]}';
    final end = '${sunday.day} ${_months[sunday.month - 1]}';
    return '$start - $end';
  }

  List<int> _computeWeeklyActivity(List<SavedMeal> historyMeals) {
    final monday = _currentWeekMonday;
    final counts = List<int>.filled(7, 0);

    for (final meal in historyMeals) {
      final rawDate = meal.updatedAt ?? meal.createdAt;
      if (rawDate == null) continue;
      final local = rawDate.toLocal();
      final mealDate = DateTime(local.year, local.month, local.day);
      final dayIndex = mealDate.difference(monday).inDays;
      if (dayIndex >= 0 && dayIndex < 7) {
        counts[dayIndex]++;
      }
    }
    return counts;
  }

  void _applyOverview(SavedMealsOverview overview) {
    final history = overview.historyMeals;
    final metrics = overview.metrics;

    final mealsCount = metrics.recipesFinished > 0
        ? metrics.recipesFinished
        : history.length;
    final portionsCount = metrics.totalPortions > 0
        ? metrics.totalPortions
        : history.fold<int>(0, (sum, meal) => sum + meal.portionsSaved);

    _mealsMade = mealsCount;
    _portionsSaved = portionsCount;
    _weeklyCounts = _computeWeeklyActivity(history);
  }

  Future<void> _loadProfileStats() async {
    final auth = AuthService.instance;

    auth.fetchProfile().then((_) {
      if (mounted) setState(() {});
    }, onError: (_) {});

    final token = auth.token;
    if (token == null) {
      final sampleHistory = SavedMealsSampleData.initialHistoryMeals();
      final sampleOverview = SavedMealsOverview(
        savedMeals: SavedMealsSampleData.initialSavedMeals(),
        historyMeals: sampleHistory,
        metrics: SavedMealsMetrics.fromHistoryMeals(sampleHistory),
      );
      if (!mounted) return;
      setState(() {
        _bookmarksCount = 3;
        _applyOverview(sampleOverview);
      });
      return;
    }

    await Future.wait([
      _fetchBookmarksCount(token),
      _fetchSavedMealsOverview(auth),
    ]);
  }

  Future<void> _fetchBookmarksCount(String token) async {
    try {
      final categories = await BookmarksApi().categories(token);
      final uniqueIds =
          categories.expand((c) => c.recipes).map((r) => r.id).toSet();
      if (mounted) {
        setState(() => _bookmarksCount = uniqueIds.length);
      }
    } on Exception {
      return;
    }
  }

  Future<void> _fetchSavedMealsOverview(AuthService auth) async {
    try {
      final res = await http
          .get(
            auth.url(SavedMealsEndpoints.overview),
            headers: auth.headers,
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final json =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final overview = SavedMealsOverview.fromJson(json);
        if (mounted) {
          setState(() => _applyOverview(overview));
        }
      }
    } on Exception {
      return;
    }
  }

  Future<void> _handleLogout() async {
    if (loggingOut) return;
    setState(() => loggingOut = true);
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Future<void> _openEditProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
    if (mounted) {
      setState(() {});
      _loadProfileStats();
    }
  }

  Widget _buildAvatar(String displayName) {
    const primaryColor = Color(0xFF213D30);
    final auth = AuthService.instance;
    final initial =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';

    Widget fallbackInitial() => Center(
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: primaryColor,
            ),
          ),
        );

    final localBytes = auth.localPhotoBytes;
    if (localBytes != null) {
      return Image.memory(
        localBytes,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallbackInitial(),
      );
    }

    final remotePhoto = auth.photoUrl;
    if (remotePhoto != null && remotePhoto.isNotEmpty) {
      return Image.network(
        remotePhoto,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallbackInitial(),
      );
    }

    return fallbackInitial();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF213D30);
    const secondaryTextColor = Color(0xFF51685B);
    const backgroundColor = Color(0xFFFAF1E3);
    const accentOrange = Color(0xFFF59B47);
    const dangerRed = Color(0xFFD9383A);

    final auth = AuthService.instance;
    final displayName = (auth.name?.trim().isNotEmpty ?? false)
        ? auth.name!.trim()
        : 'Aditya Hamka';
    final displayEmail = (auth.email?.trim().isNotEmpty ?? false)
        ? auth.email!.trim()
        : 'aditya@mail.com';

    final mealsMadeValue = _mealsMade ?? auth.mealsMade;
    final portionsSavedValue = _portionsSaved ?? 0;
    final bookmarksValue = _bookmarksCount ?? 0;

    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayIndex = DateTime.now().weekday - 1;
    final maxCount = _weeklyCounts.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
                  child: SizedBox(
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () {
                              if (Navigator.canPop(context)) {
                                Navigator.pop(context);
                              }
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.chevron_left,
                                color: secondaryTextColor,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                        const Text(
                          'Profile',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: primaryColor,
                    onRefresh: _loadProfileStats,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 158,
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: SizedBox(
                                    height: 124,
                                    width: double.infinity,
                                    child: Image.asset(
                                      'assets/Photo.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        color: const Color(0xFF3E2C23),
                                        child: const Icon(
                                          Icons.restaurant_menu,
                                          color: Colors.white54,
                                          size: 40,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 16,
                                  child: Container(
                                    width: 72,
                                    height: 72,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFFE5ECE8),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 3,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _buildAvatar(displayName),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: primaryColor,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            displayEmail,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: secondaryTextColor,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  value: '$mealsMadeValue',
                                  label: 'Meals made',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatCard(
                                  value: '$portionsSavedValue',
                                  label: 'Portions saved',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatCard(
                                  value: '$bookmarksValue',
                                  label: 'Bookmarks',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Activity',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: primaryColor,
                                      ),
                                    ),
                                    Text(
                                      _formatWeekRange(),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: secondaryTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: List.generate(days.length, (i) {
                                    final count = _weeklyCounts[i];
                                    final isToday = i == todayIndex;
                                    final barHeight = count == 0
                                        ? 4.0
                                        : (maxCount <= 4
                                            ? count * 12.0
                                            : (count / maxCount) * 52.0);
                                    return Expanded(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '$count',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: secondaryTextColor,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Container(
                                            width: 18,
                                            height: barHeight,
                                            decoration: BoxDecoration(
                                              color: accentOrange,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            days[i],
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: isToday
                                                  ? FontWeight.w800
                                                  : FontWeight.w500,
                                              color: isToday
                                                  ? primaryColor
                                                  : secondaryTextColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: _openEditProfile,
                            style: FilledButton.styleFrom(
                              backgroundColor: primaryColor,
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'Edit profile',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: TextButton.icon(
                              onPressed: loggingOut ? null : _handleLogout,
                              style: TextButton.styleFrom(
                                foregroundColor: dangerRed,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                              ),
                              icon: loggingOut
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: dangerRed,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.logout_rounded,
                                      size: 18,
                                      color: dangerRed,
                                    ),
                              label: Text(
                                loggingOut ? 'Logging out...' : 'Log out',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: dangerRed,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF213D30),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF51685B),
            ),
          ),
        ],
      ),
    );
  }
}