import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/vet_contact.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';

class VetContactsScreen extends StatefulWidget {
  const VetContactsScreen({super.key});

  @override
  State<VetContactsScreen> createState() => _VetContactsScreenState();
}

class _VetContactsScreenState extends State<VetContactsScreen> {
  ContactCategory? _selectedCategory;

  BadgeTone _badgeTone(ContactCategory category) {
    return switch (category) {
      ContactCategory.emergency => BadgeTone.danger,
      ContactCategory.poisonControl => BadgeTone.danger,
      ContactCategory.primaryVet => BadgeTone.primary,
      ContactCategory.specialist => BadgeTone.info,
      ContactCategory.groomer => BadgeTone.neutral,
      ContactCategory.boarding => BadgeTone.success,
      ContactCategory.other => BadgeTone.neutral,
    };
  }

  Color _iconColor(BuildContext context, ContactCategory category) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (category) {
      ContactCategory.emergency || ContactCategory.poisonControl =>
        isDark ? const Color(0xFFF5A0A0) : AppColors.coralAlert,
      ContactCategory.primaryVet =>
        isDark ? const Color(0xFF9EE0D3) : AppColors.tealPrimary,
      ContactCategory.specialist =>
        isDark ? const Color(0xFF9ACBEF) : AppColors.skyInfo,
      ContactCategory.boarding =>
        isDark ? const Color(0xFF8BE0B5) : AppColors.mintSuccess,
      ContactCategory.groomer || ContactCategory.other =>
        Theme.of(context).colorScheme.onSurfaceVariant,
    };
  }

  Color _iconBg(BuildContext context, ContactCategory category) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (category) {
      ContactCategory.emergency || ContactCategory.poisonControl =>
        isDark ? const Color(0xFF422020) : AppColors.coralSoft,
      ContactCategory.primaryVet =>
        isDark ? const Color(0xFF1E3E3A) : AppColors.sageSoft,
      ContactCategory.specialist =>
        isDark ? const Color(0xFF1A3142) : AppColors.skySoft,
      ContactCategory.boarding =>
        isDark ? const Color(0xFF1B3B2B) : AppColors.mintSoft,
      ContactCategory.groomer || ContactCategory.other =>
        Theme.of(context).colorScheme.surfaceContainerHighest,
    };
  }

  Future<void> _launchUri(
    BuildContext context,
    Uri uri,
    String errorMessage,
  ) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }
  }

  Future<void> _call(BuildContext context, String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    return _launchUri(
      context,
      Uri.parse('tel:$cleaned'),
      'Could not open dialer for $phone',
    );
  }

  Future<void> _email(BuildContext context, String email) {
    return _launchUri(
      context,
      Uri.parse('mailto:${email.trim()}'),
      'Could not open email app for $email',
    );
  }

  Future<void> _openMap(BuildContext context, String address) {
    final q = Uri.encodeComponent(address.trim());
    return _launchUri(
      context,
      Uri.parse('https://maps.google.com/?q=$q'),
      'Could not open maps for this address',
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    AppState state, {
    VetContact? existing,
  }) async {
    final saved = await showDialog<VetContact>(
      context: context,
      builder: (_) => _VetContactDialog(
        existing: existing,
        defaultCategory: _selectedCategory ?? ContactCategory.primaryVet,
      ),
    );
    if (saved == null || !context.mounted) return;
    await state.saveVetContact(saved);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing == null
              ? 'Added "${saved.name}".'
              : 'Updated "${saved.name}".',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AppState state,
    VetContact contact,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Contact?'),
        content: Text('Remove "${contact.name}" from your directory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await state.deleteVetContact(contact.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted "${contact.name}".')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final allContacts = state.vetContacts;
    final filtered = _selectedCategory == null
        ? allContacts
        : allContacts.where((c) => c.category == _selectedCategory).toList();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vet & Care Contacts'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, state),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Contact'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = null),
                  ),
                ),
                ...ContactCategory.values.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      avatar: Icon(category.icon, size: 16),
                      label: Text(category.label),
                      selected: _selectedCategory == category,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = category),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateCard(
                        icon: Icons.contact_phone_outlined,
                        title: _selectedCategory == null
                            ? 'No contacts saved yet'
                            : 'No ${_selectedCategory!.label.toLowerCase()} contacts',
                        message:
                            'Keep your primary vet, 24h emergency clinic, poison control, groomer, and sitter numbers handy offline.',
                        actionLabel: 'Add Contact',
                        onAction: () => _openEditor(context, state),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final contact = filtered[index];
                      final hasPhone = contact.phone.trim().isNotEmpty;
                      final hasEmail = contact.email.trim().isNotEmpty;
                      final hasAddress = contact.address.trim().isNotEmpty;

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: _iconBg(context, contact.category),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      contact.category.icon,
                                      color:
                                          _iconColor(context, contact.category),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          contact.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        StatusBadge(
                                          label: contact.category.label,
                                          tone: _badgeTone(contact.category),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (contact.hours.trim().isNotEmpty)
                                _DetailRow(
                                  icon: Icons.schedule_rounded,
                                  text: contact.hours.trim(),
                                ),
                              if (hasPhone)
                                _DetailRow(
                                  icon: Icons.phone_outlined,
                                  text: contact.phone.trim(),
                                ),
                              if (hasEmail)
                                _DetailRow(
                                  icon: Icons.email_outlined,
                                  text: contact.email.trim(),
                                ),
                              if (hasAddress)
                                _DetailRow(
                                  icon: Icons.location_on_outlined,
                                  text: contact.address.trim(),
                                ),
                              if (contact.notes.trim().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  contact.notes.trim(),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: cs.onSurfaceVariant,
                                        fontStyle: FontStyle.italic,
                                      ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              const Divider(),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Call',
                                    icon: const Icon(Icons.call_outlined),
                                    color: hasPhone ? cs.primary : null,
                                    onPressed: hasPhone
                                        ? () => _call(context, contact.phone)
                                        : null,
                                  ),
                                  IconButton(
                                    tooltip: 'Email',
                                    icon: const Icon(Icons.email_outlined),
                                    color: hasEmail ? cs.primary : null,
                                    onPressed: hasEmail
                                        ? () => _email(context, contact.email)
                                        : null,
                                  ),
                                  IconButton(
                                    tooltip: 'Open in Maps',
                                    icon: const Icon(Icons.map_outlined),
                                    color: hasAddress ? cs.primary : null,
                                    onPressed: hasAddress
                                        ? () =>
                                            _openMap(context, contact.address)
                                        : null,
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Edit contact',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _openEditor(
                                      context,
                                      state,
                                      existing: contact,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete contact',
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: cs.error,
                                    ),
                                    onPressed: () =>
                                        _confirmDelete(context, state, contact),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _DetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _VetContactDialog extends StatefulWidget {
  final VetContact? existing;
  final ContactCategory defaultCategory;

  const _VetContactDialog({
    this.existing,
    required this.defaultCategory,
  });

  @override
  State<_VetContactDialog> createState() => _VetContactDialogState();
}

class _VetContactDialogState extends State<_VetContactDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _hoursController;
  late final TextEditingController _notesController;
  late ContactCategory _category;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _category = c?.category ?? widget.defaultCategory;
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _addressController = TextEditingController(text: c?.address ?? '');
    _hoursController = TextEditingController(text: c?.hours ?? '');
    _notesController = TextEditingController(text: c?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _hoursController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Please enter a name.');
      return;
    }
    Navigator.of(context).pop(
      VetContact(
        id: widget.existing?.id ?? '',
        name: name,
        category: _category,
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        address: _addressController.text.trim(),
        hours: _hoursController.text.trim(),
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Contact' : 'Edit Contact'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Name',
                  hintText: 'e.g., Oak Creek Animal Hospital',
                  errorText: _errorText,
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<ContactCategory>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: ContactCategory.values
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(cat.icon, size: 18),
                            const SizedBox(width: 8),
                            Text(cat.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  hintText: '(555) 123-4567',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'clinic@example.com',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addressController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  hintText: '123 Main St, City, ST',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _hoursController,
                decoration: const InputDecoration(
                  labelText: 'Hours',
                  hintText: 'e.g., Mon–Fri 8 AM – 6 PM',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Parking info, doctor preference, account #...',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(widget.existing == null ? 'Save' : 'Update'),
        ),
      ],
    );
  }
}
