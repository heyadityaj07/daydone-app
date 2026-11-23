import 'dart:io';

void main() {
  var content = File('lib/views/job/widget/tab_view/quote_tab_view.dart').readAsStringSync();
  
  final oldCode = '''                              RichText(
                              text: TextSpan(
                                text: "When your quotation is ready, use ",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                  height: 1.4,
                                ),
                                children: [
                                  TextSpan(
                                    text: "Job Actions -> Send Quotation",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: " to send it to your customer.",
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )''';

  final newCode = '''                              RichText(
                              text: TextSpan(
                                text: "When your quotation is ready, use ",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                  height: 1.4,
                                ),
                                children: [
                                  TextSpan(
                                    text: "Job Actions -> Send Quotation",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: " to send it to your customer, or download a PDF copy for your own records.",
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      12.width,
                      Obx(() {
                        return OutlinedButton.icon(
                          onPressed: c.isDownloadingQuote.value
                              ? null
                              : () {
                                  c.generateQuotePDF();
                                },
                          icon: c.isDownloadingQuote.value
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: primary,
                                  ),
                                )
                              : const Icon(
                                  Icons.download_outlined,
                                  size: 14,
                                ),
                          label: const Text(
                            'Download Quote PDF',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primary,
                            side: const BorderSide(color: primary),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        );
                      }),
                    ],
                  ),
                )''';

  if (content.contains(oldCode)) {
    content = content.replaceFirst(oldCode, newCode);
    File('lib/views/job/widget/tab_view/quote_tab_view.dart').writeAsStringSync(content);
    print("Added Download Quote PDF button successfully.");
  } else {
    print("Could not find code to replace.");
  }
}
