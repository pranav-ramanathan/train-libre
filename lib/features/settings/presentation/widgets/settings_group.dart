import 'package:material_ui/material_ui.dart';

import '../../../../widgets/common/summary_card.dart';

/// An inset list with dividers aligned to the labels after the leading icons.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SummaryCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const Divider(height: 1, thickness: 0.5, indent: 48),
            children[index],
          ],
        ],
      ),
    );
  }
}
