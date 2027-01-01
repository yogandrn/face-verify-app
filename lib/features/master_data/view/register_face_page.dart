import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../cores/themes/app_theme.dart';
import '../../../cores/widgets/app_alert.dart';
import '../../../cores/widgets/app_button.dart';
import '../provider/register_face_provider.dart';
import '../provider/safe_notifier.dart';

class RegisterFacePage extends StatefulWidget {
  const RegisterFacePage({super.key});
  @override
  State<RegisterFacePage> createState() => _RegisterFacePageState();
}

class _RegisterFacePageState extends State<RegisterFacePage>
    with WidgetsBindingObserver {
  RegisterFaceProvider get _provider => context.read<RegisterFaceProvider>();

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
      final jpeg = await provider.capture();
      if (jpeg == null || !mounted) return;
      if (!await _confirm(jpeg)) return await provider.resume();
      await provider.save(jpeg);
      if (!mounted) return;
      AppAlert.show(context, 'Wajah tersimpan', type: AlertType.success);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      AppAlert.show(context, friendlyError(e), type: AlertType.error);
      await provider.resume();
    }
  }

  Future<bool> _confirm(Uint8List jpeg) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        builder: (sheet) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Image.memory(jpeg, width: 224, height: 224, fit: BoxFit.cover),
              AppButton(
                label: 'Simpan',
                onPressed: () => Navigator.pop(sheet, true),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet, false),
                child: const Text('Ulangi'),
              ),
            ],
          ),
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RegisterFaceProvider>();
    final controller = state.camera.controller;
    return PopScope(
      canPop: !state.saving,
      child: Scaffold(
        appBar: AppBar(title: Text(state.employee.name)),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 12,
              children: [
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
                        : !state.ready || controller == null
                        ? const CircularProgressIndicator()
                        : CameraPreview(
                            controller,
                            child: FractionallySizedBox(
                              widthFactor: 0.7,
                              heightFactor: 0.6,
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  shape: OvalBorder(
                                    side: BorderSide(
                                      width: 3,
                                      color: state.canCapture
                                          ? AppColors.success
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                const Text('Hadapkan wajah lurus ke kamera'),
                AppButton(
                  label: 'Ambil Foto',
                  loading: state.saving,
                  onPressed: state.canCapture ? _capture : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
