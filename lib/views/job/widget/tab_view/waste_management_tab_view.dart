import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/widget/custom_textform_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WasteManagementTabView extends StatefulWidget {
  final bool isAddJob;
  const WasteManagementTabView({super.key, this.isAddJob = false});

  @override
  State<WasteManagementTabView> createState() => _WasteManagementTabViewState();
}

class _WasteManagementTabViewState extends State<WasteManagementTabView> {
  final _quantityCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _skipNumberCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  JobDetailsController? _detailsController;
  AddJobController? _addJobController;

  @override
  void initState() {
    super.initState();
    if (widget.isAddJob) {
      _addJobController = Get.find<AddJobController>();
      final data = _addJobController!.wasteManagement;
      _quantityCtrl.text = data['quantity']?.toString() ?? '';
      _weightCtrl.text = data['weight']?.toString() ?? '';
      _skipNumberCtrl.text = data['skipNumber']?.toString() ?? '';
      _notesCtrl.text = data['notes']?.toString() ?? '';
    } else {
      _detailsController = Get.find<JobDetailsController>();
      final unsaved = _detailsController!.getUnsavedField('wasteManagement');
      final job = _detailsController!.jobData.value;

      Map<String, dynamic> data = {};
      if (unsaved != null) {
        data = Map<String, dynamic>.from(unsaved);
      } else if (job != null && job.wasteManagement != null) {
        data = job.wasteManagement!;
      }

      _quantityCtrl.text = data['quantity']?.toString() ?? '';
      _weightCtrl.text = data['weight']?.toString() ?? '';
      _skipNumberCtrl.text = data['skipNumber']?.toString() ?? '';
      _notesCtrl.text = data['notes']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _quantityCtrl.dispose();
    _weightCtrl.dispose();
    _skipNumberCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _onFieldsChanged() {
    final qty = _quantityCtrl.text.trim();
    final wt = _weightCtrl.text.trim();
    final skip = _skipNumberCtrl.text.trim();
    final nts = _notesCtrl.text.trim();

    if (widget.isAddJob) {
      _addJobController!.wasteManagement.value = {
        'quantity': qty,
        'weight': wt,
        'skipNumber': skip,
        'notes': nts,
      };
    } else {
      _detailsController!.markUnsavedChange('wasteManagement', {
        'quantity': qty,
        'weight': wt,
        'skipNumber': skip,
        'notes': nts,
      });
    }
  }

  Widget _buildSectionLabel(String text, ThemeConfig theme) {
    return Text(
      text,
      style: AppStyle.tx14W4001111.copyWith(
        color: theme.MprimaryText,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isLocked = !widget.isAddJob && (_detailsController?.isJobLocked ?? false);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel("Waste Quantity", theme),
          8.height,
          CustomTextformField(
            controller: _quantityCtrl,
            hintText: "e.g., 2 bags, 1 cubic yard",
            readOnly: isLocked,
            onChanged: (val) => _onFieldsChanged(),
          ),
          16.height,

          _buildSectionLabel("Total Weight (kg)", theme),
          8.height,
          CustomTextformField(
            controller: _weightCtrl,
            hintText: "e.g., 50",
            keyboardType: TextInputType.number,
            readOnly: isLocked,
            onChanged: (val) => _onFieldsChanged(),
          ),
          16.height,

          _buildSectionLabel("Skip Ticket Number", theme),
          8.height,
          CustomTextformField(
            controller: _skipNumberCtrl,
            hintText: "Enter skip ticket number",
            readOnly: isLocked,
            onChanged: (val) => _onFieldsChanged(),
          ),
          16.height,

          _buildSectionLabel("Notes", theme),
          8.height,
          CustomTextformField(
            controller: _notesCtrl,
            hintText: "Additional comments...",
            maxLines: 3,
            readOnly: isLocked,
            onChanged: (val) => _onFieldsChanged(),
          ),
        ],
      ),
    );
  }
}
