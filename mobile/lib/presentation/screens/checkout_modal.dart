import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../widgets/async_state.dart';

class CheckoutModal extends StatefulWidget {
  const CheckoutModal({
    required this.offer,
    required this.repository,
    this.cardholderName = '',
    super.key,
  });

  final CourseOffer offer;
  final EducationRepository repository;
  final String cardholderName;

  @override
  State<CheckoutModal> createState() => _CheckoutModalState();
}

class _CheckoutModalState extends State<CheckoutModal> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumber = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  final _cardholder = TextEditingController();
  String _gateway = 'Stripe';
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cardholder.text = widget.cardholderName;
  }

  @override
  void dispose() {
    _cardNumber.dispose();
    _expiry.dispose();
    _cvc.dispose();
    _cardholder.dispose();
    super.dispose();
  }

  void _fillTestCard() {
    setState(() {
      _gateway = 'Stripe';
      _cardNumber.text = '4242 4242 4242 4242';
      _expiry.text = '12/29';
      _cvc.text = '424';
      _cardholder.text = widget.cardholderName.isEmpty
          ? 'Demo Student'
          : widget.cardholderName;
      _error = null;
    });
  }

  String? _validateCardNumber(String? value, AppLocalizations strings) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    return digits == '4242424242424242'
        ? null
        : strings.text('invalidCardNumber');
  }

  String? _validateExpiry(String? value, AppLocalizations strings) {
    final match = RegExp(r'^(0[1-9]|1[0-2])/(\d{2})$')
        .firstMatch((value ?? '').trim());
    if (match == null) return strings.text('invalidCardExpiry');
    final month = int.parse(match.group(1)!);
    final year = 2000 + int.parse(match.group(2)!);
    final nextMonth = DateTime(year, month + 1);
    if (!nextMonth.isAfter(DateTime.now())) {
      return strings.text('invalidCardExpiry');
    }
    return null;
  }

  String? _validateCvc(String? value, AppLocalizations strings) {
    return RegExp(r'^\d{3,4}$').hasMatch((value ?? '').trim())
        ? null
        : strings.text('invalidCardCvc');
  }

  Future<void> _pay({bool bypassDemo = false}) async {
    if (!bypassDemo &&
        _gateway == 'Stripe' &&
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final isLocal = bypassDemo || _gateway == 'Local';
      final payment = await widget.repository.enroll(widget.offer.id, {
        'gateway': isLocal ? 'Local' : 'Stripe',
        'metodo_pago': isLocal ? 'Local' : 'Tarjeta',
        if (!isLocal)
          'numero_tarjeta': _cardNumber.text.replaceAll(RegExp(r'\D'), ''),
        if (bypassDemo) 'bypass_demo': true,
      });
      if (!mounted) return;
      Navigator.of(context).pop(payment);
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    border: const OutlineInputBorder(),
    filled: true,
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final originalPriceValue = widget.offer.raw['precio_original'];
    final originalPrice = originalPriceValue is num
        ? originalPriceValue
        : num.tryParse('$originalPriceValue');
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconButton(
                      tooltip: strings.text('cancel'),
                      onPressed: _loading
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  Text(
                    strings.text('payment'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.school_outlined, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.offer.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${strings.text('paymentSummary')}: '
                                  '${widget.offer.price} ${widget.offer.currency}',
                                ),
                                if (originalPrice != null &&
                                    originalPrice > widget.offer.price)
                                  Text(
                                    '${strings.text('originalPrice')}: '
                                    '$originalPrice '
                                    '${widget.offer.currency}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          decoration:
                                              TextDecoration.lineThrough,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _gateway,
                    decoration: _decoration(strings.text('gateway')),
                    items: [
                      DropdownMenuItem(
                        value: 'Stripe',
                        child: Text(strings.text('stripeSandbox')),
                      ),
                      DropdownMenuItem(
                        value: 'Local',
                        child: Text(strings.text('localDemo')),
                      ),
                    ],
                    onChanged: _loading
                        ? null
                        : (value) => setState(() {
                            _gateway = value ?? 'Stripe';
                            _error = null;
                          }),
                  ),
                  if (_gateway == 'Stripe') ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _cardNumber,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_CardNumberFormatter()],
                      decoration: _decoration(
                        strings.text('cardNumber'),
                        hint: '4242 4242 4242 4242',
                      ),
                      validator: (value) => _validateCardNumber(value, strings),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _expiry,
                            keyboardType: TextInputType.datetime,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[\d/]'),
                              ),
                              LengthLimitingTextInputFormatter(5),
                            ],
                            decoration: _decoration(
                              strings.text('cardExpiry'),
                              hint: 'MM/AA',
                            ),
                            validator: (value) =>
                                _validateExpiry(value, strings),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _cvc,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            decoration: _decoration(
                              strings.text('cardCvc'),
                              hint: 'CVC',
                            ),
                            validator: (value) => _validateCvc(value, strings),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cardholder,
                      textCapitalization: TextCapitalization.words,
                      decoration: _decoration(strings.text('cardHolder')),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? strings.text('requiredField')
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.text('sandboxCardHint'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _fillTestCard,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: Text(strings.text('fillTestCard')),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: _loading ? null : () => _pay(bypassDemo: true),
                    icon: const Icon(Icons.flash_on_outlined),
                    label: Text(strings.text('instantDemoPayment')),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _loading ? null : _pay,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_outline),
                    label: Text(strings.text('confirm')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 16 ? digits.substring(0, 16) : digits;
    final groups = <String>[];
    for (var index = 0; index < limited.length; index += 4) {
      final end = index + 4 < limited.length ? index + 4 : limited.length;
      groups.add(limited.substring(index, end));
    }
    final formatted = groups.join(' ');
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
