import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/themes/app_theme.dart';
import '../../../cores/widgets/app_alert.dart';
import '../../../cores/widgets/app_button.dart';
import '../../master_data/provider/safe_notifier.dart';
import '../provider/face_verification_provider.dart';
import 'widgets/oval_guide.dart';

class FaceVerificationPage extends StatefulWidget {
  const FaceVerificationPage({super.key});
  @override
  State<FaceVerificationPage> createState() => _FaceVerificationPageState();
}

class _FaceVerificationPageState extends State<FaceVerificationPage>
    with WidgetsBindingObserver {
  FaceVerificationProvider get _provider =>
      context.read<FaceVerificationProvider>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_provider.start()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // dialog izin lokasi saat Kirim tidak boleh merusak sesi
    if (_provider.submitting) return;
    if (state == AppLifecycleState.inactive) unawaited(_provider.release());
    if (state == AppLifecycleState.resumed) unawaited(_provider.start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _capture() async {
    final provider = _provider;
    try {
      final photo = await provider.capture();
      if (photo == null || !mounted) return;
      if (!await _confirm(photo)) return await provider.resume();
      await provider.submit(photo);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final message = e is TimeoutException
          ? 'Lokasi tidak didapat dalam 15 detik'
          : friendlyError(e);
      AppAlert.show(context, message, type: AlertType.error);
      await provider.resume();
    }
  }

  Future<bool> _confirm(Uint8List photo) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        builder: (sheet) => SizedBox(
          height: MediaQuery.sizeOf(sheet).height * 0.5,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 12,
              children: [
                Expanded(child: Image.memory(photo)),
                AppButton(
                  label: 'Kirim',
                  onPressed: () => Navigator.pop(sheet, true),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(sheet, false),
                  child: const Text('Batal'),
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FaceVerificationProvider>();
    final controller = state.camera.controller;
    final size = controller?.value.previewSize;
    return PopScope(
      canPop: !state.submitting,
      child: Theme(
        data: ThemeData.dark(useMaterial3: true),
        child: Scaffold(
          appBar: AppBar(title: Text('Verifikasi ${state.type.label}')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 12,
                children: [
                  Text('${state.employee.name} (${state.employee.employeeId})'),
                  Expanded(
                    child: Center(
                      child: state.error != null && !state.ready
                          ? TextButton(
                              onPressed: state.start,
                              child: Text(
                                '${state.error}\nCoba lagi',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : !state.ready || controller == null || size == null
                          ? const CircularProgressIndicator()
                          : AspectRatio(
                              aspectRatio: 9 / 16,
                              child: CustomPaint(
                                foregroundPainter: OvalGuide(
                                  state.canCapture
                                      ? AppColors.success
                                      : Colors.white,
                                ),
                                child: ClipRect(
                                  child: FittedBox(
                                    fit: BoxFit.cover,
                                    // previewSize landscape, ditukar
                                    child: SizedBox(
                                      width: size.height,
                                      height: size.width,
                                      child: CameraPreview(controller),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  Text(state.hint),
                  AppButton(
                    label: state.type.label,
                    loading: state.submitting,
                    onPressed: state.canCapture ? _capture : null,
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
