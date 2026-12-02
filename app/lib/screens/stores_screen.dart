import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/theme.dart';
import '../widgets/empty_state.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  final ApiService _api = ApiService();
  List<dynamic> _outlets = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchOutlets();
  }

  Future<void> _fetchOutlets() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await _api.getStores();
      if (!mounted) return;
      final list = (res['stores'] ?? res['data']) as List<dynamic>?;
      if (list != null) {
        setState(() {
          _outlets = list;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Could not load stores.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.canvas,
      appBar: AppBar(title: const Text('Our Flagship Outlets')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.royalBlue))
          : _outlets.isEmpty
              ? EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No Outlets Available',
                  message: _error ?? 'Store branches managed in admin will appear here.',
                  buttonText: 'Retry',
                  onButtonPressed: _fetchOutlets,
                )
              : RefreshIndicator(
                  onRefresh: _fetchOutlets,
                  color: AppTheme.royalBlue,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _outlets.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final store = _outlets[index] as Map<String, dynamic>;
                      final pickupEnabled = store['pickupEnabled'] != false;
                      final prepMins = (store['prepTimeMinutes'] as num?)?.toInt() ?? 45;
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderLight),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.royalBlueSoft,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.storefront, color: AppTheme.royalBlue, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    store['name']?.toString() ?? 'Vardayini Sweets Outlet',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: AppTheme.royalBlue,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: pickupEnabled ? Colors.green.shade50 : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    pickupEnabled ? 'Pickup (~${prepMins}m)' : 'Walk-in Only',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: pickupEnabled ? AppTheme.success : AppTheme.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.textMuted),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${store['address'] ?? ''}, ${store['city'] ?? ''} ${store['pincode'] ?? ''}'.trim(),
                                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.access_time, size: 16, color: AppTheme.textMuted),
                                const SizedBox(width: 6),
                                Text(
                                  store['hours']?.toString() ?? store['timings']?.toString() ?? '8:00 AM – 9:30 PM',
                                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                ),
                              ],
                            ),
                            if (store['phone'] != null) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.phone_outlined, size: 16, color: AppTheme.textMuted),
                                  const SizedBox(width: 6),
                                  Text(
                                    store['phone'].toString(),
                                    style: const TextStyle(
                                      color: AppTheme.royalBlue,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
