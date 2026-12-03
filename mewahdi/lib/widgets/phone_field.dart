import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  PHONE FIELD  — Sprint 1
//
//  Drop-in widget used on:
//    • SignUpScreen
//    • RequesterProfileScreen
//    • HosterProfileScreen
//
//  Renders a country-code prefix button + digit-only input.
//  Calls [onChanged] with the full E.164 string every time the local number
//  changes.  Pass [showValidator: false] to make the field optional.
//
//  Usage:
//    PhoneField(
//      controller: _phoneCtrl,
//      onChanged:  (e164) => _fullPhone = e164,
//      showValidator: true,   // set false to allow empty
//    )
// ═══════════════════════════════════════════════════════════════════════════════

class _Country {
  final String name;
  final String flag;
  final String dialCode;
  final int digitCount; // expected local-number digit length

  const _Country({
    required this.name,
    required this.flag,
    required this.dialCode,
    required this.digitCount,
  });
}

// Keep this list short and relevant to Mewahdi's user base.
// Add more entries as needed — they are displayed in a bottom sheet.
const List<_Country> _countries = [
  _Country(name: 'Ethiopia', flag: 'ET', dialCode: '+251', digitCount: 9),
  _Country(name: 'Germany', flag: 'DE', dialCode: '+49', digitCount: 10),
  _Country(name: 'Netherlands', flag: 'NL', dialCode: '+31', digitCount: 9),
  _Country(name: 'Sweden', flag: 'SE', dialCode: '+46', digitCount: 9),
  _Country(name: 'Norway', flag: 'NO', dialCode: '+47', digitCount: 8),
  _Country(name: 'United Kingdom', flag: 'GB', dialCode: '+44', digitCount: 10),
  _Country(name: 'United States', flag: 'US', dialCode: '+1', digitCount: 10),
  _Country(name: 'Canada', flag: 'CA', dialCode: '+1', digitCount: 10),
  _Country(name: 'France', flag: 'FR', dialCode: '+33', digitCount: 9),
  _Country(name: 'Italy', flag: 'IT', dialCode: '+39', digitCount: 10),
  _Country(name: 'Spain', flag: 'ES', dialCode: '+34', digitCount: 9),
  _Country(name: 'Israel', flag: 'IL', dialCode: '+972', digitCount: 9),
  _Country(name: 'UAE', flag: 'AE', dialCode: '+971', digitCount: 9),
  _Country(name: 'Saudi Arabia', flag: 'SA', dialCode: '+966', digitCount: 9),
];

// ── Country code helper: render ISO code as flag emoji ────────────────────────
String _flagEmoji(String iso) {
  // Each ISO letter maps to a regional indicator symbol (U+1F1E6 … U+1F1FF).
  const base = 0x1F1E6 - 0x41;
  return iso
      .toUpperCase()
      .runes
      .map((r) => String.fromCharCode(r + base))
      .join();
}

// ═════════════════════════════════════════════════════════════════════════════

class PhoneField extends StatefulWidget {
  /// Receives the raw digit input from the user (not the full E.164 string).
  /// Combine with [onChanged] for the full number.
  final TextEditingController controller;

  /// Called every time the number changes.
  /// Receives the full E.164-formatted number, e.g. "+2519XXXXXXXX".
  final ValueChanged<String> onChanged;

  /// When true the field is required and validates digit count.
  /// When false it is optional — empty input passes validation.
  final bool showValidator;

  /// Pre-select a dial code on first render (e.g. '+251').
  final String? initialDialCode;

  const PhoneField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.showValidator = true,
    this.initialDialCode,
  });

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  late _Country _selected;

  @override
  void initState() {
    super.initState();
    if (widget.initialDialCode != null) {
      _selected = _countries.firstWhere(
        (c) => c.dialCode == widget.initialDialCode,
        orElse: () => _countries.first,
      );
    } else {
      _selected = _countries.first; // default: Ethiopia
    }
  }

  // Build the E.164 number and forward it to the parent.
  void _notify() {
    final digits = widget.controller.text.trim();
    final full = digits.isEmpty ? '' : '${_selected.dialCode}$digits';
    widget.onChanged(full);
  }

  // Validate digit count for the selected country.
  String? _validate(String? value) {
    if (!widget.showValidator) return null;
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Phone number is required';
    if (v.length != _selected.digitCount) {
      return '${_selected.name} numbers are ${_selected.digitCount} digits';
    }
    return null;
  }

  // Show a bottom sheet to pick a country.
  Future<void> _pickCountry() async {
    final picked = await showModalBottomSheet<_Country>(
      context: context,
      backgroundColor: AppTheme.navyMid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _CountryPickerSheet(
        countries: _countries,
        selected: _selected,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selected = picked);
      // Clear digits — digit count may differ for the new country.
      widget.controller.clear();
      _notify();
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      keyboardType: TextInputType.phone,
      validator: _validate,
      onChanged: (_) => _notify(),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(_selected.digitCount),
      ],
      style: GoogleFonts.jost(
        fontSize: 14,
        fontWeight: FontWeight.w300,
        color: AppTheme.white,
        letterSpacing: 0.2,
      ),
      cursorColor: AppTheme.gold,
      decoration: InputDecoration(
        labelText: 'Phone Number',
        labelStyle: GoogleFonts.jost(
          fontSize: 12,
          fontWeight: FontWeight.w300,
          color: AppTheme.midText,
          letterSpacing: 0.5,
        ),
        // ── Country-code prefix button ───────────────────────────────────
        prefixIcon: GestureDetector(
          onTap: _pickCountry,
          child: Container(
            constraints: const BoxConstraints(minWidth: 80, maxWidth: 96),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _flagEmoji(_selected.flag),
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(width: 4),
                Text(
                  _selected.dialCode,
                  style: GoogleFonts.jost(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.champagne,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 16,
                  color: AppTheme.midText,
                ),
              ],
            ),
          ),
        ),
        // ── Hint: expected digit count ────────────────────────────────────
        hintText: 'X' * _selected.digitCount,
        hintStyle: GoogleFonts.jost(
          fontSize: 13,
          fontWeight: FontWeight.w300,
          color: AppTheme.midText.withValues(alpha: 0.4),
          letterSpacing: 1.5,
        ),
        filled: true,
        fillColor: Colors.transparent,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.glassBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.glassBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.gold, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.errorRed, width: 1),
        ),
        errorStyle: GoogleFonts.jost(
          fontSize: 11,
          color: AppTheme.errorRed,
          letterSpacing: 0.2,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  COUNTRY PICKER BOTTOM SHEET
// ═══════════════════════════════════════════════════════════════════════════════

class _CountryPickerSheet extends StatefulWidget {
  final List<_Country> countries;
  final _Country selected;

  const _CountryPickerSheet({
    required this.countries,
    required this.selected,
  });

  @override
  State<_CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<_CountryPickerSheet> {
  late List<_Country> _filtered;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filtered = widget.countries;
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.toLowerCase();
      setState(() {
        _filtered = q.isEmpty
            ? widget.countries
            : widget.countries
                .where((c) =>
                    c.name.toLowerCase().contains(q) || c.dialCode.contains(q))
                .toList();
      });
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 3,
            decoration: BoxDecoration(
              color: AppTheme.glassBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            'Select Country',
            style: GoogleFonts.cormorantGaramond(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.white,
              letterSpacing: 0.5,
            ),
          ),

          const SizedBox(height: 14),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchCtrl,
              style: GoogleFonts.jost(
                fontSize: 13,
                color: AppTheme.white,
                fontWeight: FontWeight.w300,
              ),
              cursorColor: AppTheme.gold,
              decoration: InputDecoration(
                hintText: 'Search country or dial code',
                hintStyle: GoogleFonts.jost(
                  fontSize: 13,
                  color: AppTheme.midText,
                  fontWeight: FontWeight.w300,
                ),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppTheme.midText, size: 18),
                filled: true,
                fillColor: AppTheme.glassSurface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppTheme.glassBorder, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppTheme.glassBorder, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppTheme.gold, width: 1),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Country list — constrained so it doesn't overflow on small screens
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _filtered.length,
              itemBuilder: (_, i) {
                final c = _filtered[i];
                final isSelected = c.dialCode == widget.selected.dialCode &&
                    c.name == widget.selected.name;
                return InkWell(
                  onTap: () => Navigator.pop(context, c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.gold.withValues(alpha: 0.07)
                          : Colors.transparent,
                    ),
                    child: Row(
                      children: [
                        Text(
                          _flagEmoji(c.flag),
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            c.name,
                            style: GoogleFonts.jost(
                              fontSize: 14,
                              fontWeight: FontWeight.w300,
                              color:
                                  isSelected ? AppTheme.gold : AppTheme.white,
                            ),
                          ),
                        ),
                        Text(
                          c.dialCode,
                          style: GoogleFonts.jost(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color:
                                isSelected ? AppTheme.gold : AppTheme.midText,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.check_rounded,
                              color: AppTheme.gold, size: 16),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
