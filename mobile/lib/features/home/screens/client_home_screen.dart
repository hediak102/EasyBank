import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../transactions/providers/deposit_provider.dart';
import '../../transactions/screens/deposit_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadComptes());
  }

  Future<void> _loadComptes() async {
    final provider = context.read<DepositProvider>();
    final loaded = await provider.loadComptes();
    if (!mounted || loaded) return;
    _showError(provider.errorMessage);
  }

  Future<void> _openDeposit() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const DepositScreen()),
    );
    if (updated == true && mounted) {
      await context.read<DepositProvider>().loadComptes();
    }
  }

  void _showError(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Consumer<DepositProvider>(
              builder: (context, provider, _) {
                final compte = provider.comptes.isEmpty
                    ? null
                    : provider.comptes.first;
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      color: theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Account balance',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            if (provider.isLoading && compte == null)
                              const LinearProgressIndicator()
                            else
                              Text(
                                compte == null
                                    ? 'No accounts found'
                                    : '${compte.solde.toStringAsFixed(2)} TND',
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _openDeposit,
                      icon: const Icon(Icons.add),
                      label: const Text('Deposit'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.remove),
                      label: const Text('Withdrawal · Coming soon'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Transfer · Coming soon'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.receipt_long),
                      label: const Text('History · Coming soon'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
