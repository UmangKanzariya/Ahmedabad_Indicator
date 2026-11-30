import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/fare_config.dart';
import '../providers/transit_provider.dart';

class FareCalculatorScreen extends StatelessWidget {
  const FareCalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransitProvider>();
    final isGu = provider.isGujarati;

    return Scaffold(
      appBar: AppBar(
        title: Text(isGu ? 'ભાડા ચાર્ટ અને માર્ગદર્શિકા' : 'Fare Chart & Guidelines'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: FareConfig.allSchemes.map((scheme) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildFareCard(context, scheme, isGu),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildFareCard(BuildContext context, TransitFareScheme scheme, bool isGu) {
    final title = isGu ? scheme.titleGu : scheme.titleEn;
    final subtitle = isGu ? scheme.subtitleGu : scheme.subtitleEn;
    final notes = isGu ? scheme.notesGu : scheme.notesEn;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Color.alphaBlend(scheme.type.color.withAlpha(31), Colors.white),
                  child: Icon(scheme.type.icon, color: scheme.type.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
              },
              children: scheme.tiers.map((tier) {
                final label = isGu ? tier.labelGu : tier.labelEn;
                return TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        label,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        '₹${tier.fare.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.green.shade800,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: Colors.grey.shade700),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notes,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
