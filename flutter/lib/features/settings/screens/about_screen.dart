import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_sizes.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_typography.dart';

/// Comprehensive About Page detailing the academic research specifications of DALOY.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.daloyColors;

    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        title: const Text('About DALOY'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.screenMargin,
          vertical: AppSizes.spaceLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Research Title Hero Card ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: c.primaryContainer,
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Text(
                        'Research Study',
                        style: AppTypography.labelSmall.copyWith(
                          color: c.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.spaceMd),
                    Text(
                      AppStrings.researchTitle,
                      style: AppTypography.headlineMedium.copyWith(
                        fontSize: 20.0,
                        color: c.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSizes.spaceSm),
                    Text(
                      'Acronym: ${AppStrings.researchAcronym} (Filipino for "Flow")',
                      style: AppTypography.labelMedium.copyWith(
                        color: c.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.spaceLg),

            // --- System Purpose ---
            _buildSection(
              c,
              title: 'Application Purpose',
              icon: Icons.lightbulb_outline_rounded,
              content: AppStrings.researchPurpose,
            ),
            const SizedBox(height: AppSizes.spaceLg),

            // --- Research Background & Objectives ---
            _buildSection(
              c,
              title: 'Background & Objectives',
              icon: Icons.menu_book_rounded,
              content: AppStrings.researchBackground,
            ),
            const SizedBox(height: AppSizes.spaceLg),

            // --- Scope & Limitations ---
            _buildSection(
              c,
              title: 'Scope & Limitations',
              icon: Icons.rule_rounded,
              content: AppStrings.researchScope,
            ),
            const SizedBox(height: AppSizes.spaceLg),

            // --- Research Team & Developers ---
            _buildSection(
              c,
              title: 'Research Team & Developers',
              icon: Icons.group_outlined,
              content: AppStrings.researchTeam,
            ),
            const SizedBox(height: AppSizes.spaceLg),

            // --- Institution & Adviser ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.school_outlined,
                          color: c.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSizes.spaceSm),
                        Expanded(
                          child: Text(
                            'Academic Institution & Adviser',
                            style: AppTypography.titleMedium.copyWith(
                              color: c.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.spaceMd),
                    _buildInfoRow(
                      c,
                      'Institution:',
                      AppStrings.researchInstitution,
                    ),
                    const SizedBox(height: AppSizes.spaceSm),
                    _buildInfoRow(
                      c,
                      'Research Adviser:',
                      AppStrings.researchAdviser,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.spaceLg),

            // --- Version & Metadata Card ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          color: c.primary,
                          size: 20,
                        ),
                        const SizedBox(width: AppSizes.spaceSm),
                        Expanded(
                          child: Text(
                            'Version & Build Information',
                            style: AppTypography.titleMedium.copyWith(
                              color: c.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.spaceMd),
                    _buildInfoRow(c, 'Version:', AppStrings.appVersion),
                    const SizedBox(height: AppSizes.spaceSm),
                    _buildInfoRow(
                      c,
                      'Stage:',
                      'Initial Flutter Frontend (Mock Telemetry Mode)',
                    ),
                    const SizedBox(height: AppSizes.spaceSm),
                    _buildInfoRow(
                      c,
                      'Framework:',
                      'Flutter & Material Design 3',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSizes.space2Xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    DaloyColors c, {
    required String title,
    required IconData icon,
    required String content,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: c.primary, size: 20),
                const SizedBox(width: AppSizes.spaceSm),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.titleMedium.copyWith(color: c.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.spaceMd),
            Text(
              content,
              style: AppTypography.bodyLarge.copyWith(
                height: 1.55,
                color: c.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(DaloyColors c, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120.0,
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: c.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.bodyMedium.copyWith(color: c.onSurface),
          ),
        ),
      ],
    );
  }
}
