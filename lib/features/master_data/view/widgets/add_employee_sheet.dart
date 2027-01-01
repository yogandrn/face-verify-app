import 'package:flutter/material.dart';

import '../../../../cores/widgets/app_button.dart';
import '../../../../cores/widgets/app_text_field.dart';

typedef NewEmployee = ({String employeeId, String name});

class AddEmployeeSheet extends StatefulWidget {
  const AddEmployeeSheet({super.key});
  @override
  State<AddEmployeeSheet> createState() => _AddEmployeeSheetState();
}

class _AddEmployeeSheetState extends State<AddEmployeeSheet> {
  final _name = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      16,
      16,
      16,
      16 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        AppTextField(controller: _name, label: 'Nama'),
        AppTextField(
          controller: _code,
          label: 'Employee ID',
          inputFormatters: [AppTextField.alphanumeric],
        ),
        ListenableBuilder(
          listenable: Listenable.merge([_name, _code]),
          builder: (context, _) {
            final name = _name.text.trim(), code = _code.text;
            return AppButton(
              label: 'Simpan',
              onPressed: name.isEmpty || code.isEmpty
                  ? null
                  : () => Navigator.pop<NewEmployee>(context, (
                      employeeId: code,
                      name: name,
                    )),
            );
          },
        ),
      ],
    ),
  );
}
