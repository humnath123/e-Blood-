import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/eblood_api.dart';
import '../../theme/app_theme.dart';
import '../../theme/widgets.dart';
import 'ai_assistant_screen.dart';

class AiKnowledgeScreen extends StatefulWidget {
  const AiKnowledgeScreen({super.key});

  @override
  State<AiKnowledgeScreen> createState() => _AiKnowledgeScreenState();
}

class _AiKnowledgeScreenState extends State<AiKnowledgeScreen> {
  final _searchCtrl = TextEditingController();
  String _tip = 'Drink 500ml of water and eat a balanced meal before donating.';
  List<Map<String, dynamic>> _categories = const [];
  List<Map<String, dynamic>> _articles = const [];
  String? _selectedCategory;
  bool _searching = false;

  static const Map<String, String> _compatibility = {
    'O-': 'Universal Donor (RBCs compatible with all blood groups)',
    'O+': 'Can donate to O+, A+, B+, AB+ • Receives from O+, O-',
    'A-': 'Can donate to A-, A+, AB-, AB+ • Receives from A-, O-',
    'A+': 'Can donate to A+, AB+ • Receives from A+, A-, O+, O-',
    'B-': 'Can donate to B-, B+, AB-, AB+ • Receives from B-, O-',
    'B+': 'Can donate to B+, AB+ • Receives from B+, B-, O+, O-',
    'AB-': 'Can donate to AB-, AB+ • Receives from AB-, A-, B-, O-',
    'AB+': 'Universal Recipient • Receives RBCs from all blood groups',
  };

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final api = context.read<EBloodApi>();
    api.getDailyTip().then((t) {
      if (mounted && t.isNotEmpty) setState(() => _tip = t);
    }).catchError((_) {});

    api.getKnowledgeCategories().then((cats) {
      if (mounted) setState(() => _categories = cats);
    }).catchError((_) {});

    _searchArticles();
  }

  Future<void> _searchArticles() async {
    setState(() => _searching = true);
    try {
      final rows = await context.read<EBloodApi>().searchKnowledge(
            query: _searchCtrl.text.trim(),
            category: _selectedCategory,
          );
      if (mounted) setState(() => _articles = rows);
    } catch (_) {
      // Optional backend knowledge base
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Blood Guide & AI Knowledge')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DashboardCard(
            softRed: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb_rounded, color: AppTheme.crimson),
                    SizedBox(width: 8),
                    Text(
                      'Daily Donor Tip',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.crimson,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_tip, style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AiAssistantScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('Ask eBlood AI'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Search Medical Knowledge Base'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Search eligibility, recovery, deferral...',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                  onSubmitted: (_) => _searchArticles(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _searching ? null : _searchArticles,
                child: const Text('Search'),
              ),
            ],
          ),
          if (_categories.isNotEmpty) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) {
                      setState(() => _selectedCategory = null);
                      _searchArticles();
                    },
                  ),
                  ..._categories.map((c) {
                    final slug = (c['slug'] ?? c['name'] ?? '').toString();
                    final name = (c['name'] ?? c['title'] ?? slug).toString();
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text(name),
                        selected: _selectedCategory == slug,
                        onSelected: (_) {
                          setState(() => _selectedCategory = slug);
                          _searchArticles();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
          if (_searching) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 2),
          ] else if (_articles.isNotEmpty) ...[
            const SizedBox(height: 10),
            ..._articles.map(
              (a) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DashboardCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (a['title'] ?? 'Medical Article').toString(),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (a['summary'] ?? a['content'] ?? a['body'] ?? '')
                            .toString(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const SectionHeader(title: 'RBC Compatibility Reference'),
          const SizedBox(height: 10),
          ..._compatibility.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DashboardCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: BloodGroupBadge(bloodGroup: e.key),
                  title: Text(
                    e.value,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const SectionHeader(title: 'Eligibility Checklist'),
          const SizedBox(height: 8),
          const DashboardCard(
            padding: EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• Age between 18 and 65 years'),
                SizedBox(height: 6),
                Text('• Weight at least 45 kg (Nepal standard)'),
                SizedBox(height: 6),
                Text('• Minimum 90 days since last whole blood donation'),
                SizedBox(height: 6),
                Text('• Hemoglobin >= 12.5 g/dL and normal vital signs'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
