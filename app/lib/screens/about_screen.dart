import 'package:flutter/material.dart';
import 'shop_screen.dart';
import 'stores_screen.dart';

/// Native Flutter screen mirroring `/our-story` ("Our Story · A Journey Of 75 Years").
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const Color _bgDark = Color(0xFF1B2612);
  static const Color _bgDeep = Color(0xFF141D0D);
  static const Color _bgCard = Color(0xFF1F2C15);
  static const Color _gold = Color(0xFFDFB755);
  static const Color _goldBright = Color(0xFFF5C518);
  static const Color _inkDark = Color(0xFF140638);
  static const Color _textBody = Color(0xFFE2E8F0);
  static const Color _textMuted = Color(0xFFCBD5E1);

  static const List<_CounterSpec> _counters = [
    _CounterSpec(target: 75, suffix: '+', label: 'YEARS HERITAGE'),
    _CounterSpec(target: 100, suffix: '+', label: 'SWEET RECIPES'),
    _CounterSpec(target: 50, suffix: 'K+', label: 'HAPPY FAMILIES'),
    _CounterSpec(target: 100, suffix: '%', label: 'SHUDDH DESI GHEE'),
  ];

  static const List<_PillarSpec> _pillars = [
    _PillarSpec(
      emoji: '🍯',
      title: '100% Shuddh Desi Ghee',
      desc:
          'Only pure Gir cow and buffalo bilona ghee is churned into our kadais. No palm oil, vanaspati, or blended fats ever touch our sweets.',
    ),
    _PillarSpec(
      emoji: '🔥',
      title: 'Slow Copper Kadhai Roasting',
      desc:
          'Traditional thick brass and copper cauldrons ensure uniform heat distribution, caramelizing sugars naturally to impart an authentic, deep aroma.',
    ),
    _PillarSpec(
      emoji: '💎',
      title: 'Certified Silver Foil & Pure Mawa',
      desc:
          '100% vegetarian-certified silver foil (Varkh) and fresh daily khoya mawa from vetted local Gujarat dairy farmers.',
    ),
    _PillarSpec(
      emoji: '🌿',
      title: 'Zero Preservatives',
      desc:
          'Pure sweetness the way nature intended. Sealed fresh in airtight hygienic packaging, dispatched within hours of baking.',
    ),
  ];

  static const List<_MilestoneSpec> _milestones = [
    _MilestoneSpec(
      year: '1976',
      title: 'The First Copper Kadhai in Kalol',
      desc:
          'Vardayini Sweet Mart opened its first counter in Navjivan Shopping Center, Kalol. The aroma of slow-cooked Mohanthal and freshly roasted Sev quickly became a morning ritual for town families.',
    ),
    _MilestoneSpec(
      year: '1995',
      title: 'Artisanal Cashew & Dry Fruit Innovations',
      desc:
          'Pioneering fine hand-rolled Kaju Katli and luxury dry fruit bites for weddings and festival gifting across Gujarat.',
    ),
    _MilestoneSpec(
      year: '2012',
      title: 'Expanding Our Flagship in Kalol',
      desc:
          'Opening the Station Road counter to welcome travelers, daily commuters, and regional sweet lovers with fresh farsan and live snack stations.',
    ),
    _MilestoneSpec(
      year: 'TODAY',
      title: 'Pure Desi Ghee Delivered to Your Doorstep',
      desc:
          'Now serving statewide with next-day express delivery in vacuum-sealed gift boxes, bringing authentic Kalol mithai right to your home.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: _bgDeep,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Our Story · 75 Years',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeroSection(),
            _buildPillarsSection(),
            _buildTimelineSection(),
            _buildCtaSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _gold.withValues(alpha: 0.45)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.stars, color: _goldBright, size: 15),
                SizedBox(width: 6),
                Text(
                  'SINCE 1976 · A SWEET TRADITION',
                  style: TextStyle(
                    color: _goldBright,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'A Journey Of 75 Years',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'With over seven decades of experience, we bring authentic flavors, 100% Shuddh Desi Ghee craft, and sacred celebration traditions right to your home. Every batch of our silken cashew fudge, golden besan confections, and crunchy namkeen honors the unbroken heritage of royal Gujarati mithai.',
            style: TextStyle(
              color: _textBody,
              fontSize: 14,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Founded in Kalol, Gujarat, Vardayini began with dawn copper-kadhai batches of slow-roasted Mohanthal and melt-in-mouth Kesar Penda. Today, we hold steadfast to that same time-honored discipline: fresh dairy, zero artificial preservatives, and pure Bilona desi ghee.',
            style: TextStyle(
              color: _textMuted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 18),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1400),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) {
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CounterCard(spec: _counters[0], progress: progress),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CounterCard(spec: _counters[1], progress: progress),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _CounterCard(spec: _counters[2], progress: progress),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CounterCard(spec: _counters[3], progress: progress),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          _buildShowcaseImageCard(),
        ],
      ),
    );
  }

  Widget _buildShowcaseImageCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.asset(
                'assets/images/kaju-katli-showcase.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset(
                  'assets/images/showcase/special-bhel-showcase.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: _bgCard,
                    child: const Center(
                      child: Icon(Icons.auto_awesome, color: _gold, size: 42),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '👑 Handcrafted Daily',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Navjivan & Station Road Flagships, Kalol',
                            style: TextStyle(color: _textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: _gold,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(Icons.check, color: _inkDark, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillarsSection() {
    return Container(
      color: _bgDeep,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        children: [
          const Text(
            'TRADITION WITHOUT COMPROMISE',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _gold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'The Four Sacred Pillars of Our Craft',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 56,
            height: 2.5,
            decoration: BoxDecoration(
              color: _gold,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 20),
          ..._pillars.map((pillar) => _PillarCard(pillar: pillar)),
        ],
      ),
    );
  }

  Widget _buildTimelineSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(
        color: _bgDark,
        border: Border.symmetric(horizontal: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Column(
              children: [
                Text(
                  'MILESTONES',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Seven Decades of Sweet Memories',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ..._milestones.asMap().entries.map((entry) {
            return _MilestoneRow(
              milestone: entry.value,
              isLast: entry.key == _milestones.length - 1,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCtaSection(BuildContext context) {
    return Container(
      color: _bgDeep,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 36),
      child: Column(
        children: [
          const Text(
            'EXPERIENCE THE TRADITION',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _gold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Taste the Royal Heritage Today',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Order fresh desi ghee sweets online or visit our flagship counters in Kalol, Gujarat.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _textMuted, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ShopScreen()),
                    );
                  },
                  icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                  label: const Text('Order Sweets'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: _inkDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StoresScreen()),
                    );
                  },
                  icon: const Icon(Icons.storefront_outlined, size: 18),
                  label: const Text('Visit Outlets'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: _gold),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CounterSpec {
  final int target;
  final String suffix;
  final String label;

  const _CounterSpec({
    required this.target,
    required this.suffix,
    required this.label,
  });
}

class _CounterCard extends StatelessWidget {
  final _CounterSpec spec;
  final double progress;

  const _CounterCard({required this.spec, required this.progress});

  @override
  Widget build(BuildContext context) {
    final value = (spec.target * progress).floor();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AboutScreen._bgDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Text(
            '$value${spec.suffix}',
            style: const TextStyle(
              color: AboutScreen._goldBright,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            spec.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AboutScreen._textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _PillarSpec {
  final String emoji;
  final String title;
  final String desc;

  const _PillarSpec({
    required this.emoji,
    required this.title,
    required this.desc,
  });
}

class _PillarCard extends StatelessWidget {
  final _PillarSpec pillar;

  const _PillarCard({required this.pillar});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AboutScreen._bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(pillar.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pillar.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pillar.desc,
                  style: const TextStyle(
                    color: AboutScreen._textMuted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneSpec {
  final String year;
  final String title;
  final String desc;

  const _MilestoneSpec({
    required this.year,
    required this.title,
    required this.desc,
  });
}

class _MilestoneRow extends StatelessWidget {
  final _MilestoneSpec milestone;
  final bool isLast;

  const _MilestoneRow({required this.milestone, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    color: AboutScreen._gold,
                    shape: BoxShape.circle,
                    border: Border.all(color: AboutScreen._bgDark, width: 3),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AboutScreen._gold.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.year,
                    style: const TextStyle(
                      color: AboutScreen._gold,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    milestone.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    milestone.desc,
                    style: const TextStyle(
                      color: AboutScreen._textMuted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
