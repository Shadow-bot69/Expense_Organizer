import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/money_provider.dart';
import '../providers/profile_settings_provider.dart';
import '../style/style.dart';
import '../utils/currency_formatter.dart';
import '../widgets/api_status_banner.dart';
import 'auth_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isInitializing) {
      return const Scaffold(
        appBar: _ProfileAppBar(),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: const _ProfileAppBar(),
        body: const AuthScreen(),
      );
    }

    return const _SignedInProfile();
  }
}

class _ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ProfileAppBar();

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text(
        'Profile',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.text,
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _SignedInProfile extends StatelessWidget {
  const _SignedInProfile();

  Future<void> _editPersonalInformation(
    BuildContext context,
    ProfileSettingsProvider settings,
  ) async {
    final nameController = TextEditingController(text: settings.name);
    final emailController = TextEditingController(text: settings.email);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Personal Information'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      final emailPattern = RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      );
                      if (!emailPattern.hasMatch(email)) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved == true) {
      try {
        await settings.updatePersonalInfo(
          name: nameController.text,
          email: emailController.text,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Personal information updated.')),
          );
        }
      } catch (error) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save profile: $error')),
          );
        }
      }
    }

    nameController.dispose();
    emailController.dispose();
  }

  Future<void> _confirmLogout(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out of MoneyMate?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;

    try {
      await auth.logout();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not log out: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<ProfileSettingsProvider>();
    final moneyProvider = context.watch<MoneyProvider>();

    if (settings.isLoading || moneyProvider.isLoading) {
      return Scaffold(
        appBar: const _ProfileAppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final displayName = settings.name.isEmpty ? 'Your name' : settings.name;
    final displayEmail = settings.email.isEmpty
        ? 'Add your email address'
        : settings.email;
    final avatarLetter = settings.name.trim().isEmpty
        ? 'M'
        : settings.name.trim()[0].toUpperCase();

    return Scaffold(
      appBar: const _ProfileAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ApiStatusBanner(
              isLoading: moneyProvider.isLoading,
              error: settings.error ?? moneyProvider.error,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.lightPurple,
                    child: Text(
                      avatarLetter,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          displayEmail,
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Personal Information',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.manage_accounts_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Name and email'),
                subtitle: const Text('Update your personal details'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _editPersonalInformation(context, settings),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Currency',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.currency_exchange, color: AppColors.primary),
                        SizedBox(width: 10),
                        Text(
                          'Preferred currency',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      key: ValueKey(settings.currencyCode),
                      initialValue: settings.currencyCode,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      items: CurrencyFormatter.currencies.map((currency) {
                        return DropdownMenuItem<String>(
                          value: currency.code,
                          child: Text(currency.displayName),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        unawaited(() async {
                          try {
                            await settings.updateCurrency(
                              value,
                              bills: moneyProvider.bills,
                            );
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not save currency: $error'),
                                ),
                              );
                            }
                          }
                        }());
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This changes the currency label shown in MoneyMate. It does not convert existing amounts using exchange rates.',
                      style: TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Notifications',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: SwitchListTile(
                value: settings.notificationsEnabled,
                onChanged: (enabled) {
                  unawaited(() async {
                    try {
                      await settings.updateNotifications(
                        enabled: enabled,
                        bills: moneyProvider.bills,
                      );
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not save notification setting: $error',
                            ),
                          ),
                        );
                      }
                    }
                  }());
                },
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Bill reminders'),
                subtitle: Text(
                  kIsWeb
                      ? 'Your preference is saved, but scheduled local notifications are not available in the web version.'
                      : 'Receive reminders one day before and on bill due dates.',
                ),
                activeTrackColor: AppColors.primary,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: auth.isBusy
                    ? null
                    : () => _confirmLogout(context, auth),
                icon: const Icon(Icons.logout, color: AppColors.red),
                label: const Text(
                  'Log out',
                  style: TextStyle(color: AppColors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.lightRed),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
