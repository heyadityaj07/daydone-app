import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/view_job_reporting_card_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ViewJobReportingCardScreen extends GetView<ViewJobReportingCardController> {
  const ViewJobReportingCardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: theme.currentBgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: theme.titleColor,
          ),
          onPressed: Get.back,
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(color: theme.activeColor),
          );
        }

        final card = controller.cardData;
        if (card.isEmpty) {
          return Center(
            child: Text(
              'Card not found.',
              style: outfitMedium(fontSize: 16, color: theme.bodyColor),
            ),
          );
        }

        final formData = card['formData'] as Map? ?? {};
        final createdAt = controller.formatDate(card['createdAt']);
        
        final jobRef = formData['jobRef']?.toString() ??
            formData['uniqueJobNumber']?.toString() ??
            formData['jobNumber']?.toString() ??
            'N/A';
            
        final customerName = card['customerName']?.toString() ??
            formData['customerName']?.toString() ??
            'Unknown';
            
        final engineerNamesList = (card['engineerNames'] as List?)?.cast<String>() ?? [];
        final engineerText = engineerNamesList.isNotEmpty 
            ? engineerNamesList.join(', ') 
            : card['engineerName']?.toString() ?? 'Unknown';

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Job Reporting Card',
                          style: outfitBold(fontSize: 22, color: theme.titleColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Created on $createdAt',
                          style: outfitRegular(fontSize: 13, color: theme.bodyColor),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Get.toNamed(
                        Routes.createJobReportingCard,
                        arguments: {'editCardId': card['id']},
                      );
                    },
                    icon: const Icon(Icons.edit, size: 16, color: Colors.white),
                    label: Text(
                      'Edit Card',
                      style: outfitMedium(fontSize: 13, color: Colors.white),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Summary Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isSmall = constraints.maxWidth < 400;
                    if (isSmall) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSummaryItem('JOB REF', jobRef, theme),
                          const SizedBox(height: 12),
                          _buildSummaryItem('CUSTOMER', customerName, theme),
                          const SizedBox(height: 12),
                          _buildSummaryItem('ENGINEER ASSIGNED', engineerText, theme),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildSummaryItem('JOB REF', jobRef, theme)),
                        Expanded(child: _buildSummaryItem('CUSTOMER', customerName, theme)),
                        Expanded(child: _buildSummaryItem('ENGINEER ASSIGNED', engineerText, theme)),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Fields Grid
              LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount = constraints.maxWidth > 800 ? 3 : constraints.maxWidth > 500 ? 2 : 1;
                  
                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: constraints.maxWidth > 500 ? 3.5 : 4.5,
                    children: [
                      _buildFieldItem('Unique Job Number', formData['uniqueJobNumber'], theme),
                      _buildFieldItem('Customer Name', formData['customerName'], theme),
                      _buildFieldItem('Clients Job Number', formData['clientsJobNumber'], theme),
                      _buildFieldItem('Clients Reference Number', formData['clientsReferenceNumber'], theme),
                      _buildFieldItem('Job Type', formData['jobType'], theme),
                      _buildFieldItem('Clients Customer', formData['clientsCustomer'], theme),
                      _buildFieldItem('Job Postcode', formData['jobPostcode'], theme),
                      _buildFieldItem('Vehicle Registration', formData['vehicleRegistration'], theme),
                      _buildFieldItem('Vehicle Make', formData['vehicleMake'], theme),
                      _buildFieldItem('Vehicle Model', formData['vehicleModel'], theme),
                      _buildFieldItem('Job Date', controller.formatDate(formData['jobDate']), theme),
                      _buildFieldItem('Job Price', controller.formatCurrency(formData['jobPrice']), theme),
                      _buildFieldItem('PO Number', formData['poNumber'], theme),
                      _buildFieldItem('Did The Job Complete', formData['didTheJobComplete'] == true ? 'Yes' : (formData['didTheJobComplete'] == false ? 'No' : null), theme),
                      _buildFieldItem('Did The Job Get Cancelled', formData['didTheJobGetCancelled'] == true ? 'Yes' : (formData['didTheJobGetCancelled'] == false ? 'No' : null), theme),
                      _buildFieldItem('Did The Job Get Invoiced', formData['didTheJobGetInvoiced'] == true ? 'Yes' : (formData['didTheJobGetInvoiced'] == false ? 'No' : null), theme),
                      _buildFieldItem('Invoice Number', formData['invoiceNumber'], theme),
                      _buildFieldItem('Job Proof Code', formData['jobProofCode'], theme),
                      _buildFieldItem('Device Serial Number', formData['deviceSerialNumber'], theme),
                      _buildFieldItem('Device IMEI Number', formData['deviceImeiNumber'], theme),
                    ],
                  );
                },
              ),
              
              const SizedBox(height: 24),
              // Notes Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.notes, size: 16, color: theme.bodyColor),
                        const SizedBox(width: 8),
                        Text(
                          'Notes',
                          style: outfitMedium(fontSize: 14, color: theme.titleColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      formData['notes']?.toString().isNotEmpty == true 
                        ? formData['notes']!.toString() 
                        : 'No notes provided.',
                      style: outfitRegular(
                        fontSize: 13,
                        color: formData['notes']?.toString().isNotEmpty == true
                            ? theme.titleColor
                            : theme.bodyColor.withValues(alpha: 0.6),
                      ).copyWith(
                        fontStyle: formData['notes']?.toString().isNotEmpty == true
                            ? FontStyle.normal
                            : FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSummaryItem(String label, String value, ThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitMedium(fontSize: 11, color: theme.bodyColor),
        ),
        const SizedBox(height: 6),
        Text(
          value.isNotEmpty ? value : '—',
          style: outfitBold(fontSize: 15, color: theme.titleColor),
        ),
      ],
    );
  }

  Widget _buildFieldItem(String label, dynamic value, ThemeConfig theme) {
    final displayValue = (value == null || value.toString().trim().isEmpty) ? '—' : value.toString();
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 11, color: theme.bodyColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            displayValue,
            style: outfitMedium(fontSize: 13, color: theme.titleColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
