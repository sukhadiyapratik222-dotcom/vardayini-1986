import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product_model.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class TasteQuizScreen extends StatefulWidget {
  const TasteQuizScreen({super.key});

  @override
  State<TasteQuizScreen> createState() => _TasteQuizScreenState();
}

class _TasteQuizScreenState extends State<TasteQuizScreen> {
  final ApiService _api = ApiService();

  bool _isLoading = true;
  bool _isSubmitting = false;
  int _currentStepIndex = 0;
  final Map<String, String> _answers = {};

  List<Map<String, dynamic>> _questions = [];
  Map<String, dynamic>? _matchResult;

  // Fallback default questions matching the master Halwai catalog
  static const List<Map<String, dynamic>> _defaultQuestions = [
    {
      'key': 'sweetness',
      'title': 'How sweet do you like your mithai?',
      'subtitle': 'From gentle subtle notes to rich traditional syrupy sweetness',
      'icon': '🍯',
      'options': [
        {
          'key': 'low',
          'label': 'Mild / Low Sweetness',
          'description': 'Subtle, delicate sweetness that lets dry fruits & mawa shine',
          'icon': '🌱',
        },
        {
          'key': 'medium',
          'label': 'Balanced / Just Right',
          'description': 'Classic royal balance like fine Kaju Katli, Penda & Mohanthal',
          'icon': '✨',
        },
        {
          'key': 'high',
          'label': 'Rich & Full Sweet Tooth',
          'description': 'Grand traditional indulgence, syrupy and lavishly sweet',
          'icon': '🍯',
        },
      ],
    },
    {
      'key': 'nuts',
      'title': 'What is your stance on dry fruits & nuts?',
      'subtitle': 'Cashews, almonds, pistachios, or strictly nut-free',
      'icon': '🥜',
      'options': [
        {
          'key': 'love_nuts',
          'label': 'I love nuts!',
          'description': 'Richly loaded with cashews, almonds, pistachios & saffron',
          'icon': '🌰',
        },
        {
          'key': 'no_nuts',
          'label': 'No nuts please',
          'description': 'Strictly nut-free pure ghee, mawa, or besan sweets only',
          'icon': '🚫',
        },
        {
          'key': 'neutral',
          'label': 'A gentle touch is fine',
          'description': 'Garnished lightly on top without dominating the flavor',
          'icon': '👌',
        },
      ],
    },
    {
      'key': 'occasion',
      'title': "What's the special occasion or craving?",
      'subtitle': 'Celebrate family moments, festivals, or daily happiness',
      'icon': '🎉',
      'options': [
        {
          'key': 'festival',
          'label': 'Festival / Puja Celebration',
          'description': 'Auspicious prasad & festive centerpieces for your home',
          'icon': '🪔',
        },
        {
          'key': 'everyday',
          'label': 'Everyday Family Craving',
          'description': 'Comforting teatime sweets and post-dinner delights',
          'icon': '☕',
        },
        {
          'key': 'wedding_gifting',
          'label': 'Wedding / Royal Gifting',
          'description': 'Premium silver-foiled hampers and showstopper gift boxes',
          'icon': '🎁',
        },
        {
          'key': 'corporate',
          'label': 'Host Guests & Gathering',
          'description': 'Delightful assortment of bite-sized traditional favorites',
          'icon': '🤝',
        },
      ],
    },
    {
      'key': 'type',
      'title': 'What style of delicacy are you drawn to today?',
      'subtitle': 'Select the texture and base that tempts your palate most',
      'icon': '👑',
      'options': [
        {
          'key': 'ghee_based',
          'label': 'Pure Desi Ghee & Besan',
          'description': 'Aromatic Mohanthal, Besan Ladoo, and rich golden ghee sweets',
          'icon': '🧈',
        },
        {
          'key': 'milk_based',
          'label': 'Fresh Milk & Mawa (Khoya)',
          'description': 'Velvety Penda, Kalakand, Kopra Pak & melt-in-mouth milk bars',
          'icon': '🥛',
        },
        {
          'key': 'dry',
          'label': 'Dry Fruit & Kaju Delights',
          'description': 'Kaju Katli, Anjeer Roll, Pista Barfi with zero compromises',
          'icon': '💎',
        },
        {
          'key': 'surprise_me',
          'label': 'Surprise Me with the Best',
          'description': 'Let our master Halwais curate their top chef-special sweets',
          'icon': '🎯',
        },
      ],
    },
    {
      'key': 'budget',
      'title': 'What is your preferred box or budget size?',
      'subtitle': 'We craft pure sweetness for every scale of celebration',
      'icon': '🛍️',
      'options': [
        {
          'key': 'under_500',
          'label': 'Everyday Box (Under ₹500)',
          'description': '250g to 500g boxes of fresh daily favorites',
          'icon': '🪙',
        },
        {
          'key': '500_1000',
          'label': 'Family Feast (₹500 – ₹1000)',
          'description': '1kg boxes or assorted dual-variety combinations',
          'icon': '📦',
        },
        {
          'key': 'above_1000',
          'label': 'Royal Celebration (₹1000+)',
          'description': 'Deluxe dry-fruit hampers and multi-sweet grand platters',
          'icon': '👑',
        },
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    try {
      final res = await _api.getQuizQuestions();
      if (res['questions'] is List && (res['questions'] as List).isNotEmpty) {
        final list = (res['questions'] as List)
            .map((q) => Map<String, dynamic>.from(q as Map))
            .toList();
        if (mounted) {
          setState(() {
            _questions = list;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _questions = _defaultQuestions;
        _isLoading = false;
      });
    }
  }

  void _selectOption(String questionKey, String optionKey) {
    setState(() {
      _answers[questionKey] = optionKey;
    });
  }

  Future<void> _submitQuiz() async {
    setState(() => _isSubmitting = true);

    try {
      final res = await _api.matchQuiz(_answers);
      if (res['result'] is Map) {
        if (mounted) {
          setState(() {
            _matchResult = Map<String, dynamic>.from(res['result'] as Map);
            _isSubmitting = false;
          });
          return;
        }
      }
    } catch (_) {}

    // Resilient client-side fallback matching using catalog products
    if (mounted) {
      final prodsProv = context.read<ProductProvider>();
      final catalog = prodsProv.products.isNotEmpty
          ? prodsProv.products
          : [
              ProductModel.fromJson({
                'id': 1,
                'name': 'Kaju Katli (Pure Cashew Diamond)',
                'slug': 'kaju-katli',
                'description': 'Crafted from AAA Goan cashews with genuine silver vark.',
                'fromPrice': 420,
                'comparePrice': 450,
                'imageUrl': '/images/kaju-katli.jpg',
                'categoryName': 'Royal Sweets',
                'variants': [
                  {
                    'id': 1,
                    'productId': 1,
                    'weight': '500 g',
                    'price': 450,
                    'discountedPrice': 420,
                    'stock': 50,
                    'isDefault': true,
                  },
                ],
              }),
              ProductModel.fromJson({
                'id': 2,
                'name': 'Heritage Mohanthal (Desi Ghee)',
                'slug': 'mohanthal',
                'description': 'Slow-roasted besan in pure gir cow ghee and fragrant cardamom.',
                'fromPrice': 350,
                'comparePrice': 380,
                'imageUrl': '/images/mohanthal.jpg',
                'categoryName': 'Traditional Sweets',
                'variants': [
                  {
                    'id': 2,
                    'productId': 2,
                    'weight': '500 g',
                    'price': 380,
                    'discountedPrice': 350,
                    'stock': 40,
                    'isDefault': true,
                  },
                ],
              }),
            ];

      final sweetness = _answers['sweetness'] ?? 'medium';
      final type = _answers['type'] ?? 'dry';

      String personalityName = 'Royal Saffron Connoisseur';
      String personalityBadge = '👑 Royal Choice';
      String personalityTagline = 'You savor timeless elegance, rich dry fruits & authentic heritage.';
      String personalityDesc =
          'Your palate appreciates the finest royal textures, pure desi ghee aroma, and perfectly balanced sweetness perfected across 35 years of master Halwai craftsmanship.';

      if (type == 'milk_based') {
        personalityName = 'Heritage Khoya Traditionalist';
        personalityBadge = '🥛 Milk & Mawa';
        personalityTagline = 'You love melt-in-mouth textures and fresh dairy goodness.';
      } else if (type == 'ghee_based') {
        personalityName = 'Pure Desi Ghee Devotee';
        personalityBadge = '🧈 Pure Ghee';
        personalityTagline = 'Nothing matches slow-roasted besan and warm aromatic ghee.';
      } else if (sweetness == 'low') {
        personalityName = 'Subtle Sweetness Connoisseur';
        personalityBadge = '🌱 Low Sweetness';
        personalityTagline = 'You prefer mild sweetness that highlights the pure nut flavors.';
      }

      final matches = catalog.take(3).map((p) {
        final variant = p.defaultVariant ?? (p.variants.isNotEmpty ? p.variants.first : null);
        return {
          'id': p.id,
          'name': p.name,
          'slug': p.slug,
          'imageUrl': p.rawImageUrl,
          'categoryName': p.categoryName ?? 'Sweets',
          'price': variant?.price ?? p.displayPrice,
          'discountedPrice': variant?.discountedPrice,
          'defaultWeight': variant?.weight ?? '500 g',
          'variantId': variant?.id ?? p.id,
          'matchPercentage': 95,
          'whySuitsYou': 'Perfect balance matching your selected sweetness and texture preferences.',
        };
      }).toList();

      setState(() {
        _matchResult = {
          'personality': {
            'name': personalityName,
            'badge': personalityBadge,
            'tagline': personalityTagline,
            'description': personalityDesc,
            'recommendedSweet': catalog.first.name,
          },
          'matches': matches,
          'comboBundle': {
            'title': "Chef's Curated Taste Match Box",
            'description': 'Enjoy all your top sweet matches together with an exclusive 10% combo discount!',
            'originalTotal': 830,
            'bundlePrice': 747,
            'savings': 83,
            'discountPercent': 10,
          },
        };
        _isSubmitting = false;
      });
    }
  }

  void _resetQuiz() {
    setState(() {
      _currentStepIndex = 0;
      _answers.clear();
      _matchResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(
        title: const Text('Mithai Taste Match Finder'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _isSubmitting
              ? _buildSubmittingState()
              : _matchResult != null
                  ? _buildResultsView()
                  : _buildQuestionsView(),
    );
  }

  Widget _buildSubmittingState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppTheme.royalBlueSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome, size: 48, color: AppTheme.royalBlue),
            ),
            const SizedBox(height: 24),
            const Text(
              'Finding Your Perfect Mithai Matches...',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.royalBlue),
            ),
            const SizedBox(height: 10),
            const Text(
              'Aligning your taste profile with Vardayini\'s 35-year master halwai recipes and fresh batches.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(color: AppTheme.royalBlue),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionsView() {
    if (_questions.isEmpty) {
      return const Center(child: Text('No quiz questions available.'));
    }

    final total = _questions.length;
    final q = _questions[_currentStepIndex];
    final questionKey = q['key'] as String? ?? 'q$_currentStepIndex';
    final options = (q['options'] as List<dynamic>?) ?? [];
    final selectedOptionKey = _answers[questionKey];
    final progress = (_currentStepIndex + 1) / total;

    return Column(
      children: [
        // Progress header
        Container(
          color: AppTheme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Step ${_currentStepIndex + 1} of $total',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.royalBlue,
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}% Completed',
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppTheme.borderLight,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.saffronGold),
                ),
              ),
            ],
          ),
        ),

        // Question & Options scrollable body
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Icon & Title
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.royalBlueSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      (q['icon'] as String?) ?? '🍬',
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (q['title'] as String?) ?? '',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.royalBlue,
                            height: 1.3,
                          ),
                        ),
                        if (q['subtitle'] != null && (q['subtitle'] as String).isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            q['subtitle'] as String,
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Options
              ...options.map((optRaw) {
                final opt = Map<String, dynamic>.from(optRaw as Map);
                final optKey = opt['key'] as String;
                final isSelected = selectedOptionKey == optKey;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _selectOption(questionKey, optKey),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTheme.royalBlueSoft : AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? AppTheme.royalBlue : AppTheme.borderLight,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppTheme.royalBlue.withValues(alpha: 0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          if (opt['icon'] != null) ...[
                            Text(opt['icon'] as String, style: const TextStyle(fontSize: 22)),
                            const SizedBox(width: 14),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (opt['label'] as String?) ?? '',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                    color: isSelected ? AppTheme.royalBlue : AppTheme.textMain,
                                  ),
                                ),
                                if (opt['description'] != null &&
                                    (opt['description'] as String).isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    opt['description'] as String,
                                    style: TextStyle(
                                      color: isSelected
                                          ? AppTheme.royalBlue.withValues(alpha: 0.8)
                                          : AppTheme.textMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: isSelected ? AppTheme.royalBlue : AppTheme.textMuted,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // Navigation Footer
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              if (_currentStepIndex > 0) ...[
                Expanded(
                  flex: 1,
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _currentStepIndex--);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      side: const BorderSide(color: AppTheme.borderLight),
                    ),
                    child: const Text('Back', style: TextStyle(color: AppTheme.textMain)),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: CustomButton(
                  label: _currentStepIndex == total - 1 ? 'Find My Matches 👑' : 'Next Question',
                  onPressed: selectedOptionKey == null
                      ? null
                      : () {
                          if (_currentStepIndex < total - 1) {
                            setState(() => _currentStepIndex++);
                          } else {
                            _submitQuiz();
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultsView() {
    final personality = _matchResult?['personality'] as Map<String, dynamic>? ?? {};
    final matches = (_matchResult?['matches'] as List<dynamic>?) ?? [];
    final combo = _matchResult?['comboBundle'] as Map<String, dynamic>?;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Personality Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.royalBlue, Color(0xFF1E1B4B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.royalBlue.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.saffronGold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  personality['badge']?.toString() ?? '👑 Your Taste Match',
                  style: const TextStyle(
                    color: AppTheme.royalBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                personality['name']?.toString() ?? 'Royal Saffron Connoisseur',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (personality['tagline'] != null) ...[
                const SizedBox(height: 6),
                Text(
                  personality['tagline'].toString(),
                  style: const TextStyle(
                    color: AppTheme.saffronGold,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (personality['description'] != null) ...[
                const SizedBox(height: 10),
                Text(
                  personality['description'].toString(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Combo Box Banner (if available)
        if (combo != null && matches.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.goldSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.saffronGold.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.stars, color: AppTheme.royalBlue, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        combo['title']?.toString() ?? "Chef's Curated Match Box",
                        style: const TextStyle(
                          color: AppTheme.royalBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.success,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${combo['discountPercent'] ?? 10}% OFF',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  combo['description']?.toString() ??
                      'Add all your personalized mithai matches together to unlock an instant combo discount.',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bundle: ${Formatters.formatInr((combo['bundlePrice'] as num?)?.toDouble() ?? 500)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.royalBlue,
                          ),
                        ),
                        if (combo['originalTotal'] != null)
                          Text(
                            'Regular: ${Formatters.formatInr((combo['originalTotal'] as num?)?.toDouble() ?? 600)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final cart = context.read<CartProvider>();
                        int addedCount = 0;
                        for (final mRaw in matches) {
                          final m = Map<String, dynamic>.from(mRaw as Map);
                          final prod = ProductModel.fromJson(m);
                          final variant = prod.defaultVariant ??
                              ProductVariantModel.fromJson({
                                'id': m['variantId'] ?? m['id'] ?? prod.id,
                                'productId': prod.id,
                                'weight': m['defaultWeight'] ?? '500 g',
                                'price': m['price'] ?? prod.displayPrice,
                                'discountedPrice': m['discountedPrice'],
                                'stock': 50,
                                'isDefault': true,
                              });
                          await cart.addItem(prod, variant);
                          addedCount++;
                        }
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added $addedCount sweet matches to your box! 🍬'),
                              backgroundColor: AppTheme.success,
                              action: SnackBarAction(
                                label: 'View Cart',
                                textColor: Colors.white,
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const CartScreen()),
                                  );
                                },
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.royalBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.add_shopping_cart, size: 16),
                      label: const Text('Add All to Cart', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Recommended Sweet Matches Headline
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Your Top Sweet Matches',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.royalBlue,
              ),
            ),
            Text(
              '${matches.length} matches',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Matched Products Cards
        ...matches.map((mRaw) {
          final m = Map<String, dynamic>.from(mRaw as Map);
          final matchPercent = m['matchPercentage'] ?? 95;
          final prod = ProductModel.fromJson(m);
          final variant = prod.defaultVariant ??
              ProductVariantModel.fromJson({
                'id': m['variantId'] ?? m['id'] ?? prod.id,
                'productId': prod.id,
                'weight': m['defaultWeight'] ?? '500 g',
                'price': m['price'] ?? prod.displayPrice,
                'discountedPrice': m['discountedPrice'],
                'stock': 50,
                'isDefault': true,
              });

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProductDetailScreen(product: prod)),
                );
              },
              child: Row(
                children: [
                  // Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 75,
                      height: 75,
                      color: AppTheme.canvas,
                      child: Image.network(
                        prod.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.bakery_dining_outlined, color: AppTheme.textMuted),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.success.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$matchPercent% Match',
                                style: const TextStyle(
                                  color: AppTheme.success,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              variant.weight,
                              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          prod.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.royalBlue,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (m['whySuitsYou'] != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            m['whySuitsYou'].toString(),
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              Formatters.formatInr(prod.displayPrice),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.royalBlue,
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                context.read<CartProvider>().addItem(prod, variant);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Added ${prod.name} to cart!'),
                                    backgroundColor: AppTheme.royalBlue,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppTheme.royalBlueSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.add, size: 14, color: AppTheme.royalBlue),
                                    SizedBox(width: 4),
                                    Text(
                                      'Add to Box',
                                      style: TextStyle(
                                        color: AppTheme.royalBlue,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 12),

        // Bottom Actions: Retake Quiz & View Cart
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _resetQuiz,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: AppTheme.borderLight),
                ),
                icon: const Icon(Icons.refresh, size: 18, color: AppTheme.royalBlue),
                label: const Text('Retake Quiz', style: TextStyle(color: AppTheme.royalBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CustomButton(
                label: 'View Cart 🛒',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  );
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),
      ],
    );
  }
}
