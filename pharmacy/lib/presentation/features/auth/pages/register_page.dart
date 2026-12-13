import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/domain/entities/location/area.dart';
import 'package:pharmacy/domain/entities/location/governorate.dart';
import 'package:pharmacy/domain/entities/registration/pharmacy_registration.dart';
import 'package:pharmacy/domain/usecase/registration/load_areas_use_case.dart';
import 'package:pharmacy/domain/usecase/registration/load_governorates_use_case.dart';
import 'package:pharmacy/domain/usecase/registration/register_pharmacy_use_case.dart';
import 'package:pharmacy/presentation/features/auth/widgets/syrian_mobile_field.dart';

const String _addressHint = 'مثال: بناء الشام، طابق ٢، جانب صيدلية النور، شارع بغداد';

/// Pharmacy application. The account stays pending until an administrator reviews it.
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    required this.loadGovernorates,
    required this.loadAreas,
    required this.registerPharmacy,
    super.key,
  });

  final LoadGovernoratesUseCase loadGovernorates;
  final LoadAreasUseCase loadAreas;
  final RegisterPharmacyUseCase registerPharmacy;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _holderController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  List<Governorate> _governorates = const <Governorate>[];
  List<Area> _areas = const <Area>[];
  int? _governorateId;
  int? _areaId;
  String? _message;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isSubmitted = false;
  bool _passwordVisible = false;

  @override
  void initState() {
    super.initState();
    _loadGovernorates();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _holderController.dispose();
    _addressController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadGovernorates() async {
    final result = await widget.loadGovernorates();
    if (!mounted) {
      return;
    }
    result.fold(
      (failure) => setState(() {
        _isLoading = false;
        _message = failure.message;
      }),
      (governorates) => setState(() {
        _isLoading = false;
        _governorates = governorates;
      }),
    );
  }

  Future<void> _selectGovernorate(int? governorateId) async {
    setState(() {
      _governorateId = governorateId;
      _areaId = null;
      _areas = const <Area>[];
      _message = null;
    });
    if (governorateId == null) {
      return;
    }
    final result = await widget.loadAreas(governorateId);
    if (!mounted || _governorateId != governorateId) {
      return;
    }
    result.fold(
      (failure) => setState(() => _message = failure.message),
      (areas) => setState(() => _areas = areas),
    );
  }

  Future<void> _submit() async {
    final int? governorateId = _governorateId;
    final int? areaId = _areaId;
    setState(() {
      _isSubmitting = true;
      _message = null;
    });
    final result = await widget.registerPharmacy(
      PharmacyRegistration(
        name: _nameController.text.trim(),
        licenseHolderName: _holderController.text.trim(),
        governorateId: governorateId ?? 0,
        areaId: areaId ?? 0,
        addressDetail: _addressController.text.trim(),
        mobileNumber: syrianMobileFromLocal(_mobileController.text),
        password: _passwordController.text,
      ),
    );
    if (!mounted) {
      return;
    }
    result.fold(
      (failure) => setState(() {
        _isSubmitting = false;
        _message = failure.message;
      }),
      (_) => setState(() {
        _isSubmitting = false;
        _isSubmitted = true;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: _isSubmitted ? _SubmittedNotice(onBack: () => Navigator.of(context).pop()) : _form(),
    );
  }

  Widget _form() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('بيانات الصيدلية', style: AppTypeScale.labelStyle.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        _label('اسم الصيدلية'),
        TextField(controller: _nameController, style: AppTypeScale.fieldStyle),
        const SizedBox(height: 12),
        _label('اسم صاحب الترخيص'),
        TextField(controller: _holderController, style: AppTypeScale.fieldStyle),
        const SizedBox(height: 12),
        _label('المحافظة'),
        DropdownButtonFormField<int>(
          initialValue: _governorateId,
          items: _governorates
              .map((Governorate governorate) => DropdownMenuItem<int>(value: governorate.id, child: Text(governorate.name)))
              .toList(),
          onChanged: _selectGovernorate,
          decoration: const InputDecoration(hintText: 'اختر المحافظة'),
        ),
        const SizedBox(height: 12),
        _label('المنطقة'),
        DropdownButtonFormField<int>(
          key: ValueKey<int?>(_governorateId),
          initialValue: _areaId,
          items: _areas.map((Area area) => DropdownMenuItem<int>(value: area.id, child: Text(area.name))).toList(),
          onChanged: _governorateId == null ? null : (int? value) => setState(() => _areaId = value),
          decoration: InputDecoration(hintText: _governorateId == null ? 'اختر المحافظة أولاً' : 'اختر المنطقة'),
        ),
        const SizedBox(height: 12),
        _label('العنوان بالتفصيل'),
        TextField(controller: _addressController, style: AppTypeScale.fieldStyle, decoration: const InputDecoration(hintText: _addressHint)),
        const SizedBox(height: 4),
        Text(_addressHint, style: AppTypeScale.captionStyle.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 12),
        _label('رقم الموبايل'),
        SyrianMobileField(controller: _mobileController),
        const SizedBox(height: 12),
        _label('كلمة المرور'),
        TextField(
          controller: _passwordController,
          obscureText: !_passwordVisible,
          style: AppTypeScale.fieldStyle,
          decoration: InputDecoration(
            hintText: '••••••••',
            suffixIcon: IconButton(
              onPressed: () => setState(() => _passwordVisible = !_passwordVisible),
              icon: Icon(_passwordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: AppSpacing.icon),
            ),
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, style: AppTypeScale.labelStyle.copyWith(color: AppColors.danger)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isSubmitting ? 'جارٍ الإرسال' : 'إرسال الطلب'),
        ),
        const SizedBox(height: 8),
        Text(
          'بعد الإرسال يبقى الحساب بانتظار موافقة الإدارة.',
          textAlign: TextAlign.center,
          style: AppTypeScale.captionStyle.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: AppTypeScale.labelStyle),
    );
  }
}

class _SubmittedNotice extends StatelessWidget {
  const _SubmittedNotice({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('تم إرسال طلب الحساب', style: AppTypeScale.labelStyle.copyWith(fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            'الحساب بانتظار موافقة الإدارة. بعد الموافقة سجّل الدخول برقم الموبايل وكلمة المرور.',
            style: AppTypeScale.bodyStyle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onBack, child: const Text('العودة لتسجيل الدخول')),
        ],
      ),
    );
  }
}
