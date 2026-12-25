import 'package:flutter/material.dart';

import '../state/profile_state.dart';

class SettlementSaveNotice extends StatelessWidget {
  const SettlementSaveNotice({super.key, required this.profile});

  final ProfileState profile;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: profile,
    builder: (context, child) {
      if (!profile.settlementSaveFailed) return const SizedBox.shrink();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('ذخیرهٔ نتیجه انجام نشد.'),
          TextButton(
            onPressed: profile.retryPendingSettlements,
            child: const Text('تلاش دوباره برای ذخیره'),
          ),
        ],
      );
    },
  );
}
